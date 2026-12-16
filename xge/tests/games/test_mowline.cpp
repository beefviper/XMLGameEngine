// test_mowline.cpp
// XML Game Engine
// author: beefviper
// date: Dec 16, 2026
//
// Catch2 tests for games/descriptions/mowline.xml, the area-claiming game:
// the mower leaves a line of cuts in the tall grass (<trail>), and back on
// mown grass the line and every patch it shuts off with no snake in it are
// mown (<fill>). A snake meeting the mower out in the tall grass bites.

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

TEST_CASE("mowline: the mower starts on the mown edge, nothing claimed yet", "[mowline]")
{
	Meadow play;
	CHECK(play.column(play.mower()) == 16);
	CHECK(play.row(play.mower()) == 24);
	CHECK(play.status("mown") == Approx(108.0f));
	CHECK(play.status("percent") == Approx(0.0f));
	CHECK(play.count("cut") == 0);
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

TEST_CASE("mowline: out in the tall grass the mower leaves a line of cuts, never on its first step", "[mowline]")
{
	Meadow play;
	play.drive(KeyCode::W, 1);
	CHECK(play.row(play.mower()) == 23);
	CHECK(play.count("cut") == 0);
	play.drive(KeyCode::W, 3);
	CHECK(play.row(play.mower()) == 20);
	CHECK(play.count("cut") == 3);
	// Its own line stops it.
	play.drive(KeyCode::S, 1);
	CHECK(play.row(play.mower()) == 20);
}

TEST_CASE("mowline: back on mown grass the line is mown, and the patch it shuts off", "[mowline]")
{
	Meadow play;
	play.drive(KeyCode::W, 4);
	play.drive(KeyCode::D, 4);
	play.drive(KeyCode::S, 4);
	CHECK(play.row(play.mower()) == 24);
	CHECK(play.column(play.mower()) == 20);
	play.still(1);
	// Ten cuts and the cell it left are mown, and the nine cells they shut in.
	CHECK(play.count("cut") == 0);
	CHECK(play.status("mown") == Approx(128.0f));
	CHECK(play.status("percent") == Approx(3.0f));
	CHECK(play.status("score") == Approx(200.0f));
}

TEST_CASE("mowline: a patch with a snake in it stays tall", "[mowline]")
{
	Meadow play;
	// Straight up the middle: a snake each side, so only the line is mown.
	play.drive(KeyCode::W, 23);
	play.still(1);
	CHECK(play.row(play.mower()) == 1);
	CHECK(play.status("mown") == Approx(130.0f));

	// Up again at column 26: the strip on the right has no snake.
	play.drive(KeyCode::D, 10);
	play.drive(KeyCode::S, 23);
	play.still(1);
	CHECK(play.status("mown") == Approx(130.0f + 22.0f + 110.0f));
}

TEST_CASE("mowline: driven into a snake out in the tall grass, the mower is bitten and the line grows back", "[mowline]")
{
	Meadow play;
	play.drive(KeyCode::W, 17);
	CHECK(play.row(play.mower()) == 7);
	play.drive(KeyCode::A, 3);
	CHECK(play.column(play.mower()) == 13);
	CHECK(play.count("cut") > 0);
	play.drive(KeyCode::A, 1);
	CHECK(play.state() == "bitten");
	play.still(100);
	CHECK(play.state() == "playing");
	CHECK(play.status("lives") == Approx(2.0f));
	CHECK(play.count("cut") == 0);
	CHECK(play.column(play.mower()) == 16);
	CHECK(play.row(play.mower()) == 24);
	CHECK(play.status("mown") == Approx(108.0f));
}

TEST_CASE("mowline: three quarters mown clears the meadow; the next has faster snakes", "[mowline]")
{
	Meadow play;
	play.drive(KeyCode::W, 4);
	play.drive(KeyCode::D, 4);
	play.drive(KeyCode::S, 4);
	play.still(1);
	REQUIRE(play.status("mown") == Approx(128.0f));
	play.game.setVariable(Name::of("playing.status"), Name::of("percent"), 75.0f);
	play.still(1);
	CHECK(play.state() == "cleared");
	play.still(130);
	CHECK(play.state() == "playing");
	CHECK(play.status("level") == Approx(2.0f));
	CHECK(play.status("speed") == Approx(7.0f));
	CHECK(play.status("mown") == Approx(108.0f));
	CHECK(play.status("percent") == Approx(0.0f));
	CHECK(play.column(play.mower()) == 16);
	CHECK(play.row(play.mower()) == 24);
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
