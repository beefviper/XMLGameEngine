// test_puzzles.cpp
// XML Game Engine
// author: beefviper
// date: Nov 9, 2026
//
// Catch2 tests for <merge> and a <slide class> on cells.

#include "played.h"

#include <catch2/catch_test_macros.hpp>

#include <string>
#include <vector>

using namespace xge;
using played::Played;

namespace
{
	// A row of numbers (t a 2, f a 4) that Space slides left.
	std::string numberRow(const std::string& row)
	{
		const std::string number = "<sprite><rectangle><width>10</width><height>10</height></rectangle></sprite>";
		return "<object name=\"holder\"><actions><action name=\"left\"><slide class=\"tile\" direction=\"left\" /><inc variable=\"holder.moved\" /></action></actions>"
			"<variables><variable name=\"moved\">0</variable><variable name=\"score\">0</variable></variables></object>"
			"<map name=\"board\"><tile><width>10</width><height>10</height></tile><position><x>0</x><y>0</y></position><cells /><row>" + row + "</row>"
			"<group name=\"tiles\" class=\"tile\">" + number +
			"<collisions><collision class=\"tile\"><merge variable=\"value\" /><inc variable=\"holder.score\"><self>value</self></inc></collision></collisions>"
			"<variables><variable name=\"value\">2</variable></variables>"
			"<group name=\"twos\" char=\"t\" /><group name=\"fours\" char=\"f\"><variables><variable name=\"value\">4</variable></variables></group></group></map>";
	}

	// Each number left on the row, from the left (0 for an empty cell).
	std::vector<int> rowOf(Played& play, int width)
	{
		std::vector<int> row(static_cast<std::size_t>(width), 0);
		for (const Object& object : play.game.getCurrentObjects())
		{
			if (object.exists && object.objClass == "tile") { row[static_cast<std::size_t>(play.game.place(object).column) - 1] = static_cast<int>(object.variable.at("value")); }
		}
		return row;
	}
}

TEST_CASE("<merge>: equal numbers that meet in a slide add up, each once a slide", "[puzzles][merge]")
{
	SECTION("four twos make two fours, not an eight")
	{
		played::Scratch file(numberRow("tttt"), "<trigger object=\"holder\" action=\"left\" />");
		Played play(file.path);
		play.tap(KeyCode::Space);
		play.frames(1);
		CHECK(rowOf(play, 4) == std::vector<int>{ 4, 4, 0, 0 });
	}
	SECTION("a four made does not take the four beside it")
	{
		played::Scratch file(numberRow("ttf."), "<trigger object=\"holder\" action=\"left\" />");
		Played play(file.path);
		play.tap(KeyCode::Space);
		play.frames(1);
		CHECK(rowOf(play, 4) == std::vector<int>{ 4, 4, 0, 0 });
		play.tap(KeyCode::Space);
		play.frames(1);
		CHECK(rowOf(play, 4) == std::vector<int>{ 8, 0, 0, 0 });
	}
	SECTION("unequal numbers only close up")
	{
		played::Scratch file(numberRow(".t.f"), "<trigger object=\"holder\" action=\"left\" />");
		Played play(file.path);
		play.tap(KeyCode::Space);
		play.frames(1);
		CHECK(rowOf(play, 4) == std::vector<int>{ 2, 4, 0, 0 });
	}
}

TEST_CASE("<slide class> that moves nothing is refused, so what follows it does not run", "[puzzles][merge]")
{
	played::Scratch file(numberRow("tf.."), "<trigger object=\"holder\" action=\"left\" />");
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);
	CHECK(rowOf(play, 4) == std::vector<int>{ 2, 4, 0, 0 });
	CHECK(play.get("holder").variable.at("moved") == 0.0f);
}
