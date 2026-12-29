// test_cards.cpp
// XML Game Engine
// author: beefviper
// date: Nov 1, 2026
//
// Catch2 tests for cards: a pack laid out as a group, holders and their
// rules, the deal at the start, and pictures cut from a sheet. What each
// card game does is in games/tests/.

#include "game/random.h"
#include "played.h"
#include "scratch.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <algorithm>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <optional>
#include <sstream>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using played::Played;

namespace
{
	// A held member's row or column in its pack, from 1.
	int cardAxis(const xge::Object& item, const char* axis)
	{
		const auto value = item.variable.findText(axis);
		return value == item.variable.end() ? 0 : static_cast<int>(value->second);
	}

	struct Table : Played
	{
		Table() : Played("descriptions/klondike.xml")
		{
			tap(KeyCode::Num1);
			frames(2);
		}

		Object& holder(const std::string& name) { return get(name); }
		Object& hand() { return get("hand"); }
		Object& item(int number) { return *game.holders().itemAt(number); }
	};
}

namespace
{
	// Klondike's pack is a group: a card's suit is its row (spades,
	// hearts, clubs, diamonds) and its rank its column (A to K).
	const std::vector<std::string> klondikeSuits{ "spades", "hearts", "clubs", "diamonds" };
	const std::vector<std::string> klondikeRanks{ "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K" };

	int numberIn(const std::vector<std::string>& names, const std::string& name)
	{
		return static_cast<int>(std::find(names.begin(), names.end(), name) - names.begin()) + 1;
	}

	// The card of that suit and rank.
	int cardOf(Table& table, const std::string& suit, const std::string& rank)
	{
		for (Object& object : table.game.getCurrentObjects())
		{
			if (table.game.itemOf(object).is && cardAxis(object, "row") == numberIn(klondikeSuits, suit) && cardAxis(object, "column") == numberIn(klondikeRanks, rank)) { return table.game.itemOf(object).number; }
		}
		return 0;
	}

	// Every holder emptied, then these cards (bottom first, face up) on each.
	void setUp(Table& table, const std::vector<std::pair<std::string, std::vector<std::pair<std::string, std::string>>>>& holders)
	{
		for (Object& object : table.game.getCurrentObjects())
		{
			if (table.isHolder(object)) { table.holderOf(object).items.clear(); table.holderOf(object).itemCount = 0.0f; }
		}
		for (const auto& [name, items] : holders)
		{
			Holder& holder = table.holderOf(name);
			for (const auto& [suit, rank] : items)
			{
				const int number = cardOf(table, suit, rank);
				table.game.holders().turnItem(table.item(number), true);
				holder.items.push_back(number);
			}
			holder.itemCount = static_cast<float>(holder.items.size());
		}
		table.game.holders().layOutItems();
	}
}

TEST_CASE("a click takes, and sounds, only over the playfield", "[cards][mouse]")
{
	Table table;
	setUp(table, { { "waste", { { "hearts", "9" } } } });
	const auto mouse = [&](float x, float y, bool down, bool inside = true)
	{
		Controls controls;
		controls.pointerInside = inside;
		controls.pointerX = x;
		controls.pointerY = y;
		controls.mouse[0] = down;
		table.engine.handleControls(controls);
	};
	const Vector2f waste = table.holder("waste").position;
	mouse(waste.x + 20.0f, waste.y + 30.0f, false);
	table.frames(1);
	(void)table.game.sounds().takeRequests();
	// Off the playfield (a bar beside the picture, the title bar), even
	// with the hand last over the card: no press.
	mouse(waste.x + 20.0f, waste.y + 30.0f, false);
	mouse(-30.0f, 300.0f, false);
	mouse(-30.0f, 300.0f, true);
	CHECK(table.handOf(table.hand()).held.empty());
	mouse(-30.0f, 300.0f, false);
	mouse(100.0f, -20.0f, true, false);
	CHECK(table.handOf(table.hand()).held.empty());
	// Held down off it and brought over the card: still no press.
	mouse(waste.x + 20.0f, waste.y + 30.0f, true);
	CHECK(table.handOf(table.hand()).held.empty());
	CHECK(table.game.sounds().takeRequests().empty());
	mouse(waste.x + 20.0f, waste.y + 30.0f, false);
	// Pressed on the card: taken, with its sound.
	mouse(waste.x + 20.0f, waste.y + 30.0f, true);
	CHECK(table.handOf(table.hand()).held.size() == 1);
	CHECK(table.game.sounds().takeRequests() == std::vector<std::string>{ "card" });
}

