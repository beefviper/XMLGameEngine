// test_cells.cpp
// XML Game Engine
// author: beefviper
// date: Oct 30, 2026
//
// Catch2 tests for maps with <cells />: pieces that move a cell at a time,
// a move refused as a touch, shapes and their turns, <settle />, <slide>,
// and the map's checks. Quadfall (games/descriptions/quadfall.xml) is played,
// and small wells written out here test one thing each.

#include "played.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <map>
#include <set>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using played::Played;

namespace
{
	// The falling shape of a game: the one in play that has cells, on its
	// own map (not waiting in a next-piece box).
	Object* falling(Game& game)
	{
		for (Object& object : game.getCurrentObjects())
		{
			if (object.exists && game.isShape(object) && object.isCopy() && !game.awayFromHome(object)) { return &object; }
		}
		return nullptr;
	}

	// Where a shape's cells are, as (column, row).
	std::set<std::pair<int, int>> cellsOf(Game& game, const Object& shape)
	{
		std::set<std::pair<int, int>> cells;
		for (const std::string& part : game.cellPart(shape).shapeParts)
		{
			const Object& cell = game.object(part);
			cells.insert({ static_cast<int>(game.place(cell).column), static_cast<int>(game.place(cell).row) });
		}
		return cells;
	}

	// The loose pieces (in no shape), as (column, row).
	std::set<std::pair<int, int>> loose(Game& game)
	{
		std::set<std::pair<int, int>> cells;
		for (const Object& object : game.getCurrentObjects())
		{
			if (object.exists && object.onCells && object.isCopy() && !game.isShape(object) && game.cellPart(object).shapeOwner.empty()
				&& game.mapOf(object).name.str().find("shadows") == std::string::npos)
			{
				cells.insert({ static_cast<int>(game.place(object).column), static_cast<int>(game.place(object).row) });
			}
		}
		return cells;
	}

	// A well `columns` wide and `rows` deep, of one kind of block (b) and
	// the shapes given (each a <group> with a <shape>), whose pieces fall
	// a cell every `every` seconds and settle on a block or the floor; a
	// full row is cleared and what is above comes down.
	std::string well(int columns, int rows, const std::string& shapes, const std::string& every = "100")
	{
		return "<object name=\"tally\"><variables><variable name=\"rows\">0</variable></variables></object>"
			"<map name=\"well\"><tile><width>10</width><height>10</height></tile><position><x>100</x><y>100</y></position>"
			"<columns>" + std::to_string(columns) + "</columns><rows>" + std::to_string(rows) + "</rows><cells />"
			"<object name=\"block\" class=\"block\" char=\"b\"><sprite><rectangle><width>8</width><height>8</height></rectangle></sprite></object>"
			"<group name=\"pieces\" class=\"falling\">"
			"<collisions><collision class=\"block\" side=\"bottom\"><settle /></collision><collision edge=\"bottom\"><settle /></collision></collisions>"
			"<actions><action name=\"left\"><hop direction=\"left\" /></action><action name=\"right\"><hop direction=\"right\" /></action>"
			"<action name=\"turn\"><turn direction=\"clockwise\" /></action><action name=\"back\"><turn direction=\"counterclockwise\" /></action>"
			"<action name=\"drop\"><slide direction=\"down\" /></action></actions>"
			"<timers><timer><every>" + every + "</every><hop direction=\"down\" /></timer></timers>"
			+ shapes + "</group>"
			"<checks><full class=\"block\"><clear /><collapse /><inc variable=\"tally.rows\" /></full></checks></map>";
	}

	const std::string bar = "<group name=\"bar\"><shape><row>bb</row></shape></group>";
	const std::string tee = "<group name=\"tee\"><shape><row>.b.</row><row>bbb</row><row>...</row></shape></group>";

	// What Space does: spawn the shape in that cell; and the keys for the
	// shape's actions, as inputs after Space's (the last one closed by
	// Scratch, which closes Space's).
	std::string spawnAt(const std::string& shape, int column, int row)
	{
		return "<spawn object=\"" + shape + "\"><column>" + std::to_string(column) + "</column><row>" + std::to_string(row) + "</row></spawn></input>"
			"<input button=\"a\"><trigger object=\"pieces\" action=\"left\" /></input>"
			"<input button=\"d\"><trigger object=\"pieces\" action=\"right\" /></input>"
			"<input button=\"w\"><trigger object=\"pieces\" action=\"turn\" /></input>"
			"<input button=\"q\"><trigger object=\"pieces\" action=\"back\" /></input>"
			"<input button=\"s\"><trigger object=\"pieces\" action=\"drop\" />";
	}
}

TEST_CASE("A map with columns and rows and <cells /> loads its pieces waiting to be spawned", "[cells]")
{
	played::Scratch file(well(4, 6, bar), spawnAt("bar", 1, 1));
	Played play(file.path);

	const Object& block = play.get("block");
	CHECK_FALSE(block.exists);
	CHECK(block.onCells);
	CHECK(play.game.mapOf(block).columns == 4);
	CHECK(play.game.mapOf(block).rows == 6);

	const Object& shape = play.get("well.bar");
	CHECK(play.game.isShape(shape));
	CHECK(play.game.cellPart(shape).shape.size() == 2);
	CHECK_FALSE(shape.exists);
}

TEST_CASE("A shape spawned on a cell map brings its cells, and falls a cell at a time", "[cells]")
{
	played::Scratch file(well(4, 6, bar, "0.5"), spawnAt("bar", 2, 1));
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);

	Object* shape = falling(play.game);
	REQUIRE(shape);
	CHECK(cellsOf(play.game, *shape) == std::set<std::pair<int, int>>{ { 2, 1 }, { 3, 1 } });
	// The block in column 2, row 1 is drawn in the middle of its tile.
	const Object& cell = play.get(play.game.cellPart(*shape).shapeParts.front());
	CHECK(cell.position.x == 100.0f + 10.0f + 1.0f);
	CHECK(cell.position.y == 100.0f + 1.0f);

	play.frames(31);
	shape = falling(play.game);
	REQUIRE(shape);
	CHECK(cellsOf(play.game, *shape) == std::set<std::pair<int, int>>{ { 2, 2 }, { 3, 2 } });
}

TEST_CASE("A cell move off the map is refused, and it stays", "[cells]")
{
	played::Scratch file(well(4, 6, bar), spawnAt("bar", 1, 1));
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);
	Object* shape = falling(play.game);
	REQUIRE(shape);

	play.tap(KeyCode::A);
	play.frames(1);
	CHECK(cellsOf(play.game, *falling(play.game)) == std::set<std::pair<int, int>>{ { 1, 1 }, { 2, 1 } });

	play.tap(KeyCode::D);
	play.frames(1);
	play.tap(KeyCode::D);
	play.frames(1);
	play.tap(KeyCode::D);
	play.frames(1);
	CHECK(cellsOf(play.game, *falling(play.game)) == std::set<std::pair<int, int>>{ { 3, 1 }, { 4, 1 } });
}

TEST_CASE("A slide goes down to the floor, where the refused step settles it", "[cells]")
{
	played::Scratch file(well(4, 6, bar), spawnAt("bar", 1, 1));
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);
	play.tap(KeyCode::S);
	play.frames(1);

	CHECK_FALSE(falling(play.game));
	CHECK(loose(play.game) == std::set<std::pair<int, int>>{ { 1, 6 }, { 2, 6 } });
}

TEST_CASE("A refused fall onto a block settles the shape on it", "[cells]")
{
	played::Scratch file(well(4, 6, bar), spawnAt("bar", 1, 1));
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);
	play.tap(KeyCode::S);
	play.frames(1);
	play.tap(KeyCode::Space);
	play.frames(1);
	play.tap(KeyCode::D);
	play.frames(1);
	play.tap(KeyCode::S);
	play.frames(1);

	CHECK(loose(play.game) == std::set<std::pair<int, int>>{ { 1, 6 }, { 2, 6 }, { 2, 5 }, { 3, 5 } });
}

