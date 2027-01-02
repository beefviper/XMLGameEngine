// test_page.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027
//
// Catch2 tests for a text set as a page: where its lines and its pages end, by
// each way to end them, and what a game file cannot say of one.

#include "played.h"
#include "picture/font.h"
#include "picture/page.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <string>
#include <vector>

using namespace xge;
using namespace played;
using Catch::Approx;
using Catch::Matchers::ContainsSubstring;

namespace
{
	// The engine's square letters at size 8, so many to a line.
	PageLook squareLook(int letters, PageMethod method = PageMethod::First, PageAlign align = PageAlign::Left)
	{
		PageLook look;
		look.align = align;
		look.method = method;
		look.width = static_cast<float>(letters * 8);
		look.inks = { { 8, Color{}, "@pixel" } };
		look.key = std::to_string(letters) + (method == PageMethod::Best ? "best" : "first") + std::to_string(static_cast<int>(align));
		return look;
	}

	// The lines of a page, from the top.
	std::vector<std::string> linesOf(const PageLaid& laid)
	{
		std::vector<std::string> lines;
		float baseline = -1.0f;
		for (const PageLaid::Bit& bit : laid.bits)
		{
			if (bit.baseline > baseline) { lines.emplace_back(); }
			baseline = bit.baseline;
			lines.back() += (lines.back().empty() ? "" : " ") + bit.text;
		}
		return lines;
	}

	std::string pageObject(const std::string& text) { return "<object name=\"note\"><sprite><text>" + text + "<size>8</size></text></sprite><position><x>0</x><y>0</y></position></object>"; }
}

TEST_CASE("a page's lines end where the next word has no room, or where the least is left over", "[page]")
{
	const std::string words = "aaa bb cc ddddd";
	CHECK(linesOf(*layOutPage(words, squareLook(6))) == std::vector<std::string>{ "aaa bb", "cc", "ddddd" });
	CHECK(linesOf(*layOutPage(words, squareLook(6, PageMethod::Best))) == std::vector<std::string>{ "aaa", "bb cc", "ddddd" });
}

TEST_CASE("a word wider than its page is cut, and spaces side by side are one", "[page]")
{
	CHECK(linesOf(*layOutPage("a  lighthouse b", squareLook(5))) == std::vector<std::string>{ "a", "light", "house", "b" });
}

TEST_CASE("a page's lines stand at either side, in the middle or at both sides", "[page]")
{
	const std::string words = "aa b cc dd";   // aa b cc, and dd
	const auto at = [&](PageAlign align, std::size_t bit) { return layOutPage(words, squareLook(9, PageMethod::First, align))->bits.at(bit).x; };
	CHECK(at(PageAlign::Left, 2) == Approx(40));
	CHECK(at(PageAlign::Right, 2) == Approx(56));
	CHECK(at(PageAlign::Center, 2) == Approx(48));
	CHECK(at(PageAlign::Both, 0) == Approx(0));
	CHECK(at(PageAlign::Both, 1) == Approx(32));
	CHECK(at(PageAlign::Both, 2) == Approx(56));
	CHECK(at(PageAlign::Both, 3) == Approx(0));   // the last line is not stretched
}

TEST_CASE("lines past a page's height go on the next, and two paragraphs are apart", "[page]")
{
	PageLook look = squareLook(6);
	look.height = 20.0f;
	look.apart = 4.0f;
	look.key += "tall";
	const auto laid = layOutPage("aaaa\nbbbb\ncccc", look);
	REQUIRE(laid->letters == std::vector<std::size_t>{ 8, 4 });
	CHECK(laid->bits[0].baseline == Approx(8));
	CHECK(laid->bits[1].baseline == Approx(20));
	CHECK(laid->bits[2].baseline == Approx(8));   // nothing over the first line of a page
	CHECK(wordsOnPage(*laid, 0, 6) == "aaaa bb");
	CHECK(wordsOnPage(*laid, 1, 99) == "cccc");
}

TEST_CASE("a page with no width is as wide as its longest line, one with two styles as high as the larger", "[page]")
{
	PageLook look = squareLook(0);
	look.inks.push_back({ 16, Color{}, "@pixel" });
	look.key += "two";
	const auto laid = layOutPage("aa " + inkMark(1) + "b" + inkMark(0) + "!", look);
	CHECK(laid->width == Approx(8 * 3 + 16 + 8));
	CHECK(laid->height == Approx(16));
	REQUIRE(laid->bits.size() == 3);
	CHECK(laid->bits[2].goesOn);
	CHECK(wordsOnPage(*laid, 0, 99) == "aa b!");
}

TEST_CASE("what a text cannot say of a page stops the load", "[page]")
{
	const auto loading = [](const std::string& text, const std::string& onSpace = "") { return [=]
	{
		const Scratch file(pageObject(text), onSpace);
		const Game game(file.path);
	}; };
	CHECK_NOTHROW(loading("<page><width>100</width></page><content>A note.</content>", "<read object=\"note\" />")());
	CHECK_THROWS_WITH(loading("<page align=\"both\" /><content>A note.</content>")(), ContainsSubstring("no <width>"));
	CHECK_THROWS_WITH(loading("<content>A</content><content style=\"loud\">note</content>")(), ContainsSubstring("loud"));
	CHECK_THROWS_WITH(loading("<content>A note.</content>", "<read object=\"note\" />")(), ContainsSubstring("no <page>"));
}
