// test_millward.cpp
// XML Game Engine
// author: beefviper
// date: Dec 18, 2026
//
// Catch2 tests for millward.xml and what it brought: a board of three
// squares drawn in a map's rows with <edge> tiles, steps along those lines
// only, and mills as a <line> check that is <moved />: three alike along
// the lines through the point just put on or moved to.

#include "played.h"
#include "turns.h"

#include <catch2/catch_test_macros.hpp>

#include <cmath>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using played::Played;

namespace
{
	int cell(float number) { return static_cast<int>(std::lround(number)); }

	using Point = std::pair<int, int>;

	struct Mill : Played
	{
		Mill() : Played("descriptions/millward.xml")
		{
			tap(KeyCode::Num2);
			frames(2);
		}

		Object& cursor() { return get("cursor"); }
		float turn() { return turns::number(game); }

		std::string at(Point point)
		{
			for (Object& object : game.getCurrentObjects())
			{
				if (object.exists && object.isVisible && object.onCells && (object.objClass == "red" || object.objClass == "blue")
					&& cell(game.place(object).column) == point.first && cell(game.place(object).row) == point.second)
				{
					return object.objClass;
				}
			}
			return "";
		}

		void press(Point point)
		{
			game.cellMaps().putInCell(cursor(), point.first, point.second);
			frames(1);
			tap(KeyCode::Space);
			frames(1);
		}

		void move(Point from, Point to)
		{
			press(from);
			press(to);
		}
	};

	// Nine stones each, no three in a line.
	const std::vector<Point> redStones{ { 1, 1 }, { 13, 1 }, { 3, 3 }, { 11, 3 }, { 5, 5 }, { 9, 5 }, { 3, 11 }, { 11, 11 }, { 7, 9 } };
	const std::vector<Point> blueStones{ { 7, 1 }, { 1, 7 }, { 13, 7 }, { 7, 13 }, { 3, 7 }, { 11, 7 }, { 5, 9 }, { 9, 9 }, { 7, 5 } };
}

TEST_CASE("millward.xml: stones are put on empty points in turn, and the hands count down", "[millward]")
{
	Mill mill;
	mill.press({ 1, 1 });
	CHECK(mill.at({ 1, 1 }) == "red");
	CHECK(mill.get("reds").variable.at("hand") == 8.0f);
	CHECK(mill.turn() == 2.0f);
	mill.press({ 1, 1 });
	CHECK(mill.at({ 1, 1 }) == "red");
	CHECK(mill.turn() == 2.0f);
	mill.press({ 7, 1 });
	CHECK(mill.at({ 7, 1 }) == "blue");
	CHECK(mill.turn() == 1.0f);
}

TEST_CASE("millward.xml: three along a line is a mill, and its maker takes one of the other's stones", "[millward]")
{
	Mill mill;
	mill.press({ 1, 1 });
	mill.press({ 3, 3 });
	mill.press({ 7, 1 });
	mill.press({ 11, 3 });
	mill.press({ 13, 1 });
	CHECK(mill.cursor().lookName() == "taking");
	CHECK(mill.get("prompt").lookName() == "take");
	CHECK(mill.turn() == 1.0f);
	// Not an empty point, nor one's own stone.
	mill.press({ 7, 5 });
	mill.press({ 1, 1 });
	CHECK(mill.cursor().lookName() == "taking");
	CHECK(mill.at({ 1, 1 }) == "red");
	mill.press({ 3, 3 });
	CHECK(mill.at({ 3, 3 }).empty());
	CHECK(mill.get("blues").variable.at("lost") == 1.0f);
	CHECK(mill.cursor().lookName() == "putting");
	CHECK(mill.turn() == 2.0f);
}

TEST_CASE("millward.xml: the middle joins nothing, so three across it are no mill", "[millward]")
{
	Mill mill;
	mill.press({ 3, 7 });
	mill.press({ 1, 1 });
	mill.press({ 5, 7 });
	mill.press({ 13, 1 });
	mill.press({ 9, 7 });
	CHECK(mill.cursor().lookName() == "putting");
	CHECK(mill.turn() == 2.0f);
	const Object::MapPlace& board = mill.game.mapOf(mill.cursor());
	CHECK_FALSE(board.isCell(7, 7));
}

TEST_CASE("millward.xml: once every stone is down, a stone steps along a line to the point beside it", "[millward]")
{
	Mill mill;
	for (std::size_t i = 0; i < redStones.size(); ++i)
	{
		mill.press(redStones[i]);
		mill.press(blueStones[i]);
	}
	mill.frames(1);
	REQUIRE(mill.cursor().lookName() == "free");
	REQUIRE(mill.turn() == 1.0f);
	// Across the middle is no line; two points on is no step.
	mill.move({ 5, 5 }, { 9, 7 });
	CHECK(mill.at({ 5, 5 }) == "red");
	mill.press({ 5, 5 });
	mill.move({ 3, 11 }, { 1, 13 });
	CHECK(mill.at({ 3, 11 }) == "red");
	mill.press({ 3, 11 });
	mill.move({ 5, 5 }, { 5, 7 });
	CHECK(mill.at({ 5, 7 }) == "red");
	CHECK(mill.turn() == 2.0f);
}

TEST_CASE("millward.xml: a player down to two stones loses", "[millward]")
{
	Mill mill;
	mill.get("blues").variable["lost"] = 6.0f;
	mill.press({ 1, 1 });
	mill.press({ 3, 3 });
	mill.press({ 7, 1 });
	mill.press({ 11, 3 });
	mill.press({ 13, 1 });
	mill.press({ 3, 3 });
	mill.frames(2);
	CHECK(mill.state() == "over");
	CHECK(mill.get("winner").lookName() == "red");
}