namespace
{
	// A game of one state holding `objects`, with the card sheet as two
	// <pictures>: "cards", a grid of 13 by 5, and "loose", no grid but a
	// margin and gap that change nothing (cells by x and y).
	struct SheetGame
	{
		std::string path;
		explicit SheetGame(const std::string& objects, const std::string& sheets = "")
			: path(scratchName("descriptions/sheet_scratch.xml"))
		{
			std::ofstream out(path);
			out << "<game xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\" xsi:noNamespaceSchemaLocation=\"../xgedef.xsd\">"
				"<window name=\"sheets\"><width>800</width><height>600</height><background>black</background></window>"
				"<variables><variable name=\"unused\">0</variable></variables>"
				"<states><state name=\"playing\"><objects>" << objects << "</objects><inputs><input><button>escape</button><pop /></input></inputs></state></states>"
				"<pictures><sheet name=\"cards\"><path>assets/images/cards.png</path><columns>13</columns><rows>5</rows></sheet>"
				"<sheet name=\"sized\"><path>assets/images/cards.png</path><cell><width>192</width><height>280</height></cell></sheet>" << sheets << "</pictures></game>";
		}
		~SheetGame() { std::error_code ignored; std::filesystem::remove(path, ignored); }
	};
}

namespace
{
	// Klondike (or another game) with pieces of its file changed, written to a scratch file.
	struct Changed
	{
		std::string path;
		Changed(const std::vector<std::pair<std::string, std::string>>& changes, const std::string& game = "klondike")
			: path(scratchName("descriptions/" + game + "_scratch.xml"))
		{
			std::ifstream in("descriptions/" + game + ".xml");
			std::stringstream read;
			read << in.rdbuf();
			std::string text = read.str();
			for (const auto& [from, to] : changes)
			{
				const std::size_t at = text.find(from);
				REQUIRE(at != std::string::npos);
				text.replace(at, from.size(), to);
			}
			std::ofstream(path) << text;
		}
		~Changed() { std::error_code ignored; std::filesystem::remove(path, ignored); }
	};
}

TEST_CASE("a pack's rows and columns are row and column, and the names <rows name> and <columns name> give them", "[cards]")
{
	// Klondike names them suit and rank: each card has all four, the same numbers.
	{
		Played play("descriptions/klondike.xml");
		int items = 0;
		for (const Object& object : play.game.getCurrentObjects())
		{
			if (!play.game.itemOf(object).is) { continue; }
			++items;
			CHECK(object.variable.at("row") == object.variable.at("suit"));
			CHECK(object.variable.at("column") == object.variable.at("rank"));
		}
		CHECK(items == 52);
	}
	// Unnamed, they are row and column only, and a rule may say either.
	{
		Changed plain({ { "<columns name=\"rank\">13</columns>", "<columns>13</columns>" },
			{ "<condition variable=\"rank\"><equal><subtract><value>top.rank</value><value>1</value></subtract></equal></condition>", "<condition variable=\"column\"><equal><subtract><value>top.column</value><value>1</value></subtract></equal></condition>" },
			{ "<condition variable=\"rank\"><equal><add><value>top.rank</value><value>1</value></add></equal></condition>", "<condition variable=\"column\"><equal><add><value>top.column</value><value>1</value></add></equal></condition>" },
			{ "<empty><condition variable=\"rank\"><equal>1</equal></condition></empty>", "<empty><condition variable=\"column\"><equal>1</equal></condition></empty>" },
			{ "<empty><condition variable=\"rank\"><equal>13</equal></condition></empty>", "<empty><condition variable=\"column\"><equal>13</equal></condition></empty>" } });
		Played play(plain.path);
		for (const Object& object : play.game.getCurrentObjects())
		{
			if (play.game.itemOf(object).is) { CHECK_FALSE(object.variable.countText("rank")); }
		}
	}
	// A name its group gives that a member has a variable of already stops the load.
	Changed worth({ { "<columns name=\"rank\">13</columns>", "<columns name=\"worth\">13</columns>" } }, "gin");
	CHECK_THROWS_WITH(Played(worth.path), Catch::Matchers::ContainsSubstring("it has a variable of that name already"));

	// A pattern or a trick by a variable nothing has stops the load.
	Changed pattern({ { "<alike variable=\"suit\">5</alike></pattern>", "<alike variable=\"colour\">5</alike></pattern>" } }, "holdem");
	CHECK_THROWS_WITH(Played(pattern.path), Catch::Matchers::ContainsSubstring("nothing held has a variable of that name"));
	Changed trick({ { "  <trick variable=\"suit\">", "  <trick variable=\"suite\">" } }, "hearts");
	CHECK_THROWS_WITH(Played(trick.path), Catch::Matchers::ContainsSubstring("no object has a variable or number of that name"));

	// A send between holders naming none stops the load, and says what was meant.
	Changed send({ { "into=\"foundations\"", "into=\"fundations\"" } }, "klondike");
	CHECK_THROWS_WITH(Played(send.path), Catch::Matchers::ContainsSubstring("into=\"fundations\" names no holder"));
}

