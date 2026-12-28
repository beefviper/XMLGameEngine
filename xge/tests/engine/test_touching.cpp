// test_touching.cpp
// XML Game Engine
// author: beefviper
// date: Dec 28, 2026
//
// Catch2 tests for pieces on cells that touch: a <connects> of so many alike,
// a <settle> whose loose pieces fall, a <slide> of whole columns, and a look
// at the one cell <beside>.

#include "played.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <stdexcept>
#include <string>
#include <vector>

using namespace xge;
using Catch::Matchers::ContainsSubstring;
using played::Played;

namespace
{
	std::string gem(const std::string& name, const std::string& character, int hue)
	{
		return "<group name=\"" + name + "\" class=\"gem\" char=\"" + character + "\"><sprite><circle><radius>4</radius></circle></sprite>"
			"<variables><variable name=\"hue\">" + std::to_string(hue) + "</variable></variables></group>";
	}

	// Reds, golds and greens on cells of ten, a stone that is no gem, and
	// a rose of the reds' hue. A shape drops when S is pressed.
	std::string field(const std::vector<std::string>& rows, const std::string& check, const std::string& cells = "<cells />")
	{
		std::string map = "<object name=\"tally\"><actions><action name=\"left\"><slide class=\"gem\" direction=\"left\"><columns /></slide><inc variable=\"tally.closed\" /></action></actions>"
			"<variables><variable name=\"rounds\">0</variable><variable name=\"closed\">0</variable></variables></object>"
			"<map name=\"field\"><tile><width>10</width><height>10</height></tile><position><x>100</x><y>100</y></position>" + cells;
		for (const std::string& row : rows) { map += "<row>" + row + "</row>"; }
		return map + gem("red", "r", 1) + gem("gold", "y", 2) + gem("green", "g", 3) + gem("rose", "o", 1)
			+ "<group name=\"stones\" class=\"stone\" char=\"#\"><sprite><circle><radius>4</radius></circle></sprite></group>"
			"<group name=\"pieces\" class=\"falling\">"
			"<collisions><collision class=\"gem\" side=\"bottom\"><trigger action=\"land\" /></collision><collision class=\"stone\" side=\"bottom\"><trigger action=\"land\" /></collision><collision edge=\"bottom\"><trigger action=\"land\" /></collision></collisions>"
			"<actions><action name=\"drop\"><slide direction=\"down\" /></action><action name=\"land\"><settle><fall /></settle></action></actions>"
			"<group name=\"pair\"><shape><row>rr</row></shape></group><group name=\"one\"><shape><row>r</row></shape></group></group>"
			"<checks>" + check + "</checks></map>";
	}

	const std::string fourTouch = "<connects class=\"gem\"><atleast>4</atleast><clear /><fall /><inc variable=\"tally.rounds\" /></connects>";

	std::string spawnThenDrop(const std::string& shape, int column)
	{
		return "<spawn object=\"" + shape + "\"><column>" + std::to_string(column) + "</column><row>1</row></spawn></input>"
			"<input button=\"s\"><trigger object=\"pieces\" action=\"drop\" />";
	}

	// The loose pieces, a row of characters for each row of the field.
	std::vector<std::string> rowsOf(Played& play, int columns, int rows)
	{
		std::vector<std::string> found(static_cast<std::size_t>(rows), std::string(static_cast<std::size_t>(columns), '.'));
		for (const Object& object : play.game.getCurrentObjects())
		{
			if (!object.exists || !object.onCells || play.game.isShape(object) || !play.game.cellPart(object).shapeOwner.empty()) { continue; }
			const auto isOf = [&](const char* group) { return object.name.str().find(std::string(".") + group + ".") != std::string::npos; };
			const char character = isOf("red") ? 'r' : isOf("gold") ? 'y' : isOf("green") ? 'g' : isOf("rose") ? 'o' : '#';
			found[static_cast<std::size_t>(play.game.place(object).row) - 1][static_cast<std::size_t>(play.game.place(object).column) - 1] = character;
		}
		return found;
	}

	using Rows = std::vector<std::string>;

