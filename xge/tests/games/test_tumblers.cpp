// test_tumblers.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026
//
// Catch2 tests for games/descriptions/tumblers.xml, the safe's lock found
// in ten tries: dials turned and picked, each try two <match>es (by place,
// and anywhere) answered in gold and white, the try copied onto the board,
// the lock opened or still shut.
//
// What games/tests/tumblers.xml cannot say yet.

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