TEST_CASE("klondike.xml: placing rules are conditions on the arriving card against top; mistakes in them stop the load", "[cards][accepts]")
{
	const std::string column = "<condition variable=\"rank\"><equal><subtract><value>top.rank</value><value>1</value></subtract></equal></condition>";
	const std::string king = "<empty><condition variable=\"rank\"><equal>13</equal></condition></empty>";
	const auto fails = [&](const std::string& to, const std::string& message, const std::string& from = {})
	{
		Changed changed({ { from.empty() ? column : from, to } });
		CHECK_THROWS_WITH(Played(changed.path), Catch::Matchers::ContainsSubstring(message));
	};
	fails("<condition variable=\"rank\"><equal><multiply><value>top.rank</value><value>2</value></multiply></equal></condition>", "multiply");
	fails("<condition variable=\"rank\"><equal>top.</equal></condition>", "expected top. and a variable of it");
	fails("<condition variable=\"rank\"><equal><subtract><value>top.rank</value><value>x</value></subtract></equal></condition>", "<subtract>");
	fails("<condition><equal>1</equal></condition>", "needs variable=");
	fails("<condition total=\"count\"><equal>2</equal></condition>", "<equal>1</equal> for now");
	fails("<empty><condition variable=\"rank\"><equal>top.rank</equal></condition></empty>", "nothing lies under it", king);

	// A plain number, <unequal> one, and another variable of the top: a column that takes anything but a queen,
	// a worth below the top's suit (any test of numbers), never a king on an empty one.
	Changed plain({ { column, "<condition variable=\"rank\"><unequal>12</unequal></condition><condition variable=\"worth\"><below><add><value>top.suit</value><value>3</value></add></below></condition>" },
		{ king, "<empty><condition variable=\"rank\"><atmost>12</atmost></condition></empty>" } });
	Played played(plain.path);
	using Kind = HolderRule::VarRule::Kind;
	const HolderRule& takes = played.holderOf("columns.1.1").takes;
	REQUIRE(takes.rules.size() == 3);
	CHECK(takes.rules[0].kind == Kind::Unequal);
	CHECK(takes.rules[0].top);
	CHECK(takes.rules[1].kind == Kind::Unequal);
	CHECK_FALSE(takes.rules[1].top);
	CHECK(takes.rules[1].amount == 12.0f);
	CHECK(takes.rules[2].kind == Kind::Below);
	CHECK(takes.rules[2].top);
	CHECK(takes.rules[2].topVariable == "suit");
	CHECK(takes.rules[2].amount == 3.0f);
	REQUIRE(takes.emptyRules.size() == 1);
	CHECK(takes.emptyRules[0].kind == Kind::AtMost);

	// So a worth of 3 goes on a top of suit 1 (3 < 4) and of 6 does not.
	NameStore names;
	Object top;
	top.variable[names.of("suit")] = 1.0f;
	Object low;
	low.variable[names.of("rank")] = 2.0f;
	low.variable[names.of("worth")] = 3.0f;
	Object high = low;
	high.variable.at("worth") = 6.0f;
	const std::vector<HolderRule::VarRule> below{ takes.rules[2] };
	CHECK(Holders::acceptsBy(below, low, &top));
	CHECK_FALSE(Holders::acceptsBy(below, high, &top));

	// Klondike as written: the foundations one at a time, the same suit, one higher.
	Played klondike("descriptions/klondike.xml");
	const HolderRule& home = klondike.holderOf("foundations.1.1").takes;
	CHECK(home.one);
	REQUIRE(home.rules.size() == 2);
	CHECK(home.rules[0].kind == HolderRule::VarRule::Kind::Equal);
	CHECK(home.rules[0].top);
	CHECK(home.rules[0].amount == 0.0f);
	CHECK(home.rules[1].kind == HolderRule::VarRule::Kind::Equal);
	CHECK(home.rules[1].amount == 1.0f);
}

