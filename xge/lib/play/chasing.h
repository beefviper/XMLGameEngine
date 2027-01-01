// chasing.h
// XML Game Engine
// author: beefviper
// date: Dec 31, 2026

#pragma once

#include "game/types.h"
#include "play/geometry.h"

#include <cstddef>
#include <optional>
#include <string_view>
#include <utility>
#include <vector>

namespace xge
{
	// Where a chaser goes to get at its quarry (<chase method="...">).
	enum class ChaseWay
	{
		Straight,   // at where it is
		Meet,       // at where the two will meet, if it goes on as it goes
		Eight,      // across and down at once, each at full speed until level with it
		Four        // along the longer of the two only
	};

	inline constexpr std::pair<std::string_view, ChaseWay> kChaseNames[]{
		{ "straight", ChaseWay::Straight }, { "meet", ChaseWay::Meet }, { "eight", ChaseWay::Eight }, { "four", ChaseWay::Four } };

	// What every chaser does in a game loaded from now on, whatever its file
	// says (xgecli --chase); none: as each <chase> says.
	std::optional<ChaseWay> givenChase() noexcept;
	void giveChase(std::optional<ChaseWay> way) noexcept;

	// Where something at `speed` from `from` meets one at `at` moving at
	// `velocity`; where that one is, when it gets away.
	Vector2f meetingPoint(Vector2f from, Vector2f at, Vector2f velocity, float speed) noexcept;

	// The velocity that takes a chaser along the axes alone: both (Eight) or
	// the longer (Four), no further in `t` seconds than level with it.
	Vector2f alongAxes(ChaseWay way, Vector2f apart, float speed, float t) noexcept;

	// Whether a straight line goes through the inside of a box, not only along
	// its edge.
	bool lineMeets(const Box& box, Vector2f from, Vector2f to) noexcept;
	inline bool isInside(const Box& box, Vector2f at) noexcept { return at.x > box.left() && at.x < box.right() && at.y > box.top() && at.y < box.bottom(); }
	bool sameBoxes(const std::vector<Box>& a, const std::vector<Box>& b);

	// The ground of a window as one that walks freely sees it round what is in
	// its way (<avoid>): cut into tiles, with a map of ways from each tile to a
	// quarry's, kept while neither that tile nor what is in the way changes.
	class OpenGround
	{
	public:
		OpenGround(Vector2f window, Vector2f walker, float tile);

		// What is in the way now, each grown by half the walker: a change
		// forgets every map.
		void blockedBy(std::vector<Box> boxes);

		// Where to head from `from` to come round to `to`: none when nothing
		// is in between, or no way leads there.
		std::optional<Vector2f> toward(Vector2f from, Vector2f to);

	private:
		struct Map
		{
			std::size_t there{};
			std::vector<int> costs;   // from each tile; below 0, no way
		};

		float tile;
		int columns;
		int rows;
		Vector2f grown;
		std::vector<Box> boxes;
		std::vector<char> shut;
		std::vector<Map> maps;
		std::size_t oldest{ 0 };

		std::size_t placeOf(int column, int row) const noexcept { return static_cast<std::size_t>(row) * static_cast<std::size_t>(columns) + static_cast<std::size_t>(column); }
		int columnOf(Vector2f at) const noexcept;
		int rowOf(Vector2f at) const noexcept;
		Vector2f middleOfTile(int column, int row) const noexcept;
		bool clear(Vector2f from, Vector2f to) const noexcept;
		const std::vector<int>& mapTo(int column, int row);
		std::vector<int> spreadFrom(int column, int row) const;
	};
}
