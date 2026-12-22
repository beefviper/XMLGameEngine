// test_starleap.cpp
// XML Game Engine
// author: beefviper
// date: Dec 18, 2026
//
// Catch2 tests for starleap.xml and what it brought: a map whose <gap>
// tiles are no cell (a star of hexagons), <leap> moves over any piece that
// take nothing and may run on until the piece is placed where it stands,
// <toward class> with the live number arrived, and the computer bringing
// its marbles across.

#include "played.h"
#include "turns.h"

#include <catch2/catch_test_macros.hpp>

#include <cmath>
#include <string>
#include <vector>

using namespace xge;
using played::Played;

namespace
{
	int cell(float number) { return static_cast<int>(std::lround(number)); }

	struct Star : Played
	{
		// Two players at the keyboard, or one against the computer.
		explicit Star(bool computer = false) : Played("descriptions/starleap.xml")
		{
			tap(computer ? KeyCode::Num1 : KeyCode::Num2);
			frames(2);
			for (const Object& object : game.getCurrentObjects())
			{
				if (object.objClass == "red" && object.onCells) { boardMap = game.mapOf(object).name; break; }
			}
		}

		Name boardMap;

		Object& cursor() { return get("cursor"); }
		float turn() { return turns::number(game); }
		int column(const Object& object) { return cell(game.place(object).column); }
		int row(const Object& object) { return cell(game.place(object).row); }

		std::vector<Object*> marbles(const std::string& objClass)
		{
			std::vector<Object*> found;
			for (Object& object : game.getCurrentObjects())
			{
				if (object.exists && object.isVisible && object.onCells && object.objClass == objClass && game.mapOf(object).name == boardMap) { found.push_back(&object); }
			}
			return found;
		}

		// The class of the marble in that cell, or "".
		std::string at(int column, int row)
		{
			for (const char* objClass : { "red", "green" })
			{
				for (Object* marble : marbles(objClass))
				{
					if (this->column(*marble) == column && this->row(*marble) == row) { return objClass; }
				}
			}
			return "";
		}

		// The cursor set on a cell, and Space pressed there.
		void press(int column, int row)
		{
			game.cellMaps().putInCell(cursor(), column, row);
			frames(1);
			tap(KeyCode::Space);
			frames(1);
		}

		void move(int fromColumn, int fromRow, int toColumn, int toRow)
		{
			press(fromColumn, fromRow);
			press(toColumn, toRow);
		}

		// A marble set in a cell by hand, to lay out a position.
		void lay(Object& marble, int column, int row)
		{
			game.cellMaps().putInCell(marble, column, row);
		}

		void untilRed()
		{
			for (int i = 0; i < 1800 && turn() != 1.0f && state() == "playing"; ++i) { frames(1); }
		}
	};
}

TEST_CASE("starleap.xml: the star's gap tiles are no cell, and the cursor does not hop onto one", "[starleap]")
{
	Star star;
	const Object::MapPlace& map = star.game.mapOf(star.cursor());
	CHECK(map.hex);
	CHECK(map.isCell(9, 5));
	CHECK_FALSE(map.isCell(9, 4));
	CHECK(map.isCell(10, 4));
	CHECK_FALSE(map.isCell(1, 1));
	star.game.cellMaps().putInCell(star.cursor(), 9, 5);
	star.frames(1);
	star.tap(KeyCode::W);
	star.frames(2);
	CHECK(star.column(star.cursor()) == 9);
	CHECK(star.row(star.cursor()) == 5);
	CHECK(star.marbles("red").size() == 10);
	CHECK(star.marbles("green").size() == 10);
}

TEST_CASE("starleap.xml: a marble steps to the cell beside it and the turn passes", "[starleap]")
{
	Star star;
	star.move(10, 4, 10, 5);
	CHECK(star.at(10, 5) == "red");
	CHECK(star.at(10, 4).empty());
	CHECK(star.turn() == 2.0f);
	// Two cells away is no step.
	star.move(8, 14, 8, 12);
	CHECK(star.at(8, 14) == "green");
	CHECK(star.turn() == 2.0f);
}

TEST_CASE("starleap.xml: leaps take nothing, run on, never end where they began, and stop where the marble is placed", "[starleap]")
{
	Star star;
	// A red to leap with at (10,6), a red at (10,7) and a green at (10,9)
	// to leap over.
	std::vector<Object*> reds = star.marbles("red");
	std::vector<Object*> greens = star.marbles("green");
	star.lay(*reds[0], 10, 6);
	star.lay(*reds[1], 10, 7);
	star.lay(*greens[0], 10, 9);
	star.frames(1);
	REQUIRE(star.at(10, 6) == "red");

	star.move(10, 6, 10, 8);
	CHECK(star.at(10, 8) == "red");
	CHECK(star.at(10, 7) == "red");
	CHECK(star.turn() == 1.0f);
	// Back where it began is refused.
	star.press(10, 6);
	CHECK(star.at(10, 8) == "red");
	CHECK(star.at(10, 6).empty());
	CHECK(star.turn() == 1.0f);
	// On over the green, which stays.
	star.press(10, 10);
	CHECK(star.at(10, 10) == "red");
	CHECK(star.at(10, 9) == "green");
	CHECK(star.turn() == 1.0f);
	// Placed where it stands: the run is over.
	star.press(10, 10);
	CHECK(star.at(10, 10) == "red");
	CHECK(star.turn() == 2.0f);
	CHECK(star.marbles("red").size() == 10);
	CHECK(star.marbles("green").size() == 10);
}

