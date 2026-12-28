// outline.cpp
// XML Game Engine
// author: beefviper
// date: Dec 28, 2026

#include "picture/outline.h"
#include "engine/resources.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstddef>
#include <limits>
#include <stdexcept>
#include <string>

namespace xge
{
	namespace
	{
		// A place in a tile, as an outline sees it: how far in from the
		// wall's edge, and where along it.
		struct Inward
		{
			float depth{ std::numeric_limits<float>::infinity() };
			float along{};

			void nearer(float otherDepth, float otherAlong) noexcept
			{
				if (otherDepth < depth) { *this = { otherDepth, otherAlong }; }
			}
		};

		// One corner of a tile: its two sides, its diagonal, and which corner.
		struct Corner
		{
			std::uint8_t across;
			std::uint8_t down;
			std::uint8_t diagonal;
			bool right;
			bool bottom;
		};
		constexpr std::array<Corner, 4> kCorners{ {
			{ JoinedLeft, JoinedUp, JoinedUpLeft, false, false },
			{ JoinedRight, JoinedUp, JoinedUpRight, true, false },
			{ JoinedRight, JoinedDown, JoinedDownRight, true, true },
			{ JoinedLeft, JoinedDown, JoinedDownLeft, false, true },
		} };

		// Rounder than the bands are deep, so that the innermost of them still
		// turns in a curve; square stays square.
		float roundness(const OutlineDrawing& drawing) noexcept
		{
			if (drawing.radius == 0.0f) { return 0.0f; }
			float deep = 0.0f;
			for (const OutlineBand& band : drawing.bands) { deep += band.thickness; }
			return std::max(drawing.radius, deep + 1.0f);
		}

		Inward inwardAt(const OutlineDrawing& drawing, std::uint8_t joined, float x, float y) noexcept
		{
			const float width = static_cast<float>(drawing.width);
			const float height = static_cast<float>(drawing.height);
			const float margin = drawing.margin;

			Inward found;
			if (!(joined & JoinedUp)) { found.nearer(y - margin, x); }
			if (!(joined & JoinedDown)) { found.nearer(height - margin - y, x); }
			if (!(joined & JoinedLeft)) { found.nearer(x - margin, y); }
			if (!(joined & JoinedRight)) { found.nearer(width - margin - x, y); }

			// As round as there is room for: up to the far side where the wall
			// goes on, half way where it ends.
			const float roomAcross = !(joined & JoinedLeft) && !(joined & JoinedRight) ? width * 0.5f - margin : width - margin;
			const float roomDown = !(joined & JoinedUp) && !(joined & JoinedDown) ? height * 0.5f - margin : height - margin;
			const float outer = std::min({ roundness(drawing), roomAcross, roomDown });
			const float inner = std::min(drawing.radius, margin);

			for (const Corner& corner : kCorners)
			{
				const bool onAcross = (joined & corner.across) != 0;
				const bool onDown = (joined & corner.down) != 0;
				if (onAcross != onDown || (onAcross && (joined & corner.diagonal))) { continue; }

				// Measured from the corner, about the middle its round turns on.
				const float middle = onAcross ? margin - inner : margin + outer;
				const float u = (corner.right ? width - x : x) - middle;
				const float v = (corner.bottom ? height - y : y) - middle;
				const float round = onAcross ? inner : outer;
				const bool turning = onAcross ? u > 0.0f && v > 0.0f : u < 0.0f && v < 0.0f;
				if (!onAcross && !turning) { continue; }

				const float longer = std::max(std::abs(u), std::abs(v));
				const float shorter = std::min(std::abs(u), std::abs(v));
				const bool alongAcross = std::abs(v) > std::abs(u);
				const float turned = turning ? round * std::atan2(shorter, longer) : 0.0f;
				const float from = middle + (onAcross ? turned : -turned);
				const float along = alongAcross ? (corner.right ? width - from : from) : (corner.bottom ? height - from : from);
				const float depth = !onAcross ? round - std::hypot(u, v) : turning ? std::hypot(u, v) - round : std::max(u, v) - round;
				found.nearer(depth, turning ? along : (v > u ? x : y));
			}
			return found;
		}

