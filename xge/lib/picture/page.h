// page.h
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027
//
// A text laid out as a page: its words in lines no wider than it, its lines
// in pages no taller.

#pragma once

#include "picture/bitmap.h"
#include "picture/color.h"

#include <cstddef>
#include <memory>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

namespace xge
{
	enum class PageAlign { Left, Right, Center, Both };
	inline constexpr std::pair<std::string_view, PageAlign> kPageAligns[]{ { "left", PageAlign::Left }, { "right", PageAlign::Right }, { "center", PageAlign::Center }, { "both", PageAlign::Both } };

	// Where its lines end.
	enum class PageMethod
	{
		First,   // each line takes the words it has room for
		Best     // the breaks that leave the least room over in all of a paragraph's lines
	};
	inline constexpr std::pair<std::string_view, PageMethod> kPageMethods[]{ { "first", PageMethod::First }, { "best", PageMethod::Best } };

	// What some of its words are drawn with.
	struct Ink
	{
		bool operator==(const Ink&) const = default;
		int size{};
		Color color;
		std::string font;   // as textFont names it
	};

	struct PageLook
	{
		PageAlign align{ PageAlign::Left };
		PageMethod method{ PageMethod::First };
		float width{};              // 0: as wide as its longest line
		float height{};             // 0: as tall as all its lines
		float gap{};                // more room between two lines
		float apart{};              // and between two paragraphs
		float rate{};               // letters shown a second; 0: all at once
		std::string sound;          // at each letter shown so
		bool rolls{ false };        // its oldest lines go when it is full, for one page of the rest
		std::vector<Ink> inks;      // the text's own first
		std::string key;            // all of it said in a string, to tell one from another
		void nameIt();              // gives it its key
	};

	// The marks between the words of a page's text: a new paragraph, and one
	// before the number of the ink used from there on.
	inline constexpr char kParagraphMark = '\n';
	inline constexpr char kInkMark = '\x0e';
	std::string inkMark(std::size_t ink);
	// A page's text without its first so many paragraphs.
	std::string withoutFirst(const std::string& text, std::size_t paragraphs);

	// The words of a page where they are drawn.
	struct PageLaid
	{
		struct Bit
		{
			std::string text;
			std::size_t ink{};
			float x{};
			float baseline{};       // from the top of its page
			std::size_t page{};
			bool goesOn{ false };   // the word before it, in another ink
		};
		std::vector<Bit> bits;
		std::vector<std::size_t> letters;   // on each page, its spaces not counted
		float width{};
		float height{};
		std::size_t gone{ 0 };      // paragraphs of one that rolls with no line left
	};

	// Kept: what asks again with the same words gets what was laid out before.
	std::shared_ptr<const PageLaid> layOutPage(const std::string& text, const PageLook& look);

	// One page (the first is 0) drawn `scale` times its size, as far as so many
	// of its letters.
	Bitmap drawPage(const PageLaid& laid, const PageLook& look, std::size_t page, std::size_t letters, float scale);
	// The words on that page, as far as so many of its letters.
	std::string wordsOnPage(const PageLaid& laid, std::size_t page, std::size_t letters);

	// How many letters a text has, its spaces and marks not counted, and how
	// many two begin with alike.
	std::size_t lettersIn(std::string_view text);
	std::size_t lettersAlike(std::string_view one, std::string_view other);
}
