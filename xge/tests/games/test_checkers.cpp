// test_checkers.cpp
// XML Game Engine
// author: beefviper
// date: Oct 31, 2026
//
// Catch2 tests for checkers.xml and what it brought: a board game piece's
// <moves> (steps, jumps, forced jumps, a king's own set, <promote>), the
// cursor's <pick> and <place>, a run of jumps that must be finished, the
// live number `moves` that tells a side it is stuck, and the computer's
// <think>; the marks, options, put back and mouse play.

#include "played.h"
#include "turns.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <cmath>
#include <string>
#include <utility>
#include <vector>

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

		// Every piece off the board but these: (side, column, row) each.
		struct Piece
		{
			const char* side;
			int column;
			int row;
		};
		void only(std::initializer_list<Piece> pieces)
		{
			int red = 0;
			int white = 0;
			for (Object& object : game.getCurrentObjects())
			{
				if (object.objClass != "red" && object.objClass != "white") { continue; }
				const Piece* keep = nullptr;
				int seen = 0;
				for (const Piece& piece : pieces)
				{
					if (piece.side != object.objClass) { continue; }
					if (seen++ == (object.objClass == "red" ? red : white)) { keep = &piece; }
				}
				int& next = object.objClass == "red" ? red : white;
				if (!keep) { game.despawn(object.name); continue; }
				++next;
				game.placeFor(object).column = static_cast<float>(keep->column);
				game.placeFor(object).row = static_cast<float>(keep->row);
				object.position = { 100.0f + 60.0f * static_cast<float>(keep->column) + 4.0f, 20.0f + 60.0f * static_cast<float>(keep->row) + 4.0f };
			}
			frames(1);
		}

		float sum(const std::string& side)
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

TEST_CASE("checkers.xml: the board is set, red to move, the cursor over red's men", "[checkers]")
{
	Board board;
	REQUIRE(board.state() == "playing");
	CHECK(board.count("red") == 12);
	CHECK(board.count("white") == 12);
	CHECK(board.cursor().lookName() == "free");
	CHECK(board.get("reds").lookName() == "moving");
	CHECK(board.at("red", 1, 8));
	CHECK(board.at("white", 8, 1));
	CHECK_FALSE(board.at("red", 2, 8));
	// Only the front row can move: one way from the edge, two from the others.
	CHECK(board.sum("red") == 7.0f);
	CHECK(board.sum("white") == 7.0f);
	CHECK(board.game.pieceMoves(*board.at("red", 1, 6)).count == 1.0f);
	CHECK(board.game.pieceMoves(*board.at("red", 3, 6)).count == 2.0f);
	CHECK(board.game.pieceMoves(*board.at("red", 2, 7)).count == 0.0f);
}

TEST_CASE("checkers.xml: a man steps forward on a slant, and the turn passes", "[checkers]")
{
	Board board;
	board.space(3, 6);
	CHECK(board.cursor().lookName() == "held");
	CHECK(board.game.pickerOf(board.cursor()).picked == board.at("red", 3, 6)->name);
	board.space(4, 5);
	CHECK(board.at("red", 4, 5));
	CHECK_FALSE(board.at("red", 3, 6));
	CHECK(board.cursor().lookName() == "free");
	CHECK(board.turn() == 2.0f);
	CHECK(board.get("whites").lookName() == "moving");
	CHECK(board.game.pickerOf(board.cursor()).picked.empty());
}

TEST_CASE("checkers.xml: what is no move is refused, and so is the other side's piece", "[checkers]")
{
	Board board;
	// A white piece on red's turn, and a red man that cannot move.
	board.space(2, 3);
	CHECK(board.cursor().lookName() == "free");
	board.space(2, 7);
	CHECK(board.cursor().lookName() == "free");

	// Backwards, two squares: neither is a move. Straight ahead is a light
	// square, which the cursor never stops on.
	board.space(3, 6);
	REQUIRE(board.cursor().lookName() == "held");
	board.space(4, 7);
	board.space(5, 4);
	CHECK(board.at("red", 3, 6));
	CHECK(board.cursor().lookName() == "held");

	// Space on another of red's own: that one is held instead.
	board.space(5, 6);
	CHECK(board.game.pickerOf(board.cursor()).picked == board.at("red", 5, 6)->name);
	board.space(6, 5);
	CHECK(board.at("red", 6, 5));
	CHECK(board.cursor().lookName() == "free");
}

