// test_computers.cpp
// XML Game Engine
// author: beefviper
// date: Dec 18, 2026
//
// Catch2 tests for <computers>: a named <computer> (its <strategy>,
// <lookahead> and <manner>) read from the file, one made from= another,
// a <think computer="..."> playing as one, and what each mistake says.
// A computer with <rules> taken where a <think> names it, paced by its
// <manner>. The games are foxfold.xml or volley.xml with a part changed,
// written to a scratch file.

#include "file_text.h"
#include "played.h"
#include "scratch.h"
#include "game/computer.h"
#include "turns.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <cmath>
#include <filesystem>
#include <fstream>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using Catch::Matchers::ContainsSubstring;

namespace
{
	float weightOf(const Computer& computer, Measure measure) { return computer.weights[static_cast<std::size_t>(measure)].value_or(0.0f); }

	// A game (foxfold.xml unless named) with each `from` replaced by its
	// `to`, written beside it; removed when it goes out of scope.
	struct Changed
	{
		std::filesystem::path path{ scratchName("descriptions/computers.xml") };

		explicit Changed(const std::vector<std::pair<std::string, std::string>>& changes, const std::string& game = "foxfold")
		{
			std::ifstream in("descriptions/" + game + ".xml", std::ios::binary);
			std::string text = fileText(in);
			for (const auto& [from, to] : changes)
			{
				const std::size_t at = text.find(from);
				REQUIRE(at != std::string::npos);
				text.replace(at, from.size(), to);
			}
			std::ofstream out(path, std::ios::binary);
			out << text;
		}
		Changed(const Changed&) = delete;
		Changed& operator=(const Changed&) = delete;
		~Changed()
		{
			std::error_code ignored;
			std::filesystem::remove(path, ignored);
		}
	};
}

TEST_CASE("computers: foxfold.xml's fox is read with its measures, depth and manner", "[computers]")
{
	const Game game{ "descriptions/foxfold.xml" };
	const Computer* fox = game.computerNamed(Name::of("fox"));
	REQUIRE(fox);
	CHECK(weightOf(*fox, Measure::pieces) == 1.0f);
	CHECK(weightOf(*fox, Measure::mobility) == 0.1f);
	CHECK_FALSE(fox->weights[static_cast<std::size_t>(Measure::lines)]);
	CHECK(fox->depth == 4);
	CHECK(fox->pause == 0.7f);
	CHECK(fox->pace == 0.15f);
	CHECK(fox->beat == 0.35f);
	CHECK(fox->slip == 0.0f);
	CHECK(game.computerNamed(Name::of("nobody")) == nullptr);
}

TEST_CASE("computers: one written from= another starts as its copy and changes what it writes", "[computers]")
{
	const std::string written = "    <computer name=\"cub\" from=\"fox\">"
		"<strategy><mobility>0</mobility><worth sprite=\"hen\">2</worth></strategy>"
		"<lookahead><depth>2</depth></lookahead>"
		"<manner><slip>0.5</slip></manner>"
		"</computer>\n";
	const Changed changed({ { "  </computers>", written + "  </computers>" } });
	const Game game{ changed.path.string() };
	const Computer* cub = game.computerNamed(Name::of("cub"));
	REQUIRE(cub);
	CHECK(weightOf(*cub, Measure::pieces) == 1.0f);
	CHECK(weightOf(*cub, Measure::mobility) == 0.0f);
	REQUIRE(cub->worths.size() == 1);
	CHECK(cub->worths.front() == std::pair<std::string, float>{ "hen", 2.0f });
	CHECK(cub->depth == 2);
	CHECK(cub->slip == 0.5f);
	CHECK(cub->pause == 0.7f);
	// The one it was made from is as it was.
	const Computer* fox = game.computerNamed(Name::of("fox"));
	REQUIRE(fox);
	CHECK(fox->depth == 4);
	CHECK(fox->worths.empty());
}

