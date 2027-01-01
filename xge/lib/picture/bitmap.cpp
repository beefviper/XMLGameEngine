// bitmap.cpp
// XML Game Engine
// author: beefviper
// date: Sept 30, 2026

#include "picture/bitmap.h"

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <mutex>
#include <stdexcept>
#include <string>
#include <utility>

namespace xge
{
	namespace
	{
		void refuseFar(float value, const char* what)
		{
			if (!(value <= static_cast<float>(kLargestPictureSide)))
			{
				throw std::invalid_argument(std::string(what) + " has a coordinate of " + std::to_string(value)
					+ "; a picture is at most " + std::to_string(kLargestPictureSide) + " pixels on a side");
			}
		}

		struct Point
		{
			int x{};
			int y{};
		};

		Point rounded(float x, float y)
		{
			return { static_cast<int>(std::lround(x)), static_cast<int>(std::lround(y)) };
		}

		void stamp(Bitmap& bitmap, int left, int top, int size, const Color& color)
		{
			for (int y = top; y < top + size; ++y)
			{
				for (int x = left; x < left + size; ++x)
				{
					if (x < 0 || y < 0 || x >= bitmap.width || y >= bitmap.height) { continue; }

					const std::size_t at = (static_cast<std::size_t>(y) * static_cast<std::size_t>(bitmap.width) + static_cast<std::size_t>(x)) * 4;
					bitmap.rgba[at + 0] = color.r;
					bitmap.rgba[at + 1] = color.g;
					bitmap.rgba[at + 2] = color.b;
					bitmap.rgba[at + 3] = color.a;
				}
			}
		}
	}

	Bitmap rasterizeRows(const std::vector<std::string>& rows, int scale, const Color& color)
	{
		return rasterizeRows(rows, scale, color, {});
	}

	Bitmap rasterizeRows(const std::vector<std::string>& rows, int scale, const Color& color, const std::map<char, Color>& inks)
	{
		return rasterizeRows(rows, scale, color, inks, {});
	}

	Bitmap rasterizeRows(const std::vector<std::string>& rows, int scale, const Color& color, const std::map<char, Color>& inks, const std::string& solid)
	{
		for (const char character : solid)
		{
			if (character != '*' && !inks.count(character))
			{
				throw std::invalid_argument("<solid char=\"" + std::string(1, character) + "\"> names no character of the bitmap; it has '*'"
					+ (inks.empty() ? std::string{} : " and its <color char>s"));
			}
		}

		if (rows.empty()) { throw std::invalid_argument("a bitmap has no <row>s"); }
		if (scale < 1) { throw std::invalid_argument("a bitmap's <scale> is " + std::to_string(scale) + "; expected 1 or more"); }

		const std::size_t columns = rows.front().size();
		for (std::size_t row = 0; row < rows.size(); ++row)
		{
			const std::string& text = rows[row];
			const std::string name = "row " + std::to_string(row + 1) + " of a bitmap";

			if (text.empty()) { throw std::invalid_argument(name + " is empty"); }
			if (text.size() != columns)
			{
				throw std::invalid_argument(name + " is " + std::to_string(text.size()) + " characters wide, but row 1 is "
					+ std::to_string(columns) + "; every row must be the same width");
			}

			for (std::size_t column = 0; column < text.size(); ++column)
			{
				if (text[column] != '.' && text[column] != '*' && !inks.count(text[column]))
				{
					std::string others;
					for (const auto& [ink, unused] : inks) { others += std::string(", '") + ink + "'"; }
					throw std::invalid_argument(name + " has '" + std::string(1, text[column]) + "' as character " + std::to_string(column + 1)
						+ "; use '.' for a clear pixel and '*' for a solid one" + (others.empty() ? std::string{} : " (or one of the colored" + others.substr(1) + ")"));
				}
			}
		}

		refusePictureSize(static_cast<double>(columns) * scale, static_cast<double>(rows.size()) * scale, "a bitmap");
		Bitmap bitmap;
		bitmap.width = static_cast<int>(columns) * scale;
		bitmap.height = static_cast<int>(rows.size()) * scale;
		bitmap.rgba.assign(static_cast<std::size_t>(bitmap.width) * static_cast<std::size_t>(bitmap.height) * 4, 0);

		for (std::size_t row = 0; row < rows.size(); ++row)
		{
			for (std::size_t column = 0; column < columns; ++column)
			{
				const char character = rows[row][column];
				if (character == '*')
				{
					stamp(bitmap, static_cast<int>(column) * scale, static_cast<int>(row) * scale, scale, color);
				}
				else if (const auto ink = inks.find(character); ink != inks.end())
				{
					stamp(bitmap, static_cast<int>(column) * scale, static_cast<int>(row) * scale, scale, ink->second);
				}
			}
		}

		if (!solid.empty())
		{
			bitmap.touching.assign(static_cast<std::size_t>(bitmap.width) * static_cast<std::size_t>(bitmap.height), 0);
			for (int y = 0; y < bitmap.height; ++y)
			{
				for (int x = 0; x < bitmap.width; ++x)
				{
					const char character = rows[static_cast<std::size_t>(y / scale)][static_cast<std::size_t>(x / scale)];
					if (solid.find(character) != std::string::npos)
					{
						bitmap.touching[static_cast<std::size_t>(y) * static_cast<std::size_t>(bitmap.width) + static_cast<std::size_t>(x)] = 1;
					}
				}
			}
		}

		return bitmap;
	}

