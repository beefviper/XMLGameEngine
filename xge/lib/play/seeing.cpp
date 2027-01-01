// seeing.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#include "play/seeing.h"

#include "engine/work.h"

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <limits>

namespace xge
{
	namespace
	{
		std::optional<SightWay> given;

		// How many watchers' tiles the shadows are kept of.
		constexpr std::size_t kMostCasts = 64;
		// As near to a thing as this, a line is stopped by it.
		constexpr float kTouch = 0.5f;

		float howFarOff(const Box& box, Vector2f point) noexcept
		{
			const float x = std::max({ box.left() - point.x, 0.0f, point.x - box.right() });
			const float y = std::max({ box.top() - point.y, 0.0f, point.y - box.bottom() });
			return std::sqrt(x * x + y * y);
		}

		// A slope, so many tiles aside to so many away, in whole numbers.
		struct Slope
		{
			int aside{};
			int away{ 1 };
		};

		int floorOf(int number, int by) noexcept { return number >= 0 ? number / by : -((-number + by - 1) / by); }

		// The first and the last tile of a row so far away whose middle a
		// slope leaves in; halves go inward.
		int firstTile(int away, Slope slope) noexcept { return floorOf(2 * away * slope.aside + slope.away, 2 * slope.away); }
		int lastTile(int away, Slope slope) noexcept { return -floorOf(slope.away - 2 * away * slope.aside, 2 * slope.away); }
		// The slope past a tile's near side.
		Slope sideOf(int aside, int away) noexcept { return { 2 * aside - 1, 2 * away }; }
	}

	std::optional<SightWay> givenSight() noexcept { return given; }
	void giveSight(std::optional<SightWay> way) noexcept { given = way; }

	SightGround::SightGround(Vector2f at, int columnCount, int rowCount, float tileSide) :
		corner(at), across(columnCount), down(rowCount), tile(tileSide),
		shut(static_cast<std::size_t>(columnCount) * static_cast<std::size_t>(rowCount), 0)
	{
	}

	void SightGround::blockedBy(const std::vector<Box>& now)
	{
		const bool same = std::equal(now.begin(), now.end(), boxes.begin(), boxes.end(), [](const Box& one, const Box& other)
			{
				return one.position == other.position && one.size == other.size;
			});
		if (same) { return; }

		boxes = now;
		nearest.clear();
		used = 0;
		oldest = 0;
		std::fill(shut.begin(), shut.end(), char{ 0 });
		const auto firstIn = [&](float from) { return static_cast<int>(std::floor(from / tile)); };
		for (const Box& box : boxes)
		{
			const Vector2f from = box.position - corner;
			const Vector2f to = from + box.size;
			for (int row = std::max(0, firstIn(from.y)); row <= std::min(down - 1, firstIn(to.y)); ++row)
			{
				for (int column = std::max(0, firstIn(from.x)); column <= std::min(across - 1, firstIn(to.x)); ++column)
				{
					const Vector2f middle = middleOfTile({ column, row });
					if (middle.x > box.left() && middle.x < box.right() && middle.y > box.top() && middle.y < box.bottom()) { shut[indexOf({ column, row })] = 1; }
				}
			}
		}
	}

	std::optional<SightGround::Place> SightGround::tileAt(Vector2f point) const noexcept
	{
		const Place place{ static_cast<int>(std::floor((point.x - corner.x) / tile)), static_cast<int>(std::floor((point.y - corner.y) / tile)) };
		return holds(place) ? std::optional(place) : std::nullopt;
	}

	Vector2f SightGround::cornerOfTile(Place place) const noexcept
	{
		return corner + Vector2f{ static_cast<float>(place.column), static_cast<float>(place.row) } * tile;
	}

	Vector2f SightGround::middleOfTile(Place place) const noexcept { return cornerOfTile(place) + Vector2f{ tile, tile } * 0.5f; }

	bool SightGround::clear(SightWay way, Place from, Place to, int within)
	{
		if (from == to) { return true; }
		if (way == SightWay::Shadows) { return castFrom(from, within)[indexOf(to)] != 0; }
		// From the same end whichever of the two looks.
		return indexOf(from) < indexOf(to) ? walk(from, to) : walk(to, from);
	}

	// Bresenham's line: the error says when the shorter way takes a step too.
	bool SightGround::walk(Place from, Place to) const
	{
		const int wide = std::abs(to.column - from.column);
		const int high = -std::abs(to.row - from.row);
		const int right = from.column < to.column ? 1 : -1;
		const int below = from.row < to.row ? 1 : -1;
		int error = wide + high;
		unsigned long long looked = 0;
		bool open = true;
		for (Place at = from; open;)
		{
			const int twice = 2 * error;
			if (twice >= high) { error += high; at.column += right; }
			if (twice <= wide) { error += wide; at.row += below; }
			if (at == to) { break; }
			++looked;
			open = !isShut(at);
		}
		countWork(Deed::Sights, looked);
		return open;
	}

