// search.cpp
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#include "play/search.h"

#include "engine/work.h"

#include <algorithm>
#include <atomic>
#include <cstddef>
#include <cstdlib>
#include <limits>
#include <optional>
#include <vector>

namespace xge
{
	namespace
	{
		std::atomic<std::optional<WaySearch>> given{ std::nullopt };

		// As many as hunt at once in any game yet, each its own target.
		constexpr std::size_t kMostKept = 8;

		std::size_t placeOf(const Ground& ground, Tile tile)
		{
			return static_cast<std::size_t>(tile.row) * static_cast<std::size_t>(ground.columns) + static_cast<std::size_t>(tile.column);
		}

		std::size_t tilesOf(const Ground& ground)
		{
			return static_cast<std::size_t>(ground.columns) * static_cast<std::size_t>(ground.rows);
		}

		// The tile a step that way comes from.
		Tile before(Tile tile, Direction way)
		{
			const Tile next = tile.next(way);
			return { tile.column * 2 - next.column, tile.row * 2 - next.row };
		}

		// Out from the target, each tile whose step leads onto one already
		// reached: each first reached is as few steps away as it can be.
		void begin(const Ground& ground, Tile there, std::vector<int>& steps, std::vector<Tile>& queue)
		{
			steps.assign(tilesOf(ground), -1);
			queue.clear();
			if (!ground.holds(there)) { return; }
			queue.push_back(there);
			steps[placeOf(ground, there)] = 0;
		}

		void spreadFrom(const Ground& ground, Tile tile, std::vector<int>& steps, std::vector<Tile>& queue)
		{
			const int further = steps[placeOf(ground, tile)] + 1;
			for (const Direction way : kWays)
			{
				const Tile from = before(tile, way);
				if (!ground.holds(from) || steps[placeOf(ground, from)] >= 0 || !ground.leads(from, way)) { continue; }
				steps[placeOf(ground, from)] = further;
				queue.push_back(from);
			}
		}

		void spread(const Ground& ground, Tile there, std::vector<int>& steps, std::vector<Tile>& queue)
		{
			begin(ground, there, steps, queue);
			for (std::size_t next = 0; next < queue.size(); ++next) { spreadFrom(ground, queue[next], steps, queue); }
			countWork(Deed::Tiles, queue.size());
		}
	}

	std::optional<WaySearch> givenSearch() noexcept
	{
		return given;
	}

	void giveSearch(std::optional<WaySearch> search) noexcept
	{
		given = search;
	}

	Tile Tile::next(Direction way) const noexcept
	{
		switch (way)
		{
		case Direction::Up: return { column, row - 1 };
		case Direction::Down: return { column, row + 1 };
		case Direction::Left: return { column - 1, row };
		default: return { column + 1, row };
		}
	}

	const std::vector<int>& Searcher::distances(const Ground& ground, Tile there)
	{
		spread(ground, there, steps, queue);
		return steps;
	}

	std::optional<Direction> Searcher::firstStep(WaySearch by, const Ground& ground, Tile here, Tile there, const std::vector<Direction>& choices)
	{
		if (by == WaySearch::Dijkstra || by == WaySearch::AStar) { return cheapest(ground, here, there, choices, by == WaySearch::AStar); }

		return fewest(by == WaySearch::Shared ? shared(ground, there) : distances(ground, there), ground, here, choices);
	}

	std::optional<Direction> Searcher::fewest(const std::vector<int>& steps, const Ground& ground, Tile here, const std::vector<Direction>& choices)
	{
		std::optional<Direction> best;
		int least = 0;
		for (const Direction way : choices)
		{
			const Tile next = here.next(way);
			if (!ground.holds(next)) { continue; }
			const int away = steps[placeOf(ground, next)];
			if (away >= 0 && (!best || away < least))
			{
				best = way;
				least = away;
			}
		}
		return best;
	}

	PiecemealSearch& Searcher::piecemeal(std::size_t hunter)
	{
		if (piecemeals.size() <= hunter) { piecemeals.resize(hunter + 1); }
		return piecemeals[hunter];
	}

