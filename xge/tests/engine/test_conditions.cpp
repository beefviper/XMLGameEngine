// test_conditions.cpp
// XML Game Engine
// author: beefviper
// date: Sept 28, 2026
//
// Game::checkConditions and its matchesClassOrObjectFilter helper live in an
// anonymous namespace inside game/game.cpp (internal linkage - not callable from
// outside that translation unit), so this is a small, dependency-free
// reimplementation of just the matching/threshold logic - copied from
// Game::checkConditions and matchesClassOrObjectFilter in xge/lib/game/game.cpp -
// kept in sync with that code and re-verified here rather than re-derived by
// hand each time it changes. (Exposing the real helper - e.g. moving it out
// of the anonymous namespace into a header-declared free function - would let
// this test call it directly instead; that's a production-code change beyond
// what this test conversion is doing.)

#include "game/game.h"
#include "played.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <map>
#include <optional>
#include <string>
#include <vector>

namespace
{
	struct Candidate
	{
		std::string objClass;
		std::string name;
		std::map<std::string, float> variable;
	};

	struct Condition
	{
		std::string filterClass;
		std::string filterObject;
		std::string variableName;
		float value{};
	};

	// Copied verbatim (modulo the Object -> Candidate rename) from
	// xge/lib/game/game.cpp's anonymous namespace.
	bool matchesClassOrObjectFilter(const std::string& filterClass, const std::string& filterObject, const Candidate& candidate)
	{
		if (!filterClass.empty() && filterClass != candidate.objClass) { return false; }
		if (!filterObject.empty() && filterObject != candidate.name) { return false; }
		return true;
	}

	// Mirrors Game::checkConditions' inner search: the first candidate whose
	// variable has reached the threshold wins; returns its name, or nullopt
	// if the condition doesn't fire against any candidate.
	std::optional<std::string> firstMatch(const Condition& condition, const std::vector<Candidate>& candidates)
	{
		for (const auto& candidate : candidates)
		{
			if (!matchesClassOrObjectFilter(condition.filterClass, condition.filterObject, candidate))
			{
				continue;
			}

			auto it = candidate.variable.find(condition.variableName);
			if (it == candidate.variable.end() || it->second < condition.value)
			{
				continue;
			}

			return candidate.name;
		}
		return std::nullopt;
	}

	// volley.xml's actual shape: two paddles sharing class "paddle", each with
	// its own "score" variable.
	const std::vector<Candidate> kPaddles = {
		{ "paddle", "paddle1", { { "score", 12.0f } } },
		{ "paddle", "paddle2", { { "score", 15.0f } } },
	};
}

TEST_CASE("a class filter fires on the first candidate past the threshold", "[conditions]")
{
	Condition winByClass{ "paddle", "", "score", 15.0f };
	auto hit = firstMatch(winByClass, kPaddles);

	REQUIRE(hit.has_value());
	CHECK(*hit == "paddle2"); // 15 >= 15; paddle1's 12 doesn't qualify
}

TEST_CASE("a class filter doesn't fire before any candidate reaches the threshold", "[conditions]")
{
	Condition notYet{ "paddle", "", "score", 20.0f };
	CHECK_FALSE(firstMatch(notYet, kPaddles).has_value());
}

TEST_CASE("an object filter only ever checks that one object", "[conditions]")
{
	Condition byObject{ "", "paddle1", "score", 10.0f };
	auto hit = firstMatch(byObject, kPaddles);

	REQUIRE(hit.has_value());
	CHECK(*hit == "paddle1"); // even though paddle2 also qualifies
}

TEST_CASE("class and object filters combine with AND, not OR", "[conditions]")
{
	SECTION("a mismatched combination matches nothing")
	{
		// object must be *of that class* AND be *that specific object* -
		// paddle1 isn't class 'enemy', so this matches nothing.
		Condition bothMismatched{ "enemy", "paddle1", "score", 10.0f };
		CHECK_FALSE(firstMatch(bothMismatched, kPaddles).has_value());
	}

	SECTION("a matching combination fires normally")
	{
		Condition bothMatching{ "paddle", "paddle1", "score", 10.0f };
		auto hit = firstMatch(bothMatching, kPaddles);

		REQUIRE(hit.has_value());
		CHECK(*hit == "paddle1");
	}
}