	void refusePictureSize(double width, double height, const std::string& what)
	{
		if (width > kLargestPictureSide || height > kLargestPictureSide)
		{
			throw std::invalid_argument(what + " would be " + std::to_string(static_cast<long long>(width)) + " by "
				+ std::to_string(static_cast<long long>(height)) + " pixels; at most " + std::to_string(kLargestPictureSide) + " on a side");
		}
	}

	Bitmap rasterizeLines(const std::vector<LineSegment>& lines, int minWidth, int minHeight)
	{
		Bitmap bitmap;
		rasterizeLines(bitmap, lines, minWidth, minHeight);
		return bitmap;
	}

	void rasterizeLines(Bitmap& bitmap, std::span<const LineSegment> lines, int minWidth, int minHeight)
	{
		bitmap.width = 0;
		bitmap.height = 0;
		bitmap.rgba.clear();
		bitmap.touching.clear();
		if (lines.empty()) { return; }

		int right = 0;
		int bottom = 0;

		for (const LineSegment& line : lines)
		{
			if (line.x1 < 0 || line.y1 < 0 || line.x2 < 0 || line.y2 < 0)
			{
				throw std::invalid_argument("a line has a negative coordinate; a sprite's lines are measured from its top left corner");
			}
			for (const float value : { line.x1, line.y1, line.x2, line.y2 }) { refuseFar(value, "a line"); }
			refusePictureSize(line.thickness, line.thickness, "a line's thickness");

			const int thickness = std::max(line.thickness, 1);
			for (const Point end : { rounded(line.x1, line.y1), rounded(line.x2, line.y2) })
			{
				right = std::max(right, end.x + thickness);
				bottom = std::max(bottom, end.y + thickness);
			}
		}

		bitmap.width = std::max(right, minWidth);
		bitmap.height = std::max(bottom, minHeight);
		refusePictureSize(bitmap.width, bitmap.height, "a picture of lines");
		bitmap.rgba.assign(static_cast<std::size_t>(bitmap.width) * static_cast<std::size_t>(bitmap.height) * 4, 0);

		for (const LineSegment& line : lines)
		{
			const int thickness = std::max(line.thickness, 1);
			const Point from = rounded(line.x1, line.y1);
			const Point to = rounded(line.x2, line.y2);

			// A thick line is every pixel whose middle is within half its
			// thickness of it: a bar of that width at any angle, with round
			// ends, in the square a stamp of its thickness at each end would
			// cover (so it sits where a line of squares did). The same shape
			// turned is the same shape, so what a turning thing touches with
			// does not change as it turns.
			if (thickness > 1)
			{
				const float half = static_cast<float>(thickness) / 2.0f;
				const float ax = static_cast<float>(from.x) + half;
				const float ay = static_cast<float>(from.y) + half;
				const float bx = static_cast<float>(to.x) + half;
				const float by = static_cast<float>(to.y) + half;
				const float lengthSquared = (bx - ax) * (bx - ax) + (by - ay) * (by - ay);
				const int fromX = std::max(0, std::min(from.x, to.x));
				const int fromY = std::max(0, std::min(from.y, to.y));
				const int toX = std::min(bitmap.width, std::max(from.x, to.x) + thickness);
				const int toY = std::min(bitmap.height, std::max(from.y, to.y) + thickness);
				// Of each row, only as far to both sides of the line as its
				// thickness reaches, and a pixel to spare.
				const float across = by != ay ? (bx - ax) / (by - ay) : 0.0f;
				const float reach = by != ay ? half * std::sqrt(lengthSquared) / std::abs(by - ay) + 1.5f : 0.0f;
				for (int y = fromY; y < toY; ++y)
				{
					const float middle = ax + (static_cast<float>(y) + 0.5f - ay) * across;
					const int first = by != ay ? static_cast<int>(std::clamp(middle - reach, static_cast<float>(fromX), static_cast<float>(toX))) : fromX;
					const int last = by != ay ? static_cast<int>(std::clamp(middle + reach, static_cast<float>(fromX), static_cast<float>(toX))) : toX;
					for (int x = first; x < last; ++x)
					{
						const float px = static_cast<float>(x) + 0.5f;
						const float py = static_cast<float>(y) + 0.5f;
						const float share = lengthSquared > 0.0f ? std::clamp(((px - ax) * (bx - ax) + (py - ay) * (by - ay)) / lengthSquared, 0.0f, 1.0f) : 0.0f;
						const float dx = px - (ax + (bx - ax) * share);
						const float dy = py - (ay + (by - ay) * share);
						if (dx * dx + dy * dy <= half * half) { stamp(bitmap, x, y, 1, line.color); }
					}
				}
				continue;
			}

			// Bresenham: every pixel from one end to the other, with no gaps.
			const int dx = std::abs(to.x - from.x);
			const int dy = -std::abs(to.y - from.y);
			const int stepX = from.x < to.x ? 1 : -1;
			const int stepY = from.y < to.y ? 1 : -1;
			int error = dx + dy;
			int x = from.x;
			int y = from.y;

			while (true)
			{
				stamp(bitmap, x, y, thickness, line.color);

				if (x == to.x && y == to.y) { break; }

				const int doubled = 2 * error;
				if (doubled >= dy) { error += dy; x += stepX; }
				if (doubled <= dx) { error += dx; y += stepY; }
			}
		}
	}