	// The field once that shape has dropped into it.
	Rows dropped(const Rows& rows, const std::string& shape, int column, int rounds, const std::string& check = fourTouch, const std::string& cells = "<cells />")
	{
		const played::Scratch file(field(rows, check, cells), spawnThenDrop(shape, column));
		Played play(file.path);
		play.tap(KeyCode::Space);
		play.frames(1);
		play.tap(KeyCode::S);
		play.frames(2);
		CHECK(play.get("tally").variable.at("rounds") == static_cast<float>(rounds));
		return rowsOf(play, static_cast<int>(rows.front().size()), static_cast<int>(rows.size()));
	}
}

TEST_CASE("<connects> of so many takes every patch that size, whatever its form", "[touching]")
{
	SECTION("four round a corner go, and what is above falls")
	{
		CHECK(dropped({ "....", "....", "yg..", "rr.#", "rgy#" }, "one", 3, 1) == Rows{ "....", "....", "....", ".g.#", "ygy#" });
	}
	SECTION("three stay")
	{
		CHECK(dropped({ "....", "....", "....", ".r..", "gry#" }, "one", 3, 0) == Rows{ "....", "....", "....", ".rr.", "gry#" });
	}
	SECTION("a slant does not join")
	{
		CHECK(dropped({ "....", "....", "....", "r...", "yr.r" }, "one", 3, 0) == Rows{ "....", "....", "....", "r...", "yrrr" });
	}
	SECTION("more than four go together, and two patches count once")
	{
		CHECK(dropped({ ".....", ".....", "....y", "rr.yy", "rr.gy" }, "one", 3, 1) == Rows{ ".....", ".....", ".....", ".....", "...g." });
	}
	SECTION("again on what the fall leaves")
	{
		CHECK(dropped({ ".....", "yy...", "rr...", "yyg#." }, "pair", 3, 2) == Rows{ ".....", ".....", ".....", "..g#." });
	}
}

TEST_CASE("<alike variable> in a <connects> joins what shares that number", "[touching]")
{
	const std::string byHue = "<connects class=\"gem\"><atleast>4</atleast><alike variable=\"hue\" /><clear /><inc variable=\"tally.rounds\" /></connects>";
	const Rows rows{ "....", "....", "oo..", "ryy." };
	CHECK(dropped(rows, "one", 3, 1, byHue) == Rows{ "....", "....", "....", ".yy." });
	CHECK(dropped(rows, "one", 3, 0) == Rows{ "....", "....", "oor.", "ryy." });
}

TEST_CASE("A <connects> on hexagons joins six ways", "[touching]")
{
	const std::string threeTouch = "<connects class=\"gem\"><atleast>3</atleast><clear /><inc variable=\"tally.rounds\" /></connects>";
	const Rows rows{ "...", "...", ".r#", "r##" };
	CHECK(dropped(rows, "one", 3, 1, threeTouch, "<cells><hex /></cells>") == Rows{ "...", "...", "..#", ".##" });
	CHECK(dropped(rows, "one", 3, 0, threeTouch) == Rows{ "...", "..r", ".r#", "r##" });
}

TEST_CASE("A <connects> says either how many or which edges", "[touching]")
{
	const auto errorOf = [](const std::string& check) -> std::string
	{
		const played::Scratch file(field({ "...." }, check), "<fullscreen />");
		try { const Game game(file.path); }
		catch (const std::exception& error) { return error.what(); }
		return {};
	};
	CHECK_THAT(errorOf("<connects class=\"gem\" from=\"top\" to=\"bottom\"><atleast>4</atleast><clear /></connects>"), ContainsSubstring("has an <atleast> and an edge"));
	CHECK_THAT(errorOf("<connects class=\"gem\"><atleast>1</atleast><clear /></connects>"), ContainsSubstring("needs <atleast> 2 or more"));
	CHECK_THAT(errorOf("<connects class=\"gem\" from=\"top\" to=\"bottom\"><alike variable=\"hue\" /><clear /></connects>"), ContainsSubstring("has an <alike> and no <atleast>"));
	CHECK_FALSE(errorOf("<connects class=\"gem\"><clear /></connects>").empty());
}

