// test_knock.cpp
// XML Game Engine
// author: beefviper
// date: Oct 16, 2026
//
// Catch2 tests for a touch worked out once (contactOf: where, the way
// apart, where along each side, how deep), two circles meeting as circles,
// and <knock> with <mass>: the arithmetic on its own, then played in
// games/descriptions/cueball.xml (balls knocking balls, a cue tip with no
// mass) and games/descriptions/cellarpests.xml (a knock through a floor turns
// over what walks on it).

#include "played.h"
#include "scratch.h"
#include "engine/engine.h"
#include "game/game.h"
#include "play/collision.h"
#include "play/geometry.h"
#include "window/null.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <cmath>
#include <filesystem>
#include <fstream>
#include <memory>
#include <string>

using namespace xge;
using Catch::Approx;
using Catch::Matchers::ContainsSubstring;

namespace
{
	// A game played with no window, each shape the size its sprite implies.
	struct Played
	{
		Game game;
		Engine engine;

		explicit Played(const char* file) : game(file), engine(game, std::make_unique<NullWindow>())
		{
			for (auto& object : game.getCurrentObjects())
			{
				object.size = measureShapeSize(object.drawn.picture);
			}
		}

		void tap(KeyCode key)
		{
			engine.handleKeyPressed(key);
			engine.handleKeyReleased(key);
		}

		void frames(int count)
		{
			for (int i = 0; i < count; ++i) { engine.input(); engine.update(xge::kSixtieth); }
		}

		std::string state() { return game.getCurrentState().name; }
		Object& get(const std::string& name) { return game.object(name); }
	};
}

TEST_CASE("two circles touch as circles, not as their boxes", "[knock]")
{
	// Their boxes overlap at the corner; the circles are well apart.
	const Box a{ { 0, 0 }, { 20, 20 } };
	const Box b{ { 17, 17 }, { 20, 20 } };
	CHECK(boxesOverlap(a, b).has_value());
	CHECK_FALSE(shapesOverlap(a, true, b, true).has_value());

	// Middles 15 apart, radii 10 each: touching, the first left of the second.
	CHECK(shapesOverlap(Box{ { 0, 0 }, { 20, 20 } }, true, Box{ { 15, 0 }, { 20, 20 } }, true) == Edge::Left);
	CHECK(shapesOverlap(Box{ { 15, 0 }, { 20, 20 } }, true, Box{ { 0, 0 }, { 20, 20 } }, true) == Edge::Right);
}

TEST_CASE("two circles are swept to the moment their middles are two radii apart", "[knock]")
{
	// Head on: middles 50 apart, 20 to close, a move of 40.
	const auto hit = sweepShapes(Box{ { 0, 0 }, { 20, 20 } }, true, { 40, 0 }, Box{ { 50, 0 }, { 20, 20 } }, true, { 0, 0 });
	REQUIRE(hit.has_value());
	CHECK(hit->time == Approx(30.0f / 40.0f));
	CHECK(hit->edgeOfSecond == Edge::Left);

	// Going by on a slant, the middles never nearer than 21: no touch,
	// though the boxes would clip corners.
	CHECK(sweepShapes(Box{ { 0, 0 }, { 20, 20 } }, false, { 100, 100 }, Box{ { 35, 65 }, { 20, 20 } }, false, { 0, 0 }).has_value());
	CHECK_FALSE(sweepShapes(Box{ { 0, 0 }, { 20, 20 } }, true, { 100, 100 }, Box{ { 35, 65 }, { 20, 20 } }, true, { 0, 0 }).has_value());
	// Moving apart: none either.
	CHECK_FALSE(sweepShapes(Box{ { 0, 0 }, { 20, 20 } }, true, { -10, 0 }, Box{ { 21, 0 }, { 20, 20 } }, true, { 0, 0 }).has_value());
}

TEST_CASE("a contact says where two things meet, the way apart, where along each side and how deep", "[knock]")
{
	SECTION("two boxes: the middle of the stretch they share")
	{
		// a's bottom on b's top, a over the left part of b.
		const Contact contact = contactOf(Box{ { 0, 0 }, { 20, 10 } }, false, Box{ { 10, 10 }, { 40, 10 } }, false, Edge::Top, 0.5f);
		CHECK(contact.point.x == Approx(15.0f));
		CHECK(contact.point.y == Approx(10.0f));
		CHECK(contact.normal.x == Approx(0.0f));
		CHECK(contact.normal.y == Approx(-1.0f));
		CHECK(contact.alongSecond == Approx(5.0f / 40.0f));
		CHECK(contact.alongFirst == Approx(15.0f / 20.0f));
		CHECK(contact.depth == Approx(0.0f));
		CHECK(contact.time == Approx(0.5f));

		const Touch first = touchOfFirst(contact);
		const Touch second = touchOfSecond(contact);
		CHECK(first.edge == Edge::Bottom);
		CHECK(second.edge == Edge::Top);
		CHECK(first.normal.y == Approx(-1.0f));
		CHECK(second.normal.y == Approx(1.0f));
	}
	SECTION("two circles: along the line through their middles")
	{
		// Middles (10, 10) and (26, 22): 20 apart, radii 10 and 10, no depth.
		const Contact contact = contactOf(Box{ { 16, 12 }, { 20, 20 } }, true, Box{ { 0, 0 }, { 20, 20 } }, true, Edge::Right, 0.0f);
		CHECK(contact.normal.x == Approx(0.8f));
		CHECK(contact.normal.y == Approx(0.6f));
		CHECK(contact.point.x == Approx(18.0f));
		CHECK(contact.point.y == Approx(16.0f));
		CHECK(contact.depth == Approx(0.0f).margin(0.0001f));
	}
	SECTION("a circle at a box's corner: out of the corner")
	{
		const Contact contact = contactOf(Box{ { 23, -17 }, { 20, 20 } }, true, Box{ { 0, 0 }, { 30, 30 } }, false, Edge::Top, 0.0f);
		// Middle (33, -7), the corner (30, 0): 3 across, 7 up.
		CHECK(contact.point.x == Approx(30.0f));
		CHECK(contact.point.y == Approx(0.0f));
		CHECK(contact.normal.x == Approx(3.0f / std::sqrt(58.0f)));
		CHECK(contact.normal.y == Approx(-7.0f / std::sqrt(58.0f)));
		CHECK(contact.depth == Approx(10.0f - std::sqrt(58.0f)));
	}
}

