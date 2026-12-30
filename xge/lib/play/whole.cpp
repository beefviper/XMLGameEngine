// whole.cpp
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#include "play/steps.h"

#include "play/collision.h"
#include "play/geometry.h"

#include <algorithm>
#include <array>
#include <bit>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <optional>
#include <vector>

namespace xge
{
	namespace
	{
		// A place or a distance in whole numbers: 65,536 to a pixel. (32 bits
		// hold a screen; 64 let a thing fly far off it.)
		using Fine = std::int64_t;

		// A double this large counts in exactly these: its last digit is one.
		// So a number goes over, and back, by one add.
		constexpr double kBase = 103079215104.0;
		Fine toFine(float number) { return std::bit_cast<Fine>(static_cast<double>(number) + kBase) - std::bit_cast<Fine>(kBase); }
		float fromFine(Fine number) { return static_cast<float>(std::bit_cast<double>(std::bit_cast<Fine>(kBase) + number) - kBase); }
		// Further than this it is not a place on any screen.
		bool fits(float number) { return std::abs(number) < 1.0e9f; }

		// A thousandth of a pixel, which places that went over may be off by.
		constexpr Fine kRounding = 66;

		// Shares of a step are in 256ths: a multiply is eight shifts and
		// adds, a divide eight shifts and subtracts.
		constexpr int kWholeStep = 256;

		Fine shareOf(Fine distance, int share)
		{
			Fine sum = 0;
			for (Fine part = distance; share > 0; share >>= 1, part <<= 1)
			{
				if ((share & 1) != 0) { sum += part; }
			}
			return sum >> 8;
		}

		// How many 256ths of `whole` it takes to cover `part`.
		int shareTaken(Fine part, Fine whole)
		{
			if (part <= 0) { return 0; }
			if (part >= whole) { return kWholeStep; }
			int share = 0;
			for (int bit = 0; bit < 8; ++bit)
			{
				part <<= 1;
				share <<= 1;
				if (part >= whole) { part -= whole; ++share; }
			}
			return part > 0 ? share + 1 : share;
		}

		// How two boxes met: how much of the step they have been touching
		// for, the side it was through, and how far in they are from there.
		struct Entry
		{
			int back{};
			Edge edge{ Edge::Top };
			bool corner{ false };
			Fine depth{};
		};

		// Two that go along together may differ by the last digit of each.
		constexpr Fine kSame = 2;

		// How far that is either way: none, when it is the same.
		Fine distanceOf(Fine way)
		{
			const Fine distance = way < 0 ? -way : way;
			return distance > kSame ? distance : 0;
		}

		// The side a step of (across, down) took one box in through, given
		// how far it is in from each side of the other: the one crossed last.
		Entry enteredBy(Fine across, Fine down, Fine left, Fine right, Fine top, Fine bottom)
		{
			const Fine inAcross = across > 0 ? left : right;
			const Fine inDown = down > 0 ? top : bottom;
			const Fine goneAcross = distanceOf(across);
			const Fine goneDown = distanceOf(down);
			const Edge sideways = across > 0 ? Edge::Left : Edge::Right;
			const Edge upright = down > 0 ? Edge::Top : Edge::Bottom;
			const bool cameAcross = goneAcross > 0 && inAcross <= goneAcross + kRounding;
			const bool cameDown = goneDown > 0 && inDown <= goneDown + kRounding;
			if (cameAcross && cameDown)
			{
				const int backAcross = shareTaken(inAcross, goneAcross);
				const int backDown = shareTaken(inDown, goneDown);
				const int apart = backAcross - backDown;
				if (apart < 0) { return { backAcross, sideways, apart >= -2, inAcross }; }
				return { backDown, upright, apart <= 2, inDown };
			}
			if (cameAcross) { return { shareTaken(inAcross, goneAcross), sideways, false, inAcross }; }
			if (cameDown) { return { shareTaken(inDown, goneDown), upright, false, inDown }; }

			// In already: the side it is in the least.
			const Fine leastAcross = std::min(left, right);
			const Fine leastDown = std::min(top, bottom);
			if (leastAcross < leastDown) { return { kWholeStep, left < right ? Edge::Left : Edge::Right, false, 0 }; }
			return { kWholeStep, top < bottom ? Edge::Top : Edge::Bottom, false, 0 };
		}

