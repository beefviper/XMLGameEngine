// swept.cpp
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#include "play/moves.h"

#include "engine/work.h"
#include "play/collision.h"
#include "play/geometry.h"

#include <cstddef>
#include <optional>
#include <vector>

namespace xge
{
	namespace
	{
		// An object and a side of the window: already past it (a hit at
		// once), or when through what is left of the step its move takes
		// it past; far when it will not get there unless a reaction
		// changes it. One that is not moving sits out, as it did before
		// the sides were swept.
		PairSweep sweepEdge(const FrameMoves& frame, const MovePair& pair, float left)
		{
			if (!frame.canMeet(pair)) { return { std::nullopt, true }; }
			countWork(Deed::Tests);
			const Box box{ pair.first->position, pair.first->size };
			if (pastWindowEdge(box, frame.windowSize(), pair.screenEdge)) { return { SweepHit{ 0.0f, pair.screenEdge }, false }; }
			const std::optional<float> when = timeToWindowEdge(box, frame.motion(pair.i) * left, frame.windowSize(), pair.screenEdge);
			if (!when) { return { std::nullopt, true }; }
			return { SweepHit{ *when, pair.screenEdge }, false };
		}

		// Anything taken out of play by an earlier reaction this frame (a
		// bullet that just died), or that is not moving, sits out. Two too
		// far apart to meet over the rest of the frame are far (playFrame
		// leaves them be until a reaction changes one of them).
		PairSweep sweep(FrameMoves& frame, const MovePair& pair, float left)
		{
			if (!pair.second) { return sweepEdge(frame, pair, left); }
			if (!frame.canMeet(pair)) { return {}; }

			const Object& a = *pair.first;
			const Object& b = *pair.second;
			const Vector2f moveA = frame.motion(pair.i) * left;
			const Vector2f moveB = frame.motion(pair.j) * left;
			if (!boxesMeet(frame.reachOf(pair.i, moveA), frame.reachOf(pair.j, moveB))) { return { std::nullopt, true }; }
			countWork(Deed::Tests);
			if (frame.spinning(pair.i) || frame.spinning(pair.j))
			{
				return { sweepTurning(a, moveA, a.turning.spin * left, b, moveB, b.turning.spin * left), false };
			}
			return { sweepObjects(a, moveA, b, moveB, pair.byPicture), false };
		}
	}

	void moveSwept(FrameMoves& frame)
	{
		SweepLists& lists = frame.sweepLists();
		playFrame(frame.pairs(lists), lists,
			[&](const MovePair& pair, float left) { return sweep(frame, pair, left); },
			[&](float total) { frame.advanceTo(total); },
			[&](const MovePair& pair, Edge edgeOfSecond, float at, std::vector<std::size_t>& changed)
			{
				// What the touch was, found once, before anything answers it.
				frame.react(pair, pair.second ? contactBetween(*pair.first, *pair.second, edgeOfSecond, at, pair.byPicture) : Contact{}, changed);
			},
			[&](float left) { frame.wake(lists, left); });
	}
}
