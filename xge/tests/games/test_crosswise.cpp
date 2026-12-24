// test_crosswise.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026
//
// The mouse on the hexagons of crosswise.xml.
// How the game is played is tested in games/tests/crosswise.xml.

#include "played.h"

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
		Board() : Played("descriptions/crosswise.xml")
		{
			tap(KeyCode::Num2);
			frames(2);
			for (const Object& object : game.getCurrentObjects())
			{
				if (object.objClass == "red" && object.onCells) { boardMap = game.mapOf(object).name; break; }
			}
		}

		Name boardMap;

		Object& cursor() { return get("cursor"); }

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
	};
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