TEST_CASE("A full row is cleared and what is above comes down", "[cells]")
{
	played::Scratch file(well(4, 6, bar), spawnAt("bar", 1, 1));
	Played play(file.path);

	// Two bars side by side fill the bottom row.
	play.tap(KeyCode::Space);
	play.frames(1);
	play.tap(KeyCode::S);
	play.frames(1);
	CHECK(loose(play.game) == std::set<std::pair<int, int>>{ { 1, 6 }, { 2, 6 } });
	play.tap(KeyCode::Space);
	play.frames(1);
	play.tap(KeyCode::D);
	play.frames(1);
	play.tap(KeyCode::D);
	play.frames(1);
	play.tap(KeyCode::S);
	play.frames(1);
	// The second bar lands in columns 3 and 4: full, cleared.
	play.frames(1);
	CHECK(loose(play.game).empty());
	CHECK(play.get("tally").variable.at("rows") == 1.0f);
}

TEST_CASE("A full row with something above it brings it down a row", "[cells]")
{
	played::Scratch file(well(4, 6, bar), spawnAt("bar", 1, 1));
	Played play(file.path);

	const auto drop = [&](int rightBy)
	{
		play.tap(KeyCode::Space);
		play.frames(1);
		for (int i = 0; i < rightBy; ++i)
		{
			play.tap(KeyCode::D);
			play.frames(1);
		}
		play.tap(KeyCode::S);
		play.frames(1);
	};
	drop(0);
	drop(0);
	CHECK(loose(play.game) == std::set<std::pair<int, int>>{ { 1, 6 }, { 2, 6 }, { 1, 5 }, { 2, 5 } });
	drop(2);
	play.frames(1);
	CHECK(loose(play.game) == std::set<std::pair<int, int>>{ { 1, 6 }, { 2, 6 } });
	CHECK(play.get("tally").variable.at("rows") == 1.0f);
}

TEST_CASE("A shape turns a quarter about the middle of its square", "[cells]")
{
	played::Scratch file(well(6, 8, tee), spawnAt("tee", 2, 2));
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);
	Object* shape = falling(play.game);
	REQUIRE(shape);
	CHECK(cellsOf(play.game, *shape) == std::set<std::pair<int, int>>{ { 3, 2 }, { 2, 3 }, { 3, 3 }, { 4, 3 } });

	// Clockwise: the bar stands up in the middle column, the nub to the right.
	play.tap(KeyCode::W);
	play.frames(1);
	CHECK(cellsOf(play.game, *falling(play.game)) == std::set<std::pair<int, int>>{ { 3, 2 }, { 3, 3 }, { 3, 4 }, { 4, 3 } });
	CHECK(play.game.cellPart(*falling(play.game)).quarter == 1);

	// And back.
	play.tap(KeyCode::Q);
	play.frames(1);
	CHECK(cellsOf(play.game, *falling(play.game)) == std::set<std::pair<int, int>>{ { 3, 2 }, { 2, 3 }, { 3, 3 }, { 4, 3 } });
	CHECK(play.game.cellPart(*falling(play.game)).quarter == 0);
}

TEST_CASE("A turn against a wall kicks the shape away from it", "[cells]")
{
	played::Scratch file(well(6, 8, tee), spawnAt("tee", 2, 2));
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);

	// Stood up with the nub to the right, then against the left wall:
	// the T's square sticks out past it, so turning back must kick.
	play.tap(KeyCode::W);
	play.frames(1);
	play.tap(KeyCode::A);
	play.frames(1);
	play.tap(KeyCode::A);
	play.frames(1);
	CHECK(cellsOf(play.game, *falling(play.game)) == std::set<std::pair<int, int>>{ { 1, 2 }, { 1, 3 }, { 1, 4 }, { 2, 3 } });

	// Clockwise again from there (R to 2): in place it fits; to the left
	// (counter, R to 0) the flat T needs column 0, so it is kicked right.
	play.tap(KeyCode::Q);
	play.frames(1);
	CHECK(cellsOf(play.game, *falling(play.game)) == std::set<std::pair<int, int>>{ { 2, 2 }, { 1, 3 }, { 2, 3 }, { 3, 3 } });
}

TEST_CASE("Quadfall plays: a shape comes in, falls, lands and the next comes", "[cells][quadfall]")
{
	Played play("descriptions/quadfall.xml");
	CHECK(play.state() == "title");
	play.tap(KeyCode::Num1);
	play.frames(2);
	CHECK(play.state() == "playing");

	Object* shape = falling(play.game);
	REQUIRE(shape);
	CHECK(play.game.cellPart(*shape).shapeParts.size() == 4);
	const std::string first = shape->name;

	// Space drops it at once: it lands on the floor, the next comes in.
	play.tap(KeyCode::Space);
	play.frames(2);
	Object* next = falling(play.game);
	REQUIRE(next);
	CHECK(loose(play.game).size() == 4);
	for (const auto& [column, row] : loose(play.game)) { CHECK(row >= 17); }
	CHECK(play.get("playing.status").variable.at("over") == 0.0f);
}

TEST_CASE("Quadfall's shape settles only at the second fall it cannot make, and a move between starts that over", "[cells][quadfall]")
{
	Played play("descriptions/quadfall.xml");
	play.tap(KeyCode::Num1);
	play.frames(2);
	Object* shape = falling(play.game);
	REQUIRE(shape);
	const std::string name = shape->name;
	// Down to the floor by its own falls: the first refused only marks it.
	for (int i = 0; i < 1200 && falling(play.game)->variable.at("resting") == 0.0f; ++i) { play.frames(1); }
	REQUIRE(falling(play.game));
	REQUIRE(falling(play.game)->name == name);
	const auto waitFor = [&](auto done) { for (int i = 0; i < 70 && !done(); ++i) { play.frames(1); } };
	falling(play.game)->variable.at("resting") = 0.0f;
	waitFor([&] { return falling(play.game)->variable.at("resting") == 1.0f; });
	REQUIRE(falling(play.game));
	CHECK(falling(play.game)->name == name);
	CHECK(falling(play.game)->variable.at("resting") == 1.0f);
	// A move unmarks it, so the next refused fall marks it again.
	play.tap(KeyCode::A);
	play.frames(1);
	CHECK(falling(play.game)->variable.at("resting") == 0.0f);
	waitFor([&] { return falling(play.game)->variable.at("resting") == 1.0f; });
	CHECK(falling(play.game)->name == name);
	// And the one after settles it: the next shape is in.
	waitFor([&] { return falling(play.game)->name != name; });
	CHECK(falling(play.game)->name != name);
}

TEST_CASE("Quadfall's hold keeps a shape and swaps it back, once a shape", "[cells][quadfall]")
{
	Played play("descriptions/quadfall.xml");
	play.tap(KeyCode::Num1);
	play.frames(2);
	const std::string first = falling(play.game)->name;
	play.tap(KeyCode::C);
	play.frames(2);
	REQUIRE(falling(play.game));
	const std::string second = falling(play.game)->name;
	CHECK(second != first);
	CHECK(play.game.mapOf(play.game.object(first)).name == "playing.hold");

	// Once a shape: a second C does nothing.
	play.tap(KeyCode::C);
	play.frames(2);
	CHECK(falling(play.game)->name == second);

	// Dropped, the next shape may swap: the first comes back at column 5.
	play.tap(KeyCode::Space);
	play.frames(2);
	const std::string third = falling(play.game)->name;
	play.tap(KeyCode::C);
	play.frames(2);
	REQUIRE(falling(play.game));
	CHECK(falling(play.game)->name == first);
	CHECK(play.game.mapOf(play.game.object(third)).name == "playing.hold");
	CHECK(play.get("playing.status").variable.at("over") == 0.0f);
}