TEST_CASE("a pack cut from a sheet: a face for each suit and rank, one back for all", "[cards][sheets]")
{
	Played hearts("descriptions/hearts.xml");
	hearts.tap(KeyCode::Num1);
	hearts.frames(2);
	Object& ace = *hearts.game.holders().itemAt(1);
	REQUIRE(ace.looks.all().size() == 2);
	const Bitmap& face = *ace.looks.all()[0].bitmap;
	REQUIRE(face.width == 96);
	REQUIRE(face.height == 140);
	CHECK_FALSE(face.solidAt(0, 0));          // a rounded corner
	CHECK(face.solidAt(48, 70));               // the big spade
	CHECK(face.rgba[(70 * 96 + 48) * 4] < 40);
	CHECK(ace.looks.all()[1].name == "back");
	CHECK(ace.looks.all()[1].bitmap == hearts.game.holders().itemAt(52)->looks.all()[1].bitmap);   // one back, shared
	CHECK(ace.looks.all()[0].bitmap != hearts.game.holders().itemAt(14)->looks.all()[0].bitmap);
}

TEST_CASE("sheets: a cell by column and row, by x and y, by cell size; runs of cells as frames and faces", "[cards][sheets]")
{
	const std::string at = "<position><x>0</x><y>0</y></position>";
	SheetGame sheet(
		// the ace of hearts three ways, at half the sheet's size
		"<object name=\"grid\"><sprite><cell sheet=\"cards\"><column>1</column><row>2</row><scale>0.5</scale></cell></sprite>" + at + "</object>"
		"<object name=\"part\"><sprite><cell sheet=\"cards\"><x>0</x><y>280</y><width>192</width><height>280</height><scale>0.5</scale></cell></sprite>" + at + "</object>"
		"<object name=\"sized\"><sprite><cell sheet=\"sized\"><row>2</row><scale>0.5</scale></cell></sprite>" + at + "</object>"
		// an animation: three cells of the second row, then one of the third
		"<object name=\"walker\"><animation><seconds>0.1</seconds>"
		"<cells sheet=\"cards\"><row>2</row><count>3</count><scale>0.5</scale></cells>"
		"<cell sheet=\"cards\"><row>3</row><scale>0.5</scale></cell></animation>" + at + "</object>"
		// a group whose only pictures are its animation's, a run down a column
		"<group name=\"flock\"><animation><seconds>0.1</seconds><cells sheet=\"cards\"><count>2</count><down /><scale>0.5</scale></cells></animation>" + at +
		"<member name=\"bird\" /></group>");
	Played play(sheet.path);
	Object& grid = play.get("grid");
	const auto drawn = [](const Object& object) -> const Bitmap& { return *object.drawn.bitmap; };
	REQUIRE(drawn(grid).width == 96);
	CHECK((drawn(grid).rgba == drawn(play.get("part")).rgba));
	CHECK((drawn(grid).rgba == drawn(play.get("sized")).rgba));

	Object& walker = play.get("walker");
	REQUIRE(walker.animation.frames.shows().bitmaps.size() == 4);
	CHECK((walker.animation.frames.shows().bitmaps[0]->rgba == drawn(grid).rgba));
	CHECK((walker.animation.frames.shows().bitmaps[1]->rgba != drawn(grid).rgba));
	Object& bird = play.get("bird");
	REQUIRE(bird.animation.frames.shows().bitmaps.size() == 2);
	CHECK((bird.animation.frames.shows().bitmaps[1]->rgba == drawn(grid).rgba));   // column 1 down to row 2: the ace of hearts
}