	Bitmap rasterizePolygons(const std::vector<FilledPolygon>& polygons)
	{
		Bitmap bitmap;
		rasterizePolygons(bitmap, polygons);
		return bitmap;
	}

	void rasterizePolygons(Bitmap& bitmap, std::span<const FilledPolygon> polygons)
	{
		bitmap.width = 0;
		bitmap.height = 0;
		bitmap.rgba.clear();
		bitmap.touching.clear();
		if (polygons.empty()) { return; }

		float right = 0.0f;
		float bottom = 0.0f;
		for (const FilledPolygon& polygon : polygons)
		{
			if (polygon.points.size() < 3) { throw std::invalid_argument("a polygon has fewer than three points"); }
			for (const auto& [x, y] : polygon.points)
			{
				if (x < 0.0f || y < 0.0f)
				{
					throw std::invalid_argument("a polygon has a negative coordinate; a sprite's points are measured from its top left corner");
				}
				refuseFar(x, "a polygon");
				refuseFar(y, "a polygon");
				right = std::max(right, x);
				bottom = std::max(bottom, y);
			}
		}

		bitmap.width = static_cast<int>(std::ceil(right));
		bitmap.height = static_cast<int>(std::ceil(bottom));
		bitmap.rgba.assign(static_cast<std::size_t>(bitmap.width) * static_cast<std::size_t>(bitmap.height) * 4, 0);

		// Row by row: where the row's middle crosses each edge, sorted; the
		// pixels whose middles lie between the first and second crossing, the
		// third and fourth, and so on, are inside.
		std::vector<float> crossings;
		for (const FilledPolygon& polygon : polygons)
		{
			const std::size_t corners = polygon.points.size();
			for (int y = 0; y < bitmap.height; ++y)
			{
				const float middle = static_cast<float>(y) + 0.5f;
				crossings.clear();
				for (std::size_t i = 0; i < corners; ++i)
				{
					const auto& [ax, ay] = polygon.points[i];
					const auto& [bx, by] = polygon.points[(i + 1) % corners];
					// Half open, so a corner on the row is counted once.
					if ((ay <= middle) == (by <= middle)) { continue; }
					crossings.push_back(ax + (middle - ay) * (bx - ax) / (by - ay));
				}
				std::sort(crossings.begin(), crossings.end());
				for (std::size_t i = 0; i + 1 < crossings.size(); i += 2)
				{
					const int from = std::max(0, static_cast<int>(std::ceil(crossings[i] - 0.5f)));
					const int to = std::min(bitmap.width - 1, static_cast<int>(std::ceil(crossings[i + 1] - 0.5f)) - 1);
					for (int x = from; x <= to; ++x) { stamp(bitmap, x, y, 1, polygon.color); }
				}
			}
		}
	}