TEST_CASE("Quadfall's drop shadow marks the cells the shape would land in", "[cells][quadfall]")
{
	Played play("descriptions/quadfall.xml");
	play.tap(KeyCode::Num1);
	play.frames(2);
	const auto shadow = [&]
	{
		std::set<std::pair<int, int>> cells;
		for (const Object& object : play.game.getCurrentObjects())
		{
			if (object.exists && object.isCopy() && object.onCells && play.game.mapOf(object).name == "playing.shadows")
			{
				cells.insert({ static_cast<int>(play.game.place(object).column), static_cast<int>(play.game.place(object).row) });
			}
		}
		return cells;
	};
	REQUIRE(shadow().size() == 4);
	const auto marked = shadow();
	// Where it lands is where the shadow was.
	play.tap(KeyCode::Space);
	play.frames(2);
	CHECK(loose(play.game) == marked);
	CHECK(shadow().size() == 4);
	CHECK(shadow() != marked);
}

TEST_CASE("Quadfall deals from a bag of seven: every seven shapes are the seven, and an empty bag is shuffled again", "[cells][quadfall][holders]")
{
	Played play("descriptions/quadfall.xml");
	play.tap(KeyCode::Num1);
	play.frames(2);
	const Object& bag = play.get("playing.bag");
	// One falling and one waiting are out of the bag.
	CHECK(play.holderOf(bag).items.size() == 5);
	CHECK(bag.variable.at("top.shape") >= 1.0f);

	std::set<std::string> first;
	for (int i = 0; i < 7; ++i)
	{
		Object* shape = falling(play.game);
		REQUIRE(shape);
		first.insert(shape->copyOf);
		play.tap(KeyCode::Space);
		play.frames(2);
	}
	CHECK(first.size() == 7);
	// Nine out: the seven, then two of the next bag (falling and waiting).
	CHECK(play.holderOf(bag).items.size() == 5);
	CHECK(play.holderOf("playing.used").items.size() == 2);
}

TEST_CASE("Quadfall turns clockwise on W, Up, E or X and counterclockwise on Q", "[cells][quadfall]")
{
	Played play("descriptions/quadfall.xml");
	play.tap(KeyCode::Num1);
	play.frames(2);
	const std::vector<std::pair<KeyCode, int>> turns{ { KeyCode::W, 1 }, { KeyCode::E, 2 }, { KeyCode::Up, 3 }, { KeyCode::X, 0 }, { KeyCode::Q, 3 }, { KeyCode::Q, 2 } };
	for (const auto& [key, quarter] : turns)
	{
		play.tap(key);
		play.frames(1);
		REQUIRE(falling(play.game));
		CHECK(play.game.cellPart(*falling(play.game)).quarter == quarter);
	}
}

TEST_CASE("Quadfall shows the next shape in its box, still, and sends it in when one lands", "[cells][quadfall]")
{
	Played play("descriptions/quadfall.xml");
	play.tap(KeyCode::Num1);
	play.frames(2);

	// The next shape: on the box's map, away from the well it was written on.
	const auto waiting = [&]() -> Object*
	{
		for (Object& object : play.game.getCurrentObjects())
		{
			if (object.exists && play.game.isShape(object) && object.isCopy() && play.game.awayFromHome(object)) { return &object; }
		}
		return nullptr;
	};
	Object* next = waiting();
	REQUIRE(next);
	CHECK(play.game.mapOf(*next).name == "playing.next");
	CHECK(play.game.cellPart(*next).shapeParts.size() == 4);
	const std::string nextName = next->name;
	const auto shown = cellsOf(play.game, *next);

	// Two seconds: the well's shape falls and answers the keys; the box's
	// does neither.
	const auto before = cellsOf(play.game, *falling(play.game));
	play.tap(KeyCode::D);
	play.frames(120);
	CHECK(cellsOf(play.game, *falling(play.game)) != before);
	REQUIRE(waiting());
	CHECK(waiting()->name == nextName);
	CHECK(cellsOf(play.game, *waiting()) == shown);

	// Dropped: the shape that was next comes into the well at column 5,
	// and another takes its place in the box.
	play.tap(KeyCode::Space);
	play.frames(2);
	REQUIRE(falling(play.game));
	CHECK(falling(play.game)->name == nextName);
	CHECK(play.game.mapOf(*falling(play.game)).name == "playing.board");
	CHECK(static_cast<int>(play.game.place(*falling(play.game)).column) == 5);
	REQUIRE(waiting());
	CHECK(waiting()->name != nextName);
}

TEST_CASE("Quadfall is over when the next shape has no room to come in", "[cells][quadfall]")
{
	Played play("descriptions/quadfall.xml");
	play.tap(KeyCode::Num1);
	play.frames(2);

	// Dropped straight down each time, the shapes pile up in the middle
	// until one cannot come in.
	for (int i = 0; i < 40 && play.state() == "playing"; ++i)
	{
		play.tap(KeyCode::Space);
		play.frames(2);
	}
	CHECK(play.state() == "over");

	// Space plays again, with an empty well.
	play.tap(KeyCode::Space);
	play.frames(2);
	CHECK(play.state() == "title");
	CHECK(loose(play.game).empty());
}

namespace
{
	// A map of gems drawn by its rows (r red, g green, b blue, each a
	// group of its own), with a <line> check of three alike that clears
	// them, lets the rest fall and counts each round; its shapes fall a
	// cell every 100 seconds, and S drops one.
	std::string gems(const std::vector<std::string>& rows, const std::string& shapes)
	{
		std::string map = "<object name=\"tally\"><variables><variable name=\"lines\">0</variable></variables></object>"
			"<map name=\"field\"><tile><width>10</width><height>10</height></tile><position><x>100</x><y>100</y></position><cells />";
		for (const std::string& row : rows) { map += "<row>" + row + "</row>"; }
		const auto gem = [](const std::string& name, const std::string& character, const std::string& color)
		{
			return "<group name=\"" + name + "\" class=\"gem\" char=\"" + character + "\"><sprite><circle><radius>4</radius><color>" + color + "</color></circle></sprite></group>";
		};
		return map + gem("red", "r", "red") + gem("green", "g", "green") + gem("blue", "b", "blue")
			+ "<group name=\"pieces\" class=\"falling\">"
			"<collisions><collision class=\"gem\" side=\"bottom\"><settle /></collision><collision edge=\"bottom\"><settle /></collision></collisions>"
			"<actions><action name=\"drop\"><slide direction=\"down\" /></action><action name=\"cycle\"><cycle /></action></actions>"
			"<timers><timer><every>100</every><hop direction=\"down\" /></timer></timers>"
			+ shapes + "</group>"
			"<checks><line class=\"gem\"><atleast>3</atleast><clear /><fall /><inc variable=\"tally.lines\" /></line></checks></map>";
	}

	// What Space does: that shape in that cell; S drops it, W cycles it.
	std::string dropAt(const std::string& shape, int column)
	{
		return "<spawn object=\"" + shape + "\"><column>" + std::to_string(column) + "</column><row>1</row></spawn></input>"
			"<input button=\"w\"><trigger object=\"pieces\" action=\"cycle\" /></input>"
			"<input button=\"s\"><trigger object=\"pieces\" action=\"drop\" />";
	}

	// The loose gems: where each is, and its group's name.
	std::map<std::pair<int, int>, std::string> gemsOf(Game& game)
	{
		std::map<std::pair<int, int>, std::string> found;
		for (const Object& object : game.getCurrentObjects())
		{
			if (object.exists && object.onCells && !game.isShape(object) && game.cellPart(object).shapeOwner.empty())
			{
				const std::string group = object.groupName.str().substr(object.groupName.str().rfind('.') + 1);
				found[{ static_cast<int>(game.place(object).column), static_cast<int>(game.place(object).row) }] = group;
			}
		}
		return found;
	}

