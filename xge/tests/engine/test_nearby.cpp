// test_nearby.cpp
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#include "file_text.h"
#include "game/game.h"
#include "load/xml.h"
#include "play/geometry.h"
#include "play/nearby.h"
#include "play/physics.h"
#include "played.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>

#include <algorithm>
#include <cstddef>
#include <fstream>
#include <optional>
#include <random>
#include <set>
#include <string>
#include <utility>
#include <vector>

using namespace xge;

namespace
{
	constexpr std::size_t kCrowd = 160;

	std::string numberIn(std::mt19937& numbers, int low, int high)
	{
		return std::to_string(low + static_cast<int>(numbers() % static_cast<unsigned int>(high - low + 1)));
	}

	// Boxes of many sizes going every way, some off the window's sides, that
	// bounce off each other; one in five stands still.
	std::string crowd(std::size_t count)
	{
		std::mt19937 numbers(7);
		std::string objects;
		for (std::size_t i = 0; i < count; ++i)
		{
			const bool still = i % 5 == 0;
			objects += "<object name=\"one" + std::to_string(i) + "\" class=\"crowd\"><sprite><rectangle><width>" + numberIn(numbers, 2, i % 40 == 0 ? 300 : 20) +
				"</width><height>" + numberIn(numbers, 2, 20) + "</height></rectangle></sprite><position><x>" + numberIn(numbers, -60, 840) + "</x><y>" +
				numberIn(numbers, -60, 640) + "</y></position>";
			if (still) { objects += "<collisions />"; }
			else
			{
				objects += "<velocity><x>" + numberIn(numbers, -900, 900) + "</x><y>" + numberIn(numbers, -900, 900) + "</y></velocity><collisions>"
					"<collision edge=\"left\"><bounce /></collision><collision class=\"crowd\"><bounce /></collision></collisions>";
			}
			objects += "</object>";
		}
		return objects;
	}

	NearWay by(NearWay::Method method, float cell = 0.0f) { return { method, cell }; }
}

TEST_CASE("a grid and a sorted list name every two whose boxes meet, each once", "[nearby]")
{
	const NearWay way = GENERATE(by(NearWay::Method::Grid), by(NearWay::Method::Grid, 5.0f), by(NearWay::Method::Grid, 2000.0f), by(NearWay::Method::Sorted), by(NearWay::Method::Tiles),
		by(NearWay::Method::Rows), by(NearWay::Method::Rows, 16.0f));
	std::mt19937 numbers(3);
	const auto some = [&](int low, int high) { return static_cast<float>(low + static_cast<int>(numbers() % static_cast<unsigned int>(high - low))); };
	std::vector<Box> boxes(200);
	for (Box& box : boxes) { box = { { some(-300, 700), some(-300, 700) }, { some(0, 60), some(0, 60) } }; }
	std::vector<char> counts(boxes.size(), Nearby::kMoves);
	counts.at(4) = Nearby::kNot;
	for (std::size_t i = 100; i < counts.size(); ++i) { counts[i] = Nearby::kStands; }
	const auto bothStand = [&](std::size_t i, std::size_t j) { return way.method == NearWay::Method::Tiles && counts[i] == Nearby::kStands && counts[j] == Nearby::kStands; };

	Nearby nearby;
	for (int frame = 0; frame < 3; ++frame)
	{
		nearby.begin(way, boxes, counts, { 400.0f, 400.0f });
		std::set<std::pair<std::size_t, std::size_t>> named;
		nearby.everyPair([&](std::size_t i, std::size_t j)
		{
			CHECK(i != 4);
			CHECK(j != 4);
			CHECK(named.insert({ std::min(i, j), std::max(i, j) }).second);
		});
		for (std::size_t i = 0; i < boxes.size(); ++i)
		{
			for (std::size_t j = i + 1; j < boxes.size(); ++j)
			{
				if (i != 4 && j != 4 && !bothStand(i, j) && boxesMeet(boxes[i], boxes[j])) { CHECK(named.count({ i, j }) == 1); }
			}
		}

		// One that has moved since is found where it is now, and finds
		// what is there.
		boxes[9].position = { some(-300, 700), some(-300, 700) };
		nearby.moved(9);
		for (std::size_t i = 0; i < boxes.size(); ++i)
		{
			if (i == 4) { continue; }
			std::set<std::size_t> found;
			nearby.around(i, [&](std::size_t j) { CHECK(found.insert(j).second); });
			CHECK(found.count(i) == 0);
			CHECK((i == 9 || !boxesMeet(boxes[i], boxes[9]) || found.count(9) == 1));
			for (std::size_t j = 0; i == 9 && j < boxes.size(); ++j)
			{
				if (j != 4 && j != 9 && boxesMeet(boxes[9], boxes[j])) { CHECK(found.count(j) == 1); }
			}
		}
		for (std::size_t i = 0; i < boxes.size(); ++i)
		{
			if (i < 100 || i % 3 == 0) { boxes[i].position += { some(-20, 20), some(-20, 20) }; }
		}
	}
}