	int wholeDegrees(float degrees) noexcept
	{
		long whole = std::lround(degrees) % 360;
		if (whole < 0) { whole += 360; }
		return static_cast<int>(whole);
	}

	Bitmap flipBitmap(const Bitmap& picture, bool horizontal, bool vertical)
	{
		Bitmap flipped;
		flipped.width = picture.width;
		flipped.height = picture.height;
		flipped.rgba.resize(picture.rgba.size());

		for (int y = 0; y < picture.height; ++y)
		{
			const int fromY = vertical ? picture.height - 1 - y : y;
			for (int x = 0; x < picture.width; ++x)
			{
				const int fromX = horizontal ? picture.width - 1 - x : x;
				const std::size_t to = (static_cast<std::size_t>(y) * static_cast<std::size_t>(picture.width) + static_cast<std::size_t>(x)) * 4;
				const std::size_t from = (static_cast<std::size_t>(fromY) * static_cast<std::size_t>(picture.width) + static_cast<std::size_t>(fromX)) * 4;
				for (std::size_t channel = 0; channel < 4; ++channel)
				{
					flipped.rgba[to + channel] = picture.rgba[from + channel];
				}
				if (!picture.touching.empty())
				{
					if (flipped.touching.empty()) { flipped.touching.assign(picture.touching.size(), 0); }
					flipped.touching[to / 4] = picture.touching[from / 4];
				}
			}
		}

		return flipped;
	}

	namespace
	{
		// The side of the square a picture turns in.
		int turningSide(const Bitmap& picture)
		{
			return std::max({ static_cast<int>(std::ceil(std::hypot(static_cast<float>(picture.width), static_cast<float>(picture.height)))), picture.width, picture.height });
		}

		struct Turn
		{
			float cosine{};
			float sine{};
		};

		Turn turnOf(int degrees) noexcept
		{
			const float pi = 3.14159265358979323846f;
			const float angle = 2.0f * pi * static_cast<float>(degrees) / 360.0f;
			// 90, 180 and 270 degrees should be exact, not a hair off.
			return { degrees == 90 || degrees == 270 ? 0.0f : std::cos(angle), degrees == 0 || degrees == 180 ? 0.0f : std::sin(angle) };
		}

		// The pixel of a picture that lies under the middle of a pixel of the
		// square it is turned in: turned back the other way (a clockwise turn
		// on a screen, where y grows downward). The small amount keeps a pixel
		// that lands exactly on an edge from tipping the wrong way through
		// rounding.
		Point under(const Bitmap& picture, const Turn& turn, int side, int x, int y) noexcept
		{
			const float middle = static_cast<float>(side) / 2.0f;
			const float dx = static_cast<float>(x) + 0.5f - middle;
			const float dy = static_cast<float>(y) + 0.5f - middle;
			return { static_cast<int>(std::floor(dx * turn.cosine + dy * turn.sine + static_cast<float>(picture.width) / 2.0f + 0.0001f)),
				static_cast<int>(std::floor(-dx * turn.sine + dy * turn.cosine + static_cast<float>(picture.height) / 2.0f + 0.0001f)) };
		}
	}

