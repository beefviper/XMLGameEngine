// test_light.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027
//
// Catch2 tests for <opacity>, <darkness> and a <light> that brightens it: what
// a frame shows where, by each way to be dark.

#include "played.h"
#include "play/light.h"
#include "window/picture.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <cstddef>
#include <optional>
#include <set>
#include <string>

using namespace xge;
using namespace played;
using Catch::Approx;
using Catch::Matchers::ContainsSubstring;

namespace
{
	struct Seen
	{
		int r;
		int g;
		int b;
		friend bool operator==(const Seen&, const Seen&) = default;
	};

	Seen at(const Bitmap& picture, int x, int y)
	{
		const std::size_t pixel = static_cast<std::size_t>(y * picture.width + x) * 4;
		return { picture.rgba[pixel], picture.rgba[pixel + 1], picture.rgba[pixel + 2] };
	}

	std::string piece(const std::string& name, const std::string& objClass, int x, int y, int wide, int high, const std::string& color, const std::string& rest = "")
	{
		return "<object name=\"" + name + "\" class=\"" + objClass + "\"><sprite><rectangle><width>" + std::to_string(wide) + "</width><height>" + std::to_string(high) + "</height><color>" + color + "</color></rectangle></sprite>"
			"<position><x>" + std::to_string(x) + "</x><y>" + std::to_string(y) + "</y></position>" + rest + "</object>";
	}

	// A white floor over the whole window, then what is on it; <darkness>
	// goes where a state's does.
	std::string floorAnd(const std::string& objects) { return piece("floor", "floor", 0, 0, 800, 600, "white") + objects; }

	struct Dark
	{
		Scratch file;
		Played played;
		Dark(const std::string& objects, const std::string& darkness, const std::string& onSpace = "<reset object=\"floor\" />") :
			file(floorAnd(objects), onSpace, "", "", darkness), played(file.path) {}
		Bitmap now() { return pictureNow(played.game); }
	};

	const std::string kFacingRight = "<facing>right</facing>";
}

TEST_CASE("an <opacity> lets what is under it through, as a live number that a reset puts back", "[light]")
{
	Dark ghost(piece("ghost", "ghost", 100, 100, 50, 50, "black", "<opacity>0.25</opacity>"), "", "<set variable=\"ghost.opacity\">1</set>");
	CHECK(at(ghost.now(), 120, 120) == Seen{ 191, 191, 191 });
	ghost.played.tap(KeyCode::Space);
	CHECK(at(ghost.now(), 120, 120) == Seen{ 0, 0, 0 });
	ghost.played.game.resetObject(ghost.played.game.object("ghost").name);
	CHECK(at(ghost.now(), 120, 120) == Seen{ 191, 191, 191 });
	ghost.played.game.object("ghost").opacity = 7.0f;
	CHECK(at(ghost.now(), 120, 120) == Seen{ 0, 0, 0 });
}

TEST_CASE("a <darkness> darkens all but what is <bright>, by a number that may move, toward its color", "[light]")
{
	Dark night(piece("score", "label", 10, 10, 50, 50, "white", "<variables><variable name=\"dark\">0.75</variable></variables>"),
		"<darkness>score.dark<bright class=\"label\" /></darkness>", "<set variable=\"score.dark\">0</set>");
	const Bitmap dark = night.now();
	CHECK(at(dark, 400, 300) == Seen{ 64, 64, 64 });
	CHECK(at(dark, 20, 20) == Seen{ 255, 255, 255 });
	night.played.tap(KeyCode::Space);
	CHECK(at(night.now(), 400, 300) == Seen{ 255, 255, 255 });

	Dark blue("", "<darkness>1<color>blue</color></darkness>");
	CHECK(at(blue.now(), 400, 300) == Seen{ 0, 0, 255 });
}