		// In whole numbers: every step and every look at whether two boxes
		// overlap adds, shifts and compares. What meets by its drawn pixels
		// or is round is looked at closer with fractions, once its box
		// overlaps; one that turns is moved with them.
		class WholeSteps : public Steps
		{
		public:
			WholeSteps(FrameMoves& moves, const Physics& physics) :
				Steps(moves, static_cast<int>(std::bit_ceil(static_cast<unsigned>(stepsIn(moves.seconds(), physics.rate))))),
				unit(Fine{ 1 } << (Physics::kMostFraction - physics.fraction)),
				halvings(std::countr_zero(static_cast<unsigned>(count))),
				windowAcross(toFine(moves.windowSize().x)), windowDown(toFine(moves.windowSize().y))
			{
				things.resize(all.size());
				for (WholeThing& thing : things) { thing.known = false; }
			}

		private:
			std::vector<WholeThing>& things{ lists.whole };
			Fine unit;       // the least two places are apart
			int halvings;
			Fine windowAcross;
			Fine windowDown;

			// The place nearest to it that there is.
			Fine placed(Fine at) const { return (at + (unit >> 1)) & -unit; }
			Fine placed(float at) const { return placed(toFine(at)); }

			// Moved with fractions: it turns, or is off any map.
			bool byFractions(std::size_t i) const
			{
				const Vector2f motion = frame.motion(i);
				return frame.spinning(i) || !fits(all[i].position.x) || !fits(all[i].position.y) || !fits(motion.x) || !fits(motion.y);
			}

			// Its place and the boxes it touches with, gone over to whole
			// numbers when first asked for.
			WholeThing& thingOf(std::size_t i)
			{
				WholeThing& thing = things[i];
				if (thing.known) { return thing; }
				thing.known = true;
				thing.x = thing.fromX = placed(all[i].position.x);
				thing.y = thing.fromY = placed(all[i].position.y);
				for (const bool byPicture : { false, true })
				{
					std::vector<WholeThing::Part>& to = thing.parts[byPicture ? 1 : 0];
					to.clear();
					eachTouchPart(all[i], byPicture, [&](const Box& box, bool curved)
					{
						const Fine left = placed(box.position.x);
						const Fine top = placed(box.position.y);
						to.push_back({ left, top, left + placed(box.size.x), top + placed(box.size.y), curved });
					});
				}
				return thing;
			}

			void paceOf(std::size_t i) override
			{
				WholeThing& thing = things[i];
				thing.sumX = thing.sumY = 0;
				thing.paceX = thing.paceY = 0;
				thing.wentX = thing.wentY = 0;
				thing.fractions = false;
				if (!frame.isPlaying(i)) { return; }
				if (byFractions(i)) { thing.fractions = true; return; }
				const Vector2f motion = frame.motion(i);
				if (motion == Vector2f{}) { return; }
				thing.paceX = toFine(motion.x);
				thing.paceY = toFine(motion.y);
				thingOf(i);
				if (unit == 1 || played > 0.0f || thing.restOf != all[i].id || !(thing.restAt == all[i].position)) { return; }
				thing.fromX += thing.restX;
				thing.fromY += thing.restY;
			}

			// A step is the frame's move halved again and again. What is
			// lost to the halving is kept in the sums, so the steps come to
			// the whole move exactly.
			void goOn(bool) override
			{
				for (std::size_t i = 0; i < all.size(); ++i)
				{
					WholeThing& thing = things[i];
					if (thing.fractions)
					{
						const Vector2f from = all[i].position;
						frame.advance(i, played);
						thing.known = false;
						thing.wentX = toFine(all[i].position.x) - toFine(from.x);
						thing.wentY = toFine(all[i].position.y) - toFine(from.y);
						continue;
					}
					thing.wentX = thing.wentY = 0;
					if (thing.paceX == 0 && thing.paceY == 0) { continue; }
					thing.sumX += thing.paceX;
					thing.sumY += thing.paceY;
					const Fine x = placed(thing.fromX + (thing.sumX >> halvings));
					const Fine y = placed(thing.fromY + (thing.sumY >> halvings));
					thing.wentX = x - thing.x;
					thing.wentY = y - thing.y;
					thing.x = x;
					thing.y = y;
				}
			}

