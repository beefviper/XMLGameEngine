// test_random_numbers.cpp
// XML Game Engine
// author: beefviper
// date: Dec 30, 2026
//
// The ways to make random numbers, and a game drawing from those it names.

#include "file_text.h"
#include "game/game.h"
#include "game/random.h"
#include "played.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>

#include <algorithm>
#include <fstream>
#include <set>
#include <string>
#include <utility>
#include <vector>

using namespace xge;

namespace
{
	RandomNumbers started(RandomWay way, unsigned int seed)
	{
		RandomNumbers numbers(std::move(way));
		numbers.start(seed);
		return numbers;
	}

	RandomWay registerOf(int bits, std::vector<int> taps)
	{
		RandomWay way;
		way.method = RandomWay::Method::Register;
		way.bits = bits;
		way.taps = std::move(taps);
		return way;
	}

	RandomWay bagOf(int low, int high)
	{
		RandomWay way;
		way.method = RandomWay::Method::Bag;
		way.low = low;
		way.high = high;
		return way;
	}

	// A game that says this of its random numbers, a box that holds what is
	// drawn, and these under the space key and the b key.
	struct Drawing
	{
		played::Scratch file;
		Drawing(const std::string& ways, const std::string& space, const std::string& other = "<reset object=\"box\" />", const std::string& more = "") :
			file(played::box("box", 100, 100, "<variables><variable name=\"got\">0</variable>" + more + "</variables>"),
				space + "</input><input button=\"b\">" + other)
		{
			std::ifstream in(file.path);
			std::string text = fileText(in);
			in.close();
			text.insert(text.find("</window>") + 9, ways);
			std::ofstream(file.path) << text;
		}
	};

	float got(played::Played& play, KeyCode key = KeyCode::Space)
	{
		play.tap(key);
		play.frames(1);
		return play.get("box").variable.at("got");
	}

	const std::string kFen = "<random name=\"fen\" method=\"register\"><bits>8</bits><tap>4</tap><tap>5</tap><tap>6</tap><tap>8</tap><seed>196</seed></random>";
}

TEST_CASE("a shift register goes through all its numbers, and back the same way", "[random]")
{
	RandomNumbers fen = started(registerOf(8, { 4, 5, 6, 8 }), 196);
	std::vector<float> seen{ fen.number() };
	for (int i = 0; i < 254; ++i) { fen.next(); seen.push_back(fen.number()); }
	// Pitfall's own first screens.
	CHECK(std::vector<float>(seen.begin(), seen.begin() + 5) == std::vector<float>{ 196, 137, 18, 37, 75 });
	CHECK(std::set<float>(seen.begin(), seen.end()).size() == 255);
	fen.next();
	CHECK(fen.number() == 196);
	for (auto before = seen.rbegin(); before != seen.rend(); ++before)
	{
		fen.back();
		CHECK(fen.number() == *before);
	}
}

TEST_CASE("a congruential one is multiplied, added to, and what is left over kept", "[random]")
{
	RandomWay way;
	way.method = RandomWay::Method::Congruential;
	way.multiply = 16807;
	way.modulo = 2147483647;
	RandomNumbers least = started(way, 1);
	CHECK_FALSE(way.hasNumber());
	RandomNumbers other = least;
	for (int i = 0; i < 10000; ++i) { least.next(); other.next(); }
	// Park and Miller's check: from 1, the 10,000th is 1043618065.
	CHECK(least == other);
	CHECK(least.number() == 1043618065.0f);
}

TEST_CASE("a table is read in order, and a bag deals each once", "[random]")
{
	RandomWay way;
	way.method = RandomWay::Method::Table;
	way.table = { 7, 1, 5 };
	RandomNumbers list = started(way, 1);
	std::vector<float> read{ list.number() };
	for (int i = 0; i < 3; ++i) { list.next(); read.push_back(list.number()); }
	CHECK(read == std::vector<float>{ 7, 1, 5, 7 });
	list.back();
	CHECK(list.number() == 5);

	RandomNumbers bag = started(bagOf(1, 7), GENERATE(1u, 2u, 99u));
	for (int round = 0; round < 5; ++round)
	{
		std::set<float> dealt;
		for (int i = 0; i < 7; ++i) { bag.next(); dealt.insert(bag.number()); }
		CHECK(dealt == std::set<float>{ 1, 2, 3, 4, 5, 6, 7 });
	}
}

TEST_CASE("every way draws from its low end up to its high one", "[random]")
{
	RandomWay twister;
	RandomWay old;
	old.method = RandomWay::Method::Congruential;
	old.multiply = 1103515245;
	old.add = 12345;
	old.modulo = 1ull << 32;
	RandomWay list;
	list.method = RandomWay::Method::Table;
	for (int i = 0; i < 64; ++i) { list.table.push_back(i * 29 % 64); }
	for (const RandomWay& way : { twister, registerOf(15, { 14, 15 }), old, list, bagOf(0, 63) })
	{
		INFO(kRandomNames[static_cast<std::size_t>(way.method)].first);
		RandomNumbers numbers = started(way, 12);
		std::vector<int> tenths(10);
		for (int i = 0; i < 6400; ++i)
		{
			const float drawn = numbers.between(30.0f, 20.0f);
			REQUIRE(drawn >= 20.0f);
			REQUIRE(drawn < 30.0f);
			++tenths[static_cast<std::size_t>(drawn - 20.0f)];
		}
		CHECK(*std::min_element(tenths.begin(), tenths.end()) > 500);
		CHECK(*std::max_element(tenths.begin(), tenths.end()) < 820);
	}
}

