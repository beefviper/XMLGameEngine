// test_dotsandboxes.cpp
// XML Game Engine
// author: beefviper
// date: Nov 1, 2026
//
// Catch2 tests for dotsandboxes.xml and what it brought: <on class> in a
// piece's <moves> (a put in place of a piece), <put> taking whichever
// piece of the player on its turn fits, <close> in the lines' <moves>
// claiming a box and keeping the turn,
// the computer taking boxes and going again (thinking after the player's
// line is shown), and a cursor that stands only on places still free.
//
// What games/tests/dotsandboxes.xml cannot say yet.

#include "played.h"
#include "turns.h"

#include <catch2/catch_test_macros.hpp>

#include <chrono>
#include <cmath>
#include <set>
#include <string>
#include <thread>

using namespace xge;
using played::Played;

namespace
{
	int cell(float number) { return static_cast<int>(std::lround(number)); }

	struct Dots : Played
	{
		// Two players at the keyboard, or red against the computer.
		explicit Dots(bool computer = false) : Played("descriptions/dotsandboxes.xml")
		{
			tap(computer ? KeyCode::Num1 : KeyCode::Num2);
			frames(2);
		}

		void untilRed()
		{
			for (int i = 0; i < 3000 && turn() != 1.0f && state() == "playing"; ++i) { frames(1); }
		}

		Object& cursor() { return get("cursor"); }
		float turn() { return turns::number(game); }
		float score(const std::string& name) { return get("score").variable.at(name); }

		int column() { return cell(game.place(cursor()).column); }
		int row() { return cell(game.place(cursor()).row); }

		// By the keys: to the row, then along it (only free places).
		void to(int toColumn, int toRow)
		{
			for (int i = 0; i < 12 && row() != toRow; ++i) { tap(row() < toRow ? KeyCode::S : KeyCode::W); }
			for (int i = 0; i < 12 && column() != toColumn; ++i) { tap(column() < toColumn ? KeyCode::D : KeyCode::A); }
		}

		// The pointer over that place on the grid, and a click if wanted.
		void mouse(float x, float y, bool click = false)
		{
			Controls controls;
			controls.pointerInside = true;
			controls.pointerX = x;
			controls.pointerY = y;
			engine.handleControls(controls);
			if (click)
			{
				engine.handleKeyPressed(KeyCode::MouseLeft);
				engine.handleKeyReleased(KeyCode::MouseLeft);
			}
			frames(1);
		}
		static float middleX(float column) { return 180.0f + 40.0f * (column - 0.5f); }
		static float middleY(float row) { return 110.0f + 40.0f * (row - 0.5f); }

		void draw(int column, int row)
		{
			to(column, row);
			tap(KeyCode::Space);
			frames(1);
		}

		// The class of what is in that cell of the grid, or "".
		std::string at(int column, int row)
		{
			for (Object& object : game.getCurrentObjects())
			{
				if (object.exists && object.isVisible && object.onCells && game.mapOf(object).name == "playing.grid"
					&& cell(game.place(object).column) == column && cell(game.place(object).row) == row)
				{
					return object.objClass;
				}
			}
			return "";
		}
	};
}

TEST_CASE("dotsandboxes.xml: the mouse picks the free place nearest it", "[dotsandboxes][mouse]")
{
	Dots board;
	// Just below the middle of the across line at (4,3): that line.
	board.mouse(Dots::middleX(4), Dots::middleY(3) + 5.0f);
	CHECK(board.column() == 4);
	CHECK(board.row() == 3);
	// On a dot: one of the lines beside it, never the dot.
	board.mouse(Dots::middleX(5), Dots::middleY(5));
	CHECK(board.at(board.column(), board.row()).find("slot") != std::string::npos);
	// Inside box (4,4), nearer its left side: the down line at (3,4); a click draws it.
	board.mouse(Dots::middleX(3.8f), Dots::middleY(4));
	CHECK(board.column() == 3);
	CHECK(board.row() == 4);
	board.mouse(Dots::middleX(3.8f), Dots::middleY(4), true);
	CHECK(board.at(3, 4) == "redline");
	// Drawn, it is no place: the nearest free one is taken instead.
	board.mouse(Dots::middleX(3), Dots::middleY(4));
	CHECK(board.at(board.column(), board.row()).find("slot") != std::string::npos);
}

TEST_CASE("dotsandboxes.xml: the computer does not draw a box's third side when it need not", "[dotsandboxes][think]")
{
	Dots board(true);
	// Red's lines: one, then the far corner's while there are some.
	board.draw(2, 1);
	board.untilRed();
	for (int i = 0; i < 6 && board.state() == "playing"; ++i)
	{
		const int places[6][2] = { { 10, 11 }, { 11, 10 }, { 8, 11 }, { 9, 10 }, { 11, 8 }, { 10, 9 } };
		if (board.at(places[i][0], places[i][1]).find("slot") != std::string::npos) { board.draw(places[i][0], places[i][1]); }
		board.untilRed();
	}
	// No box has three sides drawn with red to move: the computer gave none away.
	int given = 0;
	for (int row = 2; row <= 10; row += 2)
	{
		for (int column = 2; column <= 10; column += 2)
		{
			int drawn = 0;
			drawn += board.at(column + 1, row).find("line") != std::string::npos ? 1 : 0;
			drawn += board.at(column - 1, row).find("line") != std::string::npos ? 1 : 0;
			drawn += board.at(column, row + 1).find("line") != std::string::npos ? 1 : 0;
			drawn += board.at(column, row - 1).find("line") != std::string::npos ? 1 : 0;
			given += drawn == 3 ? 1 : 0;
		}
	}
	CHECK(given == 0);
}

TEST_CASE("dotsandboxes.xml: a whole game against the computer comes to an end", "[.long][dotsandboxes][think]")
{
	Dots board(true);
	for (int i = 0; i < 200 && board.state() == "playing"; ++i)
	{
		if (board.turn() == 1.0f)
		{
			bool drawn = false;
			for (int row = 1; row <= 11 && !drawn; ++row)
			{
				for (int column = 1; column <= 11 && !drawn; ++column)
				{
					if (board.at(column, row).find("slot") != std::string::npos)
					{
						board.draw(column, row);
						drawn = true;
					}
				}
			}
		}
		board.untilRed();
	}
	board.frames(1);
	CHECK(board.state() == "over");
	CHECK(board.score("red") + board.score("blue") == 25.0f);
}

TEST_CASE("dotsandboxes.xml: the computer thinks on a thread of its own while the game goes on", "[dotsandboxes][think]")
{
	Dots board(true);
	board.game.thinkInBackground(true);
	board.draw(2, 1);
	CHECK(board.at(2, 1) == "redline");
	// Frames go on while it thinks; then it moves, and it is red's turn.
	const auto until = std::chrono::steady_clock::now() + std::chrono::seconds(60);
	while (board.turn() != 1.0f && board.state() == "playing" && std::chrono::steady_clock::now() < until)
	{
		board.frames(1);
		std::this_thread::sleep_for(std::chrono::milliseconds(1));
	}
	CHECK(board.turn() == 1.0f);
	int blue = 0;
	for (int row = 1; row <= 11; ++row)
	{
		for (int column = 1; column <= 11; ++column) { blue += board.at(column, row) == "blueline" ? 1 : 0; }
	}
	CHECK(blue == 1);
	// Its turn again, then put back mid-thought: nothing is left running wrong.
	board.draw(board.at(4, 1) == "hslot" ? 4 : 6, 1);
	board.frames(1);
	board.game.thinkInBackground(false);
}
