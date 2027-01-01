// bitmap.h
// XML Game Engine
// author: beefviper
// date: Sept 30, 2026

#pragma once

#include "picture/color.h"

#include <cstdint>
#include <memory>
#include <mutex>
#include <span>
#include <string>
#include <map>
#include <utility>
#include <vector>

namespace xge
{
	class Resources;

	// A picture the engine draws itself, pixel by pixel, with no window or
	// graphics library involved: what a sprite made of <line>s is turned into
	// when the game loads. The backends upload `rgba` as a texture, and a
	// collision of type "pixel" looks at the same pixels, so what is drawn is
	// exactly what is tested. A pixel nothing was drawn on is fully transparent.
	struct Bitmap
	{
		int width{};
		int height{};

		// width * height pixels, row by row from the top left, four bytes each:
		// red, green, blue, alpha.
		std::vector<std::uint8_t> rgba;

		// Which of the drawn pixels a collision of type pixel touches with,
		// one to a pixel, row by row (1: it touches): only the characters a
		// <solid char> names, of a bitmap's rows. Empty: every drawn pixel.
		std::vector<std::uint8_t> touching;

		// Whether something was drawn on this pixel. Outside the bitmap is empty.
		bool solidAt(int x, int y) const noexcept
		{
			if (x < 0 || y < 0 || x >= width || y >= height) { return false; }
			return rgba[(static_cast<std::size_t>(y) * static_cast<std::size_t>(width) + static_cast<std::size_t>(x)) * 4 + 3] != 0;
		}

		// Whether a pixel collision touches with this pixel: drawn on, and
		// among those `touching` names.
		bool touchesAt(int x, int y) const noexcept
		{
			if (!solidAt(x, y)) { return false; }
			return touching.empty() || touching[static_cast<std::size_t>(y) * static_cast<std::size_t>(width) + static_cast<std::size_t>(x)] != 0;
		}
	};

	// A picture held by a game's Resources (engine/resources.h), as an object
	// holds it: one pointer to where the Resources keep it, read as the
	// Bitmap itself (`*id`, `id->width`), the same id for every object that
	// shows that picture. The default is none. An id is never given to
	// another picture while the game is loaded; one object's own picture (a
	// holed one, a tether's line) reads as empty once it is released.
	class PictureId
	{
	public:
		PictureId() = default;

		explicit operator bool() const noexcept { return held != nullptr; }
		const Bitmap* get() const noexcept { return held ? held->bitmap.get() : nullptr; }
		// Reading one that is none is a mistake, as with any pointer; they
		// do not go through get(), whose nullptr a Release build of GCC
		// would follow into every read (-Wnull-dereference).
		const Bitmap& operator*() const noexcept { return *held->bitmap; }
		const Bitmap* operator->() const noexcept { return held->bitmap.get(); }
		// Its number in the Resources (1 up; 0 for none), what a window
		// keeps a texture by.
		std::uint32_t index() const noexcept { return held ? held->index : 0; }
		// How many times one object's own picture has been drawn again in
		// place (Resources::redraw): a window's texture of it made at
		// another is stale. Always 0 for a shared picture.
		std::uint32_t version() const noexcept { return held ? held->version : 0; }

		friend bool operator==(PictureId a, PictureId b) noexcept { return a.held == b.held; }
		friend bool operator<(PictureId a, PictureId b) noexcept { return a.index() < b.index(); }

	private:
		friend class Resources;
		struct Held
		{
			std::shared_ptr<const Bitmap> bitmap;
			std::uint32_t index{};
			std::uint32_t version{};
		};
		explicit PictureId(const Held* kept) noexcept : held(kept) {}
		const Held* held{ nullptr };
	};

	// One straight line to draw, in pixels from the top left of the sprite.
	struct LineSegment
	{
		float x1{};
		float y1{};
		float x2{};
		float y2{};
		Color color;