TEST_CASE("starleap.xml: arrived counts the marbles in the far point, and ten win", "[starleap]")
{
	Star star;
	std::vector<Object*> reds = star.marbles("red");
	std::vector<Object*> greens = star.marbles("green");
	// The greens out of the way along the middle, the reds into their place.
	for (std::size_t i = 0; i < greens.size(); ++i) { star.lay(*greens[i], 5 + static_cast<int>(i), 9); }
	std::vector<std::pair<int, int>> point;
	for (int row = 14; row <= 17; ++row)
	{
		for (int column = 5; column <= 22 - row; ++column) { point.emplace_back(column, row); }
	}
	REQUIRE(point.size() == 10);
	for (std::size_t i = 0; i < 9; ++i) { star.lay(*reds[i], point[i].first, point[i].second); }
	star.frames(2);
	CHECK(star.state() == "playing");
	CHECK(star.game.pieceMoves(*reds[0]).arrived == 1.0f);
	CHECK(star.game.pieceMoves(*reds[9]).arrived == 0.0f);
	star.lay(*reds[9], point[9].first, point[9].second);
	star.frames(2);
	CHECK(star.state() == "over");
	CHECK(star.get("winner").lookName() == "red");
}

TEST_CASE("starleap.xml: the mouse takes the cursor to the cell under it, never a gap", "[starleap][mouse]")
{
	Star star;
	const auto mouse = [&](float x, float y)
	{
		Controls controls;
		controls.pointerInside = true;
		controls.pointerX = x;
		controls.pointerY = y;
		star.engine.handleControls(controls);
		star.frames(1);
	};
	const Object::MapPlace& map = star.game.mapOf(star.cursor());
	const Vector2f inside = map.middleOf(11, 6);
	mouse(inside.x + 3.0f, inside.y - 2.0f);
	CHECK(star.column(star.cursor()) == 11);
	CHECK(star.row(star.cursor()) == 6);
	const Vector2f gap = map.middleOf(2, 2);
	mouse(gap.x, gap.y);
	CHECK(star.column(star.cursor()) == 11);
	CHECK(star.row(star.cursor()) == 6);
}

TEST_CASE("starleap.xml: the computer brings a green marble out toward red's point", "[starleap][think]")
{
	Star star(true);
	int before = 0;
	for (Object* green : star.marbles("green")) { before += star.row(*green); }
	star.move(10, 4, 10, 5);
	star.untilRed();
	REQUIRE(star.state() == "playing");
	REQUIRE(star.turn() == 1.0f);
	int after = 0;
	for (Object* green : star.marbles("green")) { after += star.row(*green); }
	CHECK(after < before);
}

TEST_CASE("starleap.xml: a green marble left in red's far point counts as red's", "[starleap]")
{
	Star star;
	std::vector<Object*> reds = star.marbles("red");
	std::vector<Object*> greens = star.marbles("green");
	// Every green out along the middle but one, which stays in its own
	// point, red's goal; nine reds fill the rest of it.
	std::vector<std::pair<int, int>> point;
	for (int row = 14; row <= 17; ++row)
	{
		for (int column = 5; column <= 22 - row; ++column) { point.emplace_back(column, row); }
	}
	REQUIRE(point.size() == 10);
	for (std::size_t i = 1; i < greens.size(); ++i) { star.lay(*greens[i], 5 + static_cast<int>(i), 9); }
	star.lay(*greens[0], point[9].first, point[9].second);
	for (std::size_t i = 0; i < 8; ++i) { star.lay(*reds[i], point[i].first, point[i].second); }
	star.frames(2);
	// Nine of ten holes covered: not yet.
	CHECK(star.state() == "playing");
	star.lay(*reds[8], point[8].first, point[8].second);
	star.frames(2);
	CHECK(star.state() == "over");
	CHECK(star.get("winner").lookName() == "red");
}

TEST_CASE("starleap.xml: the same board three times, the same side to move, is a draw", "[starleap]")
{
	Star star;
	for (int round = 0; round < 2; ++round)
	{
		REQUIRE(star.state() == "playing");
		star.move(10, 4, 10, 5);
		star.move(8, 14, 8, 13);
		REQUIRE(star.at(8, 13) == "green");
		star.move(10, 5, 10, 4);
		star.move(8, 13, 8, 14);
	}
	// The board after red's first move, a third time.
	star.move(10, 4, 10, 5);
	star.frames(1);
	CHECK(star.state() == "over");
	CHECK(star.get("winner").lookName() == "draw");
}
