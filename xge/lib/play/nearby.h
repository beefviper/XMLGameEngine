// nearby.h
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#pragma once

#include "play/geometry.h"
#include "play/physics.h"

#include <algorithm>
#include <cstddef>
#include <vector>

namespace xge
{
	// Finds the things whose boxes may meet without comparing each with
	// every other (NearWay's other methods). What it names is looked at
	// again by whoever asks: it leaves none out, and may name a few too many.
	class Nearby
	{
	public:
		// Whether a thing counts, and whether it moves (which only the tiles
		// ask): two that stand still are not named for them.
		static constexpr char kNot = 0;
		static constexpr char kStands = 1;
		static constexpr char kMoves = 2;

		// The things of a frame: the box each covers, and which of those it is.
		void begin(const NearWay& way, const std::vector<Box>& boxes, const std::vector<char>& counts, const Vector2f& window);

		// each(i, j), once for every two that may meet.
		template <typename Each>
		void everyPair(Each each)
		{
			if (method == NearWay::Method::Sorted)
			{
				for (std::size_t at = 0; at < order.size(); ++at)
				{
					const float right = boxOf(order[at]).right();
					for (std::size_t next = at + 1; next < order.size() && lefts[next] <= right; ++next) { each(order[at], order[next]); }
				}
				return;
			}
			if (method == NearWay::Method::Tiles)
			{
				for (std::size_t at = 0; at < movers.size(); ++at)
				{
					const std::size_t i = movers[at];
					beginNaming(i);
					nameInCells(i, each);
					for (std::size_t next = at + 1; next < movers.size(); ++next) { each(i, movers[next]); }
				}
				return;
			}
			for (std::size_t i = 0; i < counted(); ++i)
			{
				around(i, [&](std::size_t j) { if (j > i) { each(i, j); } });
			}
		}

		// each(j), once for every other thing that `i` may meet.
		template <typename Each>
		void around(std::size_t i, Each each)
		{
			if (!there(i)) { return; }
			beginNaming(i);
			const Box& box = boxOf(i);
			if (method == NearWay::Method::Sorted)
			{
				const auto first = std::lower_bound(lefts.begin(), lefts.end(), box.left() - widest);
				for (std::size_t at = static_cast<std::size_t>(first - lefts.begin()); at < order.size() && lefts[at] <= box.right(); ++at) { name(order[at], each); }
				for (const std::size_t j : late) { name(j, each); }
				return;
			}
			nameInCells(i, [&](std::size_t, std::size_t j) { each(j); });
			if (method == NearWay::Method::Tiles)
			{
				for (const std::size_t j : movers) { name(j, each); }
			}
		}

		// The box of `i` is another now.
		void moved(std::size_t i);

	private:
		static constexpr std::size_t kNone = static_cast<std::size_t>(-1);

		struct Cells
		{
			int left{}, top{}, right{}, bottom{};
		};
		struct Node
		{
			std::size_t thing{};
			std::size_t next{};
		};

		void beginNaming(std::size_t i)
		{
			++asked;
			seen[i] = asked;
		}
		template <typename Each>
		void name(std::size_t j, Each& each)
		{
			if (seen[j] == asked) { return; }
			seen[j] = asked;
			each(j);
		}
		// each(i, j), for every other thing in the cells `i` is over.
		template <typename Each>
		void nameInCells(std::size_t i, Each&& each)
		{
			const auto one = [&](std::size_t j) { each(i, j); };
			const Cells over = cellsOf(boxOf(i));
			for (int row = over.top; row <= over.bottom; ++row)
			{
				for (int column = over.left; column <= over.right; ++column)
				{
					for (std::size_t at = firstIn[cellAt(column, row)]; at != kNone; at = nodes[at].next) { name(nodes[at].thing, one); }
				}
			}
		}

		const Box& boxOf(std::size_t i) const { return (*all)[i]; }
		bool there(std::size_t i) const { return (*counting)[i] != kNot; }
		std::size_t counted() const { return all->size(); }
		std::size_t cellAt(int column, int row) const { return static_cast<std::size_t>(row) * static_cast<std::size_t>(columns) + static_cast<std::size_t>(column); }
		Cells cellsOf(const Box& box) const;
		void putInCells(std::size_t i);
		void makeGrid(float cell, const Vector2f& window);
		void makeRows(float height, const Vector2f& window);
		void layCells(const Vector2f& window);
		void putAllInCells();
		void keepTiles(const Vector2f& window);
		void layTiles(const Vector2f& window);
		void takeOffTiles(std::size_t i);
		void sort();

		NearWay::Method method{ NearWay::Method::Pairs };
		const std::vector<Box>* all{ nullptr };
		const std::vector<char>* counting{ nullptr };
		std::vector<unsigned long long> seen;   // by thing: the last question it was named for
		unsigned long long asked{ 0 };

		// The grid: the things over each cell, one linked to the next. What
		// is past the window is in the cells at its sides. The rows are a
		// grid one cell wide.
		Vector2f cell{ 1.0f, 1.0f };
		Vector2f corner;             // of the first cell
		int columns{ 0 };
		int rows{ 0 };
		std::vector<std::size_t> firstIn;
		std::vector<Node> nodes;

		// The tiles: a grid of the size most things that stand are, kept from
		// frame to frame, with only those in it; those that move beside it.
		std::vector<Box> laid;       // by thing: where it was put
		std::vector<char> isLaid;
		std::vector<std::size_t> spare;  // nodes no longer used
		std::vector<std::size_t> movers;

		// The list: the things by their left sides, kept from frame to frame,
		// so that it is nearly in order already; those that moved since.
		std::vector<std::size_t> order;
		std::vector<float> lefts;
		std::vector<std::size_t> late;
		float widest{ 0.0f };
	};
}
