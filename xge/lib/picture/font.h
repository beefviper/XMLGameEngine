// font.h
// XML Game Engine
// author: beefviper
// date: Oct 1, 2026

#pragma once

#include "picture/bitmap.h"
#include "picture/color.h"

#include <array>
#include <string>
#include <string_view>
#include <vector>

namespace xge
{
	// A font the engine carries inside itself, for a game to use with no font
	// file: <font><pixel /></font>, or the smooth one when it says nothing.
	struct EngineFont
	{
		std::string_view name;         // as the engine names it: @smooth, @pixel
		std::string_view file;         // the file it was: tuffy.ttf
		std::string_view bytes;
		std::string_view licenceFile;  // the licence a copy goes with; empty: it needs none
		std::string_view licence;
	};

	// The smooth one, the standard, first.
	const std::array<EngineFont, 2>& engineFonts();

	// The font a text is drawn with (Picture::font): a font file, or one of the
	// engine's by its name; for an empty one the engine's smooth one.
	const std::string& textFont(const std::string& font);

	// A text drawn by the engine (plutovg), so it looks and measures the same
	// in every window and its size is known with none. The bitmap is the box
	// the ink covers, with spaces at either end; '\n' starts a line one line
	// height down. A font file that cannot be opened is said once, and its
	// texts use the smooth font. Throws std::invalid_argument for a size too
	// large (refusePictureSize).
	Bitmap drawText(const std::string& text, int size, const Color& color, const std::string& font);

	// How far a line of a font goes down, and its letters' feet from its top.
	struct LineMeasure
	{
		float ascent{};
		float height{};
	};
	LineMeasure measureLine(int size, const std::string& font);
	// How far along a text with no '\n' takes the next one.
	float measureAcross(const std::string& text, int size, const std::string& font);

	// Texts drawn together on one clear bitmap of that size, each with its
	// left end and its feet where it says.
	struct PlacedText
	{
		std::string text;
		float x{};
		float baseline{};
		float size{};
		Color color;
		std::string font;
	};
	Bitmap drawPlaced(const std::vector<PlacedText>& texts, float width, float height);
}
