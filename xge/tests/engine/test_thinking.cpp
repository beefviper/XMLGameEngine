// test_thinking.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// A <think> on a thread of its own, as Engine::run does it beside the game.
// Frame by frame the other tests think at once; these play the loop's way, so
// the thread is run (and, in a XGE_SANITIZE=thread build, checked).

#include "played.h"
#include "turns.h"

#include <catch2/catch_test_macros.hpp>

#include <chrono>
#include <cmath>
#include <string>
#include <thread>

using namespace xge;
using played::Played;

namespace
{
	int cell(float number) { return static_cast<int>(std::lround(number)); }

	// A board game against the computer, which thinks on a thread.
	struct Board : Played
	{
		explicit Board(const std::string& file) : Played(file)
		{
			tap(KeyCode::Num1);
			frames(2);
			game.thinkInBackground(true);
		}
		~Board() { game.thinkInBackground(false); }
		Board(const Board&) = delete;
		Board& operator=(const Board&) = delete;

		float turn() { return turns::number(game); }
		int column() { return cell(game.place(get("cursor")).column); }
		int row() { return cell(game.place(get("cursor")).row); }

		// The cursor walked there with the keys, to its row and then along
		// it, and space.
		void space(int toColumn, int toRow)
		{
			for (int i = 0; i < 12 && row() != toRow; ++i) { tap(row() < toRow ? KeyCode::S : KeyCode::W); }
			for (int i = 0; i < 12 && column() != toColumn; ++i) { tap(column() < toColumn ? KeyCode::D : KeyCode::A); }
			REQUIRE(column() == toColumn);
			REQUIRE(row() == toRow);
			tap(KeyCode::Space);
			frames(1);
		}

		// Frames go on while it thinks, until it has moved.
		void untilMyTurn()
		{
			const auto until = std::chrono::steady_clock::now() + std::chrono::seconds(60);
			while (turn() != 1.0f && state() == "playing" && std::chrono::steady_clock::now() < until)
			{
				frames(1);
				std::this_thread::sleep_for(std::chrono::milliseconds(1));
			}
		}

		// How many of a class are in play, in that row or (0) anywhere.
		int inPlay(const std::string& objClass, int inRow = 0)
		{
			int found = 0;
			for (const Object& object : game.getCurrentObjects())
			{
				if (!object.exists || !object.isVisible || !object.onCells || object.objClass != objClass) { continue; }
				if (inRow == 0 || cell(game.place(object).row) == inRow) { ++found; }
			}
			return found;
		}
	};
}

TEST_CASE("the computer thinks on its own thread, as it does in a window, and answers the same way", "[checkers][think]")
{
	Board board("descriptions/checkers.xml");
	board.space(3, 6);
	board.space(4, 5);
	REQUIRE(board.turn() == 2.0f);
	board.untilMyTurn();
	CHECK(board.turn() == 1.0f);
	CHECK(board.inPlay("white") == 12);
	CHECK(board.inPlay("white", 4) == 1);
}

TEST_CASE("a game put away while the computer thinks leaves nothing running", "[dotsandboxes][think]")
{
	Board board("descriptions/dotsandboxes.xml");
	board.space(2, 1);
	CHECK(board.inPlay("redline") == 1);
	board.untilMyTurn();
	CHECK(board.turn() == 1.0f);
	CHECK(board.inPlay("blueline") == 1);

	// The cursor stands on a free place: its turn again, and the game is
	// over mid-thought.
	board.tap(KeyCode::Space);
	board.frames(1);
}
