// stepped.cpp
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#include "play/moves.h"

#include "engine/work.h"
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
		// One frame's move in small steps. Most of a step is adding and
		// comparing: how far each goes in a step is worked out as the frame
		// starts and when a touch changes it, and sums that divide are done
		// only where two have met.
		class Steps
		{
		public:
			Steps(FrameMoves& moves, float rate) :
				frame(moves), all(moves.objects()), pairs(moves.pairs()),
				count(std::max(1, static_cast<int>(std::ceil(moves.seconds() * rate - 0.01f)))),
				share(1.0f / static_cast<float>(count))
			{
				lists.pairs.begin(pairs, frame.things());
				step.resize(all.size());
				for (std::size_t i = 0; i < all.size(); ++i) { paceOf(i); }
				lists.pairs.keepAwake([&](std::size_t p) { return isNear(pairs[p]); });
			}

			void play()
			{
				for (int each = 1; each <= count; ++each)
				{
					played = each == count ? 1.0f : static_cast<float>(each) * share;
					if (each == count) { frame.advanceTo(1.0f); }
					else { goOn(); }
					went = step;
					meet();
				}
			}

		private:
			FrameMoves& frame;
			std::vector<Object>& all;
			const std::vector<MovePair>& pairs;
			StepLists& lists{ frame.stepLists() };
			std::vector<Vector2f>& step{ lists.step };   // how far each goes in one
			std::vector<Vector2f>& went{ lists.went };   // how far it did in this one
			int count;
			float share;
			float played{ 0.0f };

			void paceOf(std::size_t i)
			{
				step[i] = {};
				if (!frame.isPlaying(i)) { return; }
				const Vector2f whole = frame.motion(i);
				if (whole.x != 0.0f || whole.y != 0.0f) { step[i] = whole * share; }
			}

			// Everything a step on: one that turns, from where it began.
			void goOn()
			{
				frame.reached(played);
				for (std::size_t i = 0; i < all.size(); ++i)
				{
					if (frame.isPlaying(i) && frame.spinning(i)) { frame.advance(i, played); }
					else if (step[i].x != 0.0f || step[i].y != 0.0f) { all[i].position += step[i]; }
				}
			}

			bool turns(const MovePair& pair) const { return frame.spinning(pair.i) || (pair.second && frame.spinning(pair.j)); }

			// Whether the two could meet in what is left of the frame.
			bool isNear(const MovePair& pair)
			{
				if (!frame.canMeet(pair)) { return false; }
				const Box& one = frame.reachOf(pair.i, frame.motion(pair.i));
				if (!pair.second) { return !insideWindow(one, frame.windowSize()); }
				return boxesMeet(one, frame.reachOf(pair.j, frame.motion(pair.j)));
			}

			std::optional<SweepHit> hitOf(const MovePair& pair) const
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

			// Two that touch at once in a sweep (a floor stood on, a thing
			// stood in) are a rounding apart here.
			static int orderOf(const SweepHit& hit) { return static_cast<int>(hit.time * 256.0f + 0.5f); }

			// What overlaps after a step meets, the first to have touched
			// first; what a reaction put right meets no more.
			void meet()
			{
				std::vector<StepLists::Met>& met = lists.met;
				met.clear();
				countWork(Deed::Steps);
				countWork(Deed::Tests, lists.pairs.awake.size());
				for (const std::size_t p : lists.pairs.awake)
				{
					if (const std::optional<SweepHit> hit = hitOf(pairs[p])) { met.push_back({ p, *hit, orderOf(*hit) }); }
				}
				while (!met.empty())
				{
					const auto first = std::min_element(met.begin(), met.end(), [](const StepLists::Met& one, const StepLists::Met& other)
					{
						return one.order != other.order ? one.order < other.order : other.hit.corner != one.hit.corner ? other.hit.corner : one.pair < other.pair;
					});
					const StepLists::Met now = *first;
					met.erase(first);
					std::vector<std::size_t>& changed = lists.pairs.changed;
					changed.clear();
					react(pairs[now.pair], now.hit, changed);
					lists.pairs.done(now.pair);
					if (changed.empty()) { continue; }

					// What it changed may meet others now, where it now is.
					for (const std::size_t i : changed) { paceOf(i); }
					lists.pairs.wake();
					lists.pairs.keepAwake([&](std::size_t p) { return !lists.pairs.isWoken(p) || isNear(pairs[p]); });
					const auto isChanged = [&](std::size_t p)
					{
						return std::any_of(changed.begin(), changed.end(), [&](std::size_t i) { return i == pairs[p].i || i == pairs[p].j; });
					};
					std::erase_if(met, [&](const StepLists::Met& other) { return isChanged(other.pair); });
					for (const std::size_t p : lists.pairs.awake)
					{
						if (!isChanged(p)) { continue; }
						if (const std::optional<SweepHit> hit = hitOf(pairs[p])) { met.push_back({ p, *hit, orderOf(*hit) }); }
					}
				}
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

			// Each back to where it was when they touched, and their rules
			// run there. One they leave as it was goes on from where the
			// step took it; one they changed goes the rest of the step its
			// new way.
			void react(const MovePair& pair, const SweepHit& hit, std::vector<std::size_t>& changed)
			{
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
			}
		};
	}

	void moveStepped(FrameMoves& frame, float rate)
	{
		Steps(frame, rate).play();
	}
}
