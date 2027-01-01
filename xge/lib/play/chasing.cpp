// chasing.cpp
// XML Game Engine
// author: beefviper
// date: Dec 31, 2026

#include "play/chasing.h"

#include "engine/work.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <functional>
#include <limits>
#include <queue>

namespace xge
{
	namespace
	{
		std::optional<ChaseWay> given;

		// A step to a tile beside, and to one at a corner: 7 to 5 is near
		// enough to the root of two, in whole numbers.
		constexpr int kBeside = 5;
		constexpr int kCorner = 7;

		struct Beside { int across; int down; };
		constexpr std::array<Beside, 8> kAround{ { { 0, -1 }, { -1, 0 }, { 0, 1 }, { 1, 0 }, { -1, -1 }, { -1, 1 }, { 1, 1 }, { 1, -1 } } };

		// How many quarries' tiles are kept a map of, for one kind of chaser.
		constexpr std::size_t kMostMaps = 8;
	}

	bool lineMeets(const Box& box, Vector2f from, Vector2f to) noexcept
	{
		float first = 0.0f;
		float last = 1.0f;
		const auto within = [&](float start, float way, float low, float high)
		{
			if (way == 0.0f) { return start > low && start < high; }
			float in = (low - start) / way;
			float out = (high - start) / way;
			if (in > out) { std::swap(in, out); }
			first = std::max(first, in);
			last = std::min(last, out);
			return first < last;
		};
		const Vector2f way = to - from;
		return within(from.x, way.x, box.left(), box.right()) && within(from.y, way.y, box.top(), box.bottom());
	}

	bool sameBoxes(const std::vector<Box>& a, const std::vector<Box>& b)
	{
		return std::equal(a.begin(), a.end(), b.begin(), b.end(), [](const Box& one, const Box& other)
			{
				return one.position == other.position && one.size == other.size;
			});
	}

	std::optional<ChaseWay> givenChase() noexcept { return given; }
	void giveChase(std::optional<ChaseWay> way) noexcept { given = way; }

	// The nearest time t with |at + velocity t - from| = speed t.
	Vector2f meetingPoint(Vector2f from, Vector2f at, Vector2f velocity, float speed) noexcept
	{
		const Vector2f gap = at - from;
		const float a = velocity.x * velocity.x + velocity.y * velocity.y - speed * speed;
		const float b = 2.0f * (gap.x * velocity.x + gap.y * velocity.y);
		const float c = gap.x * gap.x + gap.y * gap.y;
		float t = -1.0f;
		if (std::abs(a) < 0.0001f) { t = b < 0.0f ? -c / b : -1.0f; }
		else
		{
			const float under = b * b - 4.0f * a * c;
			if (under >= 0.0f)
			{
				const float root = std::sqrt(under);
				const float first = (-b - root) / (2.0f * a);
				const float second = (-b + root) / (2.0f * a);
				t = first > 0.0f && (first < second || second <= 0.0f) ? first : second;
			}
		}
		return t > 0.0f ? at + velocity * t : at;
	}

	Vector2f alongAxes(ChaseWay way, Vector2f apart, float speed, float t) noexcept
	{
		const auto along = [&](float left)
		{
			const float most = t > 0.0f ? std::abs(left) / t : speed;
			return std::copysign(std::min(speed, most), left);
		};
		if (way == ChaseWay::Eight) { return { along(apart.x), along(apart.y) }; }
		return std::abs(apart.x) >= std::abs(apart.y) ? Vector2f{ along(apart.x), 0.0f } : Vector2f{ 0.0f, along(apart.y) };
	}

	OpenGround::OpenGround(Vector2f window, Vector2f walker, float tileSize) :
		tile(tileSize),
		columns(std::max(1, static_cast<int>(std::ceil(window.x / tileSize)))),
		rows(std::max(1, static_cast<int>(std::ceil(window.y / tileSize)))),
		grown(walker * 0.5f),
		shut(static_cast<std::size_t>(columns) * static_cast<std::size_t>(rows), 0)
	{
	}

	void OpenGround::blockedBy(std::vector<Box> now)
	{
		for (Box& box : now)
		{
			box.position -= grown;
			box.size += grown * 2.0f;
		}
		if (sameBoxes(now, boxes)) { return; }

		boxes = std::move(now);
		maps.clear();
		oldest = 0;
		std::fill(shut.begin(), shut.end(), char{ 0 });
		for (const Box& box : boxes)
		{
			for (int row = rowOf(box.position); row <= rowOf(box.position + box.size); ++row)
			{
				for (int column = columnOf(box.position); column <= columnOf(box.position + box.size); ++column)
				{
					const Vector2f middle = middleOfTile(column, row);
					if (isInside(box, middle)) { shut[placeOf(column, row)] = 1; }
				}
			}
		}
	}