TEST_CASE("no filters at all matches any candidate, like an unfiltered collision rule", "[conditions]")
{
	Condition unfiltered{ "", "", "score", 15.0f };
	auto hit = firstMatch(unfiltered, kPaddles);

	REQUIRE(hit.has_value());
	CHECK(*hit == "paddle2");
}

TEST_CASE("a variable name no candidate declares never fires, and never crashes", "[conditions]")
{
	Condition missingVariable{ "paddle", "", "lives", 1.0f };
	CHECK_FALSE(firstMatch(missingVariable, kPaddles).has_value());
}

TEST_CASE("<sees>: the line from each one to the nearest of another crosses nothing of a class", "[conditions][sees]")
{
	// A looker and a target on one line across, and a wall that is across
	// the line or below it; something of another class across it does not block.
	const auto seen = [](float wallY, const std::string& wallClass)
	{
		const played::Scratch file(
			played::box("looker", 100, 300, "<variables><variable name=\"seen\">0</variable></variables>")
			+ played::box("target", 500, 300)
			+ "<object name=\"pane\" class=\"" + wallClass + "\"><sprite><rectangle><width>20</width><height>100</height></rectangle></sprite>"
				"<position><x>300</x><y>" + std::to_string(wallY) + "</y></position></object>"
			+ "<object name=\"brick\" class=\"wall\"><sprite><rectangle><width>5</width><height>5</height></rectangle></sprite>"
				"<position><x>0</x><y>0</y></position></object>",
			"<pop />",
			"<conditions><condition object=\"looker\"><sees object=\"target\"><past class=\"wall\" /></sees>"
			"<set variable=\"looker.seen\">1</set></condition></conditions>");
		played::Played play(file.path);
		play.frames(2);
		return play.get("looker").variable.at("seen");
	};
	CHECK(seen(260, "wall") == 0.0f);  // across the line
	CHECK(seen(400, "wall") == 1.0f);  // below it
	CHECK(seen(260, "glass") == 1.0f); // across it, but not a wall

	const played::Scratch bad(played::box("looker", 0, 0) + played::box("target", 50, 0), "<pop />",
		"<conditions><condition object=\"looker\"><sees object=\"target\"><past class=\"wal\" /></sees><pop /></condition></conditions>");
	CHECK_THROWS_WITH(xge::Game(bad.path), Catch::Matchers::ContainsSubstring("<past class=\"wal\">: no object has that class"));
}

TEST_CASE("touching= counts what of a class each one overlaps, every frame it does", "[conditions][touching]")
{
	const auto fire = [](const std::string& name, float x)
	{
		return "<object name=\"" + name + "\" class=\"fire\"><sprite><rectangle><width>20</width><height>20</height></rectangle></sprite>"
			"<position><x>" + std::to_string(x) + "</x><y>0</y></position><collisions /></object>";
	};
	const played::Scratch file(
		played::box("walker", 100, 5, "<variables><variable name=\"burnt\">0</variable><variable name=\"both\">0</variable></variables>")
			+ fire("one", 95) + fire("two", 105) + fire("far", 300),
		"<pop />",
		"<conditions>"
		"<condition object=\"walker\" touching=\"fire\"><atleast>2</atleast><set variable=\"walker.both\">1</set></condition>"
		"<condition object=\"walker\" touching=\"fire\"><atleast>1</atleast><inc variable=\"walker.burnt\" /></condition>"
		"</conditions>");
	played::Played play(file.path);
	play.frames(1);
	CHECK(play.get("walker").variable.at("both") == 1.0f);
	// Standing in one, it burns every frame, not once.
	play.get("walker").position.x = 88.0f;
	play.frames(5);
	CHECK(play.get("walker").variable.at("burnt") == 5.0f);
	play.get("walker").position.x = 200.0f;
	play.frames(5);
	CHECK(play.get("walker").variable.at("burnt") == 5.0f);

	const played::Scratch bad(played::box("walker", 0, 0), "<pop />",
		"<conditions><condition object=\"walker\" touching=\"fyre\"><atleast>1</atleast><pop /></condition></conditions>");
	CHECK_THROWS_WITH(xge::Game(bad.path), Catch::Matchers::ContainsSubstring("touching=\"fyre\": no object has that class"));
}