	Bitmap turnBitmap(const Bitmap& picture, float degrees)
	{
		if (picture.width < 1 || picture.height < 1) { return Bitmap{}; }

		const int side = turningSide(picture);
		const Turn turn = turnOf(wholeDegrees(degrees));

		Bitmap turned;
		turned.width = side;
		turned.height = side;
		turned.rgba.assign(static_cast<std::size_t>(side) * static_cast<std::size_t>(side) * 4, 0);

		for (int y = 0; y < side; ++y)
		{
			for (int x = 0; x < side; ++x)
			{
				const auto [sx, sy] = under(picture, turn, side, x, y);
				if (!picture.solidAt(sx, sy)) { continue; }

				const std::size_t from = (static_cast<std::size_t>(sy) * static_cast<std::size_t>(picture.width) + static_cast<std::size_t>(sx)) * 4;
				const std::size_t to = (static_cast<std::size_t>(y) * static_cast<std::size_t>(side) + static_cast<std::size_t>(x)) * 4;
				for (std::size_t k = 0; k < 4; ++k) { turned.rgba[to + k] = picture.rgba[from + k]; }
				if (!picture.touching.empty())
				{
					if (turned.touching.empty()) { turned.touching.assign(static_cast<std::size_t>(side) * static_cast<std::size_t>(side), 0); }
					turned.touching[to / 4] = picture.touching[from / 4];
				}
			}
		}

		return turned;
	}

	std::pair<float, float> middleOfLines(const std::vector<LineSegment>& lines) noexcept
	{
		if (lines.empty()) { return {}; }
		float left = lines.front().x1;
		float right = left;
		float top = lines.front().y1;
		float bottom = top;
		for (const LineSegment& line : lines)
		{
			for (const float x : { line.x1, line.x2 }) { left = std::min(left, x); right = std::max(right, x); }
			for (const float y : { line.y1, line.y2 }) { top = std::min(top, y); bottom = std::max(bottom, y); }
		}
		return { (left + right) / 2.0f, (top + bottom) / 2.0f };
	}

	namespace
	{
		// The lines turned about the middle of the box their ends lie in, as
		// they lie in the square of `side` every heading comes out as.
		struct LinesTurned
		{
			int side{};
			std::vector<LineSegment> lines;
		};

		LinesTurned turnLines(const std::vector<LineSegment>& lines, float degrees)
		{
			int thickest = 1;

			for (const LineSegment& line : lines)
			{
				if (line.x1 < 0 || line.y1 < 0 || line.x2 < 0 || line.y2 < 0)
				{
					throw std::invalid_argument("a line has a negative coordinate; a sprite's lines are measured from its top left corner");
				}

				thickest = std::max(thickest, line.thickness);
			}

			const auto [middleX, middleY] = middleOfLines(lines);

			// The furthest any end lies from the middle is how far the drawing can
			// reach at any heading, and half its thickness more on either side.
			float reach = 0.0f;
			for (const LineSegment& line : lines)
			{
				reach = std::max(reach, std::hypot(line.x1 - middleX, line.y1 - middleY));
				reach = std::max(reach, std::hypot(line.x2 - middleX, line.y2 - middleY));
			}

			const int half = static_cast<int>(std::ceil(reach)) + thickest;
			const int side = 2 * half + 1;
			const float pi = 3.14159265358979323846f;

			const float angle = 2.0f * pi * static_cast<float>(wholeDegrees(degrees)) / 360.0f;
			const float c = std::cos(angle);
			const float s = std::sin(angle);

			// A clockwise turn on a screen, where y grows downward.
			const auto place = [&, acrossMiddle = middleX, downMiddle = middleY](float x, float y)
			{
				const float dx = x - acrossMiddle;
				const float dy = y - downMiddle;
				return std::pair<float, float>{ static_cast<float>(half) + dx * c - dy * s, static_cast<float>(half) + dx * s + dy * c };
			};

			std::vector<LineSegment> turnedLines = lines;
			for (LineSegment& line : turnedLines)
			{
				// Its stamps are put by their top left corner: the line itself goes through where it is placed.
				const auto corner = static_cast<float>((std::max(line.thickness, 1) - 1) / 2);
				const auto from = place(line.x1, line.y1);
				const auto to = place(line.x2, line.y2);
				line.x1 = from.first - corner;
				line.y1 = from.second - corner;
				line.x2 = to.first - corner;
				line.y2 = to.second - corner;
			}

			return { side, std::move(turnedLines) };
		}
	}

