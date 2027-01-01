// test_seeing.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027
//
// The four ways to see past what is in the way (<sight method>, <light method>),
// and the mistakes a game file can make with them. How whole games play with
// them is in the games' own tests.

#include "scratch.h"
#include "game/game.h"
#include "play/geometry.h"
#include "play/seeing.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <algorithm>
#include <filesystem>
#include <fstream>
#include <random>
#include <string>
#include <vector>

using namespace xge;
using Catch::Matchers::ContainsSubstring;

namespace
{
	constexpr float kTile = 10.0f;
	constexpr int kAcross = 30;
	constexpr int kDown = 20;
	constexpr int kAll = kAcross + kDown;
	using Place = SightGround::Place;

	Box boxAt(float x, float y, float width, float height)
	{
		Box box;
		box.position = { x, y };
		box.size = { width, height };
		return box;
	}

	SightGround groundWith(const std::vector<Box>& walls)
	{
		SightGround ground({ 0.0f, 0.0f }, kAcross, kDown, kTile);
		ground.blockedBy(walls);
		return ground;
	}

	std::vector<Box> someWalls(unsigned seed)
	{
		std::mt19937 random(seed);
		std::vector<Box> walls;
		for (int wall = 0; wall < 40; ++wall)
		{
			const auto upTo = [&random](int most) { return static_cast<float>(std::uniform_int_distribution<int>(0, most)(random)); };
			walls.push_back(boxAt(upTo(kAcross - 1) * kTile, upTo(kDown - 1) * kTile, kTile, kTile));
		}
		return walls;
	}

	// A game of a watcher with that <sight> or <light>, loaded.
	void load(const std::string& looks)
	{
		const std::filesystem::path path = std::filesystem::temp_directory_path() / scratchName("xge_seeing_scratch.xml");
		std::ofstream(path) << "<game><window name=\"seeing\"><width>200</width><height>100</height><background>black</background></window>"
			"<variables><variable name=\"unused\">0</variable></variables>"
			"<states><state name=\"playing\"><objects>"
			"<object name=\"wall\" class=\"wall\"><sprite><rectangle><width>10</width><height>10</height></rectangle></sprite><position><x>50</x><y>50</y></position><collisions /></object>"
			"<object name=\"a\"><sprite><rectangle><width>4</width><height>4</height></rectangle></sprite><position><x>10</x><y>10</y></position><heading>90</heading>" << looks << "</object>"
			"</objects><inputs /></state></states></game>";
		const auto removed = [&path]() { std::error_code ignored; std::filesystem::remove(path, ignored); };
		try { Game game(path.string()); }
		catch (...) { removed(); throw; }
		removed();
	}
}

TEST_CASE("a tile is shut when its middle is inside what is in the way", "[sight]")
{
	const SightGround ground = groundWith({ boxAt(14.0f, 10.0f, 10.0f, 6.0f) });
	REQUIRE(ground.isShut({ 1, 1 }));
	REQUIRE_FALSE(ground.isShut({ 2, 1 }));
	REQUIRE_FALSE(ground.isShut({ 1, 0 }));
	REQUIRE_FALSE(ground.tileAt({ -1.0f, 5.0f }).has_value());
	REQUIRE_FALSE(ground.tileAt({ 5.0f, 201.0f }).has_value());
}

TEST_CASE("a wall hides what is straight behind it and not what is beside it, by tiles and by shadows", "[sight]")
{
	SightGround ground = groundWith({ boxAt(100.0f, 50.0f, 10.0f, 10.0f) });
	for (const SightWay way : { SightWay::Tiles, SightWay::Shadows })
	{
		REQUIRE(ground.clear(way, { 2, 5 }, { 9, 5 }, kAll));
		REQUIRE(ground.clear(way, { 2, 5 }, { 10, 5 }, kAll));
		REQUIRE_FALSE(ground.clear(way, { 2, 5 }, { 11, 5 }, kAll));
		REQUIRE_FALSE(ground.clear(way, { 2, 5 }, { 25, 5 }, kAll));
		REQUIRE(ground.clear(way, { 2, 5 }, { 11, 9 }, kAll));
	}
}

