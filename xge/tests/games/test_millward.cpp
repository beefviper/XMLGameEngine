// test_millward.cpp
// XML Game Engine
// author: beefviper
// date: Dec 18, 2026
//
// Three of millward.xml that need more than its keys: a side brought down
// to three stones, a wrong look forced, and two computers.
// How the game is played is tested in games/tests/millward.xml.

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

		int count(const std::string& objClass)
		{
			int found = 0;
			for (Object& object : game.getCurrentObjects())
			{
				if (object.exists && object.isVisible && object.onCells && object.objClass == objClass) { ++found; }
			}
			return found;
		}
	};

	// Nine stones each, no three in a line.
	const std::vector<Point> redStones{ { 1, 1 }, { 13, 1 }, { 3, 3 }, { 11, 3 }, { 5, 5 }, { 9, 5 }, { 3, 11 }, { 11, 11 }, { 7, 9 } };
	const std::vector<Point> blueStones{ { 7, 1 }, { 1, 7 }, { 13, 7 }, { 7, 13 }, { 3, 7 }, { 11, 7 }, { 5, 9 }, { 9, 9 }, { 7, 5 } };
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