	const std::vector<char>& SightGround::castFrom(Place from, int within)
	{
		const auto last = casts.begin() + static_cast<std::ptrdiff_t>(used);
		auto cast = std::find_if(casts.begin(), last, [&](const Cast& each) { return each.from == from; });
		if (cast != last && cast->within >= within) { return cast->seen; }
		if (cast == last)
		{
			if (used < kMostCasts)
			{
				if (used == casts.size()) { casts.emplace_back(); }
				cast = casts.begin() + static_cast<std::ptrdiff_t>(used++);
			}
			else
			{
				cast = casts.begin() + static_cast<std::ptrdiff_t>(oldest);
				oldest = (oldest + 1) % kMostCasts;
			}
		}
		cast->from = from;
		cast->within = within;
		cast->seen.assign(shut.size(), 0);
		cast->seen[indexOf(from)] = 1;
		for (int quarter = 0; quarter < 4; ++quarter) { castQuarter(*cast, quarter); }
		return cast->seen;
	}

	// Row by row outward between two slopes. A wall ends the part before it and
	// begins another after it. A floor is seen when its middle is between the
	// slopes, which makes it the same either way round; a wall, when any is.
	void SightGround::castQuarter(Cast& cast, int quarter) const
	{
		struct Part
		{
			int away{};
			Slope first;
			Slope last;
		};
		static thread_local std::vector<Part> parts;
		parts.assign(1, { 1, { -1, 1 }, { 1, 1 } });
		const auto placeOf = [&](int away, int aside)
		{
			switch (quarter)
			{
			case 0: return Place{ cast.from.column + aside, cast.from.row - away };
			case 1: return Place{ cast.from.column + aside, cast.from.row + away };
			case 2: return Place{ cast.from.column + away, cast.from.row + aside };
			default: return Place{ cast.from.column - away, cast.from.row + aside };
			}
		};
		unsigned long long looked = 0;
		while (!parts.empty())
		{
			Part part = parts.back();
			parts.pop_back();
			if (part.away > cast.within) { continue; }
			std::optional<bool> wasShut;
			const int last = lastTile(part.away, part.last);
			for (int aside = firstTile(part.away, part.first); aside <= last; ++aside)
			{
				const Place place = placeOf(part.away, aside);
				if (!holds(place)) { continue; }
				++looked;
				const bool isWall = isShut(place);
				if (isWall || (aside * part.first.away >= part.away * part.first.aside && aside * part.last.away <= part.away * part.last.aside)) { cast.seen[indexOf(place)] = 1; }
				if (wasShut && *wasShut && !isWall) { part.first = sideOf(aside, part.away); }
				if (wasShut && !*wasShut && isWall) { parts.push_back({ part.away + 1, part.first, sideOf(aside, part.away) }); }
				wasShut = isWall;
			}
			if (wasShut && !*wasShut) { parts.push_back({ part.away + 1, part.first, part.last }); }
		}
		countWork(Deed::Sights, looked);
	}

	bool SightGround::clearBySteps(Vector2f from, Vector2f to, const Box* but) const
	{
		if (boxes.empty()) { return true; }
		if (nearest.empty())
		{
			nearest.reserve(shut.size());
			for (int row = 0; row < down; ++row)
			{
				for (int column = 0; column < across; ++column)
				{
					float least = std::numeric_limits<float>::max();
					for (const Box& box : boxes) { least = std::min(least, howFarOff(box, middleOfTile({ column, row }))); }
					nearest.push_back(least);
				}
			}
			countWork(Deed::Sights, shut.size() * boxes.size());
		}

		const Vector2f way = to - from;
		const float length = lengthOf(way);
		float gone = 0.0f;
		unsigned long long looked = 0;
		bool open = true;
		while (open && gone < length)
		{
			const Vector2f at = from + way * (gone / length);
			++looked;
			// What the tile knows is enough while it is far from anything.
			const std::optional<Place> place = tileAt(at);
			float jump = place ? nearest[indexOf(*place)] - lengthOf(at - middleOfTile(*place)) : 0.0f;
			if (jump < 1.0f)
			{
				jump = std::numeric_limits<float>::max();
				for (const Box& box : boxes)
				{
					if (but && box.position == but->position && box.size == but->size) { continue; }
					jump = std::min(jump, howFarOff(box, at));
				}
				looked += boxes.size();
			}
			open = jump >= kTouch;
			gone += jump;
		}
		countWork(Deed::Sights, looked);
		return open;
	}
}