		// The color of a place so far in, with no color for clear.
		Color colorAt(const OutlineDrawing& drawing, const Inward& place) noexcept
		{
			const Color clear{ 0, 0, 0, 0 };
			if (place.depth < 0.0f) { return clear; }
			float reached = 0.0f;
			for (const OutlineBand& band : drawing.bands)
			{
				const float into = place.depth - reached;
				reached += band.thickness;
				if (band.thickness > 0.0f && place.depth >= reached) { continue; }
				if (band.clear) { return clear; }
				if (band.pattern.width == 0) { return band.color; }

				const int wide = band.pattern.width;
				const int row = std::min(static_cast<int>(into), band.pattern.height - 1);
				const int column = ((static_cast<int>(std::floor(place.along)) % wide) + wide) % wide;
				const std::size_t at = (static_cast<std::size_t>(row) * static_cast<std::size_t>(wide) + static_cast<std::size_t>(column)) * 4;
				const std::vector<std::uint8_t>& pixels = band.pattern.rgba;
				return { pixels[at], pixels[at + 1], pixels[at + 2], pixels[at + 3] };
			}
			return clear;
		}

		Bitmap emptyTile(int width, int height)
		{
			refusePictureSize(width, height, "an outline's tile");
			Bitmap tile;
			tile.width = width;
			tile.height = height;
			tile.rgba.assign(static_cast<std::size_t>(width) * static_cast<std::size_t>(height) * 4, 0);
			return tile;
		}
	}

	Bitmap drawOutline(const OutlineDrawing& drawing, std::uint8_t joined)
	{
		const float narrow = static_cast<float>(std::min(drawing.width, drawing.height));
		if (drawing.margin < 0.0f || drawing.radius < 0.0f) { throw std::invalid_argument("an <outline>'s <margin> or <radius> is under 0"); }
		if (drawing.margin * 2.0f >= narrow) { throw std::invalid_argument("an <outline>'s <margin> leaves nothing of its tile: it is taken from every side"); }
		float deep = drawing.margin;
		for (const OutlineBand& band : drawing.bands) { deep += band.thickness; }
		if (deep > narrow) { throw std::invalid_argument("an <outline>'s bands reach further in than its tile is wide"); }

		// Each pixel is the average of a few places in it, colors weighed by
		// how solid they are, so a curve is smooth.
		constexpr int kPlaces = 4;
		Bitmap tile = emptyTile(drawing.width, drawing.height);
		for (int y = 0; y < drawing.height; ++y)
		{
			for (int x = 0; x < drawing.width; ++x)
			{
				std::array<int, 4> sum{};
				for (int place = 0; place < kPlaces * kPlaces; ++place)
				{
					const float inX = static_cast<float>(x) + (static_cast<float>(place % kPlaces) + 0.5f) / kPlaces;
					const float inY = static_cast<float>(y) + (static_cast<float>(place / kPlaces) + 0.5f) / kPlaces;
					const Color color = colorAt(drawing, inwardAt(drawing, joined, inX, inY));
					sum[0] += color.r * color.a;
					sum[1] += color.g * color.a;
					sum[2] += color.b * color.a;
					sum[3] += color.a;
				}
				if (sum[3] == 0) { continue; }
				const std::size_t at = (static_cast<std::size_t>(y) * static_cast<std::size_t>(drawing.width) + static_cast<std::size_t>(x)) * 4;
				for (std::size_t channel = 0; channel < 3; ++channel) { tile.rgba[at + channel] = static_cast<std::uint8_t>((sum[channel] + sum[3] / 2) / sum[3]); }
				tile.rgba[at + 3] = static_cast<std::uint8_t>(std::max(1, sum[3] / (kPlaces * kPlaces)));
			}
		}
		return tile;
	}