	Bitmap rasterizeTurned(const std::vector<LineSegment>& lines, float degrees)
	{
		if (lines.empty()) { return Bitmap{}; }
		const LinesTurned turned = turnLines(lines, degrees);
		return rasterizeLines(turned.lines, turned.side, turned.side);
	}

	// As rasterizeLines draws it: a thick one the pixels whose middles are
	// within half its thickness, a thin one a pixel for each step of its
	// longer way.
	bool TurnedDrawing::Line::touchesAt(int x, int y) const noexcept
	{
		if (!drawn || x < std::min(fromX, toX) || y < std::min(fromY, toY) || x >= std::max(fromX, toX) + thickness || y >= std::max(fromY, toY) + thickness) { return false; }
		if (thickness > 1)
		{
			const float half = static_cast<float>(thickness) / 2.0f;
			const float ax = static_cast<float>(fromX) + half;
			const float ay = static_cast<float>(fromY) + half;
			const float bx = static_cast<float>(toX) + half;
			const float by = static_cast<float>(toY) + half;
			const float lengthSquared = (bx - ax) * (bx - ax) + (by - ay) * (by - ay);
			const float px = static_cast<float>(x) + 0.5f;
			const float py = static_cast<float>(y) + 0.5f;
			const float share = lengthSquared > 0.0f ? std::clamp(((px - ax) * (bx - ax) + (py - ay) * (by - ay)) / lengthSquared, 0.0f, 1.0f) : 0.0f;
			const float dx = px - (ax + (bx - ax) * share);
			const float dy = py - (ay + (by - ay) * share);
			return dx * dx + dy * dy <= half * half;
		}

		const int across = std::abs(toX - fromX);
		const int down = std::abs(toY - fromY);
		const int goneAcross = std::abs(x - fromX);
		const int goneDown = std::abs(y - fromY);
		if (across >= down) { return across == 0 || goneDown == (2 * down * goneAcross + across) / (2 * across); }
		return goneAcross == (2 * across * goneDown + down) / (2 * down);
	}

	bool TurnedDrawing::touchesAt(int x, int y) const noexcept
	{
		if (x < 0 || y < 0 || x >= side || y >= side) { return false; }
		if (turned) { return std::any_of(turned->lines.begin(), turned->lines.end(), [&](const Line& line) { return line.touchesAt(x, y); }); }
		if (!picture) { return false; }
		const auto [sx, sy] = under(*picture, { cosine, sine }, side, x, y);
		return picture->touchesAt(sx, sy);
	}

	std::mutex& Turnable::turning()
	{
		static std::mutex one;
		return one;
	}

	TurnedDrawing Turnable::lookedUp(int degrees) const
	{
		TurnedDrawing found;
		if (lines.empty())
		{
			if (!picture || picture->width < 1 || picture->height < 1) { return found; }
			const Turn turn = turnOf(degrees);
			found.picture = picture.get();
			found.cosine = turn.cosine;
			found.sine = turn.sine;
			found.side = turningSide(*picture);
			return found;
		}

		const std::lock_guard<std::mutex> hold(turning());
		TurnedDrawing::Lines& known = turnedLines[degrees];
		if (known.lines.empty())
		{
			const LinesTurned turned = turnLines(lines, static_cast<float>(degrees));
			known.side = turned.side;
			for (const LineSegment& line : turned.lines)
			{
				const Point from = rounded(line.x1, line.y1);
				const Point to = rounded(line.x2, line.y2);
				known.lines.push_back({ from.x, from.y, to.x, to.y, std::max(line.thickness, 1), line.color.a != 0 });
			}
		}
		found.turned = &known;
		found.side = known.side;
		return found;
	}
}
