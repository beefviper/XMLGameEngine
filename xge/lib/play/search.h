// search.h
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#pragma once

#include "game/types.h"

#include <cstddef>
#include <optional>
#include <string_view>
#include <utility>
#include <vector>

namespace xge
{
	// How a hunter that searches (<search method="...">) finds its way through
	// a maze.
	enum class WaySearch
	{
		Breadth,    // out from the target a step at a time, over the whole map
		Dijkstra,   // out from the target by what the steps cost: slow ground costs more
		AStar,      // out from the target, the tiles that lead toward the hunter first
		Shared      // breadth first, its map of distances kept for the next hunter while nothing in it changes
	};

	inline constexpr std::pair<std::string_view, WaySearch> kSearchNames[]{
		{ "breadth", WaySearch::Breadth }, { "dijkstra", WaySearch::Dijkstra }, { "astar", WaySearch::AStar }, { "shared", WaySearch::Shared } };

	// What every hunter that searches does in a game made from now on, whatever
	// its file says (xgecli --search); none: as each <search> says.
	std::optional<WaySearch> givenSearch() noexcept;
	void giveSearch(std::optional<WaySearch> search) noexcept;

	// The four ways in the order a tie between them goes to the first, as
	// the classic maze chases break one.
	inline constexpr Direction kWays[]{ Direction::Up, Direction::Left, Direction::Down, Direction::Right };

	struct Tile
	{
		int column{};
		int row{};

		Tile next(Direction way) const noexcept;
	};

	// A maze as one walker of it sees it.
	class Ground
	{
	public:
		Ground(int across, int down) noexcept : columns(across), rows(down) {}
		virtual ~Ground() = default;
		Ground(const Ground&) = delete;
		Ground& operator=(const Ground&) = delete;

		const int columns;
		const int rows;
		bool holds(Tile tile) const noexcept { return tile.column >= 0 && tile.row >= 0 && tile.column < columns && tile.row < rows; }

		// Whether a way may be planned that steps so from this tile, the one
		// stepped onto being on the map.
		virtual bool leads(Tile from, Direction way) const = 0;
		// What crossing half the tile costs, usualHalf on open ground.
		static constexpr int usualHalf = 128;
		virtual int halfCost(Tile) const { return usualHalf; }
		// All that leads() asks about a tile, as bits: where these are the
		// same all over, so is every way.
		virtual unsigned char looks(Tile tile) const = 0;
	};

	// A search breadth first that goes on a few tiles at a time, over and
	// over: its last map done is what its hunter goes by meanwhile.
	class PiecemealSearch
	{
	public:
		// So many tiles further, for a hunter told to hunt for the `order`th
		// time; a new order, or another map, begins again with nothing done.
		void goOn(const Ground& ground, Tile there, int tiles, int order);
		// The fewest steps from each tile to where its target was as the last
		// search done began; empty while none is.
		const std::vector<int>& done() const noexcept { return last; }
		float owed{ 0.0f };   // of a tick, not yet searched

	private:
		int columns{ 0 };
		int asked{ -1 };
		std::vector<int> steps;
		std::vector<Tile> queue;
		std::size_t next{ 0 };
		std::vector<int> last;
	};

	// Finds ways, and keeps the room it does so in from one to the next.
	class Searcher
	{
	public:
		// Of these steps from `here`, the one that begins the shortest way to
		// `there`, the first of them on a tie; none when no way there begins so.
		std::optional<Direction> firstStep(WaySearch by, const Ground& ground, Tile here, Tile there, const std::vector<Direction>& choices);

		// The fewest steps from each tile to `there`, row by row; -1 where
		// there is no way.
		const std::vector<int>& distances(const Ground& ground, Tile there);

		// The first of these steps onto a tile the fewest steps away; none
		// when no way there begins so.
		static std::optional<Direction> fewest(const std::vector<int>& steps, const Ground& ground, Tile here, const std::vector<Direction>& choices);

		// The search a hunter goes on with, by its slot (ObjectId::index).
		PiecemealSearch& piecemeal(std::size_t hunter);

	private:
		std::vector<PiecemealSearch> piecemeals;
		// A map of distances, and the maze it is of.
		struct Kept
		{
			int columns{};
			std::size_t there{};
			std::vector<unsigned char> looks;
			std::vector<int> steps;
		};
		struct Reached
		{
			int promise{};   // what a way through here costs at least
			int cost{};      // from here to the target
			std::size_t tile{};
		};

		const std::vector<int>& shared(const Ground& ground, Tile there);
		std::optional<Direction> cheapest(const Ground& ground, Tile here, Tile there, const std::vector<Direction>& choices, bool toward);

		std::vector<int> steps;
		std::vector<Tile> queue;
		std::vector<Reached> open;
		std::vector<Kept> kept;
		std::size_t oldest{ 0 };
		std::vector<unsigned char> seen;
	};
}