TEST_CASE("a crowd goes the same way however the near ones are found", "[nearby][stepped]")
{
	const Physics::Method method = GENERATE(Physics::Method::Swept, Physics::Method::Stepped, Physics::Method::Whole);
	const NearWay way = GENERATE(by(NearWay::Method::Grid), by(NearWay::Method::Grid, 7.0f), by(NearWay::Method::Sorted), by(NearWay::Method::Tiles), by(NearWay::Method::Rows));
	const played::Scratch game(crowd(kCrowd), "");
	played::Played usual(game.path);
	usual.game.playBy(Physics{ method });
	usual.game.findBy(by(NearWay::Method::Pairs));
	played::Played found(game.path);
	found.game.playBy(Physics{ method });
	found.game.findBy(way);
	for (int frame = 0; frame < 60; ++frame)
	{
		usual.frames(1);
		found.frames(1);
		INFO("frame " << frame);
		bool same = true;
		for (std::size_t i = 0; i < kCrowd; ++i)
		{
			const std::string name = "one" + std::to_string(i);
			const Object& one = usual.get(name);
			const Object& other = found.get(name);
			if (one.position != other.position || one.velocity != other.velocity) { same = false; }
		}
		REQUIRE(same);
	}
}

TEST_CASE("a game's <nearby> says how the near ones are found, and the program can say otherwise", "[nearby][load]")
{
	const auto with = [](const std::string& physics)
	{
		const played::Scratch game(played::box("ball", 100, 100, ""), "");
		std::ifstream in(game.path);
		std::string file = fileText(in);
		in.close();
		file.insert(file.find("</window>") + 9, physics);
		std::ofstream(game.path) << file;
		return Game(game.path).nearWay();
	};
	CHECK(with("").method == NearWay::Method::Sorted);
	CHECK(with("<physics method=\"stepped\" />").method == NearWay::Method::Sorted);
	CHECK(with("<physics><nearby method=\"pairs\" /></physics>").method == NearWay::Method::Pairs);
	CHECK(with("<physics><nearby method=\"sorted\" /></physics>").method == NearWay::Method::Sorted);
	CHECK(with("<physics method=\"stepped\"><rate>300</rate><nearby method=\"grid\" /></physics>").cell == 0.0f);
	const NearWay grid = with("<physics><nearby method=\"grid\"><cell>32</cell></nearby></physics>");
	CHECK(grid.method == NearWay::Method::Grid);
	CHECK(grid.cell == 32.0f);
	CHECK(with("<physics><nearby method=\"rows\"><row>16</row></nearby></physics>").cell == 16.0f);
	CHECK_THROWS(with("<physics><nearby method=\"tiles\"><row>16</row></nearby></physics>"));
	CHECK_THROWS(with("<physics><nearby method=\"guessed\" /></physics>"));
	CHECK_THROWS(with("<physics><nearby method=\"sorted\"><cell>32</cell></nearby></physics>"));

	struct AsFilesSay
	{
		~AsFilesSay() { giveNearWay(std::nullopt); }
	} asFilesSay;
	giveNearWay(NearWay{ NearWay::Method::Grid });
	CHECK(with("<physics><nearby method=\"sorted\" /></physics>").method == NearWay::Method::Grid);
}
