// steps.cpp
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#include "play/steps.h"

#include "engine/work.h"
#include "play/geometry.h"

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <optional>
#include <vector>

namespace xge
{
	Steps::Steps(FrameMoves& moves, int steps) :
		frame(moves), all(moves.objects()), pairs(moves.pairs(moves.stepLists().pairs)), lists(moves.stepLists()),
		count(steps), share(1.0f / static_cast<float>(steps))
	{
	}

	void Steps::play()
	{
		for (std::size_t i = 0; i < all.size(); ++i) { paceOf(i); }
		lists.pairs.keepAwake([&](std::size_t p) { return isNear(pairs[p]); });
		for (int each = 1; each <= count; ++each)
		{
			played = each == count ? 1.0f : static_cast<float>(each) * share;
			frame.reached(played);
			goOn(each == count);
			meet();
		}
		finish();
	}

	// Whether the two could meet in what is left of the frame.
	bool Steps::isNear(const MovePair& pair)
	{
		if (!frame.canMeet(pair)) { return false; }
		const Box& one = frame.reachOf(pair.i, frame.motion(pair.i));
		if (!pair.second) { return !insideWindow(one, frame.windowSize()); }
		return boxesMeet(one, frame.reachOf(pair.j, frame.motion(pair.j)));
	}

	// What overlaps after a step meets, the first to have touched first;
	// what a reaction put right meets no more.
	void Steps::meet()
	{
		std::vector<StepLists::Met>& met = lists.met;
		met.clear();
		countWork(Deed::Steps);
		countWork(Deed::Tests, lists.pairs.awake.size());
		for (const std::size_t p : lists.pairs.awake)
		{
			if (const std::optional<StepLists::Met> hit = hitOf(p)) { met.push_back(*hit); }
		}
		while (!met.empty())
		{
			const auto first = std::min_element(met.begin(), met.end(), [&](const StepLists::Met& one, const StepLists::Met& other)
			{
				return one.order != other.order ? one.order < other.order : other.hit.corner != one.hit.corner ? other.hit.corner : frame.comesBefore(one.pair, other.pair);
			});
			const StepLists::Met now = *first;
			met.erase(first);
			std::vector<std::size_t>& changed = lists.pairs.changed;
			changed.clear();
			react(now, changed);
			lists.pairs.done(now.pair);
			if (changed.empty()) { continue; }

			// What it changed may meet others now, where it now is.
			frame.wake(lists.pairs, 1.0f);
			lists.pairs.keepAwake([&](std::size_t p) { return !lists.pairs.isWoken(p) || isNear(pairs[p]); });
			const auto isChanged = [&](std::size_t p)
			{
				return std::any_of(changed.begin(), changed.end(), [&](std::size_t i) { return i == pairs[p].i || i == pairs[p].j; });
			};
			std::erase_if(met, [&](const StepLists::Met& other) { return isChanged(other.pair); });
			for (const std::size_t p : lists.pairs.awake)
			{
				if (!isChanged(p)) { continue; }
				if (const std::optional<StepLists::Met> hit = hitOf(p)) { met.push_back(*hit); }
			}
		}
	}

	int stepsIn(float seconds, float rate)
	{
		return std::max(1, static_cast<int>(std::ceil(seconds * rate - 0.01f)));
	}
}
