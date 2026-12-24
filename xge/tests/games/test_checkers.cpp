// test_checkers.cpp
// XML Game Engine
// author: beefviper
// date: Oct 31, 2026
//
// What Checkers' own tests (games/tests/checkers.xml) cannot say: the mouse,
// the computer thinking on its own thread, and the board games watched from
// 0 on their titles.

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
		// Two players at the keyboard, or (computer) red against it.
		explicit Board(bool computer = false) : Played("descriptions/checkers.xml")
		{
			tap(computer ? KeyCode::Num1 : KeyCode::Num2);
			frames(2);
		}

		// Frames until it is red's turn again, at most `most`.
		void untilRed(int most = 600)
		{
			for (int i = 0; i < most && turn() != 1.0f && state() == "playing"; ++i) { frames(1); }
		}

		Object& cursor() { return get("cursor"); }
		float turn() { return turns::number(game); }

		// The cursor walked to that dark square with the keys: up and down to
		// its row (each a dark square of the next row), then along it.
		void to(int column, int row)
		{
			for (int i = 0; i < 8 && cell(game.place(cursor()).row) < row; ++i) { tap(KeyCode::S); }
			for (int i = 0; i < 8 && cell(game.place(cursor()).row) > row; ++i) { tap(KeyCode::W); }
			for (int i = 0; i < 8 && cell(game.place(cursor()).column) < column; ++i) { tap(KeyCode::D); }
			for (int i = 0; i < 8 && cell(game.place(cursor()).column) > column; ++i) { tap(KeyCode::A); }
			REQUIRE(cell(game.place(cursor()).column) == column);
			REQUIRE(cell(game.place(cursor()).row) == row);
		}

		// Space on that square.
		void space(int column, int row)
		{
			to(column, row);
			tap(KeyCode::Space);
			frames(1);
		}

		// The piece of that side on that square, or null.
		Object* at(const std::string& side, int column, int row)
		{
			for (Object& object : game.getCurrentObjects())
			{
				if (object.exists && object.isVisible && object.objClass == side && object.onCells
					&& cell(game.place(object).column) == column && cell(game.place(object).row) == row)
				{
					return &object;
				}
			}
			return nullptr;
		}
	};
}

TEST_CASE("board games: 0 on the title, and the computer plays both sides", "[think][watch]")
{
	for (const char* name : { "reversi", "fourinarow", "tictactoe", "crosswise", "crownfall", "foxfold", "millward", "starleap", "cornerhop", "dotsandboxes", "backgammon" })
	{
		INFO(name);
		Played board(std::string("descriptions/") + name + ".xml");
		board.tap(KeyCode::Num0);
		board.frames(2);
		REQUIRE(board.state() == "playing");
		int turns = 0;
		float was = turns::number(board.game);
		for (int frame = 0; frame < 6000 && turns < 3 && board.state() == "playing"; ++frame)
		{
			board.frames(1);
			if (turns::number(board.game) != was) { ++turns; was = turns::number(board.game); }
		}
		CHECK(turns == 3);
	}
}

TEST_CASE("checkers.xml: the cursor follows the mouse, and a click picks up and puts down", "[checkers][mouse]")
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
	// The middle of the square in column 3, row 6, then of column 4, row 5.
	mouse(160.0f + 60.0f * 2.5f, 80.0f + 60.0f * 5.5f, false);
	CHECK(cell(board.game.place(board.cursor()).column) == 3);
	CHECK(cell(board.game.place(board.cursor()).row) == 6);
	mouse(160.0f + 60.0f * 2.5f, 80.0f + 60.0f * 5.5f, true);
	CHECK(board.cursor().lookName() == "held");
	mouse(160.0f + 60.0f * 3.5f, 80.0f + 60.0f * 4.5f, true);
	CHECK(board.at("red", 4, 5));
	CHECK(board.cursor().lookName() == "free");
	// Off the board, the cursor stays where it was.
	mouse(20.0f, 20.0f, false);
	CHECK(cell(board.game.place(board.cursor()).column) == 4);
	CHECK(cell(board.game.place(board.cursor()).row) == 5);
}

TEST_CASE("checkers.xml: the computer thinks on its own thread, as it does in a window, and answers the same way", "[checkers][think]")
{
	// Engine::run thinks beside the game; frame by frame the tests think at
	// once. This plays the loop's way, so the thread is run (and, in a
	// XGE_SANITIZE=thread build, checked).
	Board board(true);
	board.game.thinkInBackground(true);
	board.space(3, 6);
	board.space(4, 5);
	REQUIRE(board.turn() == 2.0f);
	board.untilRed(3000);
	CHECK(board.turn() == 1.0f);
	CHECK(board.count("white") == 12);
	int moved = 0;
	for (int column = 1; column <= 8; ++column) { moved += board.at("white", column, 4) ? 1 : 0; }
	CHECK(moved == 1);
}
