// test_search.cpp
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026
//
// The ways a hunter's <search /> can be made (play/search.h): all of them take
// the same step, and differ in how much of the maze they look at.

#include "engine/unseen.h"
#include "engine/work.h"
#include "game/game.h"
#include "game/random.h"
#include "play/search.h"
#include "played.h"
#include "scratch.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <cstddef>
#include <optional>
#include <random>
#include <sstream>
#include <string>
#include <utility>
#include <vector>

using namespace xge;

namespace
{
	constexpr WaySearch kEvery[]{ WaySearch::Breadth, WaySearch::Dijkstra, WaySearch::AStar, WaySearch::Shared };

	// # is a wall, ~ is slow, and v lets nothing out but downward.
	struct Drawn : Ground
	{
		explicit Drawn(std::vector<std::string> lines) : Ground(static_cast<int>(lines.front().size()), static_cast<int>(lines.size())), drawn(std::move(lines)) {}

		char at(Tile tile) const { return drawn[static_cast<std::size_t>(tile.row)][static_cast<std::size_t>(tile.column)]; }
		bool leads(Tile from, Direction way) const override { return at(from) != '#' && (at(from) != 'v' || way == Direction::Down); }
		int halfCost(Tile tile) const override { return at(tile) == '~' ? usualHalf * 4 : usualHalf; }
		unsigned char looks(Tile tile) const override { return static_cast<unsigned char>(at(tile)); }

		std::vector<std::string> drawn;
	};

	std::vector<Direction> waysFrom(const Ground& ground, Tile here)
	{
		std::vector<Direction> open;
		for (const Direction way : kWays)
		{
			const Tile next = here.next(way);
			if (ground.holds(next) && static_cast<const Drawn&>(ground).at(next) != '#' && ground.leads(here, way)) { open.push_back(way); }
		}
		return open;
	}

	struct Looked
	{
		std::optional<Direction> way;
		unsigned long long tiles{};
	};

	Looked look(Searcher& searcher, WaySearch by, const Ground& ground, Tile here, Tile there)
	{
		Looked result;
		Work work;
		work.each = [&](const Work::Frame& frame) { result.tiles = frame.deeds[static_cast<std::size_t>(Deed::Tiles)]; };
		{
			const Measuring measuring(&work, Stage::Rest);
			result.way = searcher.firstStep(by, ground, here, there, waysFrom(ground, here));
		}
		work.endFrame();
		return result;
	}
}

TEST_CASE("the fewest steps from every tile to one, round walls, and none where there is no way", "[search][maze]")
{
	const std::vector<std::string> maze{
		"#####",
		"#.#.#",
		"#.#.#",
		"#...#",
		"###.#" };
	Searcher searcher;
	const std::vector<int> steps = searcher.distances(Drawn(maze), { 1, 1 });
	const auto at = [&](int column, int row) { return steps[static_cast<std::size_t>(row * 5 + column)]; };
	CHECK(at(1, 1) == 0);
	CHECK(at(1, 3) == 2);
	CHECK(at(3, 1) == 6); // round the wall between, not through it
	CHECK(at(3, 4) == 5);
	CHECK(at(0, 0) == -1); // a wall
	CHECK(at(2, 1) == -1);

	std::vector<std::string> shut = maze;
	shut[2] = "###.#";
	CHECK(searcher.distances(Drawn(shut), { 1, 1 })[3 * 5 + 1] == -1);
	for (const WaySearch by : kEvery)
	{
		CHECK_FALSE(searcher.firstStep(by, Drawn(shut), { 1, 3 }, { 1, 1 }, { Direction::Right }));
	}
}

TEST_CASE("every search takes the same first step, in any maze", "[search][maze]")
{
	std::mt19937 draws(7);
	const auto below = [&](int many) { return static_cast<int>(draws() % static_cast<unsigned int>(many)); };
	Searcher searcher;
	int found = 0;
	unsigned long long breadth = 0;
	unsigned long long toward = 0;
	for (int maze = 0; maze < 200; ++maze)
	{
		std::vector<std::string> lines(static_cast<std::size_t>(5 + below(12)), std::string(static_cast<std::size_t>(5 + below(20)), '.'));
		const int walls = below(45);
		for (std::string& line : lines)
		{
			for (char& tile : line)
			{
				const int drawn = below(100);
				tile = drawn < walls ? '#' : drawn > 95 ? 'v' : '.';
			}
		}
		const Drawn ground(lines);
		for (int each = 0; each < 20; ++each)
		{
			const Tile here{ below(ground.columns), below(ground.rows) };
			const Tile there{ below(ground.columns), below(ground.rows) };
			const Looked usual = look(searcher, WaySearch::Breadth, ground, here, there);
			if (usual.way) { ++found; }
			for (const WaySearch by : kEvery)
			{
				const Looked other = look(searcher, by, ground, here, there);
				INFO("maze " << maze << ", way " << each << ", search " << static_cast<int>(by));
				REQUIRE(other.way == usual.way);
				if (by == WaySearch::AStar) { toward += other.tiles; }
			}
			breadth += usual.tiles;
		}
	}
	CHECK(found > 1000);
	CHECK(toward < breadth);
}