		// How many pixels wide, at least 1. A line is drawn by stamping a
		// square of this size along it, so from 2 up no two lines can cross
		// without sharing a pixel (a one-pixel line can slip between the
		// pixels of another at a slant, which matters to a pixel collision).
		int thickness{ 1 };
	};

	// The largest side of any picture the engine makes, far beyond any screen.
	// refusePictureSize throws std::invalid_argument for a larger one, before
	// anything is allocated: a damaged size of 1e9 would ask for gigabytes.
	constexpr int kLargestPictureSide = 4096;
	void refusePictureSize(double width, double height, const std::string& what);

	// Draws the lines, in the order given (a later one covers an earlier one
	// where they meet), onto a transparent bitmap just large enough to hold
	// them: it reaches the right-most and bottom-most point plus the
	// thickness, and begins at 0, 0, so a sprite's own top left is where its
	// lines' coordinates are measured from. Endpoints are rounded to whole
	// pixels. Returns an empty bitmap for no lines. Coordinates must not be
	// negative (std::invalid_argument). minWidth and minHeight make it at
	// least that big (the lines stay where they are, the rest is transparent).
	Bitmap rasterizeLines(const std::vector<LineSegment>& lines, int minWidth = 0, int minHeight = 0);
	// The same drawn into `bitmap`, in the room it has.
	void rasterizeLines(Bitmap& bitmap, std::span<const LineSegment> lines, int minWidth = 0, int minHeight = 0);

	// One filled shape to draw: its corners in order, in pixels from the top
	// left of the sprite, the last joined back to the first.
	struct FilledPolygon
	{
		std::vector<std::pair<float, float>> points;
		Color color;
	};

	// Draws the shapes, in the order given (a later one covers an earlier
	// one), onto a transparent bitmap reaching the right-most and bottom-most
	// corner: every pixel whose middle lies inside a shape (even-odd, so a
	// shape that crosses itself leaves its overlap clear) takes its colour.
	// Coordinates must not be negative, and each shape needs three corners
	// (std::invalid_argument). Returns an empty bitmap for no shapes.
	Bitmap rasterizePolygons(const std::vector<FilledPolygon>& polygons);
	// The same drawn into `bitmap`, in the room it has.
	void rasterizePolygons(Bitmap& bitmap, std::span<const FilledPolygon> polygons);

	// A picture written as rows of text, one character to a pixel: '.' is a
	// clear (transparent) pixel and '*' a solid one, drawn in `color`. Every
	// character becomes a `scale` by `scale` block of real pixels, so a handful
	// of characters makes a chunky sprite. The bitmap is as wide as the rows and
	// as tall as there are rows, times scale; rows are measured from the top
	// left, as a sprite of lines is. Throws std::invalid_argument, saying which
	// row, for no rows, a row with nothing in it, rows of different lengths, a
	// character other than '.' and '*', or a scale under 1.
	Bitmap rasterizeRows(const std::vector<std::string>& rows, int scale, const Color& color);

	// The same, with more colors than one: a character `inks` has a color for
	// (a bitmap's <color char="w">) is a solid pixel of that color, so a
	// cat's eyes are green on its orange face. '.' is still clear and '*' still
	// `color`; any character neither of those nor in `inks` is the error.
	Bitmap rasterizeRows(const std::vector<std::string>& rows, int scale, const Color& color, const std::map<char, Color>& inks);

	// The same, touching (Bitmap::touching) only with the pixels of the
	// characters in `solid`; empty, with all of them. A character of `solid`
	// that is neither '*' nor in `inks` is the error.
	Bitmap rasterizeRows(const std::vector<std::string>& rows, int scale, const Color& color, const std::map<char, Color>& inks, const std::string& solid);

	// The picture mirrored: left for right (horizontal), top for bottom
	// (vertical), or both. The same size, each pixel exactly as it was, only
	// moved, so a flipped picture is as sharp as the original and a pixel
	// collision tests the flipped pixels.
	Bitmap flipBitmap(const Bitmap& picture, bool horizontal, bool vertical);