TEST_CASE("on=\"start\" runs a condition the frame it starts holding, on=\"end\" the frame it stops", "[conditions][on]")
{
	const played::Scratch file(
		played::box("meter", 0, 0, "<variables><variable name=\"level\">0</variable><variable name=\"starts\">0</variable><variable name=\"ends\">0</variable></variables>"),
		"<pop />",
		"<conditions>"
		"<condition object=\"meter\" variable=\"level\" on=\"start\"><atleast>5</atleast><inc variable=\"meter.starts\" /></condition>"
		"<condition object=\"meter\" variable=\"level\" on=\"end\"><atleast>5</atleast><inc variable=\"meter.ends\" /></condition>"
		"</conditions>");
	played::Played play(file.path);
	auto& meter = play.get("meter").variable;
	play.frames(3);
	CHECK(meter.at("starts") == 0.0f);
	meter.at("level") = 5.0f;
	play.frames(4);
	CHECK(meter.at("starts") == 1.0f);
	CHECK(meter.at("ends") == 0.0f);
	meter.at("level") = 2.0f;
	play.frames(4);
	CHECK(meter.at("starts") == 1.0f);
	CHECK(meter.at("ends") == 1.0f);
	meter.at("level") = 9.0f;
	play.frames(1);
	CHECK(meter.at("starts") == 2.0f);
}

TEST_CASE("on=\"start\" testing nothing runs once, as its state begins", "[conditions][on]")
{
	const played::Scratch file(
		played::box("meter", 0, 0, "<variables><variable name=\"starts\">0</variable></variables>"),
		"<pop />",
		"<conditions><condition on=\"start\"><inc variable=\"meter.starts\" /></condition></conditions>");
	played::Played play(file.path);
	play.frames(5);
	CHECK(play.get("meter").variable.at("starts") == 1.0f);
}

TEST_CASE("on=\"start\" with commands naming self runs for each one as it starts holding", "[conditions][on]")
{
	const auto ball = [](const std::string& name, float x)
	{
		std::string made = played::box(name, x, 0, "<variables><variable name=\"high\">0</variable></variables>");
		return made.insert(made.find('>'), " class=\"ball\"");
	};
	const played::Scratch file(
		ball("one", 0) + ball("two", 50),
		"<pop />",
		"<conditions><condition class=\"ball\" variable=\"y\" on=\"start\"><atleast>100</atleast><inc who=\"self\" variable=\"high\" /></condition></conditions>");
	played::Played play(file.path);
	play.get("one").position.y = 200.0f;
	play.frames(3);
	CHECK(play.get("one").variable.at("high") == 1.0f);
	CHECK(play.get("two").variable.at("high") == 0.0f);
	play.get("two").position.y = 200.0f;
	play.frames(3);
	CHECK(play.get("one").variable.at("high") == 1.0f);
	CHECK(play.get("two").variable.at("high") == 1.0f);
}

TEST_CASE("a start on a frame an earlier condition takes runs on the next", "[conditions][on]")
{
	const played::Scratch file(
		played::box("meter", 0, 0, "<variables><variable name=\"busy\">0</variable><variable name=\"level\">0</variable><variable name=\"starts\">0</variable></variables>"),
		"<pop />",
		"<conditions>"
		"<condition object=\"meter\" variable=\"busy\"><atleast>1</atleast><set variable=\"meter.busy\">0</set></condition>"
		"<condition object=\"meter\" variable=\"level\" on=\"start\"><atleast>5</atleast><inc variable=\"meter.starts\" /></condition>"
		"</conditions>");
	played::Played play(file.path);
	auto& meter = play.get("meter").variable;
	meter.at("busy") = 1.0f;
	meter.at("level") = 5.0f;
	play.frames(1);
	CHECK(meter.at("starts") == 0.0f);
	play.frames(1);
	CHECK(meter.at("starts") == 1.0f);
}

TEST_CASE("on= is only a state's or a scene's condition's, and a condition testing nothing never ends", "[conditions][on]")
{
	const played::Scratch never(played::box("meter", 0, 0), "<pop />",
		"<conditions><condition on=\"end\"><pop /></condition></conditions>");
	CHECK_THROWS_WITH(xge::Game(never.path), Catch::Matchers::ContainsSubstring("never ends"));

	const played::Scratch action(
		played::box("meter", 0, 0, "<variables><variable name=\"level\">0</variable></variables>"
			"<actions><action name=\"go\"><condition object=\"meter\" variable=\"level\" on=\"start\"><atleast>1</atleast><pop /></condition></action></actions>"),
		"<pop />");
	CHECK_THROWS(xge::Game(action.path));
}