TEST_CASE("computers: what each mistake says", "[computers]")
{
	const auto fails = [](const std::vector<std::pair<std::string, std::string>>& changes, const std::string& said)
	{
		const Changed changed(changes);
		CHECK_THROWS_WITH(Game{ changed.path.string() }, ContainsSubstring(said));
	};
	fails({ { "<computer name=\"fox\">", "<computer name=\"fox\" from=\"wolf\">" } }, "names no computer written before it");
	fails({ { "  </computers>", "    <computer name=\"fox\" />\n  </computers>" } }, "two computers are called 'fox'");
	fails({ { "computer=\"fox\"", "computer=\"wolf\"" } }, "names no <computers> > <computer>");
	fails({ { "computer=\"fox\" />", "computer=\"fox\"><depth>2</depth></think>" } }, "no <depth> or <worth> here too");
	fails({ { "<depth>4</depth></lookahead>", "<depth>12</depth></lookahead>" } }, "expected a whole number from 1 to 9");
	fails({ { "<beat>0.35</beat>", "<beat>0.35</beat><slip>2</slip>" } }, "expected a chance from 0 to 1");
}

TEST_CASE("computers: how one looks ahead at a board, read and refused", "[computers]")
{
	const Game reversi{ "descriptions/reversi.xml" };
	const auto named = [&](const char* name) -> const Computer&
	{
		const Computer* computer = reversi.computerNamed(Name::of(name));
		REQUIRE(computer);
		return *computer;
	};
	CHECK(named("alphabeta").lookahead == Lookahead::AlphaBeta);
	CHECK(named("minimax").lookahead == Lookahead::Minimax);
	CHECK(named("minimax").depth == 3);
	CHECK(named("greedy").lookahead == Lookahead::AlphaBeta);
	CHECK(named("greedy").depth == 1);
	CHECK(named("playouts").lookahead == Lookahead::Playouts);
	CHECK(named("playouts").games == 200);

	const auto fails = [](const std::string& lookahead, const std::string& said)
	{
		const Changed changed({ { "<lookahead><depth>4</depth></lookahead>", lookahead } });
		CHECK_THROWS_WITH(Game{ changed.path.string() }, ContainsSubstring(said));
	};
	fails("<lookahead method=\"playouts\"><depth>4</depth></lookahead>", "it takes <games>");
	fails("<lookahead><games>20</games></lookahead>", "only for method=\"playouts\"");
	fails("<lookahead method=\"playouts\"><games>0</games></lookahead>", "validate against the schema");
	fails("<lookahead method=\"minimax\"><seconds>2</seconds></lookahead>", "method= for one at a board");
}

TEST_CASE("computers: every move looked at, or only those that matter, are the same moves played", "[computers][think]")
{
	// The computer against itself from one seed, so that equal moves are drawn alike.
	const auto played = [](const std::string& game, const std::string& method)
	{
		const Changed changed({ { "<lookahead><depth>4</depth></lookahead>", "<lookahead method=\"" + method + "\"><depth>3</depth></lookahead>" } }, game);
		played::Played board(changed.path.string());
		board.game.startRandom(7);
		board.tap(KeyCode::Num0);
		std::string pieces;
		for (int i = 0; i < 30; ++i)
		{
			board.frames(60);
			for (const Object& object : board.game.getCurrentObjects())
			{
				if (!object.exists || !object.onCells) { continue; }
				const auto place = board.game.place(object);
				pieces += object.objClass + ' ' + std::to_string(std::lround(place.column)) + ' ' + std::to_string(std::lround(place.row)) + '\n';
			}
		}
		return pieces;
	};
	for (const std::string game : { "foxfold", "checkers" })
	{
		INFO(game);
		CHECK(played(game, "minimax") == played(game, "alphabeta"));
	}
}

TEST_CASE("computers: a fox that always slips takes a move a step worse than its best", "[computers][think]")
{
	const Changed changed({ { "<beat>0.35</beat>", "<beat>0.35</beat>\n        <slip>1</slip>" } });
	played::Played fold(changed.path.string());
	fold.tap(KeyCode::Num1);
	fold.frames(2);
	const auto hens = [&]
	{
		int count = 0;
		for (const Object& object : fold.game.getCurrentObjects())
		{
			if (object.exists && object.isVisible && object.onCells && object.objClass == "hen") { ++count; }
		}
		return count;
	};
	// A hen beside the fox with the point beyond it empty (as in
	// foxfold.xml's own test, where the fox takes it), points counted from
	// 0, each on tile 2 * point + 1.
	for (const auto& [column, row] : { std::pair{ 3, 2 }, std::pair{ 3, 3 } })
	{
		fold.game.cellMaps().putInCell(fold.get("cursor"), 2 * column + 1, 2 * row + 1);
		fold.frames(1);
		fold.tap(KeyCode::Space);
		fold.frames(1);
	}
	for (int i = 0; i < 1800 && turns::number(fold.game) != 1.0f && fold.state() == "playing"; ++i) { fold.frames(1); }
	REQUIRE(fold.state() == "playing");
	CHECK(turns::number(fold.game) == 1.0f);
	CHECK(hens() == 13);
}

