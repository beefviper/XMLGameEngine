// test_reversi.cpp
// XML Game Engine
// author: beefviper
// date: Nov 1, 2026
//
// The mouse on the board of reversi.xml.
// How the game is played is tested in games/tests/reversi.xml.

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
		// Two players at the keyboard.
		Board() : Played("descriptions/reversi.xml")
		{
			tap(KeyCode::Num2);
			frames(2);
		}

		Object& cursor() { return get("cursor"); }
		float turn() { return turns::number(game); }

		// The disc on that square: "black", "white" or "".
		std::string at(int column, int row)
		{
			for (Object& object : game.getCurrentObjects())
			{
				if (object.exists && object.isVisible && object.onCells && (object.objClass == "black" || object.objClass == "white")
					&& cell(game.place(object).column) == column && cell(game.place(object).row) == row)
				{
					return object.objClass;
				}
			}
			return "";
		}
	};
}

TEST_CASE("reversi.xml: the cursor follows the mouse, and a click puts a disc", "[reversi][mouse]")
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
	mouse(100.0f + 60.0f * 5.5f, 80.0f + 60.0f * 3.5f, false);
	CHECK(cell(board.game.place(board.cursor()).column) == 6);
	CHECK(cell(board.game.place(board.cursor()).row) == 4);
	mouse(100.0f + 60.0f * 5.5f, 80.0f + 60.0f * 4.5f, true);
	CHECK(board.at(6, 5) == "black");
	CHECK(board.at(5, 5) == "black");
	CHECK(board.turn() == 2.0f);
}