	using Gems = std::map<std::pair<int, int>, std::string>;
}

TEST_CASE("A line of three alike across is cleared, and what is above it falls", "[cells]")
{
	const std::string one = "<group name=\"one\"><shape><row>r</row></shape></group>";
	played::Scratch file(gems({ "...", "...", "g..", "rr." }, one), dropAt("one", 3));
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);
	play.tap(KeyCode::S);
	play.frames(2);

	CHECK(gemsOf(play.game) == Gems{ { { 1, 4 }, "green" } });
	CHECK(play.get("tally").variable.at("lines") == 1.0f);
}

TEST_CASE("A line the fall makes is cleared too: a chain", "[cells]")
{
	const std::string two = "<group name=\"two\"><shape><row>g</row><row>r</row></shape></group>";
	played::Scratch file(gems({ "...", "...", "..r", "ggr" }, two), dropAt("two", 3));
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);
	play.tap(KeyCode::S);
	play.frames(2);

	// The three reds down column 3 go, the green above them falls to the
	// bottom, and the greens are a line across.
	CHECK(gemsOf(play.game).empty());
	CHECK(play.get("tally").variable.at("lines") == 2.0f);
}

TEST_CASE("A line of three alike on a slant is cleared", "[cells]")
{
	const std::string one = "<group name=\"one\"><shape><row>r</row></shape></group>";
	played::Scratch file(gems({ "...", ".rg", "rgg" }, one), dropAt("one", 3));
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);
	play.tap(KeyCode::S);
	play.frames(2);

	CHECK(gemsOf(play.game) == Gems{ { { 2, 3 }, "green" }, { { 3, 2 }, "green" }, { { 3, 3 }, "green" } });
	CHECK(play.get("tally").variable.at("lines") == 1.0f);
}

TEST_CASE("A cycle moves each cell of a shape on one, the last to the first", "[cells]")
{
	const std::string three = "<group name=\"three\"><shape><row>r</row><row>g</row><row>b</row></shape></group>";
	played::Scratch file(gems({ "...", "...", "...", "...", "...", "..." }, three), dropAt("three", 2));
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);
	play.tap(KeyCode::W);
	play.frames(1);
	play.tap(KeyCode::S);
	play.frames(2);

	CHECK(gemsOf(play.game) == Gems{ { { 2, 4 }, "blue" }, { { 2, 5 }, "red" }, { { 2, 6 }, "green" } });
}

TEST_CASE("A group of groups picking one character is any of them in a shape", "[cells]")
{
	const std::string objects = "<map name=\"field\"><tile><width>10</width><height>10</height></tile><position><x>0</x><y>0</y></position>"
		"<columns>3</columns><rows>9</rows><cells />"
		"<group name=\"jewels\" class=\"jewel\" char=\"j\"><sprite><circle><radius>4</radius></circle></sprite>"
		"<group name=\"red\"><sprite><circle><color>red</color></circle></sprite></group>"
		"<group name=\"blue\"><sprite><circle><color>blue</color></circle></sprite></group></group>"
		"<group name=\"pieces\"><group name=\"column\"><shape><row>j</row><row>j</row><row>j</row></shape></group></group></map>";
	played::Scratch file(objects, "<spawn object=\"pieces\"><column>2</column><row>1</row></spawn>");
	Played play(file.path);

	// Each colour waits, picked by j.
	CHECK_FALSE(play.get("field.red").exists);
	CHECK_FALSE(play.get("field.blue").exists);

	play.tap(KeyCode::Space);
	play.frames(1);
	Object* shape = falling(play.game);
	REQUIRE(shape);
	REQUIRE(play.game.cellPart(*shape).shapeParts.size() == 3);
	for (const std::string& part : play.game.cellPart(*shape).shapeParts)
	{
		const std::string of = play.get(part).copyOf;
		CHECK((of == "playing.field.red" || of == "playing.field.blue"));
	}
}

TEST_CASE("Bead Drop plays: a rod comes in, turns its beads, lands and the next comes", "[cells][beaddrop]")
{
	Played play("descriptions/beaddrop.xml");
	play.tap(KeyCode::Num1);
	play.frames(2);
	CHECK(play.state() == "playing");

	Object* rod = falling(play.game);
	REQUIRE(rod);
	REQUIRE(play.game.cellPart(*rod).shapeParts.size() == 3);
	const std::string name = rod->name;
	const std::string top = play.game.cellPart(*rod).shapeParts.front();
	play.tap(KeyCode::W);
	play.frames(1);
	CHECK(play.game.cellPart(*falling(play.game)).shapeParts[1] == top);
	// E turns the same way, Q back: the top bead is in the middle, then back on top.
	play.tap(KeyCode::E);
	play.frames(1);
	CHECK(play.game.cellPart(*falling(play.game)).shapeParts[2] == top);
	play.tap(KeyCode::Q);
	play.frames(1);
	play.tap(KeyCode::Q);
	play.frames(1);
	CHECK(play.game.cellPart(*falling(play.game)).shapeParts[0] == top);

	// Left to fall, it lands within twelve rows' time, and the next comes.
	for (int i = 0; i < 12 * 50 && falling(play.game) && falling(play.game)->name == name; ++i) { play.frames(1); }
	REQUIRE(falling(play.game));
	CHECK(falling(play.game)->name != name);
	// Three alike in the column are cleared as they land.
	const bool cleared = play.get("playing.status").variable.at("score") > 0.0f;
	CHECK(gemsOf(play.game).size() == (cleared ? 0u : 3u));
}

namespace
{
	// A field of cells drawn by its rows (# wall, o body, @ head, f food),
	// a cell a second; Space sets the head going right and W A S D turn it.
	// The head's touch of a wall or its body counts a death; of food, it
	// grows. Food eaten is gone and comes again in a free cell.
	std::string field(const std::vector<std::string>& rows)
	{
		std::string map = "<object name=\"tally\"><variables><variable name=\"deaths\">0</variable><variable name=\"eaten\">0</variable></variables></object>"
			"<map name=\"field\"><tile><width>10</width><height>10</height></tile><position><x>0</x><y>0</y></position><cells />";
		for (const std::string& row : rows) { map += "<row>" + row + "</row>"; }
		const std::string square = "<sprite><rectangle><width>8</width><height>8</height></rectangle></sprite>";
		return map + "<group name=\"walls\" class=\"wall\" char=\"#\">" + square + "</group>"
			"<group name=\"body\" class=\"body\" char=\"o\">" + square + "</group>"
			"<group name=\"food\" class=\"food\" char=\"f\">" + square
			+ "<collisions><collision class=\"snake\"><despawn /><spawn object=\"food\"><free /></spawn></collision></collisions></group>"
			"<object name=\"head\" class=\"snake\" char=\"@\">" + square + "<chain object=\"body\" />"
			"<collisions><collision class=\"wall\"><inc variable=\"tally.deaths\" /></collision>"
			"<collision class=\"body\"><inc variable=\"tally.deaths\" /></collision>"
			"<collision class=\"food\"><grow /><inc variable=\"tally.eaten\" /></collision></collisions>"
			"<actions><action name=\"up\"><go direction=\"up\">1</go></action><action name=\"down\"><go direction=\"down\">1</go></action>"
			"<action name=\"left\"><go direction=\"left\">1</go></action><action name=\"right\"><go direction=\"right\">1</go></action></actions>"
			"</object></map>";
	}