TEST_CASE("a game draws a named one's number, reads it without drawing, and its bits", "[random][live]")
{
	const Drawing drawing(kFen, "<set variable=\"box.got\"><random from=\"fen\" /></set>",
		"<set variable=\"box.got\"><bits><value>fen</value><bit>1</bit><bit>4</bit><bit>7</bit></bits></set>",
		"<variable name=\"now\" update=\"live\">fen</variable>");
	played::Played play(drawing.file.path);
	play.frames(1);
	CHECK(play.get("box").variable.at("now") == 196);
	CHECK(got(play) == 137);
	CHECK(got(play, KeyCode::B) == 1 + 2); // 1000 1001: bits 1 and 4, not 7
	CHECK(got(play, KeyCode::B) == 1 + 2);
	CHECK(play.get("box").variable.at("now") == 137);
	CHECK(got(play) == 18);

	// One with a seed starts over with the game; what else is drawn does not move it.
	play.game.resetAll();
	play.frames(1);
	CHECK(play.get("box").variable.at("now") == 196);
	randomBetween(0.0f, 1.0f);
	CHECK(got(play) == 137);
}

TEST_CASE("<draw> goes on and back, so many times", "[random][live]")
{
	const Drawing drawing(kFen, "<draw random=\"fen\"><next /><times>3</times></draw><set variable=\"box.got\">fen</set>",
		"<draw random=\"fen\"><previous /></draw><set variable=\"box.got\">fen</set>");
	played::Played play(drawing.file.path);
	CHECK(got(play) == 37);
	CHECK(got(play, KeyCode::B) == 18);
	CHECK(got(play, KeyCode::B) == 137);
	CHECK(got(play, KeyCode::B) == 196);
}

TEST_CASE("one with no name is what everything else draws from", "[random][live]")
{
	const Drawing drawing("<random method=\"table\"><number>0</number><number>3</number><number>1</number><seed>1</seed></random>",
		"<set variable=\"box.got\"><random><min>0</min><max>4</max></random></set>");
	played::Played play(drawing.file.path);
	CHECK(got(play) == 3);
	CHECK(got(play) == 1);
	CHECK(got(play) == 0);
	CHECK(randomBetween(0.0f, 4.0f) == 3);
}

TEST_CASE("the same seed gives a game's unseeded ones the same numbers", "[random]")
{
	const Drawing drawing("<random name=\"bag\" method=\"bag\"><min>1</min><max>50</max></random><random name=\"die\" method=\"twister\" />",
		"<set variable=\"box.got\"><random from=\"bag\" /></set>", "<set variable=\"box.got\"><random from=\"die\"><min>0</min><max>1</max></random></set>");
	const auto five = [&](unsigned int seed)
	{
		played::Played play(drawing.file.path);
		play.game.startRandom(seed);
		std::vector<float> all;
		for (int i = 0; i < 5; ++i) { all.push_back(got(play)); all.push_back(got(play, KeyCode::B)); }
		return all;
	};
	CHECK(five(5) == five(5));
	CHECK(five(5) != five(6));
}

TEST_CASE("a <random> way that cannot be says why", "[random][load]")
{
	const auto loads = [](const std::string& ways, const std::string& space = "<reset object=\"box\" />")
	{
		const Drawing drawing(ways, space);
		Game game(drawing.file.path);
	};
	CHECK_NOTHROW(loads(kFen));
	CHECK_THROWS(loads("<random name=\"fen\" method=\"register\"><bits>8</bits><tap>4</tap></random>"));           // no tap at the last bit
	CHECK_THROWS(loads("<random name=\"fen\" method=\"register\"><bits>25</bits><tap>25</tap></random>"));
	CHECK_THROWS(loads("<random name=\"fen\" method=\"bag\"><bits>8</bits><min>1</min><max>7</max></random>"));    // a register's
	CHECK_THROWS(loads("<random name=\"fen\" method=\"register\"><bits>2</bits><tap>1</tap><tap>2</tap><seed>0</seed></random>"));
	CHECK_THROWS(loads(kFen + kFen));
	CHECK_THROWS(loads("", "<draw random=\"fen\"><next /></draw>"));
	CHECK_THROWS(loads("", "<set variable=\"box.got\"><random from=\"fen\" /></set>"));
	CHECK_THROWS(loads("<random name=\"die\" method=\"twister\" />", "<set variable=\"box.got\"><random from=\"die\" /></set>"));
	CHECK_THROWS(loads("<random name=\"bag\" method=\"bag\"><min>1</min><max>7</max></random>", "<draw random=\"bag\"><previous /></draw>"));
}
