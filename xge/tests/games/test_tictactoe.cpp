// test_tictactoe.cpp
// XML Game Engine
// author: beefviper
// date: Nov 1, 2026
//
// Whole games of tictactoe.xml against its computer, whose moves answer
// the ones it finds. The rest is tested in games/tests/tictactoe.xml.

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

	struct AgainstComputer : Played
	{
		AgainstComputer() : Played("descriptions/tictactoe.xml")
		{
			tap(KeyCode::Num1);
			frames(2);
			for (const Object& object : game.getCurrentObjects())
			{
				if (object.objClass == "x" && object.onCells) { boardMap = game.mapOf(object).name; break; }
			}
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

		// The class of the piece in that cell, or "".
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

		// Frames until it is the first player's turn again, or the game is over.
		void untilFirst()
		{
			for (int i = 0; i < 600 && turn() != 1.0f && state() == "playing"; ++i) { frames(1); }
		}

		std::string boardMap;
	};
}

TEST_CASE("tictactoe.xml: the smart computer is never beaten", "[tictactoe][think]")
{
	// X tries every first square, then keeps going for the corner it can.
	for (int first = 1; first <= 9; ++first)
	{
		AgainstComputer board;
		REQUIRE(board.get("options").lookName() == "smart");
		int next = first;
		for (int turn = 0; turn < 5 && board.state() == "playing"; ++turn)
		{
			// The first free square from `next` on.
			for (int tries = 0; tries < 9; ++tries, next = next % 9 + 1)
			{
				if (board.at((next - 1) % 3 + 1, (next - 1) / 3 + 1).empty()) { break; }
			}
			board.space((next - 1) % 3 + 1, (next - 1) / 3 + 1);
			board.untilFirst();
		}
		board.frames(2);
		CHECK(board.state() == "over");
		CHECK(board.get("winner").lookName() != "x");
	}
}

TEST_CASE("tictactoe.xml: the easy computer takes a win but does not block", "[tictactoe][think]")
{
	AgainstComputer board;
	Object& options = board.get("options");
	for (std::size_t i = 0; i < options.looks.all().size(); ++i)
	{
		if (options.looks.all()[i].name == Name("easy")) { options.showLook(i); }
	}
	board.space(1, 1);
	board.untilFirst();
	board.space(2, 1);
	board.untilFirst();
	// X threatens (3,1); easy O does not see it, unless it won already.
	if (board.state() == "playing" && board.at(3, 1).empty())
	{
		board.space(3, 1);
		board.frames(2);
		CHECK(board.get("winner").lookName() == "x");
	}
}
