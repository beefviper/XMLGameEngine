// test_millward.cpp
// XML Game Engine
// author: beefviper
// date: Dec 18, 2026
//
// Catch2 tests for millward.xml and what it brought: a board of three
// squares drawn in a map's rows with <edge> tiles, steps along those lines
// only, and mills as a <line> check that is <moved />: three alike along
// the lines through the point just put on or moved to; a take that spares
// stones in a mill, and a side down to three that flies.

#include "file_text.h"
#include "played.h"
#include "scratch.h"
#include "turns.h"

#include <catch2/catch_get_random_seed.hpp>
#include <catch2/catch_test_macros.hpp>

#include <cmath>
#include <filesystem>
#include <fstream>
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
		explicit Mill(bool computer = false) : Played("descriptions/millward.xml")
		{
			tap(computer ? KeyCode::Num1 : KeyCode::Num2);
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

		int count(const std::string& objClass)
		{
			int found = 0;
			for (Object& object : game.getCurrentObjects())
			{
				if (object.exists && object.isVisible && object.onCells && object.objClass == objClass) { ++found; }
			}
			return found;
		}

		void untilRed()
		{
			for (int i = 0; i < 1800 && turn() != 1.0f && state() == "playing"; ++i) { frames(1); }
		}
	};

	// Nine stones each, no three in a line.
	const std::vector<Point> redStones{ { 1, 1 }, { 13, 1 }, { 3, 3 }, { 11, 3 }, { 5, 5 }, { 9, 5 }, { 3, 11 }, { 11, 11 }, { 7, 9 } };
	const std::vector<Point> blueStones{ { 7, 1 }, { 1, 7 }, { 13, 7 }, { 7, 13 }, { 3, 7 }, { 11, 7 }, { 5, 9 }, { 9, 9 }, { 7, 5 } };
}

