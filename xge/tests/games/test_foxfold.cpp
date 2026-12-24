// test_foxfold.cpp
// XML Game Engine
// author: beefviper
// date: Dec 18, 2026
//
// What foxfold.xml brought to a map: a board drawn in its rows, whose
// <edge> tiles are the lines joining its points.
// How the game is played is tested in games/tests/foxfold.xml.

#include "played.h"

#include <catch2/catch_test_macros.hpp>

#include <string>
#include <utility>
#include <vector>

using namespace xge;
using played::Played;

namespace
{
	// A point of the cross, counting from 0, as the tile it is on.
	int tileOf(int point) { return 2 * point + 1; }

	struct Fold : Played
	{
		Fold() : Played("descriptions/foxfold.xml")
		{
			tap(KeyCode::Num2);
			frames(2);
		}

		std::vector<Object*> pieces(const std::string& objClass)
		{
			std::vector<Object*> found;
			for (Object& object : game.getCurrentObjects())
			{
				if (object.exists && object.isVisible && object.onCells && object.objClass == objClass) { found.push_back(&object); }
			}
			return found;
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
