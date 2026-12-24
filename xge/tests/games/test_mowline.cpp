// test_mowline.cpp
// XML Game Engine
// author: beefviper
// date: Dec 16, 2026
//
// Catch2 tests for games/descriptions/mowline.xml, the area-claiming game:
// the mower leaves a line of cuts in the tall grass (<trail>), and back on
// mown grass the line and every patch it shuts off with no snake in it are
// mown (<fill>). A snake meeting the mower out in the tall grass bites.
//
// What games/tests/mowline.xml cannot say yet.

#include "played.h"
#include "window/window.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <cstdlib>
#include <string>

using namespace xge;
using played::Played;
using Catch::Approx;

namespace
{
	struct Meadow : Played
	{
		Meadow() : Played("descriptions/mowline.xml")
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			frames(1);
			holdSnakes();
		}

		float status(const std::string& name) { return get("status").variable.at(name); }
		Object& mower() { return get("playing.mower"); }
		int column(const Object& piece) { return static_cast<int>(game.place(piece).column); }
		int row(const Object& piece) { return static_cast<int>(game.place(piece).row); }

		// The snakes stand where they are, unless a test lets them go.
		void holdSnakes()
		{
			for (Object& object : game.getCurrentObjects())
			{
				if (object.exists && object.objClass == Name::of("snake")) { game.placeFor(object).going = false; }
			}
		}

		void still(int count)
		{
			for (int i = 0; i < count; ++i)
			{
				frames(1);
				holdSnakes();
			}
		}

		// The mower driven, a cell a press, `cells` cells that way.
		void drive(KeyCode key, int cells)
		{
			for (int i = 0; i < cells; ++i)
			{
				engine.handleKeyPressed(key);
				still(1);
				engine.handleKeyReleased(key);
				still(1);
			}
		}
	};
}

TEST_CASE("mowline: the mower is drawn over the mown grass it stands on, also grass mown after it was written", "[mowline]")
{
	Meadow play;
	play.drive(KeyCode::W, 4);
	play.drive(KeyCode::D, 4);
	play.drive(KeyCode::S, 4);
	play.still(1);
	const std::vector<Object*>& order = drawingOrder(play.game.getCurrentObjects(), [](const Object& object) { return object.exists && object.isVisible; });
	const auto mower = std::find_if(order.begin(), order.end(), [](const Object* object) { return object->objClass == Name::of("mower"); });
	REQUIRE(mower != order.end());
	const auto mownAfter = std::find_if(mower, order.end(), [](const Object* object) { return object->objClass == Name::of("mown"); });
	CHECK(mownAfter == order.end());
	CHECK(std::count_if(order.begin(), order.end(), [](const Object* object) { return object->objClass == Name::of("mown"); }) == 128);
}

TEST_CASE("mowline: the snakes wander, each body after its own head, and never onto mown grass", "[mowline]")
{
	Played play("descriptions/mowline.xml");
	play.tap(KeyCode::Num1);
	int broken = 0;
	int onMown = 0;
	for (int frame = 0; frame < 1200; ++frame)
	{
		play.frames(1);
		for (const char* name : { "playing.meadow.heads.1", "playing.meadow.heads.2" })
		{
			const Object& head = play.get(name);
			int column = static_cast<int>(play.game.place(head).column);
			int row = static_cast<int>(play.game.place(head).row);
			if (column <= 1 || row <= 1 || column >= 32 || row >= 24) { ++onMown; }
			for (Name link : play.game.place(head).chainLinks)
			{
				const Object& piece = play.get(link.str());
				const int linkColumn = static_cast<int>(play.game.place(piece).column);
				const int linkRow = static_cast<int>(play.game.place(piece).row);
				if (std::abs(linkColumn - column) + std::abs(linkRow - row) != 1) { ++broken; }
				column = linkColumn;
				row = linkRow;
			}
		}
	}
	CHECK(play.state() == "playing");
	CHECK(broken == 0);
	CHECK(onMown == 0);
	CHECK(play.get("playing.status").variable.at("mown") == Approx(108.0f));
}
