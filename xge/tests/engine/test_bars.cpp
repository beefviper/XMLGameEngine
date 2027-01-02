// test_bars.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027
//
// Catch2 tests for <filled>: which part of a picture a bar shows, in what
// color, and how a group is filled one member after another.

#include "played.h"
#include "window/picture.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <cstddef>
#include <string>

using namespace xge;
using namespace played;
using Catch::Approx;
using Catch::Matchers::ContainsSubstring;

namespace
{
	const std::string kTank = "<object name=\"tank\"><variables><variable name=\"oil\">10</variable></variables></object>";

	std::string bar(const std::string& filled, const std::string& more = "")
	{
		return kTank + "<object name=\"bar\"><sprite><rectangle><width>100</width><height>100</height><color>green</color></rectangle></sprite>"
			"<position><x>100</x><y>100</y></position>" + more + filled + "</object>";
	}

	std::string filled(const std::string& attributes, const std::string& more = "")
	{
		return "<filled" + attributes + "><value>tank.oil</value><most>10</most>" + more + "</filled>";
	}

	struct Shown
	{
		Scratch file;
		Played played;
		explicit Shown(const std::string& objects) : file(objects, "<reset object=\"tank\" />"), played(file.path) {}

		void fill(float oil)
		{
			played.game.setVariable("tank", "oil", oil);
			played.frames(1);
		}

		// The color at a place of the window, as red, green and blue.
		std::string at(int x, int y)
		{
			const Bitmap now = pictureNow(played.game);
			const std::size_t pixel = static_cast<std::size_t>(y * now.width + x) * 4;
			return std::to_string(now.rgba[pixel]) + " " + std::to_string(now.rgba[pixel + 1]) + " " + std::to_string(now.rgba[pixel + 2]);
		}
	};

	const std::string kGreen = "0 255 0";
	const std::string kNothing = "0 0 0";
}

TEST_CASE("a bar shows so much of its picture, from the side it says", "[bars]")
{
	struct Side
	{
		const char* from;
		int x;
		int y;
		int farX;
		int farY;
	};
	// Just inside and just outside of a quarter.
	for (const Side& side : { Side{ "", 124, 150, 125, 150 }, Side{ " from=\"left\"", 124, 150, 125, 150 }, Side{ " from=\"right\"", 175, 150, 174, 150 }, Side{ " from=\"top\"", 150, 124, 150, 125 }, Side{ " from=\"bottom\"", 150, 175, 150, 174 } })
	{
		CAPTURE(side.from);
		Shown shown(bar(filled(side.from)));
		CHECK(shown.at(side.farX, side.farY) == kGreen);
		shown.fill(2.5f);
		CHECK(shown.at(side.x, side.y) == kGreen);
		CHECK(shown.at(side.farX, side.farY) == kNothing);
		CHECK(shown.played.game.object("bar").drawn.filled == Approx(0.25f));
	}
}

TEST_CASE("a bar is never more than full nor less than empty, and shows the least there is", "[bars]")
{
	Shown shown(bar(filled("")));
	shown.fill(99.0f);
	CHECK(shown.at(199, 150) == kGreen);
	shown.fill(0.001f);
	CHECK(shown.at(100, 150) == kGreen);
	CHECK(shown.at(101, 150) == kNothing);
	shown.fill(0.0f);
	CHECK(shown.at(100, 150) == kNothing);
	shown.fill(-3.0f);
	CHECK(shown.at(100, 150) == kNothing);
}

TEST_CASE("a bar in steps is filled a whole step at a time", "[bars]")
{
	Shown shown(bar(filled(" method=\"steps\"", "<steps>4</steps>")));
	shown.fill(5.1f);
	CHECK(shown.at(174, 150) == kGreen);
	CHECK(shown.at(175, 150) == kNothing);
	shown.fill(5.0f);
	CHECK(shown.at(149, 150) == kGreen);
	CHECK(shown.at(150, 150) == kNothing);
}

