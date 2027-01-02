// light.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#include "play/light.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstddef>
#include <cstdint>

namespace xge
{
	namespace
	{
		std::optional<DarkWay> given;

		// Mixed at half the window's size: a fade shows no difference.
		constexpr int kSmoothCell = 2;

		// The dots come on in this order as it gets lighter.
		constexpr std::array<std::array<int, 4>, 4> kDots{ { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } } };

		std::size_t at(int whole) noexcept { return static_cast<std::size_t>(whole); }

		struct Sheet
		{
			int width{};
			int height{};
			float cell{};
			// Red, green and blue of a cell after each other.
			std::vector<float> light;
		};

		// The cell whose middle is the first at or past that place.
		int cellFrom(float place, float cell, int cells) noexcept
		{
			return static_cast<int>(std::clamp(std::ceil(place / cell - 0.5f), 0.0f, static_cast<float>(cells)));
		}

		// Where its edges cross the middles of each row, in order: it shines
		// from the first to the second, from the third to the fourth.
		void findCrossings(const Glow& glow, const Sheet& sheet, std::vector<std::vector<float>>& crossings)
		{
			crossings.resize(std::max(crossings.size(), at(sheet.height)));
			for (std::vector<float>& row : crossings) { row.clear(); }
			for (const Glow::Edge& edge : glow.edges)
			{
				const Vector2f& upper = edge.from.y < edge.to.y ? edge.from : edge.to;
				const Vector2f& lower = edge.from.y < edge.to.y ? edge.to : edge.from;
				const float slope = lower.y > upper.y ? (lower.x - upper.x) / (lower.y - upper.y) : 0.0f;
				const int last = cellFrom(lower.y, sheet.cell, sheet.height);
				for (int row = cellFrom(upper.y, sheet.cell, sheet.height); row < last; ++row)
				{
					crossings[at(row)].push_back(upper.x + ((static_cast<float>(row) + 0.5f) * sheet.cell - upper.y) * slope);
				}
			}
			for (std::vector<float>& row : crossings) { std::sort(row.begin(), row.end()); }
		}

		void shine(const Glow& glow, const Night& night, Sheet& sheet)
		{
			if (!(glow.reach > 0.0f) || (glow.cut && glow.edges.empty())) { return; }
			static thread_local std::vector<std::vector<float>> crossings;
			if (glow.cut) { findCrossings(glow, sheet, crossings); }

			// From the screen back to the ground, where its reach is round.
			const float area = night.across.x * night.down.y - night.across.y * night.down.x;
			if (std::abs(area) < 0.0001f) { return; }
			const Vector2f toAcross{ night.down.y / area, -night.down.x / area };
			const Vector2f toDown{ -night.across.y / area, night.across.x / area };
			const float highest = glow.reach * std::hypot(night.across.y, night.down.y);
			const float widest = glow.reach * std::hypot(night.across.x, night.down.x);
			const float share = 1.0f / (glow.reach * glow.reach);
			const float red = static_cast<float>(glow.color.r) / 255.0f;
			const float green = static_cast<float>(glow.color.g) / 255.0f;
			const float blue = static_cast<float>(glow.color.b) / 255.0f;
			const int left = cellFrom(glow.middle.x - widest, sheet.cell, sheet.width);
			const int right = cellFrom(glow.middle.x + widest, sheet.cell, sheet.width);

			const auto along = [&](int row, int first, int last)
			{
				const float y = (static_cast<float>(row) + 0.5f) * sheet.cell - glow.middle.y;
				float* to = sheet.light.data() + (at(row) * at(sheet.width) + at(first)) * 3;
				for (int column = first; column < last; ++column, to += 3)
				{
					const float x = (static_cast<float>(column) + 0.5f) * sheet.cell - glow.middle.x;
					const float overGround = x * toAcross.x + y * toAcross.y;
					const float downGround = x * toDown.x + y * toDown.y;
					const float within = std::max(0.0f, 1.0f - (overGround * overGround + downGround * downGround) * share);
					const float here = within * within;
					to[0] += here * red;
					to[1] += here * green;
					to[2] += here * blue;
				}
			};
			const int bottom = cellFrom(glow.middle.y + highest, sheet.cell, sheet.height);
			for (int row = cellFrom(glow.middle.y - highest, sheet.cell, sheet.height); row < bottom; ++row)
			{
				if (!glow.cut)
				{
					along(row, left, right);
					continue;
				}
				const std::vector<float>& here = crossings[at(row)];
				for (std::size_t each = 0; each + 1 < here.size(); each += 2)
				{
					const int first = std::max(left, cellFrom(here[each], sheet.cell, sheet.width));
					const int last = std::min(right, cellFrom(here[each + 1], sheet.cell, sheet.width));
					if (first < last) { along(row, first, last); }
				}
			}
		}

		float inItsWay(float light, const Night& night, int column, int row) noexcept
		{
			if (night.way == DarkWay::Bands)
			{
				const auto bands = static_cast<float>(night.grain.bands);
				return std::round(light * bands) / bands;
			}
			if (night.way == DarkWay::Dither)
			{
				return light > (static_cast<float>(kDots[at(row % 4)][at(column % 4)]) + 0.5f) / 16.0f ? 1.0f : 0.0f;
			}
			return light;
		}
	}

	std::optional<DarkWay> givenDarkWay() noexcept { return given; }
	void giveDarkWay(std::optional<DarkWay> way) noexcept { given = way; }

	int Night::cell() const noexcept
	{
		switch (way)
		{
		case DarkWay::Smooth: return kSmoothCell;
		case DarkWay::Bands: return 1;
		case DarkWay::Dither: return std::max(1, grain.dot);
		case DarkWay::Tiles: return std::max(1, grain.tile);
		}
		return 1;
	}

	void paintNight(const Night& night, Vector2f window, Bitmap& bitmap)
	{
		static thread_local Sheet sheet;
		sheet.cell = static_cast<float>(night.cell());
		sheet.width = std::max(1, static_cast<int>(std::ceil(window.x / sheet.cell)));
		sheet.height = std::max(1, static_cast<int>(std::ceil(window.y / sheet.cell)));
		sheet.light.resize(at(sheet.width) * at(sheet.height) * 3);

		const float dark = std::clamp(night.dark, 0.0f, 1.0f);
		const auto unlit = [&](std::uint8_t tint) { return 1.0f - dark + dark * static_cast<float>(tint) / 255.0f; };
		const float red = unlit(night.color.r);
		const float green = unlit(night.color.g);
		const float blue = unlit(night.color.b);
		for (std::size_t i = 0; i < sheet.light.size(); i += 3)
		{
			sheet.light[i] = red;
			sheet.light[i + 1] = green;
			sheet.light[i + 2] = blue;
		}
		for (const Glow& glow : night.glows) { shine(glow, night, sheet); }

		bitmap.width = sheet.width;
		bitmap.height = sheet.height;
		bitmap.touching.clear();
		bitmap.rgba.resize(at(sheet.width) * at(sheet.height) * 4);
		const float* from = sheet.light.data();
		std::uint8_t* to = bitmap.rgba.data();
		for (int row = 0; row < sheet.height; ++row)
		{
			for (int column = 0; column < sheet.width; ++column, from += 3, to += 4)
			{
				for (int channel = 0; channel < 3; ++channel)
				{
					to[channel] = static_cast<std::uint8_t>(inItsWay(std::min(1.0f, from[channel]), night, column, row) * 255.0f + 0.5f);
				}
				to[3] = 255;
			}
		}
	}
}
