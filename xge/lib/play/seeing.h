// seeing.h
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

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
	// How one thing looks for another past what is in the way
	// (<sight method="...">, <light method="...">).
	enum class SightWay
	{
		Line,      // a straight line, tried against each thing in the way
		Tiles,     // a line walked from tile to tile
		Shadows,   // all the tiles seen at once, each wall leaving a shadow
		Steps      // along the line in jumps as long as the nearest wall is far
	};

	inline constexpr std::pair<std::string_view, SightWay> kSightNames[]{
		{ "line", SightWay::Line }, { "tiles", SightWay::Tiles }, { "shadows", SightWay::Shadows }, { "steps", SightWay::Steps } };

	// How every sight and light of a game loaded from now on looks, whatever
	// its file says (xgecli --sight); none: as each says.
	std::optional<SightWay> givenSight() noexcept;
	void giveSight(std::optional<SightWay> way) noexcept;

	// A window cut into tiles as one that looks past things sees it. A tile is
	// shut when its middle is inside one of them.
	class SightGround
	{
	public:
		struct Place
		{
			int column{};
			int row{};
			bool operator==(const Place&) const = default;
		};

		SightGround(Vector2f corner, int columns, int rows, float tile);

		// What is in the way now.
		void blockedBy(const std::vector<Box>& now);

		int columns() const noexcept { return across; }
		int rows() const noexcept { return down; }
		float tileSize() const noexcept { return tile; }
		std::optional<Place> tileAt(Vector2f point) const noexcept;
		Vector2f middleOfTile(Place place) const noexcept;
		Vector2f cornerOfTile(Place place) const noexcept;
		bool isShut(Place place) const noexcept { return shut[indexOf(place)] != 0; }

		// Whether nothing is between two tiles, the two themselves left out:
		// the same either way round. `within`: how many tiles off anything is
		// looked for from `from`, for shadows cast that far only.
		bool clear(SightWay way, Place from, Place to, int within);

		// Whether a line is clear, by jumps. What it comes to within half a
		// pixel of is in the way, but for the one that fills `but`.
		bool clearBySteps(Vector2f from, Vector2f to, const Box* but) const;

	private:
		struct Cast
		{
			Place from;
			int within{};
			std::vector<char> seen;
		};

		Vector2f corner;
		int across;
		int down;
		float tile;
		std::vector<Box> boxes;
		std::vector<char> shut;
		mutable std::vector<float> nearest;   // from each tile's middle to the nearest thing; empty until asked
		std::vector<Cast> casts;
		std::size_t used{ 0 };                // how many of them are of what is in the way now
		std::size_t oldest{ 0 };

		bool holds(Place place) const noexcept { return place.column >= 0 && place.row >= 0 && place.column < across && place.row < down; }
		std::size_t indexOf(Place place) const noexcept { return static_cast<std::size_t>(place.row) * static_cast<std::size_t>(across) + static_cast<std::size_t>(place.column); }
		bool walk(Place from, Place to) const;
		const std::vector<char>& castFrom(Place from, int within);
		void castQuarter(Cast& cast, int quarter) const;
	};
}