TEST_CASE("<settle><fall /></settle> lets each half of a shape drop on by itself", "[touching]")
{
	CHECK(dropped({ "....", "....", "....", ".y.." }, "pair", 2, 0) == Rows{ "....", "....", ".r..", ".yr." });
}

TEST_CASE("<slide class><columns /> closes whole columns up over empty ones", "[touching]")
{
	const auto closed = [](const Rows& rows, int times)
	{
		const played::Scratch file(field(rows, fourTouch), "<trigger object=\"tally\" action=\"left\" />");
		Played play(file.path);
		play.tap(KeyCode::Space);
		play.frames(1);
		CHECK(play.get("tally").variable.at("closed") == static_cast<float>(times));
		return rowsOf(play, static_cast<int>(rows.front().size()), static_cast<int>(rows.size()));
	};
	// A berry over a gap keeps its row.
	CHECK(closed({ "...y.", "r...g", "r..rg" }, 1) == Rows{ ".y...", "r.g..", "rrg.." });
	// Nothing to close: refused, so what follows does not run.
	CHECK(closed({ "ry...", "ryg.." }, 0) == Rows{ "ry...", "ryg.." });
	// A column holding anything else stays, and holds back those behind it.
	CHECK(closed({ ".r.#.y", ".r.r.y" }, 1) == Rows{ "r..#y.", "r..ry." });
}

TEST_CASE("<beside> looks at the one cell that way, and a <count> with no class at any piece", "[touching]")
{
	const auto count = [](const std::string& way, const std::string& ofClass)
	{
		const std::string looker = "<object name=\"looker\" char=\"@\"><sprite><circle><radius>4</radius></circle></sprite>"
			"<actions><action name=\"look\"><count " + ofClass + "into=\"looker.seen\"><beside direction=\"" + way + "\" /></count></action></actions>"
			"<variables><variable name=\"seen\">9</variable></variables></object>";
		std::string objects = field({ "r.#", ".@y", "g#." }, fourTouch);
		objects.insert(objects.find("<checks>"), looker);
		const played::Scratch file(objects, "<trigger object=\"looker\" action=\"look\" />");
		Played play(file.path);
		play.tap(KeyCode::Space);
		play.frames(1);
		return play.get("looker").variable.at("seen");
	};
	for (const char* way : { "up-left", "up-right", "right", "down-left", "down" }) { CHECK(count(way, "") == 1.0f); }
	for (const char* way : { "up", "left", "down-right" }) { CHECK(count(way, "") == 0.0f); }
	CHECK(count("up-left", "class=\"gem\" ") == 1.0f);
	CHECK(count("down", "class=\"gem\" ") == 0.0f);
	CHECK(count("down", "class=\"stone\" ") == 1.0f);
}

TEST_CASE("<trigger class> reaches the piece <beside>", "[touching]")
{
	std::string objects = field({ "ry", "gy" }, fourTouch);
	const std::string poked = "<actions><action name=\"poke\"><trigger class=\"gem\" action=\"go\"><beside direction=\"down-right\" /></trigger></action><action name=\"go\"><despawn /></action></actions><variables>";
	const std::string plain = "</sprite><variables>";
	for (std::size_t at = objects.find(plain); at != std::string::npos; at = objects.find(plain, at + poked.size())) { objects.replace(at, plain.size(), "</sprite>" + poked); }
	const played::Scratch file(objects, "<trigger object=\"red\" action=\"poke\" />");
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);
	CHECK(rowsOf(play, 2, 2) == Rows{ "ry", "g." });
}

TEST_CASE("A slanted <hop> with no distance is a cell across and a cell down", "[touching]")
{
	const std::string stepper = "<map name=\"floor\"><tile><width>10</width><height>10</height></tile><position><x>0</x><y>0</y></position><cells /><row>@..</row><row>...</row><row>...</row>"
		"<object name=\"stepper\" char=\"@\"><sprite><circle><radius>4</radius></circle></sprite>"
		"<actions><action name=\"step\"><hop direction=\"down-right\" /></action></actions></object></map>";
	const played::Scratch file(stepper, "<trigger object=\"stepper\" action=\"step\" />");
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);
	CHECK(play.game.place(play.get("stepper")).column == 2.0f);
	CHECK(play.game.place(play.get("stepper")).row == 2.0f);
}