TEST_CASE("by tiles and by shadows two see each other or neither does", "[sight]")
{
	for (unsigned seed = 1; seed <= 5; ++seed)
	{
		SightGround ground = groundWith(someWalls(seed));
		std::mt19937 random(seed + 100);
		int uneven = 0;
		for (int pair = 0; pair < 400; ++pair)
		{
			const auto open = [&]()
			{
				for (;;)
				{
					const Place place{ std::uniform_int_distribution<int>(0, kAcross - 1)(random), std::uniform_int_distribution<int>(0, kDown - 1)(random) };
					if (!ground.isShut(place)) { return place; }
				}
			};
			const Place one = open();
			const Place other = open();
			for (const SightWay way : { SightWay::Tiles, SightWay::Shadows })
			{
				if (ground.clear(way, one, other, kAll) != ground.clear(way, other, one, kAll)) { ++uneven; }
			}
		}
		REQUIRE(uneven == 0);
	}
}

TEST_CASE("what moved out of the way no longer hides anything", "[sight]")
{
	SightGround ground = groundWith({ boxAt(100.0f, 50.0f, 10.0f, 10.0f) });
	REQUIRE_FALSE(ground.clear(SightWay::Shadows, { 2, 5 }, { 20, 5 }, kAll));
	REQUIRE_FALSE(ground.clearBySteps({ 25.0f, 55.0f }, { 205.0f, 55.0f }, nullptr));
	ground.blockedBy({ boxAt(100.0f, 90.0f, 10.0f, 10.0f) });
	REQUIRE(ground.clear(SightWay::Shadows, { 2, 5 }, { 20, 5 }, kAll));
	REQUIRE(ground.clearBySteps({ 25.0f, 55.0f }, { 205.0f, 55.0f }, nullptr));
}

TEST_CASE("steps stop within half a pixel of a wall, and not at the one that is looked at", "[sight]")
{
	const Box wall = boxAt(100.0f, 50.0f, 10.0f, 10.0f);
	const SightGround ground = groundWith({ wall });
	REQUIRE(ground.clearBySteps({ 0.0f, 49.0f }, { 290.0f, 49.0f }, nullptr));
	REQUIRE_FALSE(ground.clearBySteps({ 0.0f, 49.8f }, { 290.0f, 49.8f }, nullptr));
	REQUIRE_FALSE(ground.clearBySteps({ 0.0f, 55.0f }, { 105.0f, 55.0f }, nullptr));
	REQUIRE(ground.clearBySteps({ 0.0f, 55.0f }, { 105.0f, 55.0f }, &wall));
	REQUIRE(groundWith({}).clearBySteps({ 0.0f, 0.0f }, { 290.0f, 190.0f }, nullptr));
}

TEST_CASE("a sight and a light say how they look, and a wrong one is refused", "[sight]")
{
	REQUIRE_NOTHROW(load("<sight method=\"shadows\"><past class=\"wall\" /><tile>8</tile></sight>"));
	REQUIRE_NOTHROW(load("<light method=\"tiles\">60<past class=\"wall\" /></light>"));
	REQUIRE_THROWS(load("<sight method=\"mirrors\"><past class=\"wall\" /></sight>"));
	REQUIRE_THROWS_WITH(load("<sight><past class=\"wall\" /><tile>8</tile></sight>"), ContainsSubstring("tile"));
	REQUIRE_THROWS_WITH(load("<sight method=\"tiles\"><past class=\"wall\" /><tile>0</tile></sight>"), ContainsSubstring("tile"));
	REQUIRE_THROWS_WITH(load("<light method=\"shadows\">60</light>"), ContainsSubstring("past"));
}