TEST_CASE("a <light> in the dark is full in its middle and gone at its reach; two add up, and no further than day", "[light]")
{
	// The lamps' middles are at 205, 205 and 405, 205.
	Dark lit(box("one", 200, 200, "<light>100</light>") + box("two", 400, 200, "<light>150<color>red</color></light>"), "<darkness>1</darkness>");
	const Bitmap picture = lit.now();
	CHECK(at(picture, 205, 220).r > 235);
	CHECK(at(picture, 255, 205).g == Approx(143).margin(4));   // (1 - 1/4) squared
	CHECK(at(picture, 205, 304).r <= 1);
	CHECK(at(picture, 205, 400) == Seen{ 0, 0, 0 });
	CHECK(at(picture, 430, 205).r > 230);
	CHECK(at(picture, 430, 205).g == 0);

	const Bitmap both = Dark(box("one", 200, 200, "<light>100</light>") + box("two", 210, 200, "<light>100</light>"), "<darkness>0.5</darkness>").now();
	CHECK(at(both, 205, 240) == Seen{ 255, 255, 255 });
}

TEST_CASE("a beam is as wide as its <angle>, the way it faces", "[light]")
{
	const Bitmap picture = Dark(box("torch", 300, 300, "<light>200<angle>60</angle></light>" + kFacingRight), "<darkness>1</darkness>").now();
	CHECK(at(picture, 400, 305).r > 100);
	CHECK(at(picture, 400, 345).r > 60);    // 22 degrees off
	CHECK(at(picture, 400, 375).r == 0);    // 35 degrees off
	CHECK(at(picture, 200, 305).r == 0);

	CHECK_THROWS_WITH(Dark(box("torch", 300, 300, "<light>200<angle>60</angle></light>"), ""), ContainsSubstring("faces none"));
}

TEST_CASE("no light gets past a wall's corner, and the wall itself is lit", "[light]")
{
	// A lamp at 305, 305; a wall from 350 to 370 across, 255 to 355 down. Its
	// shadow's edges go through its near corners.
	for (const std::string method : { "", " method=\"steps\"" })
	{
		const Bitmap picture = Dark(box("lamp", 300, 300, "<light" + method + ">300<past class=\"wall\" /></light>") + piece("wall", "wall", 350, 255, 20, 100, "white"), "<darkness>1</darkness>").now();
		CHECK(at(picture, 360, 305).r > 200);
		CHECK(at(picture, 400, 305).r == 0);
		for (int x = 380; x < 560; x += 10)
		{
			// Where the line through the corner 350, 355 is at x.
			const int edge = 305 + (x - 305) * 50 / 45;
			CAPTURE(x, edge);
			if (edge + 6 < 600 && x < 480) { CHECK(at(picture, x, edge + 6).r > 0); }
			if (edge - 6 < 600) { CHECK(at(picture, x, edge - 6).r == 0); }
		}
	}

	// By tiles, what is behind it is dark and the wall's own tiles are lit.
	const Bitmap tiled = Dark(box("lamp", 300, 300, "<light method=\"shadows\">300<past class=\"wall\" /><tile>10</tile></light>") + piece("wall", "wall", 350, 250, 20, 110, "white"), "<darkness>1</darkness>").now();
	CHECK(at(tiled, 352, 305).r > 200);
	CHECK(at(tiled, 420, 305).r == 0);
	CHECK(at(tiled, 340, 305).r > 200);
}

TEST_CASE("a <flicker> moves what is seen of a light, never what it lights", "[light]")
{
	Dark lamp(box("lamp", 300, 300, "<light>100<flicker>0.5</flicker></light>") + box("near", 395, 300, "<dark>unlit</dark>"), "<darkness>1</darkness>");
	std::set<int> seen;
	for (int i = 0; i < 120; ++i)
	{
		lamp.played.game.updateObjects(kSixtieth);
		REQUIRE_FALSE(lamp.played.game.object("near").dark.hidden);
		if (i % 10 == 0) { seen.insert(at(lamp.now(), 355, 305).r); }
	}
	CHECK(seen.size() > 5);
	CHECK(*seen.rbegin() - *seen.begin() > 30);
	// A frame drawn again with no time passed is the same.
	CHECK(lamp.now().rgba == lamp.now().rgba);
}