TEST_CASE("klondike.xml: the pack is a group whose cells cut their own faces from the sheet", "[cards][sheets]")
{
	Table table;
	Played hearts("descriptions/hearts.xml");
	hearts.tap(KeyCode::Num1);
	hearts.frames(2);
	// Card 22 is the 9 of hearts in both: row 2, column 9.
	Object& nine = table.item(cardOf(table, "hearts", "9"));
	CHECK(table.game.itemOf(nine).number == 22);
	CHECK(cardAxis(nine, "row") == 2);
	CHECK(cardAxis(nine, "column") == 9);
	CHECK((nine.looks.all()[0].bitmap->rgba == hearts.game.holders().itemAt(22)->looks.all()[0].bitmap->rgba));
	CHECK((nine.looks.all()[1].bitmap->rgba == hearts.game.holders().itemAt(22)->looks.all()[1].bitmap->rgba));
	CHECK(nine.variable.at("color") == 2.0f);
	CHECK(table.item(cardOf(table, "clubs", "9")).variable.at("color") == 1.0f);
}

TEST_CASE("sheets: a cell off the grid and a sheet not there stop the load", "[cards][sheets]")
{
	const std::string at = "<position><x>0</x><y>0</y></position>";
	{
		SheetGame sheet("<object name=\"off\"><sprite><cell sheet=\"cards\"><column>14</column></cell></sprite>" + at + "</object>");
		CHECK_THROWS(Played(sheet.path));
	}
	{
		SheetGame sheet("<object name=\"none\"><sprite><cell sheet=\"nothing\" /></sprite>" + at + "</object>");
		CHECK_THROWS(Played(sheet.path));
	}
	{
		SheetGame sheet("<object name=\"lost\"><sprite><cell sheet=\"missing\" /></sprite>" + at + "</object>",
			"<sheet name=\"missing\"><path>assets/images/nothing.png</path><columns>1</columns><rows>1</rows></sheet>");
		CHECK_THROWS(Played(sheet.path));
	}
}

namespace
{
	// A pile of three tokens (n 1 to 3) dealt in order by <starts>, face
	// down but the top, and three kinds of piece. Space sends the top one
	// out and spawns the kind its number picks.
	struct Tokens
	{
		std::string path = scratchName("descriptions/tokens_scratch.xml");
		explicit Tokens(const std::string& order = "")
		{
			std::ofstream(path) << "<game xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\" xsi:noNamespaceSchemaLocation=\"../xgedef.xsd\">"
				"<window name=\"tokens\"><width>800</width><height>600</height><background>black</background></window>"
				"<variables><variable name=\"unused\">0</variable></variables>"
				"<states><state name=\"playing\"><objects>"
				"<group name=\"tokens\" class=\"token\"><columns name=\"n\">3</columns><rows>1</rows>"
				"<sprite name=\"face\"><rectangle><width>10</width><height>10</height></rectangle></sprite>"
				"<sprite name=\"back\"><rectangle><width>10</width><height>10</height><color>red</color></rectangle></sprite>"
				"<position><x>0</x><y>0</y></position></group>"
				"<object name=\"pile\"><sprite /><position><x>100</x><y>100</y></position><holds class=\"token\" sprite=\"back\"><top sprite=\"face\" /></holds></object>"
				"<object name=\"out\"><sprite /><position><x>300</x><y>100</y></position><holds class=\"token\" sprite=\"back\" /></object>"
				"<group name=\"kinds\"><sprite><rectangle><width>10</width><height>10</height></rectangle></sprite><position><x>0</x><y>300</y></position>"
				"<member name=\"one\" /><member name=\"two\" /><member name=\"three\" /></group>"
				"</objects><starts><send from=\"tokens\" into=\"pile\"><all /></send>" << order << "</starts>"
				"<inputs><input button=\"space\"><spawn object=\"kinds\"><member>pile.top.n</member></spawn><send from=\"pile\" into=\"out\">1</send></input></inputs>"
				"</state></states></game>";
		}
		~Tokens() { std::error_code ignored; std::filesystem::remove(path, ignored); }
	};