	void PiecemealSearch::goOn(const Ground& ground, Tile there, int tiles, int order)
	{
		if (order != asked || columns != ground.columns || steps.size() != tilesOf(ground))
		{
			asked = order;
			columns = ground.columns;
			last.clear();
			next = 0;
			begin(ground, there, steps, queue);
		}
		unsigned long long looked = 0;
		for (int left = tiles; left > 0; --left)
		{
			if (next == queue.size())
			{
				std::swap(last, steps);
				next = 0;
				begin(ground, there, steps, queue);
				break;
			}
			spreadFrom(ground, queue[next], steps, queue);
			++next;
			++looked;
		}
		countWork(Deed::Tiles, looked);
	}

	// The maze is looked over once, tile by tile, and a map made of one that
	// looked the same and led to the same tile still holds.
	const std::vector<int>& Searcher::shared(const Ground& ground, Tile there)
	{
		seen.resize(tilesOf(ground));
		for (Tile tile; tile.row < ground.rows; ++tile.row)
		{
			for (tile.column = 0; tile.column < ground.columns; ++tile.column) { seen[placeOf(ground, tile)] = ground.looks(tile); }
		}
		const std::size_t target = placeOf(ground, there);
		for (const Kept& one : kept)
		{
			if (one.there == target && one.columns == ground.columns && one.looks == seen) { return one.steps; }
		}

		if (kept.size() < kMostKept) { kept.emplace_back(); oldest = kept.size() - 1; }
		else { oldest = (oldest + 1) % kMostKept; }
		Kept& made = kept[oldest];
		made.columns = ground.columns;
		made.there = target;
		made.looks = seen;
		spread(ground, there, made.steps, queue);
		return made.steps;
	}

	// Out from the target, the tile of the least cost first, until no choice
	// still to be reached could be as good as the best. Going toward the
	// hunter, a tile's cost has the steps from there to the hunter added, by
	// which those behind the target are left alone; every step then costs the
	// same, or that sum could be more than the way takes.
	std::optional<Direction> Searcher::cheapest(const Ground& ground, Tile here, Tile there, const std::vector<Direction>& choices, bool toward)
	{
		constexpr int unreached = std::numeric_limits<int>::max();
		if (!ground.holds(there)) { return std::nullopt; }
		const auto half = [&](Tile tile) { return toward ? Ground::usualHalf : ground.halfCost(tile); };
		// To a tile beside the hunter, which is where a way is sought to.
		const auto stillToGo = [&](Tile tile)
		{
			if (!toward) { return 0; }
			return std::max(0, std::abs(tile.column - here.column) + std::abs(tile.row - here.row) - 1) * Ground::usualHalf * 2;
		};
		const auto later = [](const Reached& one, const Reached& other) { return one.promise > other.promise; };
		const auto reach = [&](Tile tile, int cost)
		{
			int& known = steps[placeOf(ground, tile)];
			if (known <= cost) { return; }
			known = cost;
			open.push_back({ cost + stillToGo(tile), cost, placeOf(ground, tile) });
			std::push_heap(open.begin(), open.end(), later);
		};

		steps.assign(tilesOf(ground), unreached);
		open.clear();
		reach(there, 0);
		unsigned long long looked = 0;
		std::size_t best = choices.size();
		int least = unreached;
		while (!open.empty())
		{
			if (open.front().promise > least) { break; }
			std::pop_heap(open.begin(), open.end(), later);
			const Reached now = open.back();
			open.pop_back();
			if (steps[now.tile] < now.cost) { continue; }
			++looked;
			const Tile tile{ static_cast<int>(now.tile) % ground.columns, static_cast<int>(now.tile) / ground.columns };
			for (const Direction way : kWays)
			{
				const Tile from = before(tile, way);
				if (ground.holds(from) && ground.leads(from, way)) { reach(from, now.cost + half(from) + half(tile)); }
			}
			for (std::size_t i = 0; i < choices.size(); ++i)
			{
				const Tile next = here.next(choices[i]);
				if (next.column != tile.column || next.row != tile.row) { continue; }
				const int whole = now.cost + half(tile);
				if (whole < least || (whole == least && i < best))
				{
					best = i;
					least = whole;
				}
			}
		}
		countWork(Deed::Tiles, looked);
		if (best == choices.size()) { return std::nullopt; }
		return choices[best];
	}
}