TEST_CASE("the same dark in bands, in dots and in tiles", "[light]")
{
	const auto picture = [](const std::string& method, const std::string& grain)
	{
		return Dark(box("lamp", 300, 300, "<light>200</light>"), "<darkness method=\"" + method + "\">1" + grain + "</darkness>").now();
	};
	const auto brights = [](const Bitmap& of)
	{
		std::set<int> found;
		for (int x = 310; x < 600; ++x) { found.insert(at(of, x, 350).r); }
		return found;
	};
	CHECK(brights(picture("bands", "<bands>2</bands>")) == std::set<int>{ 0, 128, 255 });
	CHECK(brights(picture("dither", "")) == std::set<int>{ 0, 255 });
	CHECK(brights(picture("smooth", "")).size() > 50);

	const Bitmap tiles = picture("tiles", "<tile>40</tile>");
	for (int x = 320; x < 360; ++x) { CHECK(at(tiles, x, 330) == at(tiles, 320, 330)); }
	CHECK_FALSE(at(tiles, 359, 330) == at(tiles, 360, 330));

	// So many dots are on as it is light: a quarter of them, at a quarter.
	const Bitmap dots = Dark("", "<darkness method=\"dither\">0.75<dot>2</dot></darkness>").now();
	int on = 0;
	for (int y = 0; y < 80; ++y) { for (int x = 0; x < 80; ++x) { on += at(dots, x, y).r == 255 ? 1 : 0; } }
	CHECK(on == 1600);
	CHECK(at(dots, 0, 0) == at(dots, 1, 1));
}

TEST_CASE("one way to be dark for every game, whatever its file says", "[light]")
{
	giveDarkWay(DarkWay::Dither);
	const Bitmap picture = Dark("", "<darkness>0.5</darkness>").now();
	giveDarkWay(std::nullopt);
	CHECK(at(picture, 0, 0).r == 255);
	CHECK(at(picture, 1, 0).r == 0);
}

TEST_CASE("the three ways the engine draws show the same dark", "[light]")
{
	std::optional<Bitmap> first;
	for (const DrawWay way : { DrawWay::Whole, DrawWay::Changed, DrawWay::Lines })
	{
		Dark night(box("lamp", 300, 300, "<velocity><x>60</x><y>0</y></velocity><light>100</light>") + piece("ghost", "ghost", 310, 310, 40, 40, "red", "<opacity>0.5</opacity>"), "<darkness>0.8</darkness>");
		night.played.game.drawBy(way);
		for (int i = 0; i < 10; ++i) { night.played.game.updateObjects(kSixtieth); night.played.engine.render(); }
		const Bitmap picture = night.now();
		if (!first) { first = picture; }
		CHECK(picture.rgba == first->rgba);
	}
}

TEST_CASE("a <darkness> that cannot be says why", "[light]")
{
	const auto why = [](const std::string& darkness) -> std::string
	{
		try { Dark{ "", darkness }; }
		catch (const std::exception& error) { return error.what(); }
		return {};
	};
	CHECK(why("<darkness>0.5</darkness>").empty());
	CHECK_THAT(why("<darkness>moon.dark</darkness>"), ContainsSubstring("is no number, and names none"));
	CHECK_THAT(why("<darkness>1<color>purplish</color></darkness>"), ContainsSubstring("purplish"));
	CHECK_THAT(why("<darkness>1<bright class=\"owl\" /></darkness>"), ContainsSubstring("no object or particle has that class"));
	CHECK_THAT(why("<darkness>1<bands>3</bands></darkness>"), ContainsSubstring("method=\"bands\""));
	CHECK_THAT(why("<darkness method=\"tiles\">1<tile>2.5</tile></darkness>"), ContainsSubstring("2.5"));
	CHECK_THAT(why("<darkness method=\"murky\">1</darkness>"), ContainsSubstring("murky"));
}