			// The game's own places are in fractions: brought up to date
			// before anything of the game's looks at them.
			void show(std::size_t i)
			{
				const WholeThing& thing = things[i];
				if (thing.known && !thing.fractions && (thing.paceX != 0 || thing.paceY != 0))
				{
					all[i].position = { fromFine(thing.x), fromFine(thing.y) };
				}
			}

			void finish() override
			{
				for (std::size_t i = 0; i < all.size(); ++i)
				{
					show(i);
					if (unit > 1) { keepRest(i); }
				}
			}

			void keepRest(std::size_t i)
			{
				WholeThing& thing = things[i];
				thing.restOf = all[i].id;
				thing.restAt = all[i].position;
				const bool went = thing.known && !thing.fractions && (thing.paceX != 0 || thing.paceY != 0);
				thing.restX = went ? thing.fromX + (thing.sumX >> halvings) - thing.x : 0;
				thing.restY = went ? thing.fromY + (thing.sumY >> halvings) - thing.y : 0;
			}

			std::optional<StepLists::Met> hitOf(std::size_t p) override
			{
				const MovePair& pair = pairs[p];
				if (!pair.second) { return pastEdge(p); }
				if (!frame.isPlaying(pair.i) || !frame.isPlaying(pair.j)) { return std::nullopt; }
				if (turns(pair)) { return turned(p); }

				const WholeThing& a = thingOf(pair.i);
				const WholeThing& b = thingOf(pair.j);
				const Fine apartX = a.x - b.x;
				const Fine apartY = a.y - b.y;
				std::optional<Entry> earliest;
				for (const WholeThing::Part& one : a.parts[pair.byPicture ? 1 : 0])
				{
					for (const WholeThing::Part& two : b.parts[pair.byPicture ? 1 : 0])
					{
						const Fine left = apartX + one.right - two.left;
						if (left <= 0) { continue; }
						const Fine right = two.right - one.left - apartX;
						if (right <= 0) { continue; }
						const Fine top = apartY + one.bottom - two.top;
						if (top <= 0) { continue; }
						const Fine bottom = two.bottom - one.top - apartY;
						if (bottom <= 0) { continue; }
						if (one.round || two.round || usesPixels(*pair.first, *pair.second)) { return lookedCloser(p); }

						const Entry entry = enteredBy(a.wentX - b.wentX, a.wentY - b.wentY, left, right, top, bottom);
						// In by no more than a rounding the other way: it
						// goes along the side, as over the join of two tiles.
						const bool sideways = entry.edge == Edge::Left || entry.edge == Edge::Right;
						if ((sideways ? std::min(top, bottom) : std::min(left, right)) <= kRounding) { continue; }
						// Nor is resting against the other, as what is carried does.
						if (std::min({ left, right, top, bottom }) <= std::max(kRounding, unit) && goTogether(pair)) { continue; }
						if (!earliest || entry.back > earliest->back) { earliest = entry; }
					}
				}
				if (!earliest || !frame.canMeet(pair)) { return std::nullopt; }
				return StepLists::Met{ p, { 0.0f, earliest->edge, earliest->corner }, kWholeStep - earliest->back, earliest->depth };
			}

			bool goTogether(const MovePair& pair) const
			{
				const WholeThing& a = things[pair.i];
				const WholeThing& b = things[pair.j];
				// In coarse places one may step a moment before the other.
				if (unit > 1) { return distanceOf(a.paceX - b.paceX) == 0 && distanceOf(a.paceY - b.paceY) == 0; }
				return distanceOf(a.wentX - b.wentX) == 0 && distanceOf(a.wentY - b.wentY) == 0;
			}

