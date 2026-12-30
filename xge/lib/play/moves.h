// moves.h
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#pragma once

#include "game/object.h"
#include "game/types.h"
#include "game/data.h"
#include "play/collision.h"
#include "play/frame.h"
#include "play/geometry.h"

#include <cstddef>
#include <vector>

namespace xge
{
	// Whether it has moved or changed, so its touches are looked for: it
	// is going somewhere this frame (a velocity, or riding something, or it
	// is ground that flows), it
	// is not where the last frame left it (anything that put it
	// somewhere: a hop, a <set>, a teleport, a spawn), it shows another
	// picture (a look, an animation's frame, a size, mirrored), what it
	// rode last frame may have left it, or it came into play or had its
	// collisions turned on. Two that have
	// neither moved nor changed cannot have come to touch, and are not
	// looked at.
	bool isMoving(const Object& object) noexcept;

	// Whether a and b can touch at all, whatever their rules: both have
	// their collisions on, neither is in the middle of a timed hop (it is over
	// everything), and they are not one lockstep block (a marching
	// fleet never collides with itself). Whether a rule answers is the
	// game's (FrameRules::canCollide), asked once (FrameRules::partners).
	bool canTouch(const Object& a, const Object& b) noexcept;

	// The window's sides are met in the sweep, at the moment of crossing,
	// by an object with rules for them. A <stepped /> one jumps, so has no
	// moment of crossing: it is asked before the move (playOneFrame), and
	// so is a piece of a cell map, which meets its map's edges by its moves.
	bool sweptAtEdges(const Object& object) noexcept;

	// One frame's move, whichever way it is made (Physics): what is kept
	// about each object as it goes, the pairs whose touches are looked for,
	// and a touch's rules run. moveSwept and moveStepped move by it.
	class FrameMoves
	{
	public:
		FrameMoves(std::vector<Object>& objects, const WindowDesc& windowDesc, FrameRules& frameRules, float seconds);

		// Only the pairs a rule answers for (partners), and of those the
		// ones that can touch now; and each object with each side of the
		// window it has rules for. Those near enough to meet, when they are
		// found by a grid or a sorted list. All of them awake in `sweep`.
		const std::vector<MovePair>& pairs(SweepLists& sweep);

		// What a reaction changed may meet others in the `left` of the frame:
		// its pairs are awake again, and any it was not near before join.
		void wake(SweepLists& sweep, float left);

		// Whether the first of two pairs goes first when they touch at once.
		bool comesBefore(std::size_t one, std::size_t other) const { return orderOf(one) < orderOf(other); }

		// The things the pairs name: the objects, then the four sides.
		std::size_t things() const { return all.size() + 4; }

		// Everything where it is `total` through the frame (0 its start, 1
		// its end).
		void advanceTo(float total);
		void advance(std::size_t i, float total);
		// The frame has been played so far, by one that moved things itself.
		void reached(float total) { played = total; }

		// Whether the pair's rules would run if it touched: both in play,
		// and one of them moved or changed.
		bool canMeet(const MovePair& pair) const;

		// The pair's rules run, for two of a kind or for one and a side of
		// the window. A reaction that moved, turned, showed or hid anything
		// starts that object again from where it is now, and adds it to
		// `changed`.
		void react(const MovePair& pair, const Contact& contact, std::vector<std::size_t>& changed);

		bool isPlaying(std::size_t i) const { return playing[i] != 0; }
		bool spinning(std::size_t i) const { return all[i].turning.spin != 0.0f && all[i].turning.hasHeading; }

		// How far it goes in the whole frame, as it is going now.
		Vector2f motion(std::size_t i) const;

		// The box each covers over the rest of the frame, found once: until
		// a reaction changes it, what it covers over what is left of the
		// frame later is inside it. A changed one's is found again when
		// next asked (`fresh`).
		const Box& reachOf(std::size_t i, const Vector2f& move);

		// It started again earlier than the reaction was run: at the moment
		// of the touch itself.
		void startedAt(std::size_t i, float total) { since[i] = total; }

		Vector2f windowSize() const { return { window.width, window.height }; }
		SweepLists& sweepLists() { return lists.sweep; }
		StepLists& stepLists() { return lists.step; }
		std::vector<Object>& objects() { return all; }
		float seconds() const { return t; }

		// Places in whole numbers may be this much further on.
		void allow(float further) { slack = further; }

	private:
		float facingAt(std::size_t i, float total) const;

		void addEveryPair();
		void addNearPairs();
		void addEdgePairs();
		void addNear(std::size_t i, std::size_t j);
		void link(std::size_t pair);
		void findBlocks();
		// What the look for near ones sees: the thing itself, or the block it
		// is in, grown to hold it. Which of the two is returned.
		std::size_t cover(std::size_t i, const Box& box, char stirring);
		// each(i) for the thing, or for all in the block that it is.
		template <typename Each>
		void eachIn(std::size_t cover, Each&& each) const
		{
			if (cover < all.size())
			{
				each(cover);
				return;
			}
			for (const std::size_t i : lists.blocks[cover - all.size()].members)
			{
				if (lists.touchable[i] && playing[i]) { each(i); }
			}
		}
		// In the order all pairs would be listed: by the first thing and then
		// by the second, and the window's sides last.
		std::uint64_t orderOf(std::size_t pair) const
		{
			const MovePair& one = lists.pairs[pair];
			return one.second ? (static_cast<std::uint64_t>(one.i) << 32) | one.j : (std::uint64_t{ 1 } << 63) | pair;
		}

		std::vector<Object>& all;
		const WindowDesc& window;
		FrameRules& rules;
		// The step's length in seconds.
		float t;
		MoveLists& lists;
		bool finds;   // the near pairs, in place of looking at all
		std::vector<char>& playing{ lists.playing };
		std::vector<Vector2f>& origin{ lists.origin };
		std::vector<float>& since{ lists.since };
		std::vector<float>& turnFrom{ lists.turnFrom };
		std::vector<int>& originDegrees{ lists.originDegrees };
		std::vector<Box>& reach{ lists.reach };
		std::vector<char>& fresh{ lists.fresh };
		std::vector<MoveLists::Before>& before{ lists.before };
		float played = 0.0f;
		float slack = 0.0f;
	};

	// From touch to touch (xge::playFrame): each pair swept through what is
	// left of the frame, the earliest touch met, and on from there. Nothing
	// is passed through, however fast.
	void moveSwept(FrameMoves& frame);

	// In small steps of the same length, at least `rate` of them a second:
	// everything goes a step, and what then overlaps is put back to where it
	// touched. Only what is thinner than a step is long can be passed through.
	void moveStepped(FrameMoves& frame, float rate);

	// The same in whole numbers: places are counted in parts of a pixel, and
	// a step adds, shifts and compares.
	void moveWhole(FrameMoves& frame, const Physics& physics);
}