	const std::string turnKeys = "<trigger object=\"head\" action=\"right\" /></input>"
		"<input button=\"w\"><trigger object=\"head\" action=\"up\" /></input>"
		"<input button=\"s\"><trigger object=\"head\" action=\"down\" /></input>"
		"<input button=\"a\"><trigger object=\"head\" action=\"left\" /></input>"
		"<input button=\"d\"><trigger object=\"head\" action=\"right\" />";

	// The head's cell, then each link's, in order.
	std::vector<std::pair<int, int>> snakeOf(Played& play, const std::string& head)
	{
		Object& front = play.get(head);
		std::vector<std::pair<int, int>> cells{ { static_cast<int>(play.game.place(front).column), static_cast<int>(play.game.place(front).row) } };
		for (const std::string& link : play.game.place(front).chainLinks)
		{
			const Object& piece = play.get(link);
			cells.push_back({ static_cast<int>(play.game.place(piece).column), static_cast<int>(play.game.place(piece).row) });
		}
		return cells;
	}
	using Snake = std::vector<std::pair<int, int>>;
}

TEST_CASE("A <go> on cells keeps going a cell at a time, and the chain follows its trail", "[cells][chain]")
{
	played::Scratch file(field({ "########", "#......#", "#.oo@..#", "#......#", "########" }), turnKeys);
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(61);
	CHECK(snakeOf(play, "playing.head") == Snake{ { 6, 3 }, { 5, 3 }, { 4, 3 } });

	play.tap(KeyCode::S);
	play.frames(60);
	CHECK(snakeOf(play, "playing.head") == Snake{ { 6, 4 }, { 6, 3 }, { 5, 3 } });
}

TEST_CASE("A <go> straight back into the chain is refused", "[cells][chain]")
{
	played::Scratch file(field({ "########", "#......#", "#.oo@..#", "#......#", "########" }), turnKeys);
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);
	play.tap(KeyCode::A);
	play.frames(60);
	CHECK(snakeOf(play, "playing.head") == Snake{ { 6, 3 }, { 5, 3 }, { 4, 3 } });
	CHECK(play.get("tally").variable.at("deaths") == 0.0f);
}

TEST_CASE("Food stepped into is eaten: the step goes on, the chain grows, more food comes", "[cells][chain]")
{
	played::Scratch file(field({ "########", "#......#", "#.o@f..#", "#......#", "########" }), turnKeys);
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(61);
	CHECK(play.get("tally").variable.at("eaten") == 1.0f);
	// Grown at once: a link where the tail left.
	CHECK(snakeOf(play, "playing.head") == Snake{ { 5, 3 }, { 4, 3 }, { 3, 3 } });
	play.frames(60);
	// The new food may have come up in the head's way and grown it again.
	const Snake later = snakeOf(play, "playing.head");
	REQUIRE(later.size() >= 3);
	CHECK(Snake(later.begin(), later.begin() + 3) == Snake{ { 6, 3 }, { 5, 3 }, { 4, 3 } });

	// One food again, in a cell nothing else is in.
	int food = 0;
	for (const Object& object : play.game.getCurrentObjects())
	{
		if (!object.exists || !object.named("playing.food")) { continue; }
		++food;
		const std::pair<int, int> at{ static_cast<int>(play.game.place(object).column), static_cast<int>(play.game.place(object).row) };
		for (const auto& cell : snakeOf(play, "playing.head")) { CHECK(cell != at); }
		CHECK((at.first > 1 && at.first < 8 && at.second > 1 && at.second < 5));
	}
	CHECK(food == 1);
}

TEST_CASE("A head stepping into a wall or its own body is refused, and touches it", "[cells][chain]")
{
	played::Scratch walls(field({ "######", "#.o@.#", "######" }), turnKeys);
	Played intoWall(walls.path);
	intoWall.tap(KeyCode::Space);
	intoWall.frames(61);
	intoWall.tap(KeyCode::W);
	intoWall.frames(60);
	CHECK(intoWall.get("tally").variable.at("deaths") >= 1.0f);
	CHECK(snakeOf(intoWall, "playing.head") == Snake{ { 5, 2 }, { 4, 2 } });

	// Five long, it turns up, left and down into itself.
	played::Scratch coil(field({ "#########", "#.......#", "#.......#", "#oooo@..#", "#.......#", "#########" }), turnKeys);
	Played play(coil.path);
	play.tap(KeyCode::Space);
	play.tap(KeyCode::W);
	play.frames(61);
	play.tap(KeyCode::A);
	play.frames(60);
	play.tap(KeyCode::S);
	play.frames(60);
	CHECK(play.get("tally").variable.at("deaths") >= 1.0f);
}

TEST_CASE("Snake plays: it goes, eats the food in its way and dies on the wall", "[cells][snake]")
{
	Played play("descriptions/snake.xml");
	play.tap(KeyCode::Num1);
	play.frames(2);
	CHECK(play.state() == "playing");

	// Going right along its row, it meets the food thirteen cells on (and
	// more, if the next food comes up in its way).
	play.frames(14 * 8);
	CHECK(play.get("playing.status").variable.at("score") >= 10.0f);
	play.frames(9);
	CHECK(snakeOf(play, "playing.head").size() >= 5);

	// Up into the wall.
	play.tap(KeyCode::W);
	play.frames(12 * 8);
	CHECK(play.state() == "over");
	play.tap(KeyCode::Space);
	play.frames(2);
	CHECK(play.state() == "title");
}

TEST_CASE("Mossworm plays: the gardener's seed wears the stone above it away", "[cells][mossworm]")
{
	Played play("descriptions/mossworm.xml");
	play.tap(KeyCode::Num1);
	play.frames(2);
	CHECK(play.state() == "playing");

	// Four seeds up the gardener's column: the lowest stone there is gone.
	const auto lowest = [&]() -> std::string
	{
		const Object* low = nullptr;
		for (const Object& object : play.game.getCurrentObjects())
		{
			if (object.exists && object.objClass == "stone" && static_cast<int>(play.game.place(object).column) == 15 && (!low || play.game.place(object).row > play.game.place(*low).row)) { low = &object; }
		}
		return low ? low->name.str() : std::string();
	};
	const std::string first = lowest();
	REQUIRE_FALSE(first.empty());
	play.tap(KeyCode::Space);
	play.frames(40);
	CHECK(play.get(first).lookName() == "worn");
	for (int i = 0; i < 3; ++i)
	{
		play.tap(KeyCode::Space);
		play.frames(40);
	}
	CHECK_FALSE(play.get(first).exists);
	CHECK(play.get("playing.status").variable.at("score") == 1.0f);
}

TEST_CASE("Mossworm plays: the gardener keeps to the patch, and slides along the top of it", "[cells][mossworm]")
{
	Played play("descriptions/mossworm.xml");
	play.tap(KeyCode::Num1);
	play.frames(2);
	Object& gardener = play.get("playing.gardener");
	const float zoneTop = play.get("playing.field.line.1").position.y + 16.0f;

	// Over to a column with no stone in the patch, then up to the line.
	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(20);
	play.engine.handleKeyReleased(KeyCode::D);
	play.engine.handleKeyPressed(KeyCode::W);
	play.frames(60);
	CHECK(std::fabs(gardener.position.y - zoneTop) < 0.5f);

	// Still holding up, it slides along the line.
	const float x = gardener.position.x;
	play.engine.handleKeyPressed(KeyCode::A);
	play.frames(5);
	play.engine.handleKeyReleased(KeyCode::A);
	play.engine.handleKeyReleased(KeyCode::W);
	CHECK(gardener.position.x < x - 10.0f);
	CHECK(std::fabs(gardener.position.y - zoneTop) < 0.5f);
}