	int OpenGround::columnOf(Vector2f at) const noexcept { return static_cast<int>(std::clamp(std::floor(at.x / tile), 0.0f, static_cast<float>(columns - 1))); }
	int OpenGround::rowOf(Vector2f at) const noexcept { return static_cast<int>(std::clamp(std::floor(at.y / tile), 0.0f, static_cast<float>(rows - 1))); }

	Vector2f OpenGround::middleOfTile(int column, int row) const noexcept
	{
		return { (static_cast<float>(column) + 0.5f) * tile, (static_cast<float>(row) + 0.5f) * tile };
	}

	bool OpenGround::clear(Vector2f from, Vector2f to) const noexcept
	{
		return std::none_of(boxes.begin(), boxes.end(), [&](const Box& box) { return lineMeets(box, from, to); });
	}

	// The cheapest way from every tile to that one. The quarry's own may be
	// shut to the chaser, when that is the larger; no way goes on through it.
	std::vector<int> OpenGround::spreadFrom(int column, int row) const
	{
		std::vector<int> costs(shut.size(), -1);
		std::vector<int> least(shut.size(), std::numeric_limits<int>::max());
		using Reached = std::pair<int, std::size_t>;
		std::priority_queue<Reached, std::vector<Reached>, std::greater<>> open;
		const std::size_t start = placeOf(column, row);
		least[start] = 0;
		open.push({ 0, start });
		std::size_t looked = 0;
		while (!open.empty())
		{
			const auto [cost, at] = open.top();
			open.pop();
			if (costs[at] >= 0) { continue; }
			costs[at] = cost;
			++looked;
			const int here = static_cast<int>(at % static_cast<std::size_t>(columns));
			const int down = static_cast<int>(at / static_cast<std::size_t>(columns));
			const auto isOpen = [&](int c, int r) { return c >= 0 && r >= 0 && c < columns && r < rows && !shut[placeOf(c, r)]; };
			for (const Beside& step : kAround)
			{
				if (!isOpen(here + step.across, down + step.down)) { continue; }
				const bool corner = step.across != 0 && step.down != 0;
				if (corner && !(isOpen(here + step.across, down) && isOpen(here, down + step.down))) { continue; }
				const std::size_t next = placeOf(here + step.across, down + step.down);
				const int further = cost + (corner ? kCorner : kBeside);
				if (further >= least[next]) { continue; }
				least[next] = further;
				open.push({ further, next });
			}
		}
		countWork(Deed::Tiles, looked);
		return costs;
	}

	const std::vector<int>& OpenGround::mapTo(int column, int row)
	{
		const std::size_t there = placeOf(column, row);
		for (const Map& map : maps) { if (map.there == there) { return map.costs; } }
		Map made{ there, spreadFrom(column, row) };
		if (maps.size() < kMostMaps) { return maps.emplace_back(std::move(made)).costs; }
		Map& replaced = maps[oldest];
		oldest = (oldest + 1) % kMostMaps;
		replaced = std::move(made);
		return replaced.costs;
	}

	std::optional<Vector2f> OpenGround::toward(Vector2f from, Vector2f to)
	{
		if (clear(from, to)) { return std::nullopt; }

		// Of the tiles about it, the one the shortest way goes by that it can
		// walk straight to; if it can to none (pushed into a corner), the best.
		const std::vector<int>& costs = mapTo(columnOf(to), rowOf(to));
		const int column = columnOf(from);
		const int row = rowOf(from);
		std::optional<Vector2f> best;
		std::optional<Vector2f> bestBlocked;
		float least = std::numeric_limits<float>::max();
		float leastBlocked = least;
		const auto look = [&](int c, int r, float more)
		{
			if (c < 0 || r < 0 || c >= columns || r >= rows || costs[placeOf(c, r)] < 0) { return; }
			const Vector2f middle = middleOfTile(c, r);
			const float length = static_cast<float>(costs[placeOf(c, r)]) * tile / static_cast<float>(kBeside) + lengthOf(middle - from) + more;
			if (length < least && clear(from, middle))
			{
				least = length;
				best = middle;
			}
			if (length < leastBlocked)
			{
				leastBlocked = length;
				bestBlocked = middle;
			}
		};
		for (const Beside& step : kAround) { look(column + step.across, row + step.down, 0.0f); }
		// Its own, when a box's corner hides the next one from the edge of it.
		if (lengthOf(middleOfTile(column, row) - from) > 1.0f) { look(column, row, tile * 0.1f); }
		return best ? best : bestBlocked;
	}
}
