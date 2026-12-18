// test_foxfold.cpp
// XML Game Engine
// author: beefviper
// date: Dec 18, 2026
//
// Catch2 tests for foxfold.xml and what it brought: a board drawn in a
// map's rows, whose <edge> tiles are the lines joining its points, so a
// move one point that way goes along the line drawn that way (and a point
// with no slant drawn has no slanting move), jumps along the lines, and
// the computer playing the fox on such a board.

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

	// A point of the cross, counting from 0, as the tile it is on.
	int tileOf(int point) { return 2 * point + 1; }

	struct Fold : Played
	{
		explicit Fold(bool computer = false) : Played("descriptions/foxfold.xml")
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

		// The class of the piece on that point, or "".
		std::string at(int column, int row)
		{
			for (const char* objClass : { "hen", "fox" })
			{
				for (Object* piece : pieces(objClass))
				{
					if (cell(game.place(*piece).column) == tileOf(column) && cell(game.place(*piece).row) == tileOf(row)) { return objClass; }
				}
			}
			return "";
		}

		void press(int column, int row)
		{
			game.cellMaps().putInCell(cursor(), tileOf(column), tileOf(row));
			frames(1);
			tap(KeyCode::Space);
			frames(1);
		}

		void move(int fromColumn, int fromRow, int toColumn, int toRow)
		{
			press(fromColumn, fromRow);
			press(toColumn, toRow);
		}

		void lay(Object& piece, int column, int row) { game.cellMaps().putInCell(piece, tileOf(column), tileOf(row)); }

		void untilHens()
		{
			for (int i = 0; i < 1800 && turn() != 1.0f && state() == "playing"; ++i) { frames(1); }
		}
	};
}

TEST_CASE("foxfold.xml: the lines drawn in the rows are edges; only the points are cells", "[foxfold]")
{
	Fold fold;
	const Object::MapPlace& board = fold.game.mapOf(fold.get("fox"));
	REQUIRE(board.edges);
	CHECK(board.isCell(tileOf(3), tileOf(3)));
	CHECK_FALSE(board.isCell(tileOf(3) + 1, tileOf(3)));
	// Along the line drawn across, to the next point.
	CHECK(board.thatWay(tileOf(3), tileOf(3), 1, 0) == std::pair<int, int>{ tileOf(4), tileOf(3) });
	// (3,3) has slants drawn from it; (3,4) none.
	CHECK(board.thatWay(tileOf(3), tileOf(3), 1, 1) == std::pair<int, int>{ tileOf(4), tileOf(4) });
	CHECK(board.thatWay(tileOf(3), tileOf(4), 1, 1) == std::pair<int, int>{ 0, 0 });
	// Off the cross, nothing.
	CHECK(board.thatWay(tileOf(2), tileOf(0), -1, 0) == std::pair<int, int>{ 0, 0 });
	CHECK(fold.pieces("hen").size() == 13);
}

TEST_CASE("foxfold.xml: a hen steps along a line, never back; the fox has no slant where none is drawn", "[foxfold]")
{
	Fold fold;
	// Back up the board is no hen's move.
	fold.move(2, 2, 2, 1);
	CHECK(fold.at(2, 2) == "hen");
	CHECK(fold.turn() == 1.0f);
	fold.press(2, 2);
	fold.move(0, 2, 0, 3);
	CHECK(fold.at(0, 3) == "hen");
	CHECK(fold.turn() == 2.0f);
	// The fox on (3,4): no slant drawn from it.
	fold.move(3, 4, 2, 5);
	CHECK(fold.at(3, 4) == "fox");
	CHECK(fold.turn() == 2.0f);
	fold.press(3, 4);
	fold.move(3, 4, 3, 5);
	CHECK(fold.at(3, 5) == "fox");
	CHECK(fold.turn() == 1.0f);
}

TEST_CASE("foxfold.xml: the fox jumps a hen along a line and takes it", "[foxfold]")
{
	Fold fold;
	fold.move(3, 2, 3, 3);
	fold.move(3, 4, 3, 2);
	CHECK(fold.at(3, 2) == "fox");
	CHECK(fold.at(3, 3).empty());
	CHECK(fold.pieces("hen").size() == 12);
	CHECK(fold.turn() == 1.0f);
}

TEST_CASE("foxfold.xml: the hens win by leaving the fox no move", "[foxfold]")
{
	Fold fold;
	// The fox into the top corner, hens all round it and beyond.
	for (Object* hen : fold.pieces("hen"))
	{
		if (cell(fold.game.place(*hen).column) == tileOf(2) && cell(fold.game.place(*hen).row) == tileOf(0)) { fold.lay(*hen, 3, 6); }
	}
	fold.lay(fold.get("fox"), 2, 0);
	fold.frames(1);
	fold.move(0, 2, 0, 3);
	fold.frames(2);
	CHECK(fold.state() == "over");
	CHECK(fold.get("winner").lookName() == "hens");
}

TEST_CASE("foxfold.xml: the fox wins once fewer than seven hens are left", "[foxfold]")
{
	Fold fold;
	std::vector<Object*> hens = fold.pieces("hen");
	// Seven hens gone from the arms out of its way.
	int gone = 0;
	for (Object* hen : hens)
	{
		if (gone < 7 && cell(fold.game.place(*hen).row) == tileOf(2) && cell(fold.game.place(*hen).column) != tileOf(3)) { fold.game.despawn(*hen); ++gone; }
	}
	for (Object* hen : hens)
	{
		if (gone < 7 && hen->exists && cell(fold.game.place(*hen).row) == tileOf(0)) { fold.game.despawn(*hen); ++gone; }
	}
	REQUIRE(gone == 7);
	fold.frames(1);
	// Counted after any move.
	fold.move(3, 2, 3, 3);
	fold.frames(2);
	CHECK(fold.state() == "over");
	CHECK(fold.get("winner").lookName() == "fox");
}

TEST_CASE("foxfold.xml: the computer's fox moves along the lines and takes a hen left open", "[foxfold][think]")
{
	Fold fold(true);
	// A hen beside the fox with the point beyond it empty.
	fold.move(3, 2, 3, 3);
	fold.untilHens();
	REQUIRE(fold.state() == "playing");
	CHECK(fold.pieces("hen").size() == 12);
	CHECK(fold.turn() == 1.0f);
}