TEST_CASE("checkers.xml: a jump must be made, and takes the piece jumped", "[checkers]")
{
	Board board;
	board.space(3, 6);
	board.space(4, 5);
	board.space(6, 3);
	board.space(5, 4);
	REQUIRE(board.cursor().lookName() == "free");

	// Red can take: no other piece may move, and the man that can jump
	// may only jump.
	board.space(7, 6);
	CHECK(board.cursor().lookName() == "free");
	CHECK(board.sum("red") > 0.0f);
	board.space(4, 5);
	REQUIRE(board.cursor().lookName() == "held");
	board.space(3, 4);
	CHECK(board.at("red", 4, 5));
	board.space(6, 3);
	CHECK(board.at("red", 6, 3));
	CHECK_FALSE(board.at("white", 5, 4));
	CHECK(board.count("white") == 11);
	CHECK(board.cursor().lookName() == "free");
}

TEST_CASE("checkers.xml: a piece that can jump again must, before the turn passes", "[checkers]")
{
	Board board;
	board.only({ { "red", 2, 7 }, { "red", 1, 8 }, { "white", 3, 6 }, { "white", 5, 4 }, { "white", 8, 1 } });
	board.space(2, 7);
	REQUIRE(board.cursor().lookName() == "held");
	board.space(4, 5);
	CHECK(board.at("red", 4, 5));
	CHECK_FALSE(board.at("white", 3, 6));
	// Still red's, the same man held.
	CHECK(board.cursor().lookName() == "held");
	CHECK(board.game.pickerOf(board.cursor()).inChain);
	CHECK(board.turn() == 1.0f);

	// Not another piece, not a step.
	board.space(1, 8);
	CHECK(board.game.pickerOf(board.cursor()).picked == board.at("red", 4, 5)->name);
	board.space(3, 4);
	CHECK(board.at("red", 4, 5));

	board.space(6, 3);
	CHECK(board.at("red", 6, 3));
	CHECK(board.count("white") == 1);
	CHECK(board.cursor().lookName() == "free");
	CHECK_FALSE(board.game.pickerOf(board.cursor()).inChain);
}

TEST_CASE("checkers.xml: a man on the far row is crowned, and a king goes backwards too", "[checkers]")
{
	Board board;
	board.only({ { "red", 3, 2 }, { "white", 8, 1 }, { "white", 1, 6 } });
	board.space(3, 2);
	board.space(4, 1);
	Object* king = board.at("red", 4, 1);
	REQUIRE(king);
	CHECK(king->lookName() == "king");
	CHECK(board.game.pieceMoves(*king).count == 2.0f);

	// White's turn, then the king steps back down.
	board.space(1, 6);
	board.space(2, 7);
	REQUIRE(board.cursor().lookName() == "free");
	board.space(4, 1);
	board.space(5, 2);
	CHECK(board.at("red", 5, 2));
}

TEST_CASE("checkers.xml: a crowning jump ends the move", "[checkers]")
{
	Board board;
	// Crowned on (4,1) by the jump: as a king it could jump on over (3,2),
	// but the move is over.
	board.only({ { "red", 6, 3 }, { "white", 5, 2 }, { "white", 3, 2 }, { "white", 8, 7 } });
	board.space(6, 3);
	board.space(4, 1);
	REQUIRE(board.at("red", 4, 1));
	CHECK(board.at("red", 4, 1)->lookName() == "king");
	CHECK(board.at("white", 3, 2));
	CHECK(board.cursor().lookName() == "free");
	CHECK_FALSE(board.game.pickerOf(board.cursor()).inChain);
}

TEST_CASE("checkers.xml: taking the last piece wins", "[checkers]")
{
	Board board;
	board.only({ { "red", 3, 6 }, { "white", 4, 5 } });
	board.space(3, 6);
	board.space(5, 4);
	REQUIRE(board.state() == "over");
	CHECK(board.get("winner").lookName() == "red");
	board.tap(KeyCode::Space);
	CHECK(board.state() == "title");
	board.tap(KeyCode::Space);
	board.frames(2);
	CHECK(board.count("red") == 12);
	CHECK(board.count("white") == 12);
	CHECK(board.cursor().lookName() == "free");
}

TEST_CASE("checkers.xml: a side with no move on its turn has lost", "[checkers]")
{
	Board board;
	// White's one man is hemmed in on the edge: two deep on its only way.
	board.only({ { "red", 7, 2 }, { "red", 6, 3 }, { "red", 1, 8 }, { "white", 8, 1 } });
	CHECK(board.sum("white") == 0.0f);
	CHECK(board.state() == "playing");
	board.space(1, 8);
	board.space(2, 7);
	REQUIRE(board.state() == "over");
	CHECK(board.get("winner").lookName() == "red");
}

