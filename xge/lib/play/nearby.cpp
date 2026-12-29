// nearby.cpp
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#include "play/nearby.h"

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <vector>

namespace xge
{
	namespace
	{
		// The most cells one way, whatever the window and the cell.
		constexpr float kMostCells = 256.0f;

		int cellsAlong(float length, float cell)
		{
			return static_cast<int>(std::clamp(std::ceil(length / cell), 1.0f, kMostCells));
		}

		// Which of `cells` a place is in, the first or last when it is past them.
		int cellOf(float place, float cell, int cells)
		{
			const float at = place / cell;
			if (!(at > 0.0f)) { return 0; }
			return at >= static_cast<float>(cells) ? cells - 1 : static_cast<int>(at);
		}
	}

	void Nearby::begin(const NearWay& way, const std::vector<Box>& boxes, const std::vector<char>& counts, const Vector2f& window)
	{
		method = way.method;
		all = &boxes;
		counting = &counts;
		seen.resize(boxes.size(), 0);
		if (method == NearWay::Method::Sorted) { sort(); }
		else { makeGrid(way.cell, window); }
	}

	void Nearby::moved(std::size_t i)
	{
		if (method == NearWay::Method::Sorted) { late.push_back(i); }
		else { putInCells(i); }
	}

	Nearby::Cells Nearby::cellsOf(const Box& box) const
	{
		return { cellOf(box.left(), across, columns), cellOf(box.top(), across, rows), cellOf(box.right(), across, columns), cellOf(box.bottom(), across, rows) };
	}

	void Nearby::putInCells(std::size_t i)
	{
		const Cells over = cellsOf(boxOf(i));
		for (int row = over.top; row <= over.bottom; ++row)
		{
			for (int column = over.left; column <= over.right; ++column)
			{
				std::size_t& first = firstIn[cellAt(column, row)];
				nodes.push_back({ i, first });
				first = nodes.size() - 1;
			}
		}
	}

	// A cell of no given size is twice as wide as the things are on average:
	// most are then in one or two, with few others.
	void Nearby::makeGrid(float cell, const Vector2f& window)
	{
		across = cell;
		if (across <= 0.0f)
		{
			float sides = 0.0f;
			float things = 0.0f;
			for (std::size_t i = 0; i < counted(); ++i)
			{
				if (!there(i)) { continue; }
				sides += std::min(std::max(boxOf(i).size.x, boxOf(i).size.y), window.x);
				things += 1.0f;
			}
			across = things > 0.0f ? std::max(2.0f * sides / things, 1.0f) : window.x;
		}
		columns = cellsAlong(window.x, across);
		rows = cellsAlong(window.y, across);
		firstIn.assign(static_cast<std::size_t>(columns) * static_cast<std::size_t>(rows), kNone);
		nodes.clear();
		for (std::size_t i = 0; i < counted(); ++i)
		{
			if (there(i)) { putInCells(i); }
		}
	}

	void Nearby::sort()
	{
		late.clear();
		widest = 0.0f;
		// Those still here stay in the order of the last frame; the rest join
		// at the end.
		++asked;
		std::erase_if(order, [&](std::size_t i) { return i >= counted() || !there(i); });
		for (const std::size_t i : order) { seen[i] = asked; }
		const std::size_t kept = order.size();
		for (std::size_t i = 0; i < counted(); ++i)
		{
			if (!there(i)) { continue; }
			if (seen[i] != asked) { order.push_back(i); }
			widest = std::max(widest, boxOf(i).size.x);
		}
		const auto before = [&](std::size_t one, std::size_t other) { return boxOf(one).left() < boxOf(other).left(); };
		if (order.size() > kept + 16) { std::sort(order.begin(), order.end(), before); }
		else
		{
			for (std::size_t at = 1; at < order.size(); ++at)
			{
				const std::size_t one = order[at];
				std::size_t to = at;
				for (; to > 0 && before(one, order[to - 1]); --to) { order[to] = order[to - 1]; }
				order[to] = one;
			}
		}
		lefts.resize(order.size());
		for (std::size_t at = 0; at < order.size(); ++at) { lefts[at] = boxOf(order[at]).left(); }
	}
}