TEST_CASE("a condition in an action holds conditions as a state's does: <first>, the first case that holds, <otherwise>", "[conditions][nested]")
{
	const played::Scratch file(
		played::box("meter", 0, 0,
			"<actions><action name=\"go\">"
			"<condition object=\"meter\" variable=\"level\"><atleast>1</atleast>"
			"<first><inc variable=\"meter.runs\" /></first>"
			"<condition object=\"meter\" variable=\"level\"><atleast>10</atleast><set variable=\"meter.said\">10</set></condition>"
			"<condition object=\"meter\" variable=\"level\"><atleast>5</atleast><set variable=\"meter.said\">5</set></condition>"
			"<otherwise><set variable=\"meter.said\">1</set></otherwise>"
			"</condition>"
			"</action></actions>"
			"<variables><variable name=\"level\">0</variable><variable name=\"runs\">0</variable><variable name=\"said\">0</variable></variables>"),
		"<trigger object=\"meter\" action=\"go\" />");
	played::Played play(file.path);
	auto& meter = play.get("meter").variable;
	const auto press = [&](float level)
	{
		meter.at("level") = level;
		play.tap(xge::KeyCode::Space);
		play.frames(1);
		return meter.at("said");
	};
	CHECK(press(0) == 0.0f); // the holder does not hold: nothing
	CHECK(meter.at("runs") == 0.0f);
	CHECK(press(12) == 10.0f); // the first that holds, not the second too
	CHECK(press(7) == 5.0f);
	CHECK(press(2) == 1.0f); // none: its <otherwise>
	CHECK(meter.at("runs") == 3.0f);
}

TEST_CASE("a timer's commands can hold a condition: an object's about itself, a state's about anything", "[conditions][nested]")
{
	const played::Scratch file(
		played::box("meter", 0, 0,
			"<variables><variable name=\"level\">0</variable><variable name=\"ticks\">0</variable><variable name=\"other\">0</variable></variables>"
			"<timers><timer><every>0.1</every>"
			"<condition variable=\"level\"><atleast>1</atleast><inc variable=\"meter.ticks\" /></condition>"
			"</timer></timers>"),
		"<pop />",
		"<timers><timer><every>0.1</every>"
		"<condition object=\"meter\" variable=\"level\"><atleast>1</atleast><inc variable=\"meter.other\" /></condition>"
		"</timer></timers>");
	played::Played play(file.path);
	auto& meter = play.get("meter").variable;
	play.frames(30);
	CHECK(meter.at("ticks") == 0.0f);
	CHECK(meter.at("other") == 0.0f);
	meter.at("level") = 1.0f;
	play.frames(30);
	CHECK(meter.at("ticks") >= 4.0f);
	CHECK(meter.at("other") >= 4.0f);
}

TEST_CASE("a condition testing nothing that holds conditions chooses the first of them that holds", "[conditions][nested]")
{
	const played::Scratch file(
		played::box("meter", 0, 0,
			"<actions><action name=\"go\"><condition>"
			"<condition object=\"meter\" variable=\"level\"><atleast>10</atleast><set variable=\"meter.said\">10</set></condition>"
			"<condition object=\"meter\" variable=\"level\"><atleast>5</atleast><set variable=\"meter.said\">5</set></condition>"
			"<otherwise><set variable=\"meter.said\">1</set></otherwise>"
			"</condition></action></actions>"
			"<variables><variable name=\"level\">0</variable><variable name=\"said\">0</variable></variables>"),
		"<trigger object=\"meter\" action=\"go\" />");
	played::Played play(file.path);
	auto& meter = play.get("meter").variable;
	for (const auto& [level, said] : { std::pair{ 12.0f, 10.0f }, std::pair{ 6.0f, 5.0f }, std::pair{ 0.0f, 1.0f } })
	{
		meter.at("level") = level;
		play.tap(xge::KeyCode::Space);
		play.frames(1);
		CHECK(meter.at("said") == said);
	}

	const played::Scratch bare(played::box("meter", 0, 0), "<pop />", "<conditions><condition><pop /></condition></conditions>");
	CHECK_THROWS_WITH(xge::Game(bare.path), Catch::Matchers::ContainsSubstring("starts with <pop>; expected <atleast>"));
}