	// A turned drawing is made when it is wanted, at a whole number of degrees
	// from 0 up to (not including) 360, clockwise: 0 is the drawing as written
	// (its "up"), 90 has it turned a quarter of the way round, and so on. Any
	// number of degrees is taken round to the nearest whole one and wrapped
	// into that range (wholeDegrees). See Turnable.
	int wholeDegrees(float degrees) noexcept;

	// The drawing of lines turned about the middle of the box its line ends lie
	// in. Every heading comes out the same square size, big enough for the
	// drawing at any heading, with the middle of the drawing at the middle of
	// the square, so an object that turns stays where it is and keeps its
	// size. Returns an empty bitmap for no lines, and throws
	// std::invalid_argument for a negative coordinate as rasterizeLines does.
	Bitmap rasterizeTurned(const std::vector<LineSegment>& lines, float degrees);

	// The point the lines are turned about.
	std::pair<float, float> middleOfLines(const std::vector<LineSegment>& lines) noexcept;

	// A finished picture turned the same way. Each pixel of the result takes
	// the colour of the one pixel of the original that lies under it (no
	// blending), so chunky pixel art stays chunky and what is drawn is exactly
	// what a pixel collision tests. The result is the one square size for
	// every heading, with the middle of the picture at the middle of the
	// square. Returns an empty bitmap for an empty picture.
	Bitmap turnBitmap(const Bitmap& picture, float degrees);

	// A drawing as it is at one heading, with no picture made of it: each
	// point is looked up in the drawing as it was written. It answers for
	// exactly the pixels Turnable::at would draw. Good while its Turnable is.
	class TurnedDrawing
	{
	public:
		// Whether a pixel collision touches with this pixel of the square the
		// drawing turns in.
		bool touchesAt(int x, int y) const noexcept;

	private:
		friend struct Turnable;
		// A line as it lies in the square: the pixels its ends are stamped
		// from, and the bar between their middles.
		struct Line
		{
			int fromX{};
			int fromY{};
			int toX{};
			int toY{};
			int thickness{ 1 };
			bool drawn{ true };   // its colour is not a clear one
			bool touchesAt(int x, int y) const noexcept;
		};
		struct Lines
		{
			int side{};
			std::vector<Line> lines;
		};

		const Bitmap* picture{ nullptr };
		const Lines* turned{ nullptr };
		float cosine{ 1.0f };
		float sine{};
		int side{};
	};

	// What an object that turns is drawn from, kept once and shared by every
	// object made from one definition: either a drawing of lines or a picture.
	// An object keeps just this and the heading it shows, in whole degrees.
	struct Turnable
	{
		std::vector<LineSegment> lines;
		PictureId picture;

		// Held while either map below is read or added to: a turnable is
		// shared by copies of the game a computer tries moves on, each on
		// its own thread.
		static std::mutex& turning();

		// Where its turned drawings are kept, and the key of the drawing
		// they are turned from (everything that decides its pixels).
		Resources* resources{ nullptr };
		std::string key;
		// Which of them it has asked for, so a turn does not spell the key
		// again.
		mutable std::map<int, PictureId> asked;

		// The drawing's lines at each heading it has been touched with at.
		mutable std::map<int, TurnedDrawing::Lines> turnedLines;

		// A picture of the drawing at a whole number of degrees, as at()
		// draws it: made once by the game's Resources for every object that
		// turns this drawing (engine/resources.cpp). At 0 it is the size of
		// the thing; at the rest, only what the engine draws itself needs it
		// (Window::pictureOf): a graphics card turns the one picture.
		PictureId turned(int degrees) const;

		// The same with no picture made, for touches.
		TurnedDrawing lookedUp(int degrees) const;

		// The drawing at the heading: the lines turned if there are lines,
		// otherwise the picture turned.
		Bitmap at(float degrees) const
		{
			return lines.empty() ? turnBitmap(*picture, degrees) : rasterizeTurned(lines, degrees);
		}
	};
}