	TurnedShape outlineShapeOf(std::uint8_t joined) noexcept
	{
		// The four sides, clockwise from the right, and the corner after each.
		const std::array<bool, 4> side{ (joined & JoinedRight) != 0, (joined & JoinedDown) != 0, (joined & JoinedLeft) != 0, (joined & JoinedUp) != 0 };
		const std::array<bool, 4> corner{ (joined & JoinedDownRight) != 0, (joined & JoinedDownLeft) != 0, (joined & JoinedUpLeft) != 0, (joined & JoinedUpRight) != 0 };

		// Turned back so many quarters, does it go on just those ways?
		const auto goes = [&](std::size_t quarters, const std::array<bool, 4>& ways)
		{
			for (std::size_t way = 0; way < 4; ++way)
			{
				if (side[(way + quarters) % 4] != ways[way]) { return false; }
			}
			return true;
		};
		struct Drawn { OutlineShape thin; OutlineShape thick; std::array<bool, 4> ways; };
		static constexpr std::array<Drawn, 6> kDrawn{ {
			{ OutlineShape::Alone, OutlineShape::Alone, { false, false, false, false } },
			{ OutlineShape::End, OutlineShape::End, { true, false, false, false } },
			{ OutlineShape::Straight, OutlineShape::Straight, { true, false, true, false } },
			{ OutlineShape::Bend, OutlineShape::Corner, { true, true, false, false } },
			{ OutlineShape::Tee, OutlineShape::Side, { true, true, true, false } },
			{ OutlineShape::Cross, OutlineShape::Middle, { true, true, true, true } },
		} };
		for (const Drawn& drawn : kDrawn)
		{
			for (std::size_t quarters = 0; quarters < 4; ++quarters)
			{
				if (!goes(quarters, drawn.ways)) { continue; }
				bool thick = true;
				for (std::size_t way = 0; way < 4; ++way)
				{
					if (side[way] && side[(way + 1) % 4] && !corner[way]) { thick = false; }
				}
				return { thick ? drawn.thick : drawn.thin, static_cast<int>(quarters) };
			}
		}
		return {};
	}

	Bitmap pictureOnTile(const Bitmap& picture, int quarters, int width, int height)
	{
		Bitmap tile = emptyTile(width, height);
		const bool lying = quarters % 2 != 0;
		const int wide = lying ? picture.height : picture.width;
		const int high = lying ? picture.width : picture.height;
		const int left = (width - wide) / 2;
		const int top = (height - high) / 2;
		for (int y = std::max(0, top); y < std::min(height, top + high); ++y)
		{
			for (int x = std::max(0, left); x < std::min(width, left + wide); ++x)
			{
				const int across = x - left;
				const int down = y - top;
				const std::array<std::pair<int, int>, 4> from{ {
					{ across, down },
					{ down, picture.height - 1 - across },
					{ picture.width - 1 - across, picture.height - 1 - down },
					{ picture.width - 1 - down, across },
				} };
				const auto [fromX, fromY] = from[static_cast<std::size_t>(quarters % 4)];
				const std::size_t source = (static_cast<std::size_t>(fromY) * static_cast<std::size_t>(picture.width) + static_cast<std::size_t>(fromX)) * 4;
				const std::size_t to = (static_cast<std::size_t>(y) * static_cast<std::size_t>(width) + static_cast<std::size_t>(x)) * 4;
				std::copy_n(picture.rgba.begin() + static_cast<std::ptrdiff_t>(source), 4, tile.rgba.begin() + static_cast<std::ptrdiff_t>(to));
			}
		}
		return tile;
	}

	PictureId Outline::joined(Resources& resources, std::uint8_t to) const
	{
		PictureId& picture = made[to];
		if (picture) { return picture; }
		picture = resources.picture(key + "|" + std::to_string(to), [&]
		{
			const TurnedShape turned = outlineShapeOf(to);
			const auto given = [&](OutlineShape each) { return shapes[static_cast<std::size_t>(each)]; };
			PictureId own = given(turned.shape);
			if (!own && turned.shape == OutlineShape::Corner) { own = given(OutlineShape::Bend); }
			if (!own && turned.shape == OutlineShape::Side) { own = given(OutlineShape::Tee); }
			if (!own && turned.shape == OutlineShape::Middle) { own = given(OutlineShape::Cross); }
			return own ? pictureOnTile(*own, turned.quarters, drawing.width, drawing.height) : drawOutline(drawing, to);
		});
		return picture;
	}
}