TEST_CASE("Mossworm: a head rising meets the patch's line and winds back down a row", "[cells][mossworm]")
{
	Played play("descriptions/mossworm.xml");
	play.tap(KeyCode::Num1);
	play.frames(2);
	// The gardener out of the way, the worm reaches the bottom and winds back up, never
	// over the patch's top row (27, under the line).
	play.get("playing.gardener").collisionsOn = false;
	int highest = 33;
	for (int f = 0; f < 60 * 120; ++f)
	{
		play.frames(1);
		for (const Object& object : play.game.getCurrentObjects())
		{
			if (object.exists && play.game.place(object).going && object.lookName() == "rising") { highest = std::min(highest, static_cast<int>(play.game.place(object).row)); }
		}
	}
	CHECK(highest == 27);
}

TEST_CASE("Mossworm plays: a head that meets the gardener bursts it, everything standing still, then a life is gone", "[cells][mossworm]")
{
	Played play("descriptions/mossworm.xml");
	play.tap(KeyCode::Num1);
	play.frames(2);
	const auto lives = [&] { return play.get("status").variable.at("lives"); };
	for (int f = 0; f < 60 * 120 && play.state() == "playing"; ++f) { play.frames(1); }
	REQUIRE(play.state() == "caught");
	CHECK(lives() == 3.0f);
	CHECK_FALSE(play.get("playing.gardener").isVisible);

	play.frames(90);
	CHECK(play.state() == "playing");
	CHECK(lives() == 2.0f);
	CHECK(play.get("playing.gardener").isVisible);
}

TEST_CASE("Mossworm plays: a beetle zigzags across the patch, eats stones there, and is worth 300", "[cells][mossworm]")
{
	Played play("descriptions/mossworm.xml");
	play.tap(KeyCode::Num1);
	play.frames(2);
	play.get("playing.gardener").collisionsOn = false;
	const auto beetle = [&]() -> Object*
	{
		for (Object& object : play.game.getCurrentObjects())
		{
			if (object.exists && object.objClass == "bug") { return &object; }
		}
		return nullptr;
	};
	for (int f = 0; f < 60 * 10 && !beetle(); ++f) { play.frames(1); }
	REQUIRE(beetle());
	const std::string name = beetle()->name.str();
	// One drawn nearly level would be across before it turned.
	beetle()->velocity.y = 120.0f;

	// Across, never over the patch's line or off the bottom, then gone at the right.
	const float lineBottom = play.get("playing.field.line.1").position.y + 16.0f;
	float highest = 1e9f;
	float lowest = -1e9f;
	bool turned = false;
	float lastY = beetle()->velocity.y;
	for (int f = 0; f < 60 * 8 && beetle() && beetle()->name.str() == name; ++f)
	{
		play.frames(1);
		if (!beetle()) { break; }
		highest = std::min(highest, beetle()->position.y);
		lowest = std::max(lowest, beetle()->position.y + beetle()->size.y);
		turned = turned || (beetle()->velocity.y > 0.0f) != (lastY > 0.0f);
		lastY = beetle()->velocity.y;
	}
	CHECK_FALSE(beetle());
	CHECK(highest >= lineBottom - 2.0f);
	CHECK(lowest <= 552.0f + 2.0f);
	CHECK(turned);

	// A seed into the next one: 300.
	for (int f = 0; f < 60 * 10 && !beetle(); ++f) { play.frames(1); }
	REQUIRE(beetle());
	const float score = play.get("playing.status").variable.at("score");
	Object& gardener = play.get("playing.gardener");
	beetle()->position = { gardener.position.x, gardener.position.y - 40.0f };
	beetle()->velocity = {};
	play.tap(KeyCode::Space);
	play.frames(10);
	CHECK_FALSE(beetle());
	CHECK(play.get("playing.status").variable.at("score") == score + 300.0f);
}

TEST_CASE("Mossworm plays: the seed goes up whichever way the gardener last moved, and another follows", "[cells][mossworm]")
{
	Played play("descriptions/mossworm.xml");
	play.tap(KeyCode::Num1);
	play.frames(2);
	const auto shot = [&]() -> const Object*
	{
		for (const Object& object : play.game.getCurrentObjects())
		{
			if (object.exists && object.objClass == "shot") { return &object; }
		}
		return nullptr;
	};
	play.tap(KeyCode::D);
	play.frames(1);
	play.tap(KeyCode::A);
	play.frames(1);
	play.tap(KeyCode::Space);
	play.frames(1);
	REQUIRE(shot());
	CHECK(shot()->velocity.x == 0.0f);
	CHECK(shot()->velocity.y < 0.0f);

	play.frames(60);
	CHECK_FALSE(shot());
	play.tap(KeyCode::Space);
	play.frames(1);
	CHECK(shot());
}

namespace
{
	// A worm on a field of cells: every piece of group "worm" can lead
	// (a head @, and its body o), a cell a second to the right on Space;
	// a stone (m), the side or another worm turns it round and a row
	// down, through whatever is there. C cuts the piece wormKeys names,
	// which then goes; L sends that piece left.
	std::string worm(const std::vector<std::string>& rows)
	{
		std::string map = "<map name=\"field\"><tile><width>10</width><height>10</height></tile><position><x>0</x><y>0</y></position><cells />";
		for (const std::string& row : rows) { map += "<row>" + row + "</row>"; }
		const std::string looks = "<sprite name=\"head\"><circle><radius>4</radius></circle></sprite><sprite name=\"body\"><circle><radius>4</radius></circle></sprite>";
		return map + "<group name=\"stones\" class=\"stone\" char=\"m\"><sprite><rectangle><width>8</width><height>8</height></rectangle></sprite></group>"
			"<group name=\"worm\" class=\"worm\"><chain object=\"worm\" />"
			"<collisions><collision edge=\"horizontal\"><trigger action=\"turn\" /></collision>"
			"<collision class=\"stone\" side=\"horizontal\"><trigger action=\"turn\" /></collision>"
			"<collision class=\"worm\" side=\"horizontal\"><trigger action=\"turn\" /></collision>"
			"<collision class=\"stone\" side=\"vertical\"><through /></collision></collisions>"
			"<actions><action name=\"start\"><go direction=\"right\">1</go></action>"
			"<action name=\"turn\"><reverse /><hop direction=\"down\" /></action>"
			"<action name=\"cut\"><split /><despawn /></action>"
			"<action name=\"back\"><go direction=\"left\">1</go></action></actions>"
			"<group name=\"heads\" char=\"@\">" + looks + "</group>"
			"<group name=\"bodies\" char=\"o\"><sprite name=\"body\"><circle><radius>4</radius></circle></sprite><sprite name=\"head\"><circle><radius>4</radius></circle></sprite></group>"
			"</group></map>";
	}

	std::string wormKeys(const std::string& cut)
	{
		return "<trigger object=\"heads\" action=\"start\" /></input><input button=\"c\"><trigger object=\"" + cut + "\" action=\"cut\" /></input><input button=\"l\"><trigger object=\"" + cut + "\" action=\"back\" />";
	}
}

TEST_CASE("A head that meets the side or a stone turns round and goes a row down, the body after it", "[cells][chain]")
{
	played::Scratch file(worm({ "..........", ".oo@...m..", ".........." }), wormKeys("worm"));
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(61 + 3 * 60);
	// Three steps right, then the stone: down a row, now going left.
	CHECK(snakeOf(play, "playing.field.heads.1") == Snake{ { 7, 3 }, { 7, 2 }, { 6, 2 } });
	play.frames(60);
	CHECK(snakeOf(play, "playing.field.heads.1") == Snake{ { 6, 3 }, { 7, 3 }, { 7, 2 } });
}

