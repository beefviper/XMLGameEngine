// stepped.cpp
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#include "play/steps.h"

#include "play/collision.h"
#include "play/geometry.h"

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <optional>
#include <vector>

namespace xge
{
	namespace
	{
		// With fractions. Most of a step is adding and comparing: how far
		// each goes in a step is worked out as the frame starts and when a
		// touch changes it, and sums that divide are done only where two
		// have met.
		class FractionSteps : public Steps
		{
		public:
			FractionSteps(FrameMoves& moves, float rate) : Steps(moves, stepsIn(moves.seconds(), rate)) { step.resize(all.size()); }

		private:
			std::vector<Vector2f>& step{ lists.step };   // how far each goes in one
			std::vector<Vector2f>& went{ lists.went };   // how far it did in this one

			void paceOf(std::size_t i) override
			{
				step[i] = {};
				if (!frame.isPlaying(i)) { return; }
				const Vector2f whole = frame.motion(i);
				if (whole.x != 0.0f || whole.y != 0.0f) { step[i] = whole * share; }
			}

			// One that turns, from where it began.
			void goOn(bool last) override
			{
				if (last) { frame.advanceTo(1.0f); }
				else
				{
					for (std::size_t i = 0; i < all.size(); ++i)
					{
						if (frame.isPlaying(i) && frame.spinning(i)) { frame.advance(i, played); }
						else if (step[i].x != 0.0f || step[i].y != 0.0f) { all[i].position += step[i]; }
					}
				}
				went = step;
			}

			// Two that touch at once in a sweep (a floor stood on, a thing
			// stood in) are a rounding apart here: near enough is at once.
			std::optional<StepLists::Met> hitOf(std::size_t pair) override
			{
				const std::optional<SweepHit> hit = touchOf(pairs[pair]);
				if (!hit) { return std::nullopt; }
				return StepLists::Met{ pair, *hit, static_cast<int>(hit->time * 256.0f + 0.5f) };
			}

			std::optional<SweepHit> touchOf(const MovePair& pair) const
			{
				const Object& a = *pair.first;
				if (!pair.second)
				{
					if (!pastWindowEdge({ a.position, a.size }, frame.windowSize(), pair.screenEdge) || !frame.canMeet(pair)) { return std::nullopt; }
					const float past = sharePast(pair);
					return SweepHit{ past > 0.0f ? 1.0f - past : 0.0f, pair.screenEdge };
				}
				const Object& b = *pair.second;
				if (!frame.isPlaying(pair.i) || !frame.isPlaying(pair.j)) { return std::nullopt; }
				const std::optional<SweepHit> hit = turns(pair)
					? turnedInto(a, went[pair.i], a.turning.spin * share, b, went[pair.j], b.turning.spin * share)
					: steppedInto(a, went[pair.i], b, went[pair.j], pair.byPicture);
				return hit && frame.canMeet(pair) ? hit : std::nullopt;
			}

			// How much of its last step an object went past that side of the
			// window; none of it for one that was past it already.
			float sharePast(const MovePair& pair) const
			{
				const Object& object = *pair.first;
				const Vector2f window = frame.windowSize();
				float past{};
				float going{};
				switch (pair.screenEdge)
				{
				case Edge::Left:   past = -object.position.x; going = -went[pair.i].x; break;
				case Edge::Right:  past = object.position.x - (window.x - object.size.x); going = went[pair.i].x; break;
				case Edge::Top:    past = -object.position.y; going = -went[pair.i].y; break;
				case Edge::Bottom: past = object.position.y - (window.y - object.size.y); going = went[pair.i].y; break;
				}
				return past < going ? past / going : 0.0f;
			}

			// How much of the last step two tested by their drawn pixels have
			// been touching for: looked for between its start and its end.
			float sinceDrawnTouch(const MovePair& pair)
			{
				Object& a = *pair.first;
				Object& b = *pair.second;
				const Vector2f atA = a.position;
				const Vector2f atB = b.position;
				const auto touchesBack = [&](float back)
				{
					a.position = atA - went[pair.i] * back;
					b.position = atB - went[pair.j] * back;
					return objectsOverlap(a, b, pair.byPicture).has_value();
				};
				float touching = 0.0f;
				if (touchesBack(1.0f)) { touching = 1.0f; }
				else
				{
					float clear = 1.0f;
					for (int refine = 0; refine < 6; ++refine)
					{
						const float middle = (touching + clear) * 0.5f;
						if (touchesBack(middle)) { touching = middle; } else { clear = middle; }
					}
				}
				a.position = atA;
				b.position = atB;
				return touching;
			}

			void react(const StepLists::Met& met, std::vector<std::size_t>& changed) override
			{
				const MovePair& pair = pairs[met.pair];
				const SweepHit& hit = met.hit;
				float back = 0.0f;
				Contact contact;
				if (!pair.second) { back = sharePast(pair); }
				else if (!turns(pair)) { back = usesPixels(*pair.first, *pair.second) ? sinceDrawnTouch(pair) : 1.0f - hit.time; }
				else
				{
					contact = contactBetween(*pair.first, *pair.second, hit.edgeOfSecond, played, pair.byPicture);
					const float closing = dotOf(went[pair.j] - went[pair.i], contact.normal);
					if (closing > 0.0f && contact.depth > 0.0f) { back = std::min(contact.depth / closing, 1.0f); }
				}

				const float at = played - back * share;
				const Vector2f wentA = went[pair.i] * back;
				const Vector2f wentB = pair.second ? went[pair.j] * back : Vector2f{};
				pair.first->position -= wentA;
				if (pair.second)
				{
					pair.second->position -= wentB;
					if (back > 0.0f || !turns(pair)) { contact = contactBetween(*pair.first, *pair.second, hit.edgeOfSecond, at, pair.byPicture); }
				}

				frame.react(pair, contact, changed);

				const auto goesOn = [&](std::size_t i, const Vector2f& undone)
				{
					if (std::find(changed.begin(), changed.end(), i) == changed.end())
					{
						all[i].position += undone;
						return;
					}
					frame.startedAt(i, at);
					went[i] = {};
					if (back > 0.0f)
					{
						const Vector2f from = all[i].position;
						frame.advance(i, played);
						went[i] = all[i].position - from;
					}
				};
				goesOn(pair.i, wentA);
				if (pair.second) { goesOn(pair.j, wentB); }
				for (const std::size_t i : changed) { paceOf(i); }
			}
		};
	}

	void moveStepped(FrameMoves& frame, float rate)
	{
		FractionSteps(frame, rate).play();
	}
}
