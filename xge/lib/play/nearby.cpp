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
		if (method != way.method)
		{
			firstIn.clear();
			isLaid.clear();
			corner = {};
		}
		method = way.method;
		all = &boxes;
		counting = &counts;
		seen.resize(boxes.size(), 0);
		switch (method)
		{
		case NearWay::Method::Sorted: sort(); break;
		case NearWay::Method::Tiles:  keepTiles(window); break;
		case NearWay::Method::Rows:   makeRows(way.cell, window); break;
		default:                      makeGrid(way.cell, window); break;
		}
	}

	void Nearby::moved(std::size_t i)
	{
		if (method == NearWay::Method::Sorted) { late.push_back(i); }
		else if (method == NearWay::Method::Tiles)
		{
			if (isLaid[i]) { takeOffTiles(i); }
			if (std::find(movers.begin(), movers.end(), i) == movers.end()) { movers.push_back(i); }
		}
		else { putInCells(i); }
	}

	Nearby::Cells Nearby::cellsOf(const Box& box) const
	{
		return { cellOf(box.left() - corner.x, cell.x, columns), cellOf(box.top() - corner.y, cell.y, rows),
			cellOf(box.right() - corner.x, cell.x, columns), cellOf(box.bottom() - corner.y, cell.y, rows) };
	}

	void Nearby::putInCells(std::size_t i)
	{
		const Cells over = cellsOf(boxOf(i));
		for (int row = over.top; row <= over.bottom; ++row)
		{
			for (int column = over.left; column <= over.right; ++column)
			{
				std::size_t& first = firstIn[cellAt(column, row)];
				if (spare.empty())
				{
					nodes.push_back({ i, first });
					first = nodes.size() - 1;
					continue;
				}
				nodes[spare.back()] = { i, first };
				first = spare.back();
				spare.pop_back();
			}
		}
	}

	// A cell of no given size is twice as wide as the things are on average:
	// most are then in one or two, with few others.
	void Nearby::makeGrid(float size, const Vector2f& window)
	{
		if (size <= 0.0f)
		{
			float sides = 0.0f;
			float things = 0.0f;
			for (std::size_t i = 0; i < counted(); ++i)
			{
				if (!there(i)) { continue; }
				sides += std::min(std::max(boxOf(i).size.x, boxOf(i).size.y), window.x);
				things += 1.0f;
			}
			size = things > 0.0f ? std::max(2.0f * sides / things, 1.0f) : window.x;
		}
		cell = { size, size };
		layCells(window);
		putAllInCells();
	}

	// A row of no given height is twice as high as the things are on average.
	void Nearby::makeRows(float height, const Vector2f& window)
	{
		if (height <= 0.0f)
		{
			float sides = 0.0f;
			float things = 0.0f;
			for (std::size_t i = 0; i < counted(); ++i)
			{
				if (!there(i)) { continue; }
				sides += std::min(boxOf(i).size.y, window.y);
				things += 1.0f;
			}
			height = things > 0.0f ? std::max(2.0f * sides / things, 1.0f) : window.y;
		}
		cell = { window.x, height };
		layCells(window);
		putAllInCells();
	}

	void Nearby::layCells(const Vector2f& window)
	{
		columns = cellsAlong(window.x - corner.x, cell.x);
		rows = cellsAlong(window.y - corner.y, cell.y);
		firstIn.assign(static_cast<std::size_t>(columns) * static_cast<std::size_t>(rows), kNone);
		nodes.clear();
		spare.clear();
	}

	void Nearby::putAllInCells()
	{
		for (std::size_t i = 0; i < counted(); ++i)
		{
			if (there(i)) { putInCells(i); }
		}
	}

	// What stands where it stood stays in its cells: only what came, went or
	// began to move is put in or taken out.
	void Nearby::keepTiles(const Vector2f& window)
	{
		movers.clear();
		const auto stays = [&](std::size_t i) { return i < counted() && (*counting)[i] == kStands && laid[i].position == boxOf(i).position && laid[i].size == boxOf(i).size; };
		std::size_t standing = 0;
		std::size_t staying = 0;
		for (std::size_t i = 0; i < std::max(counted(), isLaid.size()); ++i)
		{
			if (i < counted())
			{
				if ((*counting)[i] == kMoves) { movers.push_back(i); }
				if ((*counting)[i] == kStands) { ++standing; }
			}
			if (i >= isLaid.size() || !isLaid[i]) { continue; }
			if (stays(i)) { ++staying; }
			else { takeOffTiles(i); }
		}
		laid.resize(counted());
		isLaid.resize(counted(), 0);
		// Another scene has other tiles.
		if (firstIn.empty() || staying * 2 < standing) { layTiles(window); }
		for (std::size_t i = 0; i < counted(); ++i)
		{
			if ((*counting)[i] != kStands || isLaid[i]) { continue; }
			laid[i] = boxOf(i);
			isLaid[i] = 1;
			putInCells(i);
		}
	}

	// As big as most of what stands is, from the corner of one of those.
	void Nearby::layTiles(const Vector2f& window)
	{
		std::vector<Box> standing;
		for (std::size_t i = 0; i < counted(); ++i)
		{
			if ((*counting)[i] == kStands && boxOf(i).size.x >= 1.0f && boxOf(i).size.y >= 1.0f) { standing.push_back(boxOf(i)); }
		}
		const auto before = [](const Box& one, const Box& other) { return one.size.x != other.size.x ? one.size.x < other.size.x : one.size.y < other.size.y; };
		std::sort(standing.begin(), standing.end(), before);
		Box usual{ {}, window };
		std::ptrdiff_t most = 0;
		for (auto from = standing.begin(); from != standing.end();)
		{
			const auto to = std::upper_bound(from, standing.end(), *from, before);
			if (to - from > most)
			{
				most = to - from;
				usual = *from;
			}
			from = to;
		}
		cell = usual.size;
		corner = { std::fmod(usual.left(), cell.x), std::fmod(usual.top(), cell.y) };
		layCells(window);
		std::fill(isLaid.begin(), isLaid.end(), char{ 0 });
	}

	void Nearby::takeOffTiles(std::size_t i)
	{
		const Cells over = cellsOf(laid[i]);
		for (int row = over.top; row <= over.bottom; ++row)
		{
			for (int column = over.left; column <= over.right; ++column)
			{
				std::size_t* link = &firstIn[cellAt(column, row)];
				while (nodes[*link].thing != i) { link = &nodes[*link].next; }
				const std::size_t gone = *link;
				*link = nodes[gone].next;
				spare.push_back(gone);
			}
		}
		isLaid[i] = 0;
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
