// test_things.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027
//
// Catch2 tests for <things> and <room>: where the picture of a thing lies, a bag
// shown twice, one that is full, a mark over empty places, and what a game file
// cannot say of them. How a game goes with them is in
// xge/tests/written/tests/satchel.xml.

#include "played.h"
#include "window/picture.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <cstddef>
#include <string>

using namespace xge;
using namespace played;
using Catch::Matchers::ContainsSubstring;

namespace
{
	const std::string kIntoBag = "<place object=\"lamp\" into=\"bag\" /><place object=\"rope\" into=\"bag\" />";
	const std::string kBag = "<object name=\"bag\"><room>2</room><variables><variable name=\"size\">2</variable></variables></object>";

	std::string thing(const std::string& name, const std::string& color, const std::string& more)
	{
		return "<object name=\"" + name + "\"" + more + "><sprite><rectangle><width>10</width><height>10</height><color>" + color + "</color></rectangle></sprite>"
			"<position><x>500</x><y>500</y></position><called><word>" + name + "</word></called></object>";
	}

	// Two places, twenty by twenty, at 100 and 140 across and 100 down.
	std::string pockets(const std::string& name, const std::string& things, const std::string& more = "")
	{
		return "<group name=\"" + name + "\"><columns>2</columns><padding><x>20</x></padding>"
			"<sprite><rectangle><width>20</width><height>20</height><color>blue</color></rectangle></sprite><position><x>100</x><y>100</y></position>" + things + more + "</group>";
	}

	const std::string kHeld = "<things holder=\"bag\" />";

	struct Carrying
	{
		Scratch file;
		Played played;
		explicit Carrying(const std::string& groups, const std::string& onSpace = kIntoBag)
			: file(kBag + groups, onSpace, "", "", "<scenes><scene name=\"quay\"><objects>" + thing("lamp", "yellow", " class=\"bright\"") + thing("rope", "orange", "") + thing("oar", "brown", "") + "</objects></scene></scenes>"), played(file.path)
		{
			played.frames(1);
		}

		void press(KeyCode key = KeyCode::Space)
		{
			played.tap(key);
			played.frames(2);
		}
		float count(const std::string& place) { return played.game.numberNow(place + ".count").value(); }
		float carried(const std::string& name) { return played.get(name).variable.at("carried"); }

		// The color at a place of the window, as red, green and blue.
		std::string at(int x, int y)
		{
			const Bitmap now = pictureNow(played.game);
			const std::size_t pixel = static_cast<std::size_t>(y * now.width + x) * 4;
			return std::to_string(now.rgba[pixel]) + " " + std::to_string(now.rgba[pixel + 1]) + " " + std::to_string(now.rgba[pixel + 2]);
		}
	};

	const std::string kBlue = "0 0 255";
	const std::string kYellow = "255 255 0";
	const std::string kOrange = "255 165 0";
}

TEST_CASE("a thing lies in the middle of its place, over the place's own picture", "[things]")
{
	Carrying game(pockets("held", kHeld));
	CHECK(game.at(110, 110) == kBlue);
	game.press();
	CHECK(game.at(110, 110) == kYellow);
	CHECK(game.at(102, 102) == kBlue);
	CHECK(game.at(150, 110) == kOrange);
	CHECK(game.played.get("lamp").position.x == 500.0f);
}

TEST_CASE("two groups can show one bag, and a class is only its own", "[things]")
{
	Carrying game(pockets("held", kHeld) + pockets("bright", "<things holder=\"bag\" class=\"bright\" />") + pockets("near", "<things><here /></things>"));
	CHECK(game.count("held.1") == 0.0f);
	CHECK(game.count("near.2") == 1.0f); // the lamp and the rope; the oar has no place
	game.press();
	CHECK(game.count("held.2") == 1.0f);
	CHECK(game.count("bright.1") == 1.0f);
	CHECK(game.count("bright.2") == 0.0f);
	CHECK(game.count("near.1") == 1.0f);
	CHECK(game.count("near.2") == 0.0f);
}

TEST_CASE("a bag takes what it has room for, and the list ends where it is refused", "[things]")
{
	Carrying game(pockets("held", kHeld), "<place object=\"lamp\" into=\"bag\" /><place object=\"rope\" into=\"bag\" /><place object=\"oar\" into=\"bag\" /><set variable=\"bag.size\">9</set>");
	game.press();
	CHECK(game.carried("lamp") == 1.0f);
	CHECK(game.carried("rope") == 1.0f);
	CHECK(game.carried("oar") == 0.0f);
	CHECK(game.played.game.numberNow("bag.size").value() == 2.0f);
}

TEST_CASE("a mark passes over a place with nothing in it, and a mouse too", "[things]")
{
	Carrying game(pockets("held", kHeld, "<chosen><set variable=\"bag.size\">9</set></chosen><menu />"), "<place object=\"lamp\" into=\"bag\" />");
	const auto size = [&] { return game.played.game.numberNow("bag.size").value(); };
	game.press(KeyCode::Enter);
	CHECK(size() == 2.0f);
	game.press();
	game.press(KeyCode::Right);
	CHECK(game.played.game.numberNow("held.marked").value() == 1.0f);
	game.played.game.pointerOnScreen = { 150.0f / 800.0f, 110.0f / 600.0f };
	game.press(KeyCode::MouseLeft);
	CHECK(size() == 2.0f);
	game.press(KeyCode::Enter);
	CHECK(size() == 9.0f);
}

TEST_CASE("what is used up is carried no more, and the last of it leaves no mark", "[things]")
{
	const std::string hand = "<object name=\"hand\"><sprite><rectangle><width>8</width><height>8</height><color>green</color></rectangle></sprite><position><x>0</x><y>0</y></position></object>";
	Carrying game(hand + pockets("held", kHeld, "<chosen><despawn object=\"lamp\" /></chosen><menu><pointer object=\"hand\" /></menu>"),
		"<place object=\"lamp\" into=\"bag\" />");
	CHECK_FALSE(game.played.get("hand").isDrawn);
	game.press();
	CHECK(game.played.get("hand").isDrawn);
	CHECK(game.carried("lamp") == 1.0f);
	game.press();
	CHECK(game.count("held.1") == 0.0f);
	CHECK(game.carried("lamp") == 0.0f);
	CHECK_FALSE(game.played.get("hand").isDrawn);
}

TEST_CASE("mistakes in what shows things are named as the game loads", "[things]")
{
	const auto refuses = [](const std::string& things, const std::string& message)
	{
		const Scratch file(kBag + pockets("held", things), "<set variable=\"bag.size\">1</set>");
		CHECK_THROWS_WITH(Game(file.path), ContainsSubstring(message));
	};
	refuses("<things />", "one of them");
	refuses("<things holder=\"bag\"><here /></things>", "one of them");
	refuses("<things holder=\"bga\" />", "bga");
}