TEST_CASE("A head turning down onto a stone goes through it, never stuck at the side", "[cells][chain]")
{
	played::Scratch file(worm({ "......", ".oo@m.", "...m..", "......" }), wormKeys("worm"));
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(61);
	// Turned by the stone ahead, down into the one under it.
	CHECK(snakeOf(play, "playing.field.heads.1") == Snake{ { 4, 3 }, { 4, 2 }, { 3, 2 } });
	play.frames(60);
	CHECK(snakeOf(play, "playing.field.heads.1") == Snake{ { 3, 3 }, { 4, 3 }, { 4, 2 } });
	CHECK(play.get("playing.field.stones.2").exists);
}

TEST_CASE("Two heads that meet both turn down, and go on apart", "[cells][chain]")
{
	played::Scratch file(worm({ "........", "..@..@..", "........" }), wormKeys("playing.field.heads.2"));
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);
	play.tap(KeyCode::L);
	play.frames(60);
	CHECK(snakeOf(play, "playing.field.heads.1") == Snake{ { 4, 2 } });
	CHECK(snakeOf(play, "playing.field.heads.2") == Snake{ { 5, 2 } });
	// The second, turned by the first's touch, still makes its own step.
	play.frames(60);
	CHECK(snakeOf(play, "playing.field.heads.1") == Snake{ { 4, 3 } });
	CHECK(snakeOf(play, "playing.field.heads.2") == Snake{ { 6, 3 } });
	play.frames(60);
	CHECK(snakeOf(play, "playing.field.heads.1") == Snake{ { 3, 3 } });
	CHECK(snakeOf(play, "playing.field.heads.2") == Snake{ { 7, 3 } });
}

TEST_CASE("A <split /> cuts a chain: the links behind lead a chain of their own", "[cells][chain]")
{
	// Head at 6; links 5, 4, 3, 2 (field.bodies.4 down to .1).
	played::Scratch file(worm({ "............", ".oooo@......", "............" }), wormKeys("playing.field.bodies.3"));
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);
	play.tap(KeyCode::C);
	play.frames(1);

	CHECK(snakeOf(play, "playing.field.heads.1") == Snake{ { 6, 2 }, { 5, 2 } });
	Object& lead = play.get("playing.field.bodies.2");
	CHECK(play.game.place(lead).going);
	CHECK(lead.lookName() == "head");
	CHECK(snakeOf(play, "playing.field.bodies.2") == Snake{ { 3, 2 }, { 2, 2 } });

	// A step on: both go right, the new one into the cell left by the cut.
	play.frames(60);
	CHECK(snakeOf(play, "playing.field.heads.1") == Snake{ { 7, 2 }, { 6, 2 } });
	CHECK(snakeOf(play, "playing.field.bodies.2") == Snake{ { 4, 2 }, { 3, 2 } });
}

namespace
{
	// A bottle of cells drawn by its rows: x a red germ, y a blue one. A
	// capsule is two halves, R red and B blue, each showing where its
	// other half lies; four of a hue across or down go, and what is left
	// falls; germs stay where they are. Space puts the capsule in its cell; X turns it, S drops it.
	std::string bottle(const std::vector<std::string>& rows, const std::string& capsule)
	{
		std::string map = "<map name=\"field\"><tile><width>10</width><height>10</height></tile><position><x>100</x><y>100</y></position><cells />";
		for (const std::string& row : rows) { map += "<row>" + row + "</row>"; }
		const std::string look = "<circle><radius>4</radius></circle>";
		const auto half = [&](const std::string& name, const std::string& character, int hue)
		{
			return "<group name=\"" + name + "\" char=\"" + character + "\"><variables><variable name=\"hue\">" + std::to_string(hue) + "</variable></variables></group>";
		};
		return map
			+ "<group name=\"germs\" class=\"germ\"><sprite>" + look + "</sprite>" + half("redgerm", "x", 1) + half("bluegerm", "y", 2) + "</group>"
			"<group name=\"halves\" class=\"pill\">"
			"<sprite name=\"alone\">" + look + "</sprite><sprite name=\"openleft\">" + look + "</sprite><sprite name=\"openright\">" + look + "</sprite>"
			"<sprite name=\"openup\">" + look + "</sprite><sprite name=\"opendown\">" + look + "</sprite>"
			"<joins><alone sprite=\"alone\" /><left sprite=\"openleft\" /><right sprite=\"openright\" /><up sprite=\"openup\" /><down sprite=\"opendown\" /></joins>"
			+ half("red", "R", 1) + half("blue", "B", 2) + "</group>"
			"<group name=\"pieces\" class=\"falling\">"
			"<collisions><collision class=\"germ\" side=\"bottom\"><settle /></collision><collision class=\"pill\" side=\"bottom\"><settle /></collision>"
			"<collision edge=\"bottom\"><settle /></collision></collisions>"
			"<actions><action name=\"drop\"><slide direction=\"down\" /></action><action name=\"turn\"><turn direction=\"clockwise\" /></action></actions>"
			"<group name=\"capsule\"><shape><row>" + capsule + "</row></shape></group></group>"
			"<checks><line><atleast>4</atleast><straight /><alike variable=\"hue\" /><clear /><fall class=\"pill\" /></line></checks></map>";
	}

	std::string capsuleAt(int column)
	{
		return "<spawn object=\"capsule\"><column>" + std::to_string(column) + "</column><row>1</row></spawn></input>"
			"<input button=\"x\"><trigger object=\"pieces\" action=\"turn\" /></input>"
			"<input button=\"s\"><trigger object=\"pieces\" action=\"drop\" />";
	}

	// Each half on the map: its cell and its look.
	std::map<std::pair<int, int>, std::string> halvesOf(Game& game)
	{
		std::map<std::pair<int, int>, std::string> found;
		for (const Object& object : game.getCurrentObjects())
		{
			if (object.exists && object.onCells && object.objClass == "pill") { found[{ static_cast<int>(game.place(object).column), static_cast<int>(game.place(object).row) }] = object.lookName(); }
		}
		return found;
	}
	using Halves = std::map<std::pair<int, int>, std::string>;

	int germsIn(Game& game)
	{
		int count = 0;
		for (const Object& object : game.getCurrentObjects())
		{
			if (object.exists && object.onCells && object.objClass == "germ") { ++count; }
		}
		return count;
	}
}

TEST_CASE("A capsule's halves show their rounded ends, and it turns about its left half", "[cells][capsules]")
{
	played::Scratch file(bottle({ "....", "....", "....", "....", "...." }, "RB"), capsuleAt(2));
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);
	CHECK(halvesOf(play.game) == Halves{ { { 2, 1 }, "openright" }, { { 3, 1 }, "openleft" } });

	// In the top row it stands down from its left half; then lies back
	// along the row of its bottom half, the other way round.
	play.tap(KeyCode::X);
	play.frames(1);
	CHECK(halvesOf(play.game) == Halves{ { { 2, 1 }, "opendown" }, { { 2, 2 }, "openup" } });
	play.tap(KeyCode::X);
	play.frames(1);
	CHECK(halvesOf(play.game) == Halves{ { { 2, 2 }, "openright" }, { { 3, 2 }, "openleft" } });
	// Standing up from its left half, now that there is room above.
	play.tap(KeyCode::X);
	play.frames(1);
	CHECK(halvesOf(play.game) == Halves{ { { 2, 1 }, "opendown" }, { { 2, 2 }, "openup" } });
}

TEST_CASE("Four of a hue, germs and halves alike, go; the half left over is round, and falls", "[cells][capsules]")
{
	played::Scratch file(bottle({ "......", "......", "......", "...x..", "...x..", "...x.." }, "RB"), capsuleAt(4));
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);
	play.tap(KeyCode::S);
	play.frames(2);
	CHECK(germsIn(play.game) == 0);
	CHECK(halvesOf(play.game) == Halves{ { { 5, 6 }, "alone" } });
}

