// outline.h
// XML Game Engine
// author: beefviper
// date: Dec 28, 2026

#pragma once

#include "picture/bitmap.h"
#include "picture/color.h"

#include <array>
#include <cstddef>
#include <cstdint>
#include <string>
#include <vector>

namespace xge
{
	class Resources;

	// Which of the eight tiles round a wall's tile are the same wall, a bit
	// each.
	enum JoinedTo : std::uint8_t
	{
		JoinedUp = 1, JoinedRight = 2, JoinedDown = 4, JoinedLeft = 8,
		JoinedUpRight = 16, JoinedDownRight = 32, JoinedDownLeft = 64, JoinedUpLeft = 128
	};

	// One of an outline's bands, from the wall's edge inward: a color, a
	// pattern (its rows from the edge inward, its columns along the edge) or,
	// `clear`, a gap.
	struct OutlineBand
	{
		float thickness{};   // 0: everything still inside
		Color color{};
		bool clear{ false };
		Bitmap pattern;
	};

	// What a wall that draws itself is drawn from (an <outline>).
	struct OutlineDrawing
	{
		int width{};     // of its tile
		int height{};
		float margin{};
		float radius{};
		std::vector<OutlineBand> bands;
	};

	// One tile of the wall, worked out from its own eight neighbors alone. A
	// corner is as round as the radius asks or the tile has room for: a bend
	// turns about the corner of its tile, so its two sides stay side by side,
	// and an end is half a circle. Its edges are smoothed.
	// Throws std::invalid_argument for a margin with no wall left between, or
	// bands that reach past the tile.
	Bitmap drawOutline(const OutlineDrawing& drawing, std::uint8_t joined);

	// The shapes a tile of a wall can be, by which ways the wall goes on; the
	// last three with the tiles between those ways walls too.
	enum class OutlineShape { Alone, End, Straight, Bend, Tee, Cross, Corner, Side, Middle };
	inline constexpr std::size_t kOutlineShapes = 9;

	// The shape, and how many quarter turns clockwise its picture takes from
	// how it is drawn: an end going on to the right, a bend right and down,
	// a tee left, right and down.
	struct TurnedShape
	{
		OutlineShape shape{ OutlineShape::Alone };
		int quarters{ 0 };
	};
	TurnedShape outlineShapeOf(std::uint8_t joined) noexcept;

	// A shape's own picture, turned, its middle on the middle of the tile.
	Bitmap pictureOnTile(const Bitmap& picture, int quarters, int width, int height);

	// An <outline> as the game holds it: what draws it, the pictures given
	// for its shapes (none: the outline), and what its wall goes on into.
	struct Outline
	{
		OutlineDrawing drawing;
		std::vector<PictureId> shapes = std::vector<PictureId>(kOutlineShapes);
		std::string objClass;   // empty: its own group
		std::string key;        // everything that decides its pictures

		// The picture for a tile so joined, made once by the Resources and
		// kept here, so that joining a wall again asks for no memory.
		PictureId joined(Resources& resources, std::uint8_t to) const;
		mutable std::array<PictureId, 256> made{};
	};
}
