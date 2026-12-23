// test_shortorder.cpp
// XML Game Engine
// author: beefviper
// date: Dec 19, 2026
//
// Catch2 tests for games/descriptions/shortorder.xml, the stacking game:
// layers in pieces that drop, all of a layer, once each piece is stepped on
// (who="group"), knock the layer they land on down, squash mice, carry the
// mice standing on them down, a shelf further for each, and land on their
// plates; flour that stuns a mouse.

#include "played.h"
#include "play/verbs.h"
#include "scratch.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <cmath>
#include <filesystem>
#include <fstream>
#include <string>
#include <vector>

using namespace xge;
using played::Played;
using Catch::Approx;

namespace
{
	constexpr float kTile = 32.0f;

	struct ShortOrder : Played
	{
		ShortOrder() : Played("descriptions/shortorder.xml")
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			frames(1);
		}

		float status(const std::string& name) { return get("status").variable.at(name); }
		Object& cook() { return get("playing.cook"); }
		Object& mouse(int n) { return get("playing.shelves.mice." + std::to_string(n)); }

		// The four pieces of a layer.
		std::vector<Object*> layer(const std::string& name)
		{
			std::vector<Object*> pieces;
			for (int n = 1; n <= 4; ++n) { pieces.push_back(&get("playing.larder." + name + "." + std::to_string(n))); }
			return pieces;
		}
		int showing(const std::string& name, const std::string& look)
		{
			int found = 0;
			for (Object* piece : layer(name)) { found += piece->lookName() == look ? 1 : 0; }
			return found;
		}

		static int column(const Object& object) { return static_cast<int>(std::floor(middleOf(object).x / kTile)); }
		static int row(const Object& object) { return static_cast<int>(std::floor((middleOf(object).y - kTile) / kTile)); }

		// Puts a walker in the middle of a tile.
		void put(Object& object, int c, int r)
		{
			object.position = Vector2f{ static_cast<float>(c) * kTile + kTile / 2.0f, kTile + static_cast<float>(r) * kTile + kTile / 2.0f } - sizeOf(object) * 0.5f;
			object.velocity = {};
		}

		void hold(KeyCode key, int count)
		{
			engine.handleKeyPressed(key);
			frames(count);
			engine.handleKeyReleased(key);
			frames(1);
		}

		void noMice()
		{
			mouse(1).isVisible = false;
			mouse(2).isVisible = false;
		}
	};
}

TEST_CASE("shortorder: the cook starts on the bottom shelf, two mice, twelve layers of four", "[shortorder]")
{
	ShortOrder play;
	CHECK(ShortOrder::column(play.cook()) == 7);
	CHECK(ShortOrder::row(play.cook()) == 10);
	CHECK(play.count("mice") == 2);
	CHECK(play.count("slices") == 48);
	CHECK(play.count("plates") == 12);
	CHECK(play.showing("meat1", "up") == 4);
}

TEST_CASE("shortorder: a layer drops, all of it, once its last piece is stepped on", "[shortorder]")
{
	ShortOrder play;
	play.noMice();
	play.put(play.cook(), 0, 6);
	const float before = play.layer("meat1")[0]->position.y;

	// Half way along: the pieces walked over are pressed, and it stays.
	play.hold(KeyCode::D, 30);
	CHECK(play.showing("meat1", "pressed") >= 1);
	CHECK(play.showing("meat1", "up") >= 1);
	CHECK(play.layer("meat1")[0]->position.y == before);

	// The rest of the way: it drops to the next shelf, every piece, and is up again.
	play.hold(KeyCode::D, 60);
	play.frames(30);
	CHECK(play.showing("meat1", "up") == 4);
	for (Object* piece : play.layer("meat1")) { CHECK(piece->position.y == Approx(before + 2 * kTile).margin(0.01)); }
	CHECK(play.status("score") == 100);
}

TEST_CASE("shortorder: a layer that lands on another knocks it down, and off the lowest shelf it is served", "[shortorder]")
{
	ShortOrder play;
	play.noMice();
	// The meat of the middle sandwich, over its bottom bread.
	play.put(play.cook(), 10, 8);
	const float meat = play.layer("meat2")[0]->position.y;
	play.hold(KeyCode::A, 110);
	play.frames(90);

	CHECK(play.showing("meat2", "up") == 4);
	CHECK(play.layer("meat2")[0]->position.y == Approx(meat + 2 * kTile).margin(0.01));
	CHECK(play.showing("bottom2", "served") == 4);
	// On its plate.
	const Object& plate = play.get("playing.larder.plates.5");
	for (Object* piece : play.layer("bottom2")) { CHECK(piece->position.y + piece->size.y == Approx(plate.position.y).margin(0.01)); }
	// Two drops and a serving.
	CHECK(play.status("score") == 300);
}

TEST_CASE("shortorder: a layer that lands on a mouse squashes it", "[shortorder]")
{
	ShortOrder play;
	play.mouse(2).isVisible = false;
	// The cook walks the left sandwich's meat; as it drops, a mouse on the shelf below.
	play.put(play.cook(), 0, 6);
	play.engine.handleKeyPressed(KeyCode::D);
	for (int frame = 0; frame < 120 && play.showing("meat1", "falling") == 0; ++frame) { play.frames(1); }
	play.engine.handleKeyReleased(KeyCode::D);
	REQUIRE(play.showing("meat1", "falling") == 4);
	play.put(play.mouse(1), 2, 8);
	play.frames(25);

	CHECK(play.mouse(1).lookName() == "away");
	CHECK_FALSE(play.mouse(1).collisionsOn);
	CHECK(play.status("score") == 600);
	// Back after a while, hunting again.
	play.frames(4 * 60 + 10);
	CHECK(play.mouse(1).lookName() == "run");
	CHECK(play.mouse(1).collisionsOn);
}

