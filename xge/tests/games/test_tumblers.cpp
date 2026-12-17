// test_tumblers.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026
//
// Catch2 tests for games/descriptions/tumblers.xml, the safe's lock found
// in ten tries: dials turned and picked, each try two <match>es (by place,
// and anywhere) answered in gold and white, the try copied onto the board,
// the lock opened or still shut.

#include "played.h"

#include <catch2/catch_test_macros.hpp>

#include <array>
#include <filesystem>
#include <fstream>
#include <string>
#include <system_error>

using namespace xge;
using played::Played;

namespace
{
	struct Lock : Played
	{
		Lock() : Played("descriptions/tumblers.xml")
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			frames(1);
		}

		float status(const std::string& name) { return get("status").variable.at(name); }
		float hue(const std::string& group, int place) { return get(group + "." + std::to_string(place) + ".1").variable.at("hue"); }

		void setHues(const std::string& group, const std::array<float, 4>& hues)
		{
			for (int place = 1; place <= 4; ++place) { get(group + "." + std::to_string(place) + ".1").variable["hue"] = hues[static_cast<std::size_t>(place - 1)]; }
		}

		void tryIt()
		{
			tap(KeyCode::Space);
			frames(2);
		}
	};
}

TEST_CASE("the setting starts hidden and random, the dials showing their colours", "[tumblers]")
{
	Lock lock;
	for (int place = 1; place <= 4; ++place)
	{
		INFO(place);
		CHECK(lock.get("setting." + std::to_string(place) + ".1").lookName() == "hidden");
		CHECK(lock.hue("setting", place) >= 1.0f);
		CHECK(lock.hue("setting", place) <= 6.0f);
		CHECK(lock.get("dials." + std::to_string(place) + ".1").lookName() == "red");
	}
}

TEST_CASE("w and s turn the dial picked round the six colours; a and d pick it", "[tumblers]")
{
	Lock lock;
	lock.tap(KeyCode::W);
	lock.frames(1);
	CHECK(lock.hue("dials", 1) == 2.0f);
	CHECK(lock.get("dials.1.1").lookName() == "green");
	CHECK(lock.hue("dials", 2) == 1.0f);

	lock.tap(KeyCode::A);
	lock.frames(1);
	CHECK(lock.get("cursor").variable.at("at") == 1.0f);
	lock.tap(KeyCode::D);
	lock.frames(1);
	CHECK(lock.get("cursor").variable.at("at") == 2.0f);
	CHECK(lock.get("cursor").position.x == lock.get("dials.2.1").position.x);
	lock.tap(KeyCode::S);
	lock.frames(1);
	CHECK(lock.hue("dials", 2) == 6.0f);
	CHECK(lock.get("dials.2.1").lookName() == "orange");
	CHECK(lock.hue("dials", 1) == 2.0f);
}

TEST_CASE("a try answers how many are right in place and how many more only in colour, onto the board", "[tumblers]")
{
	Lock lock;
	lock.setHues("setting", { 1, 1, 2, 3 });
	lock.setHues("dials", { 1, 2, 1, 4 });
	lock.tryIt();
	CHECK(lock.status("tries") == 1.0f);
	CHECK(lock.status("right") == 1.0f);
	CHECK(lock.status("near") == 2.0f);
	CHECK(lock.count("pegs") == 4);
	CHECK(lock.count("answers") == 2);

	// Colours counted once each: a red too many is not near.
	lock.setHues("dials", { 3, 3, 3, 3 });
	lock.tryIt();
	CHECK(lock.status("right") == 1.0f);
	CHECK(lock.status("near") == 0.0f);
	CHECK(lock.count("pegs") == 8);
	CHECK(lock.state() == "playing");
}

TEST_CASE("all four right opens the lock; ten tries without leave it shut", "[tumblers]")
{
	SECTION("opened")
	{
		Lock lock;
		lock.setHues("setting", { 5, 2, 2, 6 });
		lock.setHues("dials", { 5, 2, 2, 6 });
		lock.tryIt();
		CHECK(lock.state() == "opened");
		CHECK(lock.get("setting.1.1").lookName() == "magenta");
		CHECK(lock.get("setting.4.1").lookName() == "orange");
	}
	SECTION("still shut")
	{
		Lock lock;
		lock.setHues("setting", { 1, 1, 1, 1 });
		lock.setHues("dials", { 2, 2, 2, 2 });
		for (int tries = 1; tries < 10; ++tries) { lock.tryIt(); }
		CHECK(lock.state() == "playing");
		lock.tryIt();
		CHECK(lock.state() == "over");
		CHECK(lock.get("setting.1.1").lookName() == "red");
	}
}

TEST_CASE("<match> reads holders from the bottom, as groups by their order", "[tumblers]")
{
	// Two holders, each dealt a pack of four in pack order: 1 2 3 4, and
	// 1 3 2 4.
	const std::string path = scratchName("descriptions/tumblers_scratch.xml");
	{
		std::ofstream out(path);
		out << "<game xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\" xsi:noNamespaceSchemaLocation=\"../xgedef.xsd\">"
			"<window name=\"scratch\"><width>800</width><height>600</height><background>black</background></window>"
			"<variables><variable name=\"unused\">0</variable></variables>"
			"<states><state name=\"playing\"><objects>"
			"<object name=\"status\"><actions><action name=\"go\">"
			"<match group=\"left\" with=\"right\" variable=\"n\" into=\"status.same\" />"
			"<match group=\"left\" with=\"right\" variable=\"n\" into=\"status.shared\"><anywhere /></match>"
			"</action></actions><variables><variable name=\"same\">0</variable><variable name=\"shared\">0</variable></variables></object>"
			"<group name=\"ones\" class=\"one\"><columns name=\"n\">4</columns><rows>1</rows><sprite /><position><x>0</x><y>0</y></position></group>"
			"<group name=\"twos\" class=\"two\"><columns>4</columns><rows>1</rows><sprite /><position><x>0</x><y>0</y></position><variables><variable name=\"n\">1</variable></variables>"
			"<column number=\"2\"><variables><variable name=\"n\">3</variable></variables></column>"
			"<column number=\"3\"><variables><variable name=\"n\">2</variable></variables></column>"
			"<column number=\"4\"><variables><variable name=\"n\">4</variable></variables></column></group>"
			"<object name=\"left\"><sprite /><position><x>0</x><y>0</y></position><holds class=\"one\" /></object>"
			"<object name=\"right\"><sprite /><position><x>0</x><y>0</y></position><holds class=\"two\" /></object>"
			"</objects><starts><send from=\"ones\" into=\"left\"><all /></send><send from=\"twos\" into=\"right\"><all /></send></starts>"
			"<inputs><input><button>space</button><trigger object=\"status\" action=\"go\" /></input></inputs>"
			"</state></states></game>";
	}
	{
		Played play(path);
		play.frames(1);
		play.tap(KeyCode::Space);
		play.frames(1);
		// 1 2 3 4 against 1 3 2 4: the first and last in place, all four shared.
		CHECK(play.get("status").variable.at("same") == 2.0f);
		CHECK(play.get("status").variable.at("shared") == 4.0f);
	}
	std::error_code ignored;
	std::filesystem::remove(path, ignored);
}