TEST_CASE("computers: volley.xml's levels are computers with <rules>, played where a <think> takes them", "[computers][volley]")
{
	const Game game{ "descriptions/volley.xml" };
	const Computer* easy = game.computerNamed(Name::of("easy"));
	REQUIRE(easy);
	CHECK(easy->rules);
	CHECK(easy->depth == std::nullopt);
	// Unpaced: its keys are held as its rules say.
	CHECK(easy->pauseOr() == 0.0f);
	CHECK(easy->beatOr() == 0.0f);
	const Game foxfold{ "descriptions/foxfold.xml" };
	const Computer* fox = foxfold.computerNamed(Name::of("fox"));
	REQUIRE(fox);
	CHECK_FALSE(fox->rules);
}

TEST_CASE("computers: what a <think> of a computer with <rules> must not say", "[computers]")
{
	const auto fails = [](const std::vector<std::pair<std::string, std::string>>& changes, const std::string& game, const std::string& said)
	{
		const Changed changed(changes, game);
		CHECK_THROWS_WITH(Game{ changed.path.string() }, ContainsSubstring(said));
	};
	fails({ { "<think by=\"computer\" />", "<condition object=\"ball\" variable=\"x\"><above>0</above><think by=\"computer\" button=\"space\" /></condition>" } }, "volley", "no object= or button= here");
	fails({ { "</rules>", "</rules><manner><beat>0.5</beat></manner>" } }, "volley", "have different <manner>s");
	fails({ { "<computer seat=\"2\">", "<computer seat=\"2\"><think computer=\"fox\" />" } }, "foxfold", "one that searches to a <depth> goes in a <condition>");
}

TEST_CASE("computers: a hint names what is in the game", "[computers]")
{
	const auto fails = [](const std::pair<std::string, std::string>& change, const std::string& game, const std::string& said)
	{
		const Changed changed({ change }, game);
		CHECK_THROWS_WITH(Game{ changed.path.string() }, ContainsSubstring(said));
	};
	fails({ "class=\"nests\"", "class=\"nest\"" }, "lilyrun", "class=\"nest\" names nothing in the game");
	fails({ "class=\"nests\"", "class=\"nests\" object=\"duckling\"" }, "lilyrun", "by object= or by class=, one of them");
	fails({ "hedgehog1.y\"", "hedgehog3.y\"" }, "hedgehop", "variable=\"hedgehog3.y\" names no number of the game");
}

TEST_CASE("computers: card players name computers: hearts.xml's sheds tricks, spades.xml's takes them", "[computers][cards]")
{
	const Game hearts{ "descriptions/hearts.xml" };
	const Computer* shedder = hearts.computerNamed(Name::of("shedder"));
	REQUIRE(shedder);
	CHECK(weightOf(*shedder, Measure::tricks) == -1.0f);
	CHECK(shedder->pause == 0.5f);
	CHECK(shedder->beat == 0.5f);
	const Game spades{ "descriptions/spades.xml" };
	const Computer* taker = spades.computerNamed(Name::of("taker"));
	REQUIRE(taker);
	CHECK(weightOf(*taker, Measure::tricks) == 1.0f);
}

TEST_CASE("computers: <think by> plays the computer an object's look names", "[computers]")
{
	const auto fails = [](const std::pair<std::string, std::string>& change, const std::string& game, const std::string& said)
	{
		const Changed changed({ change }, game);
		CHECK_THROWS_WITH(Game{ changed.path.string() }, ContainsSubstring(said));
	};
	fails({ "<think by=\"computer\" />", "<think by=\"computer\" computer=\"easy\" />" }, "volley", "no computer= beside it");
	fails({ "<think by=\"computer\" />", "<think by=\"ball\" />" }, "volley", "'ball' has no look named for a computer");
	fails({ "by=\"options\"", "by=\"match\"" }, "tictactoe", "'match' has no look named for a computer");
}
