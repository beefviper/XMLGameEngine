// light.h
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#pragma once

#include "game/types.h"
#include "picture/bitmap.h"
#include "picture/color.h"

#include <cstddef>
#include <optional>
#include <string_view>
#include <utility>
#include <vector>

namespace xge
{
	// How the dark is laid over what is drawn (<darkness method="...">).
	enum class DarkWay
	{
		Smooth,   // fades evenly
		Bands,    // in so many steps of brightness
		Dither,   // in dots, each all there or not at all
		Tiles     // one brightness to a tile
	};

	inline constexpr std::pair<std::string_view, DarkWay> kDarkNames[]{
		{ "smooth", DarkWay::Smooth }, { "bands", DarkWay::Bands }, { "dither", DarkWay::Dither }, { "tiles", DarkWay::Tiles } };

	constexpr std::string_view nameOfWay(DarkWay way) noexcept { return kDarkNames[static_cast<std::size_t>(way)].first; }

	// How every game loaded from now on is dark, whatever its file says
	// (xgecli --darkness); none: as each <darkness> says.
	std::optional<DarkWay> givenDarkWay() noexcept;
	void giveDarkWay(std::optional<DarkWay> way) noexcept;

	// What one way needs to know: how many bands, and how large, in the
	// game's pixels, a dot and a tile are.
	struct DarkGrain
	{
		static constexpr int kMostBands = 64;
		int bands{ 4 };
		int dot{ 1 };
		int tile{ 20 };
		bool operator==(const DarkGrain&) const = default;
	};

	// A light in the dark: full in its middle, none at its reach.
	struct Glow
	{
		struct Edge
		{
			Vector2f from;
			Vector2f to;
			bool operator==(const Edge&) const = default;
		};

		Vector2f middle;           // on the screen
		float reach{};
		Color color{ 255, 255, 255, 255 };
		// Round what it shines on, on the screen; none: all within its reach.
		std::vector<Edge> edges;
		bool cut{ false };
		bool operator==(const Glow&) const = default;
	};

	// The dark over a whole window, and what shines in it.
	struct Night
	{
		float dark{};              // 0 is day, 1 is all there is of its color
		Color color{ 0, 0, 0, 255 };
		DarkWay way{ DarkWay::Smooth };
		DarkGrain grain;
		// Where a pixel of the ground across goes on the screen, and one down.
		Vector2f across{ 1.0f, 0.0f };
		Vector2f down{ 0.0f, 1.0f };
		std::vector<Glow> glows;
		bool operator==(const Night&) const = default;

		// How many of the game's pixels one of its picture's covers, each way.
		int cell() const noexcept;
	};

	// How much of each color comes through at each place: what is drawn is
	// multiplied by it.
	void paintNight(const Night& night, Vector2f window, Bitmap& bitmap);
}
