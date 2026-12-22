// test_cornerhop.cpp
// XML Game Engine
// author: beefviper
// date: Dec 22, 2026
//
// Catch2 tests for cornerhop.xml: Starleap's steps, leaps and <toward> on a
// square board, eight ways each; the far corner filled wins; the computer
// brings its pieces across.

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

	struct Corners : Played
	{
		// Two players at the keyboard, or one against the computer.
		explicit Corners(bool computer = false) : Played("descriptions/cornerhop.xml")
		{
			tap(computer ? KeyCode::Num1 : KeyCode::Num2);
			frames(2);
		}

		Object& cursor() { return get("cursor"); }
		float turn() { return turns::number(game); }

		std::vector<Object*> pieces(const std::string& objClass)
		{
			std::vector<Object*> found;
			for (Object& object : game.getCurrentObjects())
			{
				if (object.exists && object.isVisible && object.onCells && object.objClass == objClass) { found.push_back(&object); }
			}
			return found;
		}

		// The class of the piece in that square, or "".
		std::string at(int column, int row)
		{
			for (const char* objClass : { "red", "green" })
			{
				for (Object* piece : pieces(objClass))
				{
					if (cell(game.place(*piece).column) == column && cell(game.place(*piece).row) == row) { return objClass; }
				}
			}
			return "";
		}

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
	};
}

TEST_CASE("cornerhop.xml: ten each in opposite corners, red to move", "[cornerhop]")
{
	Corners board;
	CHECK(board.pieces("red").size() == 10);
	CHECK(board.pieces("green").size() == 10);
	CHECK(board.at(1, 1) == "red");
	CHECK(board.at(8, 8) == "green");
	CHECK(board.turn() == 1.0f);
}

TEST_CASE("cornerhop.xml: a piece steps on a slant, and the turn passes", "[cornerhop]")
{
	Corners board;
	board.move(4, 1, 5, 2);
	CHECK(board.at(5, 2) == "red");
	CHECK(board.at(4, 1).empty());
	CHECK(board.turn() == 2.0f);
}

TEST_CASE("cornerhop.xml: hops over pieces of either side run on, taking nothing, until put down where it stands", "[cornerhop]")
{
	Corners board;
	// Over (2,2) to (3,3), then over green's piece put on (4,4) to (5,5).
	board.game.cellMaps().putInCell(*board.pieces("green").front(), 4, 4);
	board.frames(1);
	board.move(1, 1, 3, 3);
	CHECK(board.at(3, 3) == "red");
	CHECK(board.turn() == 1.0f);
	board.press(5, 5);
	CHECK(board.at(5, 5) == "red");
	board.press(5, 5);
	CHECK(board.turn() == 2.0f);
	CHECK(board.pieces("green").size() == 10);
}

TEST_CASE("cornerhop.xml: the far corner full, one of them red's, wins", "[cornerhop]")
{
	Corners board;
	// Green's corner: every square but (8,8) red's, green's last piece
	// still there; red's last piece steps into the square left.
	const int corner[][2] = { { 8, 5 }, { 7, 6 }, { 8, 6 }, { 6, 7 }, { 7, 7 }, { 8, 7 }, { 5, 8 }, { 6, 8 }, { 7, 8 } };
	std::vector<Object*> reds = board.pieces("red");
	std::vector<Object*> greens = board.pieces("green");
	for (std::size_t i = 0; i < greens.size(); ++i) { board.game.cellMaps().putInCell(*greens[i], 1 + static_cast<int>(i % 4), 1 + static_cast<int>(i / 4)); }
	board.game.cellMaps().putInCell(*greens.back(), 8, 8);
	for (std::size_t i = 0; i < 9; ++i) { board.game.cellMaps().putInCell(*reds[i], corner[i][0] - (i == 0 ? 1 : 0), corner[i][1]); }
	board.game.cellMaps().putInCell(*reds[9], 3, 6);
	board.frames(1);
	REQUIRE(board.state() == "playing");
	board.move(7, 5, 8, 5);
	board.frames(2);
	CHECK(board.state() == "over");
	CHECK(board.get("winner").lookName() == "red");
}

TEST_CASE("cornerhop.xml: against the computer, green moves a piece out of its corner", "[cornerhop][think]")
{
	Corners board(true);
	board.move(4, 1, 5, 2);
	for (int i = 0; i < 1800 && board.turn() != 1.0f; ++i) { board.frames(1); }
	REQUIRE(board.turn() == 1.0f);
	int out = 0;
	for (Object* piece : board.pieces("green")) { out += cell(board.game.place(*piece).column) + cell(board.game.place(*piece).row) < 13 ? 1 : 0; }
	CHECK(out == 1);
}

TEST_CASE("cornerhop.xml: the same board three times, the same side to move, is a draw", "[cornerhop]")
{
	Corners board;
	for (int round = 0; round < 2; ++round)
	{
		REQUIRE(board.state() == "playing");
		board.move(4, 1, 5, 2);
		board.move(5, 8, 4, 7);
		REQUIRE(board.at(4, 7) == "green");
		board.move(5, 2, 4, 1);
		board.move(4, 7, 5, 8);
	}
	// The board after red's first move, a third time.
	board.move(4, 1, 5, 2);
	board.frames(1);
	CHECK(board.state() == "over");
	CHECK(board.get("winner").lookName() == "draw");
}