			std::optional<StepLists::Met> pastEdge(std::size_t p)
			{
				const MovePair& pair = pairs[p];
				if (!frame.isPlaying(pair.i)) { return std::nullopt; }
				const WholeThing& thing = thingOf(pair.i);
				const WholeThing::Part& box = thing.parts[1].front();
				Fine past{};
				Fine going{};
				switch (pair.screenEdge)
				{
				case Edge::Left:   past = -thing.x; going = -thing.wentX; break;
				case Edge::Right:  past = thing.x + box.right - windowAcross; going = thing.wentX; break;
				case Edge::Top:    past = -thing.y; going = -thing.wentY; break;
				case Edge::Bottom: past = thing.y + box.bottom - windowDown; going = thing.wentY; break;
				}
				if (past <= 0 || !frame.canMeet(pair)) { return std::nullopt; }
				// Past it before the step: it meets it where it is.
				if (past >= going) { return StepLists::Met{ p, { 0.0f, pair.screenEdge }, 0, 0 }; }
				return StepLists::Met{ p, { 0.0f, pair.screenEdge }, kWholeStep - shareTaken(past, going), past };
			}

			Vector2f wentOf(std::size_t i) const { return { fromFine(things[i].wentX), fromFine(things[i].wentY) }; }

			std::optional<StepLists::Met> withFractions(std::size_t p, const std::optional<SweepHit>& hit) const
			{
				if (!hit || !frame.canMeet(pairs[p])) { return std::nullopt; }
				// The 256th before it: so they are put back to not quite touch,
				// and what is picked up there does not touch its holder again.
				return StepLists::Met{ p, *hit, static_cast<int>(hit->time * 256.0f), 0 };
			}

			std::optional<StepLists::Met> lookedCloser(std::size_t p)
			{
				const MovePair& pair = pairs[p];
				show(pair.i);
				show(pair.j);
				const std::optional<SweepHit> hit = steppedInto(*pair.first, wentOf(pair.i), *pair.second, wentOf(pair.j), pair.byPicture);
				if (hit && hit->time <= 0.0f && !usesPixels(*pair.first, *pair.second) && goTogether(pair) &&
					contactBetween(*pair.first, *pair.second, hit->edgeOfSecond, played, pair.byPicture).depth <= fromFine(kRounding)) { return std::nullopt; }
				return withFractions(p, hit);
			}

			std::optional<StepLists::Met> turned(std::size_t p)
			{
				const MovePair& pair = pairs[p];
				const Object& a = *pair.first;
				const Object& b = *pair.second;
				show(pair.i);
				show(pair.j);
				return withFractions(p, turnedInto(a, wentOf(pair.i), a.turning.spin * share, b, wentOf(pair.j), b.turning.spin * share));
			}

			void put(std::size_t i, Fine x, Fine y)
			{
				WholeThing& thing = thingOf(i);
				thing.x = x;
				thing.y = y;
				all[i].position = { fromFine(x), fromFine(y) };
			}

			// How much of the last step two tested by their drawn pixels have
			// been touching for: looked for between its start and its end.
			int sinceDrawnTouch(const MovePair& pair)
			{
				const WholeThing a = thingOf(pair.i);
				const WholeThing b = thingOf(pair.j);
				const auto touchesBack = [&](int back)
				{
					put(pair.i, placed(a.x - shareOf(a.wentX, back)), placed(a.y - shareOf(a.wentY, back)));
					put(pair.j, placed(b.x - shareOf(b.wentX, back)), placed(b.y - shareOf(b.wentY, back)));
					return objectsOverlap(*pair.first, *pair.second, pair.byPicture).has_value();
				};
				int touching = 0;
				if (touchesBack(kWholeStep)) { touching = kWholeStep; }
				else
				{
					for (int half = kWholeStep >> 1; half >= 4; half >>= 1)
					{
						if (touchesBack(touching + half)) { touching += half; }
					}
				}
				put(pair.i, a.x, a.y);
				put(pair.j, b.x, b.y);
				return touching;
			}