	int copiesOf(Played& play, const std::string& name)
	{
		int count = 0;
		for (const Object& object : play.game.getCurrentObjects()) { if (object.exists && object.copyOf == name) { ++count; } }
		return count;
	}
}

TEST_CASE("<starts> deals a pack in its order, the first on top; a holder's top.<variable> and <top sprite> follow each send", "[cards][holders]")
{
	const Tokens file;
	Played play(file.path);
	play.frames(1);
	Object& pile = play.get("playing.pile");
	REQUIRE(play.holderOf(pile).items.size() == 3);
	CHECK(pile.variable.at("top.n") == 1.0f);
	CHECK(play.game.holders().itemAt(play.holderOf(pile).items.back())->lookName() == "face");

	play.tap(KeyCode::Space);
	play.frames(1);
	CHECK(pile.variable.at("top.n") == 2.0f);
	// The one left on top turns face up, as <top> says, after a <send> too.
	CHECK(play.game.holders().itemAt(play.holderOf(pile).items.back())->lookName() == "face");
	CHECK(play.game.holders().itemAt(play.holderOf(pile).items.front())->lookName() == "back");

	play.tap(KeyCode::Space);
	play.frames(1);
	play.tap(KeyCode::Space);
	play.frames(1);
	CHECK(play.holderOf(pile).items.empty());
	CHECK(pile.variable.at("top.n") == 0.0f); // nothing on top
}

TEST_CASE("<spawn> with a <member> makes that member of a group, and is refused past the last", "[holders][spawn]")
{
	const Tokens file;
	Played play(file.path);
	play.frames(1);
	for (int i = 0; i < 3; ++i)
	{
		play.tap(KeyCode::Space);
		play.frames(1);
	}
	CHECK(copiesOf(play, "playing.one") == 1);
	CHECK(copiesOf(play, "playing.two") == 1);
	CHECK(copiesOf(play, "playing.three") == 1);
	// The pile empty, top.n is 0: no member 0, so nothing more is made.
	play.tap(KeyCode::Space);
	play.frames(1);
	CHECK(copiesOf(play, "playing.one") + copiesOf(play, "playing.two") + copiesOf(play, "playing.three") == 3);
}

TEST_CASE("an <order> in <starts> shuffles what starts in that holder", "[cards][holders]")
{
	// With 3 tokens, the pack's order comes up 1 in 6 times; over 20 games, never every time.
	// Each load seeds the numbers again, so each game takes its own seed: with one seed for all
	// twenty, every game shuffled alike and the test failed on 1 run's seed in 6.
	const std::optional<unsigned int> runSeed = xge::fixedRandomSeed();
	struct SeedBack
	{
		std::optional<unsigned int> seed;
		~SeedBack() { xge::fixRandomSeed(seed); }
	} seedBack{ runSeed };
	int inOrder = 0;
	for (unsigned int game = 0; game < 20; ++game)
	{
		xge::fixRandomSeed(runSeed.value_or(0u) + game);
		const Tokens file("<order group=\"pile\"><random /></order>");
		Played play(file.path);
		play.frames(1);
		if (play.get("playing.pile").variable.at("top.n") == 1.0f && play.game.holders().itemAt(play.holderOf("playing.pile").items.front())->variable.at("n") == 3.0f) { ++inOrder; }
	}
	CHECK(inOrder < 20);
}