TEST_CASE("checkers.xml: the same board three times, the same side to move, is a draw", "[checkers]")
{
	Board board;
	board.only({ { "red", 3, 6 }, { "white", 6, 1 } });
	for (Object& object : board.game.getCurrentObjects())
	{
		if (object.exists && (object.objClass == "red" || object.objClass == "white")) { board.game.showLook(object, "king"); }
	}
	board.frames(1);
	const auto turns = [&](const char* member) { return board.game.turnsOf(board.get(member)); };
	// Kings stepping out and back: the fourth move puts the board as it began.
	const int moves[][4] = { { 3, 6, 4, 5 }, { 6, 1, 5, 2 }, { 4, 5, 3, 6 }, { 5, 2, 6, 1 } };
	for (int ply = 0; ply < 9; ++ply)
	{
		REQUIRE(board.state() == "playing");
		const int* move = moves[ply % 4];
		board.space(move[0], move[1]);
		board.space(move[2], move[3]);
		INFO("ply " << ply);
		CHECK(turns("reds").quiet == static_cast<float>(ply + 1));
		CHECK(turns("whites").quiet == static_cast<float>(ply + 1));
		CHECK(turns("reds").repeats == static_cast<float>(ply / 4 + 1));
	}
	board.frames(1);
	CHECK(board.state() == "over");
	CHECK(board.get("winner").lookName() == "draw");
}

TEST_CASE("checkers.xml: against the computer, white answers red's move", "[checkers][think]")
{
	Board board(true);
	REQUIRE_FALSE(board.game.personSeat(2));
	board.space(3, 6);
	board.space(4, 5);
	REQUIRE(board.turn() == 2.0f);
	board.frames(1);
	// Your keys do not reach the cursor on its turn.
	const int was = cell(board.game.place(board.cursor()).column);
	board.tap(KeyCode::A);
	CHECK(cell(board.game.place(board.cursor()).column) == was);
	board.untilRed();
	CHECK(board.turn() == 1.0f);
	CHECK(board.cursor().lookName() == "free");
	CHECK(board.count("white") == 12);
	CHECK(board.count("red") == 12);
	// One white man has stepped down off the third row.
	int moved = 0;
	for (int column = 1; column <= 8; ++column) { moved += board.at("white", column, 4) ? 1 : 0; }
	CHECK(moved == 1);
}