TEST_CASE("by what the steps cost, a hunter goes round slow ground when that is quicker", "[search][maze]")
{
	const std::vector<std::string> maze{
		".....",
		".###.",
		".~~~.",
		".###.",
		"....." };
	Searcher searcher;
	const Drawn ground(maze);
	const std::vector<Direction> choices = waysFrom(ground, { 0, 2 });
	CHECK(searcher.firstStep(WaySearch::Breadth, ground, { 0, 2 }, { 4, 2 }, choices) == Direction::Right);
	CHECK(searcher.firstStep(WaySearch::AStar, ground, { 0, 2 }, { 4, 2 }, choices) == Direction::Right);
	CHECK(searcher.firstStep(WaySearch::Dijkstra, ground, { 0, 2 }, { 4, 2 }, choices) == Direction::Up);
}

TEST_CASE("a shared map is made once for all who hunt the same, and again once a wall is gone", "[search][maze]")
{
	const Drawn ground({ "......", ".####.", "......" });
	Searcher searcher;
	CHECK(look(searcher, WaySearch::Shared, ground, { 0, 0 }, { 5, 2 }).tiles > 0);
	CHECK(look(searcher, WaySearch::Shared, ground, { 3, 0 }, { 5, 2 }).tiles == 0);
	CHECK(look(searcher, WaySearch::Shared, ground, { 3, 0 }, { 4, 2 }).tiles > 0);
	CHECK(look(searcher, WaySearch::Shared, ground, { 3, 0 }, { 5, 2 }).way == Direction::Right);

	const Drawn dug({ "......", ".#.##.", "......" });
	const Looked through = look(searcher, WaySearch::Shared, dug, { 2, 0 }, { 2, 2 });
	CHECK(through.tiles > 0);
	CHECK(through.way == Direction::Down);
}

TEST_CASE("the shipped games that search a maze play the same by every search", "[search][maze]")
{
	const auto playedOut = [](const std::string& name, WaySearch by)
	{
		fixRandomSeed(3);
		Unseen play("descriptions/" + name + ".xml");
		play.game().searchBy(by);
		play.engine().handleKeyPressed(KeyCode::Num1);
		constexpr KeyCode keys[]{ KeyCode::D, KeyCode::S, KeyCode::A, KeyCode::W };
		unsigned long long tiles = 0;
		Work work;
		work.each = [&](const Work::Frame& frame) { tiles += frame.deeds[static_cast<std::size_t>(Deed::Tiles)]; };
		play.engine().measure(&work);
		for (std::size_t frame = 0; frame < 1200; ++frame)
		{
			if (frame % 40 == 0) { play.engine().handleKeyPressed(keys[frame / 40 % 4]); }
			if (frame % 40 == 39) { play.engine().handleKeyReleased(keys[frame / 40 % 4]); }
			play.step(kSixtieth);
		}
		play.engine().measure(nullptr);
		std::ostringstream state;
		play.game().describe(state, 1200, 20.0);
		fixRandomSeed(std::nullopt);
		return std::pair{ state.str(), tiles };
	};
	for (const std::string name : { "crumbs", "darkmanor", "wicket", "sapper", "burrow", "shortorder" })
	{
		DYNAMIC_SECTION(name)
		{
			const auto [usual, looked] = playedOut(name, WaySearch::Breadth);
			for (const WaySearch by : kEvery)
			{
				INFO("search " << static_cast<int>(by));
				const auto [played, tiles] = playedOut(name, by);
				CHECK((played == usual));
				CHECK((looked == 0 || tiles > 0));
				INFO(tiles << " tiles");
			}
			CHECK((looked > 0 || name == "crumbs"));
		}
	}
}

TEST_CASE("each <search> picks its own method, and the program can pick one for all", "[search][maze]")
{
	// Two hunters of one prey in one open room, asked for the tiles they looked at.
	const auto looked = [](const std::string& first, const std::string& second, std::optional<WaySearch> given)
	{
		const auto hunter = [](const std::string& name, const std::string& letter, const std::string& search)
		{
			return "<object name=\"" + name + "\" char=\"" + letter + "\"><sprite><rectangle><width>10</width><height>10</height></rectangle></sprite>"
				"<maze map=\"room\"><wall class=\"wall\" /></maze><actions><action name=\"go\"><hunt object=\"prey\">60" + search + "</hunt></action></actions></object>";
		};
		std::string rows = "<row>A............B</row>";
		for (int row = 0; row < 10; ++row) { rows += "<row>..............</row>"; }
		rows += "<row>.......P......</row>";
		const played::Scratch file("<map name=\"room\"><tile><width>20</width><height>20</height></tile><position><x>0</x><y>0</y></position>" + rows +
			"<object name=\"prey\" char=\"P\"><sprite><rectangle><width>10</width><height>10</height></rectangle></sprite></object>" +
			hunter("one", "A", first) + hunter("two", "B", second) + "</map>",
			"<trigger object=\"one\" action=\"go\" /><trigger object=\"two\" action=\"go\" />");
		played::Played play(file.path);
		play.game.searchBy(given);
		unsigned long long tiles = 0;
		Work work;
		work.each = [&](const Work::Frame& frame) { tiles += frame.deeds[static_cast<std::size_t>(Deed::Tiles)]; };
		play.engine.measure(&work);
		play.tap(KeyCode::Space);
		play.frames(30);
		play.engine.measure(nullptr);
		return tiles;
	};
	const std::string breadth = "<search />";
	const std::string toward = "<search method=\"astar\" />";
	const unsigned long long both = looked(breadth, breadth, std::nullopt);
	const unsigned long long one = looked(breadth, toward, std::nullopt);
	const unsigned long long none = looked(toward, toward, std::nullopt);
	CHECK(none < one);
	CHECK(one < both);
	CHECK(looked(breadth, breadth, WaySearch::AStar) == none);
	CHECK(looked(toward, toward, WaySearch::Breadth) == both);
}