TEST_CASE("After a line goes only the halves fall: germs stay put, and hold up what lands on them", "[cells][capsules]")
{
	// The red line at column 4 goes; the blue half left over falls onto
	// the blue germ at column 5, and the blue germ hanging at column 2
	// stays where it is.
	played::Scratch file(bottle({ "......", "......", "......", ".y.x..", "...x..", "...xy." }, "RB"), capsuleAt(4));
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);
	play.tap(KeyCode::S);
	play.frames(2);
	CHECK(germsIn(play.game) == 2);
	CHECK(halvesOf(play.game) == Halves{ { { 5, 5 }, "alone" } });
	bool hanging = false;
	for (const Object& object : play.game.getCurrentObjects())
	{
		if (object.exists && object.onCells && object.objClass == "germ" && play.game.place(object).column == 2.0f) { hanging = play.game.place(object).row == 4.0f; }
	}
	CHECK(hanging);
}

TEST_CASE("Settled, a capsule's halves stay joined: they fall together, and only across or down make a line", "[cells][capsules]")
{
	// The red germs across row 5 go when the capsule lands on the one at
	// column 4; the capsule, standing on nothing then, falls whole.
	played::Scratch file(bottle({ "......", "......", "......", "......", "xxxx..", "......", "x....." }, "BR"), capsuleAt(4));
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(1);
	play.tap(KeyCode::S);
	play.frames(2);
	CHECK(halvesOf(play.game) == Halves{ { { 4, 7 }, "openright" }, { { 5, 7 }, "openleft" } });
	CHECK(germsIn(play.game) == 1);
}

TEST_CASE("Capsules plays: germs come in low in the bottle, a capsule falls, and Doc holds the next", "[cells][capsules]")
{
	Played play("descriptions/capsules.xml");
	play.tap(KeyCode::Num1);
	play.frames(30);
	CHECK(play.state() == "playing");
	Object& status = play.get("playing.status");
	CHECK(status.variable.at("germs") == 8.0f);
	CHECK(germsIn(play.game) == 8);
	for (const Object& object : play.game.getCurrentObjects())
	{
		if (object.exists && object.onCells && object.objClass == "germ") { CHECK(play.game.place(object).row > 6.0f); }
	}
	int falling = 0;
	int next = 0;
	for (const Object& object : play.game.getCurrentObjects())
	{
		if (!object.exists || object.objClass != "pill") { continue; }
		if (play.game.mapOf(object).name == "playing.next") { ++next; }
		else if (!play.game.cellPart(object).shapeOwner.empty()) { ++falling; }
	}
	CHECK(falling == 2);
	CHECK(next == 2);

	// Every germ gone: the germs score, and the next level brings more.
	for (Object& object : play.game.getCurrentObjects())
	{
		if (object.exists && object.onCells && object.objClass == "germ") { play.game.despawn(object); }
	}
	play.frames(30);
	CHECK(status.variable.at("score") == 800.0f);
	CHECK(status.variable.at("level") == 2.0f);
	CHECK(germsIn(play.game) == 12);
	CHECK(status.variable.at("germs") == 12.0f);

	// Capsules still come.
	play.engine.handleKeyPressed(KeyCode::S);
	play.frames(120);
	play.engine.handleKeyReleased(KeyCode::S);
	int pills = 0;
	for (const Object& object : play.game.getCurrentObjects())
	{
		if (object.exists && object.objClass == "pill") { ++pills; }
	}
	// Several capsules down (halves a match cleared are gone, so not all of them).
	CHECK(pills >= 4);
}

namespace
{
	// A field of cells drawn by its rows (# wall, x a stone, @ the drawer);
	// Space runs the drawer's `go`, D hops it right. Its trail leaves a
	// line; a step into a wall runs <fill object="walls" class="line" />.
	std::string drawField(const std::vector<std::string>& rows, const std::string& go)
	{
		std::string map = "<map name=\"field\"><tile><width>10</width><height>10</height></tile><position><x>0</x><y>0</y></position><cells />";
		for (const std::string& row : rows) { map += "<row>" + row + "</row>"; }
		const std::string square = "<sprite><rectangle><width>8</width><height>8</height></rectangle></sprite>";
		return map + "<group name=\"walls\" class=\"wall\" char=\"#\">" + square + "</group>"
			"<group name=\"stones\" class=\"stone\" char=\"x\">" + square + "</group>"
			"<object name=\"line\" class=\"line\">" + square + "</object>"
			"<object name=\"drawer\" class=\"drawer\" char=\"@\">" + square + "<trail object=\"line\" />"
			"<collisions><collision class=\"wall\"><through /><fill object=\"walls\" class=\"line\" /></collision></collisions>"
			"<actions><action name=\"go\">" + go + "</action><action name=\"right\"><hop direction=\"right\" /></action>"
			"<action name=\"down\"><hop direction=\"down\" /></action></actions>"
			"</object></map>";
	}

	const std::string drawKeys = "<trigger object=\"drawer\" action=\"go\" /></input>"
		"<input button=\"d\"><trigger object=\"drawer\" action=\"right\" /></input>"
		"<input button=\"s\"><trigger object=\"drawer\" action=\"down\" />";
}

TEST_CASE("A <trail> leaves its piece in each cell the piece steps out of and leaves empty", "[cells][fill]")
{
	played::Scratch file(drawField({ "#######", "#@....#", "#######" }, "<stop />"), drawKeys);
	Played play(file.path);
	play.tap(KeyCode::D);
	play.tap(KeyCode::D);
	play.frames(1);
	CHECK(play.count("line") == 2);
	CHECK(play.game.place(play.get("playing.drawer")).column == 4.0f);
}

TEST_CASE("A <fill> fills each area shut in by the walls that holds nothing, and the cell it stands in", "[cells][fill]")
{
	played::Scratch file(drawField({ "#######", "#..#..#", "#..#x.#", "#@#####" }, "<fill object=\"walls\" />"), drawKeys);
	Played play(file.path);
	CHECK(play.count("walls") == 19);
	play.tap(KeyCode::Space);
	play.frames(1);
	// The area with a stone in it is left.
	CHECK(play.count("walls") == 19 + 1 + 4);
}

TEST_CASE("A line closed onto a wall is filled with the side that holds nothing", "[cells][fill]")
{
	played::Scratch file(drawField({ "######", "#.@..#", "#....#", "#..x.#", "######" }, "<stop />"), drawKeys);
	Played play(file.path);
	// Down the middle to the bottom wall: lines at (3,2) and (3,3), the drawer at (3,4).
	play.tap(KeyCode::S);
	play.tap(KeyCode::S);
	play.frames(1);
	CHECK(play.count("line") == 2);
	play.tap(KeyCode::S);
	play.frames(1);
	CHECK(play.count("line") == 0);
	// The line and the cell it left are walls, and the left side (a
	// column of three) with them; the right side holds the stone.
	CHECK(play.count("walls") == 18 + 3 + 3);
}

TEST_CASE("<trail> and <fill> are for pieces on cells, and a trail names a piece of its map", "[cells][fill]")
{
	const auto loads = [](const std::string& objects)
	{
		played::Scratch file(objects, "<pop />");
		try { Game game(file.path); }
		catch (const std::exception& error) { return std::string(error.what()); }
		return std::string();
	};
	const std::string square = "<sprite><rectangle><width>8</width><height>8</height></rectangle></sprite>";
	CHECK(loads("<object name=\"p\">" + square + "<position><x>0</x><y>0</y></position><trail object=\"p\" /></object>").find("which is for an object on a map with <cells />") != std::string::npos);
	CHECK(loads("<map name=\"m\"><tile><width>10</width><height>10</height></tile><position><x>0</x><y>0</y></position><cells /><row>@.</row>"
		"<object name=\"p\" char=\"@\">" + square + "<trail object=\"nothing\" /></object></map>").find("no piece of that name on its map") != std::string::npos);
}
