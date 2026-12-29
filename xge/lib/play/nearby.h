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
	// every other (NearWay's grid and sorted list). What it names is looked at
	// again by whoever asks: it leaves none out, and may name a few too many.
	class Nearby
	{
	public:
		// The things of a frame: the box each covers, and whether it counts.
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
			++asked;
			seen[i] = asked;
			const auto name = [&](std::size_t j)
			{
				if (seen[j] == asked) { return; }
				seen[j] = asked;
				each(j);
			};
			const Box& box = boxOf(i);
			if (method == NearWay::Method::Sorted)
			{
				const auto first = std::lower_bound(lefts.begin(), lefts.end(), box.left() - widest);
				for (std::size_t at = static_cast<std::size_t>(first - lefts.begin()); at < order.size() && lefts[at] <= box.right(); ++at) { name(order[at]); }
				for (const std::size_t j : late) { name(j); }
				return;
			}
			const Cells over = cellsOf(box);
			for (int row = over.top; row <= over.bottom; ++row)
			{
				for (int column = over.left; column <= over.right; ++column)
				{
					for (std::size_t at = firstIn[cellAt(column, row)]; at != kNone; at = nodes[at].next) { name(nodes[at].thing); }
				}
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

		const Box& boxOf(std::size_t i) const { return (*all)[i]; }
		bool there(std::size_t i) const { return (*counting)[i] != 0; }
		std::size_t counted() const { return all->size(); }
		std::size_t cellAt(int column, int row) const { return static_cast<std::size_t>(row) * static_cast<std::size_t>(columns) + static_cast<std::size_t>(column); }
		Cells cellsOf(const Box& box) const;
		void putInCells(std::size_t i);
		void makeGrid(float cell, const Vector2f& window);
		void sort();

		NearWay::Method method{ NearWay::Method::Pairs };
		const std::vector<Box>* all{ nullptr };
		const std::vector<char>* counting{ nullptr };
		std::vector<unsigned long long> seen;   // by thing: the last question it was named for
		unsigned long long asked{ 0 };

		// The grid: the things over each cell, one linked to the next. What
		// is past the window is in the cells at its sides.
		float across{ 1.0f };
		int columns{ 0 };
		int rows{ 0 };
		std::vector<std::size_t> firstIn;
		std::vector<Node> nodes;

		// The list: the things by their left sides, kept from frame to frame,
		// so that it is nearly in order already; those that moved since.
		std::vector<std::size_t> order;
		std::vector<float> lefts;
		std::vector<std::size_t> late;
		float widest{ 0.0f };
	};
}