TEST_CASE("a bar takes the color of the first test that holds, and its rest has one of its own", "[bars]")
{
	Shown shown(bar(filled("", "<when><below>2</below><color>red</color></when><when><below>5</below><color>yellow</color></when><rest><color>blue</color></rest>")));
	CHECK(shown.at(110, 150) == kGreen);
	shown.fill(4.0f);
	CHECK(shown.at(110, 150) == "255 255 0");
	CHECK(shown.at(190, 150) == "0 0 255");
	shown.fill(1.5f);
	CHECK(shown.at(110, 150) == "255 0 0");
}

TEST_CASE("a picture fills in its own shape, and another can stand for the rest", "[bars]")
{
	const std::string key = "<sprite><bitmap><row>**.*</row><row>****</row><scale>10</scale><color>white</color></bitmap></sprite><position><x>100</x><y>100</y></position>";
	const auto with = [&](const std::string& rest) { return kTank + "<object name=\"bar\">" + key + filled("", "<rest>" + rest + "</rest>") + "</object>"; };
	{
		Shown shown(with("<color>red</color>"));
		shown.fill(5.0f);
		CHECK(shown.at(115, 105) == "255 255 255");
		CHECK(shown.at(125, 105) == kNothing);
		CHECK(shown.at(135, 105) == "255 0 0");
	}
	{
		Shown shown(with("<bitmap><row>****</row><row>....</row><scale>10</scale><color>blue</color></bitmap>"));
		shown.fill(5.0f);
		CHECK(shown.at(125, 105) == "0 0 255");
		CHECK(shown.at(125, 115) == kNothing);
		CHECK(shown.at(115, 115) == "255 255 255");
	}
}

TEST_CASE("a group is filled one member after another", "[bars]")
{
	const auto hearts = [](const std::string& how, const std::string& more = "")
	{
		return kTank + "<group name=\"hearts\"><columns>3</columns><rows>1</rows><padding><x>10</x><y>0</y></padding><sprite><rectangle><width>20</width><height>20</height><color>green</color></rectangle></sprite>"
			"<position><x>100</x><y>100</y></position>" + filled(how, more) + "</group>";
	};
	{
		Shown shown(hearts(""));
		shown.fill(5.0f);
		CHECK(shown.at(119, 110) == kGreen);
		CHECK(shown.at(139, 110) == kGreen);
		CHECK(shown.at(141, 110) == kNothing);
		CHECK(shown.at(161, 110) == kNothing);
	}
	{
		Shown shown(hearts(" method=\"steps\"", "<steps>3</steps>"));
		shown.fill(5.0f);
		CHECK(shown.at(149, 110) == kGreen);
		CHECK(shown.at(161, 110) == kNothing);
	}
	{
		Shown shown(hearts(" from=\"right\""));
		shown.fill(5.0f);
		CHECK(shown.at(179, 110) == kGreen);
		CHECK(shown.at(141, 110) == kGreen);
		CHECK(shown.at(139, 110) == kNothing);
	}
}

TEST_CASE("mistakes in a bar are named as the game loads", "[bars]")
{
	const auto refuses = [](const std::string& objects, const std::string& message)
	{
		const Scratch file(objects, "<reset object=\"tank\" />");
		CHECK_THROWS_WITH(Game(file.path), ContainsSubstring(message));
	};
	refuses(bar(filled(" method=\"steps\"")), "needs its <steps>");
	refuses(bar(filled("", "<steps>4</steps>")), "which are for method=\"steps\"");
	refuses(bar(filled("", "<rest><color>greeen</color></rest>")), "greeen");
	refuses(bar(filled("", "<rest><circle><radius>4</radius><color>red</color></circle></rest>")), "is a <color>, a <bitmap>");
	refuses(bar(filled(""), "<heading>20</heading>"), "has no <heading>");
}