TEST_CASE("shortorder: flour stuns a mouse for a while", "[shortorder]")
{
	ShortOrder play;
	play.mouse(2).isVisible = false;
	play.put(play.mouse(1), 8, 10);
	play.tap(KeyCode::E);
	play.frames(3);
	CHECK(play.mouse(1).lookName() == "dazed");
	CHECK(play.status("flour") == 4);
	CHECK(play.state() == "playing");

	play.frames(3 * 60 + 5);
	CHECK(play.mouse(1).lookName() == "run");

}

TEST_CASE("shortorder: five pinches of flour an order", "[shortorder]")
{
	ShortOrder play;
	play.noMice();
	for (int i = 0; i < 6; ++i)
	{
		play.tap(KeyCode::E);
		play.frames(20);
	}
	CHECK(play.status("flour") == 0);
}

TEST_CASE("shortorder: a mouse that reaches the cook costs a life", "[shortorder]")
{
	ShortOrder play;
	play.mouse(2).isVisible = false;
	play.put(play.mouse(1), 8, 10);
	play.frames(30);
	CHECK(play.state() == "caught");
	play.frames(100);
	CHECK(play.state() == "playing");
	CHECK(play.status("lives") == 2);
	CHECK(ShortOrder::column(play.cook()) == 7);
}

TEST_CASE("shortorder: every layer served, the next order comes up", "[shortorder]")
{
	ShortOrder play;
	play.noMice();
	play.game.become(Name::of("playing.slices"), Name::of("served"));
	play.frames(2);
	REQUIRE(play.state() == "served");
	play.frames(2 * 60 + 5);
	CHECK(play.state() == "playing");
	CHECK(play.status("order") == 2);
	CHECK(play.status("flour") == 6);
	CHECK(play.showing("top1", "up") == 4);
}

TEST_CASE("shortorder: who=\"group\" names an object's own group, and one in none stops the load", "[shortorder]")
{
	const std::string path = scratchName("descriptions/group_scratch.xml");
	{
		std::ofstream out(path);
		out << "<game xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\" xsi:noNamespaceSchemaLocation=\"../xgedef.xsd\">"
			"<window name=\"scratch\"><width>100</width><height>100</height><background>black</background></window>"
			"<variables><variable name=\"unused\">0</variable></variables>"
			"<states><state name=\"playing\"><objects>"
			"<object name=\"lone\"><sprite><rectangle><width>4</width><height>4</height></rectangle></sprite>"
			"<position><x>0</x><y>0</y></position>"
			"<actions><action name=\"go\"><trigger who=\"group\" action=\"halt\" /></action><action name=\"halt\"><stop /></action></actions></object>"
			"</objects><inputs><input><button>space</button><trigger object=\"lone\" action=\"go\" /></input></inputs></state></states></game>";
	}
	CHECK_THROWS_WITH(Game(path), Catch::Matchers::ContainsSubstring("in none"));
	std::error_code ignored;
	std::filesystem::remove(path, ignored);
}

TEST_CASE("shortorder: a mouse standing on a layer as it drops rides it down, for more points", "[shortorder]")
{
	ShortOrder play;
	play.mouse(2).isVisible = false;
	// The cook walks the left sandwich's meat from its left end; a mouse
	// stands on its left end behind the cook, held there until it goes.
	play.put(play.cook(), 0, 6);
	play.put(play.mouse(1), 0, 0);
	const float mouseFrom = kTile + 6 * kTile;
	const float layerFrom = play.layer("meat1").front()->position.y;
	play.engine.handleKeyPressed(KeyCode::D);
	for (int frame = 0; frame < 120 && play.showing("meat1", "up") > 0; ++frame)
	{
		if (ShortOrder::column(play.cook()) >= 3) { play.put(play.mouse(1), 1, 6); }
		play.frames(1);
	}
	play.engine.handleKeyReleased(KeyCode::D);
	REQUIRE(play.showing("meat1", "up") == 0);
	play.frames(2);
	CHECK(play.mouse(1).lookName() == "riding");
	CHECK_FALSE(play.mouse(1).collisionsOn);

	// Down with the layer, the same two tiles.
	play.frames(18);
	CHECK(play.mouse(1).position.y == Approx(mouseFrom + 2 * kTile).margin(1.0));

	// Landed: its points, and off to its start a while.
	play.frames(8);
	CHECK(play.mouse(1).lookName() == "away");
	CHECK(play.status("score") == 1100);
	CHECK(play.state() == "playing");

	// One rider: the layer goes a shelf further, and stays there.
	play.frames(60);
	CHECK(play.showing("meat1", "up") == 4);
	CHECK(play.layer("meat1").front()->position.y == Approx(layerFrom + 4 * kTile).margin(1.0));
	CHECK(play.layer("meat1").front()->variable.at("riders") == 0);
}
