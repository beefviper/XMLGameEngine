// test_crownfall.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026
//
// Catch2 tests for crownfall.xml, a board game of sliding pieces: a
// <slide> on along a way until a piece or the edge stops it, a <step> or
// slide with class= ending on a piece of that class and taking it, a
// footman made a sage on the far row, a crown taken winning, and the
// computer answering by the same rules.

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
		// Two players at the keyboard, or gold against the computer.
		explicit Board(bool computer = false) : Played("descriptions/crownfall.xml")
		{
			tap(computer ? KeyCode::Num1 : KeyCode::Num2);
			frames(2);
		}

		Object& cursor() { return get("cursor"); }
		float turn() { return turns::number(game); }

		void to(int column, int row)
		{
			while (cell(game.place(cursor()).column) < column) { tap(KeyCode::D); }
			while (cell(game.place(cursor()).column) > column) { tap(KeyCode::A); }
			while (cell(game.place(cursor()).row) < row) { tap(KeyCode::S); }
			while (cell(game.place(cursor()).row) > row) { tap(KeyCode::W); }
		}

		void space(int column, int row)
		{
			to(column, row);
			tap(KeyCode::Space);
			frames(1);
		}

		// A move: the piece taken up, then put down.
		void move(int column, int row, int toColumn, int toRow)
		{
			space(column, row);
			space(toColumn, toRow);
		}

		Object* at(int column, int row)
		{
			for (Object& object : game.getCurrentObjects())
			{
				if (object.exists && object.isVisible && object.onCells && (object.objClass == "gold" || object.objClass == "silver")
					&& cell(game.place(object).column) == column && cell(game.place(object).row) == row)
				{
					return &object;
				}
			}
			return nullptr;
		}

		// The piece on one cell put on another, as if it had always been there.
		void shift(int column, int row, int toColumn, int toRow)
		{
			Object* piece = at(column, row);
			REQUIRE(piece);
			game.placeFor(*piece).column = static_cast<float>(toColumn);
			game.placeFor(*piece).row = static_cast<float>(toRow);
			piece->position = { 190.0f + 70.0f * static_cast<float>(toColumn - 1) + 9.0f, 110.0f + 70.0f * static_cast<float>(toRow - 1) + 9.0f };
			frames(1);
		}

		void clear(int column, int row)
		{
			Object* piece = at(column, row);
			REQUIRE(piece);
			game.despawn(piece->name);
			frames(1);
		}

		float moves(const std::string& side)
		{
			float total = 0.0f;
			for (const Object& object : game.getCurrentObjects())
			{
				if (object.exists && object.isVisible && object.objClass == side) { total += game.pieceMoves(object).count; }
			}
			return total;
		}
	};
}

TEST_CASE("at the start only the footmen can move: forward, straight or on a slant", "[crownfall]")
{
	Board board;
	CHECK(board.moves("gold") == 16.0f);
	CHECK(board.moves("silver") == 16.0f);
	CHECK(board.game.pieceMoves(*board.at(1, 6)).count == 0.0f);
}

TEST_CASE("a tower slides along empty cells and ends on an enemy piece, taking it", "[crownfall]")
{
	Board board;
	board.clear(1, 5);
	// Up: rows 5, 4 and 3 empty, the silver footman on row 2 taken; nothing sideways.
	CHECK(board.game.pieceMoves(*board.at(1, 6)).count == 4.0f);
	const std::string footman = board.at(1, 2)->name;
	board.move(1, 6, 1, 2);
	CHECK(board.at(1, 2)->objClass == "gold");
	CHECK_FALSE(board.has(footman));
	CHECK(board.turn() == 2.0f);
}

TEST_CASE("a slide stops at the first piece: it may not go past one, nor end on its own side", "[crownfall]")
{
	Board board;
	board.clear(1, 5);
	board.move(1, 6, 1, 1);   // past the footman on row 2: no move
	CHECK(board.at(1, 6)->objClass == "gold");
	CHECK(board.turn() == 1.0f);
	// A lance on the slant: (2, 6) to (1, 5) is free, beyond is the edge.
	CHECK(board.game.pieceMoves(*board.at(2, 6)).count == 1.0f);
}

TEST_CASE("a footman takes only on the slant, and becomes a sage on the far row", "[crownfall]")
{
	Board board;
	// Silver footmen straight ahead of gold's at (3, 5) and on its slant: the
	// straight step is blocked, the slanted one takes.
	board.shift(3, 2, 3, 4);
	board.shift(4, 2, 4, 4);
	CHECK(board.game.pieceMoves(*board.at(3, 5)).count == 2.0f);

	// A gold footman one row from the far row, its cell there empty.
	board.clear(2, 1);
	board.clear(2, 2);
	board.shift(2, 5, 2, 2);
	board.move(2, 2, 2, 1);
	REQUIRE(board.at(2, 1));
	CHECK(board.at(2, 1)->objClass == "gold");
	CHECK(board.at(2, 1)->lookName() == "sage");
	CHECK(board.turn() == 2.0f);
}

TEST_CASE("taking the crown wins", "[crownfall]")
{
	Board board;
	board.clear(4, 2);
	board.shift(1, 6, 4, 4);   // a gold tower below the silver crown, the column clear
	board.move(4, 4, 4, 1);
	board.frames(2);
	CHECK(board.state() == "over");
	CHECK(board.get("winner").lookName() == "gold");
}

TEST_CASE("the computer answers gold's move with one of silver's", "[crownfall]")
{
	Board board(true);
	board.move(4, 5, 4, 4);
	REQUIRE(board.turn() == 2.0f);
	for (int i = 0; i < 1200 && board.turn() != 1.0f; ++i) { board.frames(1); }
	CHECK(board.turn() == 1.0f);
	CHECK(board.state() == "playing");
	int silverOnStartRows = 0;
	for (int column = 1; column <= 6; ++column)
	{
		for (int row = 1; row <= 2; ++row)
		{
			if (board.at(column, row) && board.at(column, row)->objClass == "silver") { ++silverOnStartRows; }
		}
	}
	CHECK(silverOnStartRows == 11);
}