TEST_CASE("a knock shares out what two things carry along the line they meet on", "[knock]")
{
	const Vector2f right{ 1, 0 };

	SECTION("equal masses, straight on: the first stops, the second goes on")
	{
		const auto after = knockedApart({ 6, 0 }, 1, { 0, 0 }, 1, right, 1);
		REQUIRE(after.has_value());
		CHECK(after->first.x == Approx(0.0f));
		CHECK(after->second.x == Approx(6.0f));
	}
	SECTION("across the line nothing changes")
	{
		const auto after = knockedApart({ 6, 3 }, 1, { 0, -2 }, 1, right, 1);
		REQUIRE(after.has_value());
		CHECK(after->first.y == Approx(3.0f));
		CHECK(after->second.y == Approx(-2.0f));
	}
	SECTION("heavier, and less bouncy")
	{
		const auto after = knockedApart({ 6, 0 }, 3, { 0, 0 }, 1, right, 0);
		REQUIRE(after.has_value());
		// No bounce: they go on together.
		CHECK(after->first.x == Approx(4.5f));
		CHECK(after->second.x == Approx(4.5f));
	}
	SECTION("one with no mass is as heavy as can be")
	{
		const auto pushed = knockedApart({ 4, 0 }, 0, { 0, 0 }, 1, right, 1);
		REQUIRE(pushed.has_value());
		CHECK(pushed->first.x == Approx(4.0f));
		CHECK(pushed->second.x == Approx(8.0f));

		const auto off = knockedApart({ 4, 0 }, 1, { 0, 0 }, 0, right, 0.5f);
		REQUIRE(off.has_value());
		CHECK(off->first.x == Approx(-2.0f));
		CHECK(off->second.x == Approx(0.0f));
	}
	SECTION("coming apart, or level: nothing")
	{
		CHECK_FALSE(knockedApart({ -1, 0 }, 1, { 0, 0 }, 1, right, 1).has_value());
		CHECK_FALSE(knockedApart({ 2, 0 }, 1, { 2, 0 }, 1, right, 1).has_value());
	}
}

TEST_CASE("a mass is more than 0, and a knock's bounce 0 up to 1", "[knock]")
{
	const auto load = [](const std::string& object)
	{
		const std::filesystem::path path = scratchName("descriptions/knock_scratch.xml");
		{
			std::ofstream out(path);
			out << "<game xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\" xsi:noNamespaceSchemaLocation=\"../xgedef.xsd\">"
				"<window name=\"knock\"><width>800</width><height>600</height><background>black</background>"
				"<framerate>60</framerate></window>"
				"<variables><variable name=\"unused\">0</variable></variables><states><objects>" << object << "<object name=\"wall\"><sprite><rectangle><width>10</width><height>10</height></rectangle></sprite>"
				"<position><x>0</x><y>0</y></position></object></objects>"
				"<state name=\"playing\"><inputs><input button=\"space\"><pop /></input></inputs></state></states></game>";
		}
		try
		{
			Game game(path.string());
			std::filesystem::remove(path);
		}
		catch (...)
		{
			std::filesystem::remove(path);
			throw;
		}
	};

	CHECK_THROWS_WITH(load("<object name=\"ball\"><sprite><circle><radius>5</radius></circle></sprite><position><x>0</x><y>0</y></position>"
		"<mass>0</mass></object>"), ContainsSubstring("<mass> is 0; expected more than 0"));
	CHECK_THROWS_WITH(load("<object name=\"ball\"><sprite><circle><radius>5</radius></circle></sprite><position><x>0</x><y>0</y></position>"
		"<collisions><collision object=\"wall\"><knock>2</knock></collision></collisions></object>"),
		ContainsSubstring("<knock> has a bounce of 2"));
	CHECK_NOTHROW(load("<object name=\"ball\"><sprite><circle><radius>5</radius></circle></sprite><position><x>0</x><y>0</y></position>"
		"<mass>2</mass><collisions><collision object=\"wall\"><knock>0.5</knock></collision></collisions></object>"));
}

TEST_CASE("each side of the window is passed only by what is over it, the same on every side", "[geometry]")
{
	const Vector2f window{ 100, 80 };
	const auto past = [&](float x, float y, Edge edge) { return pastWindowEdge(Box{ { x, y }, { 10, 10 } }, window, edge); };
	CHECK_FALSE(past(0, 35, Edge::Left));
	CHECK_FALSE(past(90, 35, Edge::Right));
	CHECK_FALSE(past(89.5f, 35, Edge::Right));
	CHECK_FALSE(past(45, 0, Edge::Top));
	CHECK_FALSE(past(45, 70, Edge::Bottom));
	CHECK(past(-0.5f, 35, Edge::Left));
	CHECK(past(90.5f, 35, Edge::Right));
	CHECK(past(45, -0.5f, Edge::Top));
	CHECK(past(45, 70.5f, Edge::Bottom));

	// It gets there when its side does, not a pixel before.
	CHECK(timeToWindowEdge(Box{ { 80, 35 }, { 10, 10 } }, { 20, 0 }, window, Edge::Right) == 0.5f);
}
