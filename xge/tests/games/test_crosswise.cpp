// test_crosswise.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026
//
// Catch2 tests for crosswise.xml and what it brought: a map of hexagons
// (<cells><hex /></cells>: each row half a cell further right, six cells
// beside each), a <connects> check that finds a chain from one edge to
// another, the mouse on hexagons, and the computer reading wins and how
// near each side is from those checks.

#include "played.h"
#include "turns.h"

#include <catch2/catch_test_macros.hpp>

#include <cmath>
#include <string>

using namespace xge;
using played::Played;

namespace
{
	int cell(float number) { return static_cast<int>(std::lround(number)); }

	struct Board : Played
	{
		// Two players at the keyboard, or one against the computer.
		explicit Board(bool computer = false) : Played("descriptions/crosswise.xml")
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

		void to(int column, int row)
		{
			while (cell(game.place(cursor()).column) < column) { tap(KeyCode::D); }
			while (cell(game.place(cursor()).column) > column) { tap(KeyCode::A); }
			while (cell(game.place(cursor()).row) < row) { tap(KeyCode::S); }
			while (cell(game.place(cursor()).row) > row) { tap(KeyCode::W); }
		}

		void put(int column, int row)
		{
			to(column, row);
			tap(KeyCode::Space);
			frames(1);
		}

		// The class of the stone in that cell, or "".
		std::string at(int column, int row)
		{
			for (Object& object : game.getCurrentObjects())
			{
				if (object.exists && object.isVisible && object.onCells && object.isCopy() && game.mapOf(object).name == boardMap
					&& cell(game.place(object).column) == column && cell(game.place(object).row) == row)
				{
					return object.objClass;
				}
			}
			return "";
		}

		// Frames until it is red's turn again, or the game is over.
		void untilRed()
		{
			for (int i = 0; i < 900 && turn() != 1.0f && state() == "playing"; ++i) { frames(1); }
		}
	};
}

TEST_CASE("crosswise.xml: each row of hexagons sits half a cell further right than the one above", "[crosswise]")
{
	Board board;
	const Object::MapPlace& map = board.game.mapOf(board.cursor());
	CHECK(map.hex);
	board.to(1, 1);
	const float first = board.cursor().position.x;
	board.to(1, 2);
	CHECK(board.cursor().position.x == first + 16.0f);
	board.to(2, 2);
	CHECK(board.cursor().position.x == first + 48.0f);
	CHECK(map.middleOf(1, 2).x - map.middleOf(1, 1).x == 16.0f);
	CHECK(map.middleOf(1, 2).y - map.middleOf(1, 1).y == 28.0f);
}

TEST_CASE("crosswise.xml: a stone goes in any free cell, never a taken one", "[crosswise]")
{
	Board board;
	board.put(6, 6);
	CHECK(board.at(6, 6) == "red");
	CHECK(board.turn() == 2.0f);
	board.put(6, 6);
	CHECK(board.turn() == 2.0f);
	board.put(7, 5);
	CHECK(board.at(7, 5) == "blue");
	CHECK(board.turn() == 1.0f);
}

TEST_CASE("crosswise.xml: red wins joining the top and bottom, cell beside cell", "[crosswise]")
{
	Board board;
	// Straight down a column is a chain: the cell below is beside it.
	for (int row = 1; row <= 11; ++row)
	{
		REQUIRE(board.state() == "playing");
		board.put(4, row);
		if (row < 11) { board.put(10, row); }
	}
	board.frames(1);
	CHECK(board.state() == "over");
	CHECK(board.get("winner").lookName() == "red");
}

TEST_CASE("crosswise.xml: blue wins joining the left and right; a slant of cells not beside each other wins nothing", "[crosswise]")
{
	Board board;
	// Red down the long slant: each a column and a row on, which is not
	// beside the one before on hexagons. Blue goes across row 6 and slips
	// between two of red's to row 5, up and to the right being beside.
	const int blueRows[11]{ 6, 6, 6, 6, 6, 5, 5, 5, 5, 5, 5 };
	for (int step = 1; step <= 11; ++step)
	{
		REQUIRE(board.state() == "playing");
		board.put(step, step);
		board.put(step, blueRows[step - 1]);
	}
	board.frames(1);
	CHECK(board.state() == "over");
	CHECK(board.get("winner").lookName() == "blue");
}

TEST_CASE("crosswise.xml: the cursor follows the mouse onto the hexagon under it", "[crosswise][mouse]")
{
	Board board;
	const auto mouse = [&](float x, float y, bool left)
	{
		Controls controls;
		controls.pointerInside = true;
		controls.pointerX = x;
		controls.pointerY = y;
		board.engine.handleControls(controls);
		if (left)
		{
			board.engine.handleKeyPressed(KeyCode::MouseLeft);
			board.engine.handleKeyReleased(KeyCode::MouseLeft);
		}
		board.frames(1);
	};
	const Object::MapPlace& map = board.game.mapOf(board.cursor());
	const Vector2f middle = map.middleOf(3, 8);
	mouse(middle.x + 4.0f, middle.y - 3.0f, false);
	CHECK(cell(board.game.place(board.cursor()).column) == 3);
	CHECK(cell(board.game.place(board.cursor()).row) == 8);
	mouse(middle.x, middle.y, true);
	CHECK(board.at(3, 8) == "red");
	// Off the board, the cursor stays where it was.
	mouse(20.0f, 20.0f, false);
	CHECK(cell(board.game.place(board.cursor()).column) == 3);
	CHECK(cell(board.game.place(board.cursor()).row) == 8);
}

TEST_CASE("crosswise.xml: the computer answers near red's stones, and stops a straight run down the board", "[crosswise][think]")
{
	Board board(true);
	board.put(6, 6);
	board.untilRed();
	REQUIRE(board.state() == "playing");
	// Its stone is within two cells of the middle.
	int blues = 0;
	for (int row = 4; row <= 8; ++row)
	{
		for (int column = 4; column <= 8; ++column) { blues += board.at(column, row) == "blue" ? 1 : 0; }
	}
	CHECK(blues == 1);

	for (int row = 1; row <= 11 && board.state() == "playing"; ++row)
	{
		if (!board.at(6, row).empty()) { continue; }
		board.put(6, row);
		board.untilRed();
	}
	CHECK_FALSE((board.state() == "over" && board.get("winner").lookName() == "red"));
}