			// How far each goes back to be where they touched: a share of
			// the step, and across the side they met at just as far as they
			// are in.
			struct Undone
			{
				Fine x{};
				Fine y{};
			};
			std::array<Undone, 2> undoneFor(const StepLists::Met& met, int back) const
			{
				const MovePair& pair = pairs[met.pair];
				const auto shareBack = [&](std::size_t i) { return Undone{ placed(shareOf(things[i].wentX, back)), placed(shareOf(things[i].wentY, back)) }; };
				std::array<Undone, 2> undone{ shareBack(pair.i), pair.second ? shareBack(pair.j) : Undone{} };
				if (met.depth == 0) { return undone; }

				const Edge edge = met.hit.edgeOfSecond;
				const bool sideways = edge == Edge::Left || edge == Edge::Right;
				Fine Undone::* const way = sideways ? &Undone::x : &Undone::y;
				// The first came in through the second's left going right, but
				// went out by the window's left going left.
				const bool onwards = pair.second ? edge == Edge::Left || edge == Edge::Top : edge == Edge::Right || edge == Edge::Bottom;
				const Fine depth = onwards ? met.depth : -met.depth;
				const Fine wentFirst = sideways ? things[pair.i].wentX : things[pair.i].wentY;
				if (wentFirst != 0) { undone[0].*way = undone[1].*way + depth; }
				else { undone[1].*way = undone[0].*way - depth; }
				return undone;
			}

			void react(const StepLists::Met& met, std::vector<std::size_t>& changed) override
			{
				const MovePair& pair = pairs[met.pair];
				const Edge edge = met.hit.edgeOfSecond;
				int back = kWholeStep - met.order;
				Contact contact;
				for (std::size_t i = 0; i < all.size(); ++i) { show(i); }
				if (pair.second && turns(pair))
				{
					contact = contactBetween(*pair.first, *pair.second, edge, played, pair.byPicture);
					const float closing = dotOf(wentOf(pair.j) - wentOf(pair.i), contact.normal);
					back = closing > 0.0f && contact.depth > 0.0f ? shareTaken(toFine(contact.depth), toFine(closing)) : 0;
				}
				else if (!pair.second && met.depth == 0) { back = 0; }
				else if (pair.second && usesPixels(*pair.first, *pair.second)) { back = sinceDrawnTouch(pair); }

				const float at = back == 0 ? played : played - static_cast<float>(back) * (1.0f / 256.0f) * share;
				const std::array<Undone, 2> undone = undoneFor(met, back);
				const auto goBack = [&](std::size_t i, const Undone& by)
				{
					if (by.x == 0 && by.y == 0) { return; }
					const WholeThing& thing = thingOf(i);
					put(i, thing.x - by.x, thing.y - by.y);
				};
				goBack(pair.i, undone[0]);
				if (pair.second)
				{
					goBack(pair.j, undone[1]);
					if (back > 0 || !turns(pair)) { contact = contactBetween(*pair.first, *pair.second, edge, at, pair.byPicture); }
				}

				frame.react(pair, contact, changed);

				for (const std::size_t i : changed)
				{
					things[i].known = false;
					paceOf(i);
				}
				const auto goesOn = [&](std::size_t i, const Undone& by)
				{
					WholeThing& thing = things[i];
					if (std::find(changed.begin(), changed.end(), i) == changed.end())
					{
						if (by.x != 0 || by.y != 0) { put(i, thing.x + by.x, thing.y + by.y); }
						return;
					}
					frame.startedAt(i, at);
					if (back == 0) { return; }
					if (thing.fractions)
					{
						const Vector2f from = all[i].position;
						frame.advance(i, played);
						thing.wentX = toFine(all[i].position.x) - toFine(from.x);
						thing.wentY = toFine(all[i].position.y) - toFine(from.y);
						thing.known = false;
						return;
					}
					if (thing.paceX == 0 && thing.paceY == 0) { return; }
					thing.wentX = placed(shareOf(thing.paceX >> halvings, back));
					thing.wentY = placed(shareOf(thing.paceY >> halvings, back));
					put(i, thing.x + thing.wentX, thing.y + thing.wentY);
					thing.fromX = thing.x;
					thing.fromY = thing.y;
				};
				goesOn(pair.i, undone[0]);
				if (pair.second) { goesOn(pair.j, undone[1]); }
			}
		};
	}

	void moveWhole(FrameMoves& frame, const Physics& physics)
	{
		if (physics.fraction < Physics::kMostFraction) { frame.allow(std::ldexp(1.0f, -physics.fraction)); }
		WholeSteps(frame, physics).play();
	}
}