TEST_CASE("millward.xml: stones are put on empty points in turn, and each supply counts down", "[millward]")
{
	Mill mill;
	mill.press({ 1, 1 });
	CHECK(mill.at({ 1, 1 }) == "red");
	CHECK(mill.game.turnsOf(mill.get("reds")).supply == 8.0f);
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

TEST_CASE("millward.xml: a stone in a mill is spared while one of its side stands in none", "[millward]")
{
	Mill mill;
	mill.press({ 3, 3 });
	mill.press({ 13, 1 });
	mill.press({ 7, 3 });
	mill.press({ 13, 7 });
	mill.press({ 1, 1 });
	mill.press({ 1, 7 });
	mill.press({ 5, 5 });
	// Blue's mill down the right side: it takes red's stone in no line.
	mill.press({ 13, 13 });
	REQUIRE(mill.cursor().lookName() == "taking");
	mill.press({ 5, 5 });
	REQUIRE(mill.at({ 5, 5 }).empty());
	// Red's mill along the middle square's top.
	mill.press({ 11, 3 });
	REQUIRE(mill.cursor().lookName() == "taking");
	// Not a stone of blue's mill while blue's (1, 7) stands in none.
	mill.press({ 13, 1 });
	CHECK(mill.at({ 13, 1 }) == "blue");
	CHECK(mill.cursor().lookName() == "taking");
	mill.press({ 1, 7 });
	CHECK(mill.at({ 1, 7 }).empty());
	CHECK(mill.turn() == 2.0f);
}

TEST_CASE("millward.xml: a stone in a mill is taken when every stone of its side is in one", "[millward]")
{
	Mill mill;
	mill.press({ 3, 3 });
	mill.press({ 13, 1 });
	mill.press({ 7, 3 });
	mill.press({ 13, 7 });
	mill.press({ 5, 5 });
	mill.press({ 13, 13 });
	REQUIRE(mill.cursor().lookName() == "taking");
	mill.press({ 5, 5 });
	mill.press({ 11, 3 });
	REQUIRE(mill.cursor().lookName() == "taking");
	mill.press({ 13, 1 });
	CHECK(mill.at({ 13, 1 }).empty());
}

TEST_CASE("millward.xml: a side down to three stones flies one to any empty point", "[millward]")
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
	const auto keep = [&](std::size_t left)
	{
		for (Object& object : mill.game.getCurrentObjects())
		{
			if (mill.count("red") <= static_cast<int>(left)) { break; }
			const Point at{ cell(mill.game.place(object).column), cell(mill.game.place(object).row) };
			if (object.exists && object.onCells && object.objClass == "red" && at != Point{ 1, 1 } && at != Point{ 13, 1 } && at != Point{ 3, 3 }) { mill.game.despawn(object); }
		}
		mill.frames(1);
	};
	// Four left: (1, 1) cannot reach the far corner.
	keep(4);
	REQUIRE(mill.count("red") == 4);
	mill.move({ 1, 1 }, { 13, 13 });
	CHECK(mill.at({ 13, 13 }).empty());
	mill.press({ 1, 1 });
	mill.tap(KeyCode::X);
	mill.frames(1);
	REQUIRE(mill.cursor().lookName() == "free");
	// Three left: it flies there.
	keep(3);
	REQUIRE(mill.count("red") == 3);
	mill.move({ 1, 1 }, { 13, 13 });
	CHECK(mill.at({ 13, 13 }) == "red");
	CHECK(mill.at({ 1, 1 }).empty());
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

TEST_CASE("millward.xml: no stone is taken up while its side has some still to put", "[millward]")
{
	Mill mill;
	mill.press({ 1, 1 });
	mill.press({ 7, 1 });
	mill.game.showLook(mill.cursor(), Name::of("free"));
	mill.press({ 1, 1 });
	CHECK(mill.cursor().lookName() == "free");
	CHECK(mill.game.pickerOf(mill.cursor()).picked.empty());
}

TEST_CASE("millward.xml: the computer's blue puts from its supply and blocks a mill", "[millward][think]")
{
	Mill mill(true);
	mill.press({ 1, 1 });
	mill.untilRed();
	REQUIRE(mill.count("blue") == 1);
	CHECK(mill.game.turnsOf(mill.get("blues")).supply == 8.0f);
	// Two along the top, the third point open: blue puts its stone there.
	if (mill.at({ 7, 1 }).empty() && mill.at({ 13, 1 }).empty())
	{
		mill.press({ 7, 1 });
		mill.untilRed();
		CHECK(mill.at({ 13, 1 }) == "blue");
	}
}

TEST_CASE("millward.xml: the computer closes a mill and takes one of red's stones", "[millward][think]")
{
	Mill mill;
	// Blue two down the left side, the corner open; red no two on a line,
	// and in the way of blue's other lines, so the mill is blue's best.
	mill.press({ 7, 1 });
	mill.press({ 1, 7 });
	mill.press({ 13, 13 });
	mill.press({ 1, 13 });
	mill.press({ 3, 7 });
	REQUIRE(mill.turn() == 2.0f);
	// From here the computer plays blue.
	mill.game.seatPeople(1);
	mill.untilRed();
	CHECK(mill.at({ 1, 1 }) == "blue");
	CHECK(mill.count("red") == 2);
	CHECK(mill.game.turnsOf(mill.get("reds")).supply == 6.0f);
	CHECK(mill.get("reds").variable.at("lost") == 1.0f);
	CHECK(mill.cursor().lookName() == "putting");
}

TEST_CASE("millward.xml: the computer against itself puts, mills and takes", "[millward][think][.long]")
{
	// A copy whose computer plays both colours, nobody in either seat.
	const std::filesystem::path path{ scratchName("descriptions/millward.xml") };
	{
		std::ifstream in("descriptions/millward.xml", std::ios::binary);
		std::string text = fileText(in);
		const std::string seat = "<computer seat=\"2\">";
		const std::size_t at = text.find(seat);
		REQUIRE(at != std::string::npos);
		text.replace(at, seat.size(), "<computer>\n        <condition object=\"reds\" variable=\"turn\"><equal>1</equal>\n          <think object=\"cursor\" button=\"space\" computer=\"blue\" />\n        </condition>");
		const std::string deep = "<depth>3</depth>";
		const std::size_t depth = text.find(deep);
		REQUIRE(depth != std::string::npos);
		text.replace(depth, deep.size(), "<depth>1</depth>");
		std::ofstream out(path, std::ios::binary);
		out << text;
	}
	struct Removed
	{
		std::filesystem::path path;
		~Removed()
		{
			std::error_code ignored;
			std::filesystem::remove(path, ignored);
		}
	} removed{ path };

	// One move ahead puts, mills and takes, and is fast in a Debug build on
	// a busy machine; a test searches in the frame, so frames are the
	// measure, not the clock. Two equal computers may also move back and
	// forth once every stone is down until it is a draw with nothing taken
	// (about one game in two hundred), so up to three games are played,
	// each from its own seed.
	const unsigned runSeed = Catch::getSeed();
	bool tookOne = false;
	for (unsigned play = 0; play < 3 && !tookOne; ++play)
	{
		fixRandomSeed(runSeed + play);
		played::Played mill(path.string());
		mill.tap(KeyCode::Num2);
		mill.frames(2);
		mill.game.seatPeople(0);
		const auto put = [&] { return mill.game.turnsOf(mill.get("reds")).supply == 0.0f && mill.game.turnsOf(mill.get("blues")).supply == 0.0f; };
		const auto taken = [&] { return mill.get("reds").variable.at("lost") + mill.get("blues").variable.at("lost") > 0.0f; };
		for (int frame = 0; frame < 6000 && mill.state() == "playing" && !(put() && taken()); ++frame) { mill.frames(1); }
		INFO("seed " << runSeed + play);
		CHECK(put());
		tookOne = taken();
	}
	fixRandomSeed(runSeed);
	CHECK(tookOne);
}

TEST_CASE("millward.xml: the same board three times, the same side to move, is a draw", "[millward]")
{
	Mill mill;
	for (std::size_t i = 0; i < redStones.size(); ++i)
	{
		mill.press(redStones[i]);
		mill.press(blueStones[i]);
	}
	mill.frames(1);
	REQUIRE(mill.cursor().lookName() == "free");
	for (int round = 0; round < 2; ++round)
	{
		REQUIRE(mill.state() == "playing");
		mill.move({ 5, 5 }, { 5, 7 });
		mill.move({ 7, 5 }, { 7, 3 });
		REQUIRE(mill.at({ 7, 3 }) == "blue");
		mill.move({ 5, 7 }, { 5, 5 });
		mill.move({ 7, 3 }, { 7, 5 });
	}
	// The board after red's first move, a third time.
	mill.move({ 5, 5 }, { 5, 7 });
	mill.frames(1);
	CHECK(mill.state() == "over");
	CHECK(mill.get("winner").lookName() == "draw");
}