TEST_CASE("checkers.xml: 0 on the title: the computer plays both sides, and your keys do nothing", "[checkers][think]")
{
	Played board("descriptions/checkers.xml");
	board.tap(KeyCode::Num0);
	board.frames(2);
	REQUIRE(board.state() == "playing");
	CHECK_FALSE(board.game.personSeat(1));
	CHECK_FALSE(board.game.personSeat(2));
	const Object& cursor = board.get("cursor");
	const float column = board.game.place(cursor).column;
	board.tap(KeyCode::D);
	CHECK(board.game.place(cursor).column == column);
	int turns = 0;
	float was = turns::number(board.game);
	for (int frame = 0; frame < 3000 && turns < 4 && board.state() == "playing"; ++frame)
	{
		board.frames(1);
		if (turns::number(board.game) != was) { ++turns; was = turns::number(board.game); }
	}
	CHECK(turns == 4);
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

TEST_CASE("checkers.xml: the computer does not step where it would be taken", "[checkers][think]")
{
	Board board(true);
	// White's man on (2,3) can go to (1,4), or to (3,4) where red's man on
	// (4,5) would take it; white's other man is hemmed in.
	board.only({ { "red", 4, 5 }, { "red", 7, 8 }, { "red", 7, 2 }, { "red", 6, 3 }, { "white", 2, 3 }, { "white", 8, 1 } });
	board.space(7, 8);
	board.space(6, 7);
	board.untilRed();
	REQUIRE(board.turn() == 1.0f);
	CHECK(board.at("white", 1, 4));
	CHECK_FALSE(board.at("white", 3, 4));
}

TEST_CASE("checkers.xml: the computer takes, and finishes a run of jumps to win", "[checkers][think]")
{
	Board board(true);
	board.only({ { "red", 6, 3 }, { "red", 4, 5 }, { "red", 1, 8 }, { "white", 7, 2 }, { "white", 8, 1 } });
	board.space(1, 8);
	board.space(2, 7);
	// Over (6,3), (4,5) and the man that just left (1,8): all three, and
	// the game.
	board.untilRed();
	CHECK(board.at("white", 1, 8));
	CHECK(board.count("red") == 0);
	REQUIRE(board.state() == "over");
	CHECK(board.get("winner").lookName() == "white");
}

TEST_CASE("checkers.xml: with two players the computer leaves white alone", "[checkers][think]")
{
	Board board;
	REQUIRE(board.game.personSeat(2));
	board.space(3, 6);
	board.space(4, 5);
	board.frames(300);
	CHECK(board.turn() == 2.0f);
	CHECK(board.cursor().lookName() == "free");
}

namespace
{
	// The cells holding a copy of that mark.
	std::vector<std::pair<int, int>> marksOf(Played& board, const std::string& mark)
	{
		std::vector<std::pair<int, int>> cells;
		for (const Object& object : board.game.getCurrentObjects())
		{
			if (object.exists && object.copyOf.str().find(mark) != std::string::npos) { cells.emplace_back(cell(board.game.place(object).column), cell(board.game.place(object).row)); }
		}
		std::sort(cells.begin(), cells.end());
		return cells;
	}

	using Cells = std::vector<std::pair<int, int>>;
}

TEST_CASE("checkers.xml: the piece held is ringed, where it can go dotted, and the last move cornered", "[checkers][marks]")
{
	Board board;
	board.space(3, 6);
	board.frames(1);
	CHECK(marksOf(board, "heldmark") == Cells{ { 3, 6 } });
	CHECK(marksOf(board, "movemark") == Cells{ { 2, 5 }, { 4, 5 } });
	board.space(4, 5);
	board.frames(1);
	CHECK(marksOf(board, "heldmark").empty());
	CHECK(marksOf(board, "movemark").empty());
	CHECK(marksOf(board, "lastmark") == Cells{ { 3, 6 }, { 4, 5 } });
}

TEST_CASE("checkers.xml: the options turn the marks for moves and for pieces that can move", "[checkers][marks]")
{
	Board board;
	board.game.setVariable("options", "moves", 0.0f);
	board.game.setVariable("options", "movable", 1.0f);
	board.frames(2);
	CHECK(marksOf(board, "movablemark") == Cells{ { 1, 6 }, { 3, 6 }, { 5, 6 }, { 7, 6 } });
	board.space(3, 6);
	board.frames(1);
	CHECK(marksOf(board, "movablemark").empty());
	CHECK(marksOf(board, "movemark").empty());
	CHECK(marksOf(board, "heldmark") == Cells{ { 3, 6 } });
}

TEST_CASE("checkers.xml: X puts the piece held back, but not in a run of jumps", "[checkers]")
{
	Board board;
	board.space(3, 6);
	REQUIRE(board.cursor().lookName() == "held");
	board.tap(KeyCode::X);
	CHECK(board.cursor().lookName() == "free");
	CHECK(board.game.pickerOf(board.cursor()).picked.empty());
	CHECK(board.at("red", 3, 6));

	Board chain;
	chain.only({ { "red", 2, 7 }, { "white", 3, 6 }, { "white", 5, 4 }, { "white", 8, 1 } });
	chain.space(2, 7);
	chain.space(4, 5);
	REQUIRE(chain.game.pickerOf(chain.cursor()).inChain);
	chain.tap(KeyCode::Backspace);
	CHECK(chain.cursor().lookName() == "held");
	CHECK_FALSE(chain.game.pickerOf(chain.cursor()).picked.empty());
}

TEST_CASE("checkers.xml: with the option on, the only piece that can move is picked up for you", "[checkers]")
{
	Board board;
	board.game.setVariable("options", "jumper", 1.0f);
	// Red has two men but only one can move: it jumps.
	board.only({ { "red", 4, 5 }, { "red", 1, 8 }, { "red", 2, 7 }, { "white", 5, 4 }, { "white", 8, 1 } });
	board.frames(2);
	CHECK(board.cursor().lookName() == "held");
	CHECK(board.game.pickerOf(board.cursor()).picked == board.at("red", 4, 5)->name);
	board.space(6, 3);
	CHECK(board.at("red", 6, 3));
	CHECK(board.count("white") == 1);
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
	// Engine::loop thinks beside the game; frame by frame the tests think at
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
