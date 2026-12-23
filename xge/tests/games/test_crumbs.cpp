// test_crumbs.cpp
// XML Game Engine
// author: beefviper
// date: Oct 15, 2026
//
// Catch2 tests for games/descriptions/crumbs.xml, played frame by frame by a
// real xge::Game with no window, and for what it is the first game with: a
// <map> of characters that places the cupboards, crumbs, the mouse and the
// cats; a bitmap's <color char>; objects that walk the map (<maze>) by
// <go>, <hunt> and <wander>; timers that follow a look; <become from> and
// <trigger from>; and a maze's <slow>. Its maze is its own, 28 tiles by 31.
//
// Window::init() normally measures each object's size once a backend exists;
// measure() gives every shape the size its sprite implies instead.

#include "scratch.h"
#include "play/executor.h"
#include "engine/folder.h"
#include "game/game.h"
#include "xml/document.h"
#include "load/xsd.h"
#include "picture/bitmap.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <cmath>
#include <filesystem>
#include <fstream>
#include <stdexcept>
#include <string>
#include <vector>

using namespace xge;
using Catch::Approx;
using Catch::Matchers::ContainsSubstring;

namespace
{
	constexpr float kTile = 16.0f;
	constexpr float kTop = 48.0f;

	void measure(Game& game)
	{
		for (auto& object : game.getCurrentObjects())
		{
			object.size = measureShapeSize(object.drawn.picture);
		}
	}

	// The middle of a tile of the maze, column and row from 0.
	Vector2f tile(int column, int row)
	{
		return { (static_cast<float>(column) + 0.5f) * kTile, kTop + (static_cast<float>(row) + 0.5f) * kTile };
	}

	// Where the mouse starts: between the middles of columns 13 and 14.
	Vector2f start() { return { (tile(13, 23).x + tile(14, 23).x) * 0.5f, tile(13, 23).y }; }

	Vector2f middleOf(const Object& object) { return object.position + object.size * 0.5f; }

	struct CrumbsPlay
	{
		Game game{ "descriptions/crumbs.xml" };
		CommandExecutor executor{ game };

		CrumbsPlay()
		{
			measure(game);
			game.setCurrentState(0);
			game.pushState("playing");
		}

		Object& mouse() { return game.object("playing.mouse"); }
		float status(const char* variable) { return game.object("playing.status").variable.at(variable); }
		Object& cat(const std::string& name) { return game.object("playing.maze." + name + ".1"); }
		std::string state() { return game.getCurrentState().name; }

		void frames(int count)
		{
			for (int i = 0; i < count; ++i) { game.updateObjects(xge::kSixtieth); }
		}

		// The mouse, out of the maze's hands, runs into `other` from its left:
		// touching happens on the move. Both touch with their hitbox if they
		// have one.
		void touch(const Object& other)
		{
			const auto box = [](const Object& object, Vector2f& middle, float& half)
			{
				const bool own = !object.hitboxes().empty();
				const Vector2f size = own ? object.hitboxes()[0].size : object.size;
				middle = object.position + (own ? object.hitboxes()[0].offset : Vector2f{}) + size * 0.5f;
				half = size.x * 0.5f;
			};
			Object& p = mouse();
			Vector2f mine{};
			Vector2f theirs{};
			float myHalf = 0.0f;
			float theirHalf = 0.0f;
			box(p, mine, myHalf);
			box(other, theirs, theirHalf);
			if (Maze* maze = game.mazeOf(p)) { maze->walk = {}; }
			p.position += theirs - mine - Vector2f{ myHalf + theirHalf + 1.0f, 0.0f };
			p.velocity = { 180.0f, 0.0f };
			frames(1);
			p.velocity = {};
			p.position = { 2000.0f, 2000.0f };
		}

		void press(const char* action) { executor.executeInput(Command{ CmdTriggerAction{ "playing.mouse", action } }, true); }

		// Every cat but `keep` out of play, so that a test of one is not
		// caught by another.
		void onlyCat(const std::string& keep)
		{
			for (const char* name : { "ginger", "smoke", "patch", "socks" })
			{
				if (name != keep) { cat(name).isVisible = false; }
			}
		}

		int count(const std::string& group)
		{
			int found = 0;
			for (auto& object : game.getCurrentObjects())
			{
				if (object.inGroup(group) && object.isVisible) { ++found; }
			}
			return found;
		}
	};

	// Where a maze walker is headed now (its maze part's walk).
	Walk& walkOf(CrumbsPlay& play, const Object& walker)
	{
		Maze* maze = play.game.mazeOf(walker);
		if (!maze) { throw std::logic_error("'" + walker.name.str() + "' walks no maze"); }
		return maze->walk;
	}

	std::string loadError(const std::string& xml)
	{
		const std::filesystem::path path = scratchName("descriptions/crumbs_scratch.xml");
		{
			std::ofstream out(path);
			out << xml;
		}
		std::string error;
		try
		{
			Game game(path.string());
		}
		catch (const std::exception& thrown)
		{
			error = thrown.what();
		}
		std::error_code ignored;
		std::filesystem::remove(path, ignored);
		return error;
	}

	// A small game around a <map>, with `objects` in place of OBJECTS.
	std::string mapGame(const std::string& objects)
	{
		return R"(<game>
  <window name="t"><width>200</width><height>200</height><background>black</background><framerate>60</framerate></window>
  <variables><variable name="tile">10</variable></variables>
  <states>
    <state name="playing">
      <objects>
)" + objects + R"(
      </objects>
      <inputs><input button="space"><pop /></input></inputs>
    </state>
  </states>
</game>)";
	}

	const std::string kWallSprite = "<sprite><rectangle><width>10</width><height>10</height><color>blue</color></rectangle></sprite>";
	const std::string kDotSprite = "<sprite><rectangle><width>2</width><height>2</height><color>white</color></rectangle></sprite>";
}

TEST_CASE("crumbs: the map puts every piece on its tile", "[crumbs][map]")
{
	CrumbsPlay maze;

	// The mouse's '@' is on columns 13 and 14 of row 23, and it starts
	// between them.
	CHECK(middleOf(maze.mouse()).x == Approx(start().x));
	CHECK(middleOf(maze.mouse()).y == Approx(tile(14, 23).y));
	CHECK(maze.mouse().inGroup("playing.maze"));

	// Its maze: 280 crumbs and four wedges of cheese, one group of food.
	CHECK(maze.count("playing.crumbs") == 280);
	CHECK(maze.count("playing.cheese") == 4);
	CHECK(maze.count("playing.food") == 284);
	CHECK(maze.count("playing.walls") == 450);
	CHECK(middleOf(maze.game.object("playing.maze.cheese.1")).x == Approx(tile(1, 3).x));
	CHECK(middleOf(maze.game.object("playing.maze.cheese.1")).y == Approx(tile(1, 3).y));
	CHECK(middleOf(maze.game.object("playing.maze.flap.1")).x == Approx(tile(13, 12).x));
	CHECK(maze.game.object("playing.maze.flap.1").inGroup("playing.walls"));
	CHECK(maze.game.object("playing.maze.flap.1").objClass == "door");

	// The cats: Ginger above the flap, the others in the basket.
	CHECK(middleOf(maze.cat("ginger")).x == Approx(tile(14, 11).x));
	CHECK(middleOf(maze.cat("patch")).x == Approx(tile(12, 14).x));
	CHECK(middleOf(maze.cat("socks")).x == Approx(tile(16, 14).x));
	CHECK(maze.cat("socks").inGroup("playing.cats"));
	CHECK(maze.cat("ginger").lookName() == "normal");

	// A cupboard fills its tile.
	const Object& corner = maze.game.object("playing.maze.cupboards.1");
	CHECK(corner.size.x == Approx(kTile));
	CHECK(corner.size.y == Approx(kTile));
}

TEST_CASE("crumbs: the mouse goes the way pressed, turns at a gap and stops at a wall", "[crumbs][maze]")
{
	CrumbsPlay maze;
	maze.onlyCat("");

	// Nothing until a key (GET READY sets it off, and this starts after
	// it): then left along row 23 at its speed, in the lane.
	maze.frames(5);
	CHECK(middleOf(maze.mouse()).x == Approx(start().x));
	maze.press("left");
	maze.frames(10);
	CHECK(middleOf(maze.mouse()).x == Approx(start().x - 20.0f));
	CHECK(middleOf(maze.mouse()).y == Approx(tile(14, 23).y));
	CHECK(maze.mouse().facing == Direction::Left);
	CHECK(maze.mouse().heading == Approx(270.0f));

	// Row 23 is open from column 6 to 21: it stops in the middle of column 6.
	maze.frames(60);
	CHECK(middleOf(maze.mouse()).x == Approx(tile(6, 23).x));
	CHECK(maze.mouse().velocity.x == 0.0f);

	// Up is wished before the gap: column 6 is open above, so it goes up there.
	maze.press("right");
	maze.press("up");
	maze.frames(30);
	CHECK(middleOf(maze.mouse()).x == Approx(tile(6, 23).x));
	CHECK(middleOf(maze.mouse()).y < tile(6, 23).y);
	CHECK(maze.mouse().facing == Direction::Up);

	// Straight back at once.
	const float y = middleOf(maze.mouse()).y;
	maze.press("down");
	maze.frames(1);
	CHECK(middleOf(maze.mouse()).y == Approx(y + 2.0f));
}

TEST_CASE("crumbs: a press for a way that is not open waits for the first gap", "[crumbs][maze]")
{
	CrumbsPlay maze;
	maze.onlyCat("");

	// Going right along row 23 with down wished: the first gap below is
	// column 18 (columns 15 to 17 have walls under them), 72 pixels on.
	maze.press("right");
	maze.frames(2);
	maze.press("down");
	maze.frames(24);
	CHECK(middleOf(maze.mouse()).x == Approx(start().x + 52.0f));
	CHECK(middleOf(maze.mouse()).y == Approx(tile(14, 23).y));
	maze.frames(20);
	CHECK(middleOf(maze.mouse()).x == Approx(tile(18, 23).x));
	CHECK(middleOf(maze.mouse()).y > tile(18, 23).y);
	CHECK(maze.mouse().facing == Direction::Down);
}

TEST_CASE("crumbs: crumbs are eaten as it goes", "[crumbs]")
{
	CrumbsPlay maze;
	maze.onlyCat("");
	maze.press("left");
	maze.frames(70);
	// Columns 12 to 6 of row 23: seven crumbs (column 13 has none).
	CHECK(maze.count("playing.crumbs") == 273);
	CHECK(maze.status("score") == 70.0f);
}

TEST_CASE("crumbs: the tunnel runs off the map and round", "[crumbs][maze]")
{
	CrumbsPlay maze;
	maze.onlyCat("");
	Object& mouse = maze.mouse();
	mouse.position = tile(6, 14) - mouse.size * 0.5f;
	maze.press("left");
	maze.frames(70);
	// Off the map it goes straight on, and wraps round to the right side.
	CHECK(middleOf(mouse).y == Approx(tile(6, 14).y));
	CHECK(middleOf(mouse).x > tile(21, 14).x);
	maze.frames(30);
	CHECK(middleOf(mouse).x == Approx(tile(24, 14).x).margin(30.0f));
	CHECK(mouse.facing == Direction::Left);
}

TEST_CASE("crumbs: Ginger scatters to its corner, then hunts the mouse through the maze", "[crumbs][hunt]")
{
	CrumbsPlay maze;
	maze.onlyCat("ginger");
	Object& ginger = maze.cat("ginger");

	// It sets off at once, for the top right corner, and never steps onto a wall.
	maze.frames(1);
	CHECK(walkOf(maze, ginger).mode == Walk::Mode::Hunt);
	CHECK(walkOf(maze, ginger).hunt.target == "playing.topright");
	bool chased = false;
	for (int i = 0; i < 1500 && maze.state() == "playing"; ++i)
	{
		maze.frames(1);
		chased = chased || walkOf(maze, ginger).hunt.target == "playing.mouse";
		const Vector2f middle = middleOf(ginger);
		const int column = static_cast<int>(middle.x / kTile);
		const int row = static_cast<int>((middle.y - kTop) / kTile);
		for (auto& wall : maze.game.getCurrentObjects())
		{
			if (wall.objClass == "wall" && maze.game.mapOf(wall).column == column && maze.game.mapOf(wall).row == row)
			{
				FAIL("Ginger is on a wall at column " << column << ", row " << row);
			}
		}
	}

	// After seven seconds it chases, and catches the mouse: everything stops
	// while the mouse spins, out of play; then a life is lost, and GET READY over
	// everyone back where they started.
	CHECK(chased);
	CHECK(maze.state() == "dying");
	CHECK_FALSE(maze.game.object("mouse").isVisible);
	maze.frames(110);
	CHECK(maze.status("lives") == 2.0f);
	CHECK(maze.state() == "caught");
	CHECK(middleOf(ginger).x == Approx(tile(14, 11).x));
	maze.frames(130);
	CHECK(maze.state() == "playing");
}

TEST_CASE("crumbs: the cats in the basket come out one by one", "[crumbs][hunt]")
{
	CrumbsPlay maze;
	maze.onlyCat("smoke");
	maze.cat("patch").isVisible = true;
	Object& smoke = maze.cat("smoke");
	Object& patch = maze.cat("patch");
	const float door = tile(13, 12).y;
	maze.frames(30);
	CHECK(middleOf(smoke).y > door);
	maze.frames(40);
	CHECK(maze.game.isFollowing(smoke));
	for (int i = 0; i < 200 && maze.game.isFollowing(smoke); ++i) { maze.frames(1); }
	CHECK_FALSE(maze.game.isFollowing(smoke));
	CHECK(middleOf(smoke).y == Approx(tile(14, 11).y));
	CHECK(middleOf(patch).y > door);
}

TEST_CASE("crumbs: the cats scatter and chase in waves, turning round at each change", "[.long][crumbs][hunt]")
{
	CrumbsPlay maze;
	maze.onlyCat("ginger");
	Object& ginger = maze.cat("ginger");
	Object& mode = maze.game.object("playing.mode");
	maze.mouse().position = { 2000.0f, 2000.0f };
	maze.frames(2);
	REQUIRE(mode.lookName() == "scatter");
	CHECK(walkOf(maze, ginger).hunt.target == "playing.topright");

	// Seven seconds of scatter, twenty of chase, and it turns round at each.
	maze.frames(7 * 60 - 4);
	const Vector2f before = ginger.velocity;
	maze.frames(4);
	CHECK(mode.lookName() == "chase");
	CHECK(walkOf(maze, ginger).hunt.target == "playing.mouse");
	CHECK(ginger.velocity.x * before.x + ginger.velocity.y * before.y <= 0.0f);
	maze.frames(20 * 60);
	CHECK(mode.lookName() == "scatter");
	CHECK(walkOf(maze, ginger).hunt.target == "playing.topright");

	// The last two scatters are five seconds; after the fourth chase is for good.
	maze.frames(7 * 60 + 20 * 60);
	CHECK(mode.lookName() == "scatter");
	maze.frames(5 * 60 + 2);
	CHECK(mode.lookName() == "chase");
	maze.frames(20 * 60 + 5 * 60 + 2);
	CHECK(mode.lookName() == "chase");
	maze.frames(60 * 60);
	CHECK(mode.lookName() == "chase");
	CHECK(walkOf(maze, ginger).hunt.target == "playing.mouse");
}

TEST_CASE("crumbs: a scared cat keeps wandering through a change of mode, and takes up the mode after", "[crumbs][hunt]")
{
	CrumbsPlay maze;
	maze.onlyCat("ginger");
	Object& ginger = maze.cat("ginger");
	maze.mouse().position = { 2000.0f, 2000.0f };
	maze.game.setVariable("playing.status", "fright", 30.0f);
	maze.frames(2);
	maze.game.become(ginger.name, "scared");
	maze.frames(7 * 60);
	CHECK(maze.game.object("playing.mode").lookName() == "chase");
	CHECK(ginger.lookName() == "scared");
	CHECK(walkOf(maze, ginger).mode == Walk::Mode::Wander);
	maze.game.become(ginger.name, "normal");
	maze.frames(2);
	CHECK(walkOf(maze, ginger).mode == Walk::Mode::Hunt);
	CHECK(walkOf(maze, ginger).hunt.target == "playing.mouse");
}

TEST_CASE("crumbs: Patch comes out after thirty crumbs and Socks after sixty more; four idle seconds count as thirty", "[crumbs][hunt]")
{
	CrumbsPlay maze;
	maze.onlyCat("smoke");
	Object& patch = maze.cat("patch");
	Object& socks = maze.cat("socks");
	patch.isVisible = true;
	socks.isVisible = true;
	maze.mouse().position = { 2000.0f, 2000.0f };
	maze.frames(2);
	CHECK_FALSE(maze.game.isFollowing(patch));

	maze.game.setVariable("playing.status", "eaten", 29.0f);
	maze.frames(1);
	CHECK_FALSE(maze.game.isFollowing(patch));
	maze.game.setVariable("playing.status", "eaten", 30.0f);
	maze.frames(1);
	CHECK(maze.game.isFollowing(patch));
	CHECK_FALSE(maze.game.isFollowing(socks));
	maze.game.setVariable("playing.status", "eaten", 89.0f);
	maze.frames(1);
	CHECK_FALSE(maze.game.isFollowing(socks));
	maze.game.setVariable("playing.status", "eaten", 90.0f);
	maze.frames(1);
	CHECK(maze.game.isFollowing(socks));
	CHECK(maze.status("released") == 3.0f);

	// With no crumb eaten for four seconds, thirty are counted.
	CrumbsPlay idle;
	idle.mouse().position = { 2000.0f, 2000.0f };
	idle.onlyCat("patch");
	idle.frames(4 * 60 - 10);
	CHECK(idle.status("eaten") == 0.0f);
	CHECK_FALSE(idle.game.isFollowing(idle.cat("patch")));
	idle.frames(12);
	CHECK(idle.status("eaten") == 30.0f);
	CHECK(idle.game.isFollowing(idle.cat("patch")));
}

TEST_CASE("crumbs: a cat goes at half speed in the tunnel", "[crumbs][hunt]")
{
	CrumbsPlay maze;
	maze.onlyCat("ginger");
	Object& ginger = maze.cat("ginger");
	maze.mouse().position = { 2000.0f, 2000.0f };
	maze.frames(2);
	const float pace = maze.status("pace");
	CHECK(std::abs(ginger.velocity.x) + std::abs(ginger.velocity.y) == Approx(pace));

	// Set in the middle of the left tunnel, going left.
	ginger.position = tile(3, 14) - ginger.size * 0.5f;
	ginger.velocity = { -pace, 0.0f };
	walkOf(maze, ginger).going = Direction::Left;
	maze.frames(2);
	CHECK(ginger.velocity.x == Approx(-pace * 0.5f));
	CHECK(ginger.velocity.y == Approx(0.0f));
}

TEST_CASE("crumbs: cheese scares the cats, and a scared cat is chased off", "[crumbs][looks]")
{
	CrumbsPlay maze;
	maze.onlyCat("ginger");
	Object& ginger = maze.cat("ginger");

	maze.frames(10);
	CHECK(walkOf(maze, ginger).mode == Walk::Mode::Hunt);
	Object& cheese = maze.game.object("playing.maze.cheese.3");
	maze.touch(cheese);
	CHECK_FALSE(cheese.isVisible);
	CHECK(ginger.lookName() == "scared");
	maze.frames(1);
	CHECK(ginger.lookName() == "scared");
	CHECK(walkOf(maze, ginger).mode == Walk::Mode::Wander);
	CHECK(walkOf(maze, ginger).speed == Approx(60.0f));

	// The eyes of one not scared stay eyes (<become from>), and a second
	// wedge starts the fright over (the timer follows the look).
	Object& socks = maze.cat("socks");
	maze.frames(300);
	CHECK(ginger.lookName() == "scared");
	maze.game.showLook(socks, "eyes");
	maze.touch(maze.game.object("playing.maze.cheese.4"));
	CHECK(socks.lookName() == "eyes");
	maze.frames(200);
	CHECK(ginger.lookName() == "scared");
	maze.frames(200);
	CHECK(ginger.lookName() == "normal");
	maze.frames(1);
	CHECK(walkOf(maze, ginger).mode == Walk::Mode::Hunt);

	// Scared and touched: two hundred points, and its eyes head home
	// through the flap, where it is a cat again and comes back out.
	maze.executor.executeInput(Command{ CmdBecome{ "scared", "playing.cats", "normal", {} } }, true);
	maze.frames(1);
	const float before = maze.status("score");
	const int crumbs = maze.count("playing.crumbs");
	const int wedges = maze.count("playing.cheese");
	maze.touch(ginger);
	// Where the cat wandered to, the mouse may eat a crumb or cheese on the
	// way: the cat is 200 on top of what those are worth.
	const float eaten = 10.0f * float(crumbs - maze.count("playing.crumbs")) + 50.0f * float(wedges - maze.count("playing.cheese"));
	CHECK(maze.status("score") - before == 200.0f + eaten);
	CHECK(maze.status("worth") == 400.0f);
	CHECK(ginger.lookName() == "eyes");
	CHECK(maze.status("lives") == 3.0f);
	bool home = false;
	for (int i = 0; i < 900 && !home; ++i)
	{
		maze.frames(1);
		home = ginger.lookName() == "normal";
	}
	CHECK(home);
	CHECK(maze.game.isFollowing(ginger));
	maze.frames(50);
	CHECK_FALSE(maze.game.isFollowing(ginger));
	CHECK(middleOf(ginger).y == Approx(tile(14, 11).y));
	CHECK(walkOf(maze, ginger).mode == Walk::Mode::Hunt);
}

TEST_CASE("crumbs: each cat chased off on one wedge of cheese is worth twice the one before", "[crumbs][looks]")
{
	CrumbsPlay maze;
	maze.touch(maze.game.object("playing.maze.cheese.1"));
	maze.frames(1);
	const float before = maze.status("score");
	maze.touch(maze.cat("smoke"));
	maze.touch(maze.cat("patch"));
	maze.touch(maze.cat("socks"));
	CHECK(maze.status("score") - before == 200.0f + 400.0f + 800.0f);
	CHECK(maze.status("worth") == 1600.0f);

	// The next wedge starts again at 200.
	maze.touch(maze.game.object("playing.maze.cheese.2"));
	CHECK(maze.status("worth") == 200.0f);
}

TEST_CASE("crumbs: the cookie shows after 80 crumbs, for a while, and scores 100", "[crumbs][looks]")
{
	CrumbsPlay maze;
	maze.onlyCat("");
	Object& treat = maze.game.object("playing.treat");
	CHECK(treat.lookName() == "none");

	int eaten = 0;
	for (auto& object : maze.game.getCurrentObjects())
	{
		if (object.inGroup("playing.crumbs") && eaten < 80)
		{
			object.isVisible = false;
			++eaten;
		}
	}
	maze.frames(1);
	CHECK(treat.lookName() == "cookie");
	maze.frames(5);
	CHECK(treat.lookName() == "cookie"); // shown once, not over and over

	const float before = maze.status("score");
	maze.touch(treat);
	CHECK(maze.status("score") - before == 100.0f);
	CHECK(treat.lookName() == "none");

	// After 170, again, gone by itself in nine and a half seconds.
	for (auto& object : maze.game.getCurrentObjects())
	{
		if (object.inGroup("playing.crumbs") && object.isVisible && eaten < 190)
		{
			object.isVisible = false;
			++eaten;
		}
	}
	maze.frames(1);
	CHECK(treat.lookName() == "cookie");
	maze.frames(580);
	CHECK(treat.lookName() == "none");
}

TEST_CASE("crumbs: later rounds bring a muffin, a pie and then a cake, each worth more", "[crumbs][looks]")
{
	const auto shownIn = [](float round, const std::string& look, float worth)
	{
		CrumbsPlay maze;
		maze.onlyCat("");
		maze.game.object("playing.status").variable["round"] = round;
		Object& treat = maze.game.object("playing.treat");
		int eaten = 0;
		for (auto& object : maze.game.getCurrentObjects())
		{
			if (object.inGroup("playing.crumbs") && eaten < 80)
			{
				object.isVisible = false;
				++eaten;
			}
		}
		maze.frames(1);
		INFO("round " << round);
		CHECK(treat.lookName() == look);
		const float before = maze.status("score");
		maze.touch(treat);
		CHECK(maze.status("score") - before == worth);
		CHECK(treat.lookName() == "none");
	};
	shownIn(2.0f, "muffin", 300.0f);
	shownIn(3.0f, "pie", 500.0f);
	shownIn(4.0f, "cake", 700.0f);
	shownIn(9.0f, "cake", 700.0f);
}

TEST_CASE("crumbs: caught three times is game over; a cleared maze is the next round", "[crumbs]")
{
	SECTION("caught")
	{
		CrumbsPlay maze;
		maze.onlyCat("ginger");
		for (int i = 0; i < 3; ++i)
		{
			REQUIRE(maze.state() == "playing");
			maze.touch(maze.cat("ginger"));
			maze.frames(240);
		}
		CHECK(maze.status("lives") == 0.0f);
		CHECK(maze.state() == "over");
	}
	SECTION("cleared")
	{
		CrumbsPlay maze;
		maze.press("left");
		maze.frames(20);
		for (auto& object : maze.game.getCurrentObjects())
		{
			if (object.objClass == "food") { object.isVisible = false; }
		}
		maze.frames(1);
		CHECK(maze.state() == "caught");
		CHECK(maze.count("playing.food") == 284);
		CHECK(middleOf(maze.mouse()).x == Approx(start().x));
		CHECK(maze.status("pace") == Approx(116.25f));
		CHECK(maze.status("fright") == 5.0f);
		CHECK(maze.status("lives") == 3.0f);
		// The later schedule: five waves, scatter 5 first.
		CHECK(maze.status("round") == 2.0f);
		const auto& schedule = maze.game.holderOf(maze.game.object("schedule")).items;
		REQUIRE(schedule.size() == 5);
		CHECK(maze.game.holders().itemAt(schedule.back())->variable.at("seconds") == 5.0f);
	}
	SECTION("caught starts the schedule over")
	{
		CrumbsPlay maze;
		maze.onlyCat("ginger");
		maze.frames(60 * 8);
		REQUIRE(maze.game.holderOf(maze.game.object("schedule")).items.size() < 7);
		maze.touch(maze.cat("ginger"));
		maze.frames(240);
		CHECK(maze.game.holderOf(maze.game.object("schedule")).items.size() == 7);
	}
}

TEST_CASE("crumbs: a life is won at 10,000 points, once, and the best score is kept", "[crumbs]")
{
	CrumbsPlay maze;
	maze.onlyCat("");
	maze.game.object("playing.status").variable.at("score") = 10000.0f;
	maze.frames(1);
	CHECK(maze.status("lives") == 4.0f);
	maze.frames(5);
	CHECK(maze.status("lives") == 4.0f);
	CHECK(maze.game.object("best").variable.at("score") == 10000.0f);
	maze.game.resetAll();
	CHECK(maze.game.object("best").variable.at("score") == 10000.0f);
}

TEST_CASE("map: what a <map> turns away", "[map]")
{
	const std::string walls = "<group name=\"walls\" char=\"#\" class=\"wall\">" + kWallSprite + "</group>";
	const auto map = [](const std::string& rows, const std::string& pieces)
	{
		return "<map name=\"maze\"><tile><width>tile</width><height>tile</height></tile><position><x>0</x><y>0</y></position>" + rows + pieces + "</map>";
	};

	CHECK(loadError(mapGame(map("<row>###</row><row>#.#</row><row>###</row>", walls))).empty());
	CHECK_THAT(loadError(mapGame(map("<row>###</row><row>#.</row>", walls))), ContainsSubstring("every row is as wide as the map"));
	CHECK_THAT(loadError(mapGame(map("<row>###</row>", walls + "<group name=\"more\" char=\"#\">" + kWallSprite + "</group>"))), ContainsSubstring("is picked by"));
	CHECK_THAT(loadError(mapGame(map("<row>#x#</row>", walls + "<group name=\"none\" char=\"y\">" + kDotSprite + "</group>"))), ContainsSubstring("on no tile"));
	CHECK_THAT(loadError(mapGame(map("<row>x#x</row>", walls + "<object name=\"p\" char=\"x\">" + kDotSprite + "</object>"))), ContainsSubstring("which is on 2 tiles"));
	CHECK_THAT(loadError(mapGame(map("<row>#xx</row>", walls + "<object name=\"p\" char=\"x\">" + kDotSprite + "</object>"))), ContainsSubstring("write it once, on the first"));
	CHECK(loadError(mapGame(map("<row>#x#</row>", walls + "<object name=\"p\" char=\"x\" between=\"right\">" + kDotSprite + "</object>"))).empty());
	CHECK(loadError(mapGame(map("<row>#x#</row><row>###</row>", walls + "<object name=\"p\" char=\"x\" between=\"down\">" + kDotSprite + "</object>"))).empty());
	CHECK_THAT(loadError(mapGame(map("<row>#x#</row>", walls + "<object name=\"p\" char=\"x\">" + kDotSprite + "<position><x>0</x><y>0</y></position></object>"))),
		ContainsSubstring("map/object: unexpected element <position>"));
	CHECK_THAT(loadError(mapGame(map("<row>###</row>", ""))), ContainsSubstring("has nothing on it"));
	CHECK_THAT(loadError(mapGame("<object name=\"p\" char=\"x\">" + kDotSprite + "<position><x>0</x><y>0</y></position></object>")), ContainsSubstring("attribute 'char' is not declared for <object>"));
}

TEST_CASE("maze: what a walker's verbs and a look's timer turn away", "[map][maze]")
{
	const std::string piece = "<object name=\"p\">" + kDotSprite + "<position><x>0</x><y>0</y></position>";
	const std::string map = "<map name=\"maze\"><tile><width>tile</width><height>tile</height></tile><position><x>0</x><y>0</y></position><row>#.#</row>"
		"<group name=\"walls\" char=\"#\" class=\"wall\">" + kWallSprite + "</group></map>";

	CHECK_THAT(loadError(mapGame(map + piece + "<actions><action name=\"l\"><go direction=\"left\">1</go></action></actions></object>")),
		ContainsSubstring("walks neither"));
	CHECK_THAT(loadError(mapGame(map + piece + "<maze map=\"mase\"><wall class=\"wall\" /></maze></object>")), ContainsSubstring("no <map> of that name"));
	CHECK(loadError(mapGame(map + piece + "<maze map=\"maze\"><wall class=\"wall\" /></maze><actions><action name=\"l\"><go direction=\"left\">1</go></action></actions></object>")).empty());
	CHECK_THAT(loadError(mapGame(map + piece + "<timers><timer sprite=\"scared\"><after>1</after><die /></timer></timers></object>")), ContainsSubstring("no look of that name"));
	CHECK_THAT(loadError(mapGame(map + "<object name=\"p\">" + kDotSprite + "<position><x>0</x><y>0</y></position><timers><timer><after>1</after><become sprite=\"a\" from=\"b\" /></timer></timers></object>")),
		ContainsSubstring("no look of that name"));
}

TEST_CASE("map: a group on a map has every part an object has, heading to seek", "[map]")
{
	const std::string xml = mapGame("<map name=\"maze\"><tile><width>tile</width><height>tile</height></tile><position><x>0</x><y>0</y></position><row>#oo@</row>"
		"<group name=\"walls\" char=\"#\" class=\"wall\">" + kWallSprite + "</group>"
		"<group name=\"mines\" char=\"o\">" + kDotSprite + "<heading>90</heading><drag>1</drag><mass>2</mass><pull object=\"p\">900</pull><seek object=\"p\">180</seek></group>"
		"<object name=\"p\" char=\"@\">" + kDotSprite + "</object></map>");
	const std::filesystem::path path = scratchName("descriptions/crumbs_scratch.xml");
	{
		std::ofstream out(path);
		out << xml;
	}
	struct Gone
	{
		std::filesystem::path file;
		~Gone() { std::error_code ignored; std::filesystem::remove(file, ignored); }
	} gone{ path };

	Game game(path.string());
	for (const char* name : { "mines.1", "mines.2" })
	{
		const Object& mine = game.object(name);
		CHECK(mine.heading == Approx(90));
		// a half-life of a second, kept as a loss rate: ln 2 / 1
		CHECK(mine.motion.drag == Approx(std::log(2.0)));
		CHECK(mine.motion.mass == Approx(2));
		const Object::Pull& pull = game.parts().pulls.get(mine.id);
		CHECK(pull.seek == "playing.p");
		CHECK(pull.seekRate == Approx(180));
	}
}

TEST_CASE("bitmap: a <color char> draws that character in its own color", "[map][bitmap]")
{
	const std::vector<std::string> rows{ "*w.", "w**" };
	const Bitmap bitmap = rasterizeRows(rows, 1, Color{ 255, 0, 0, 255 }, { { 'w', Color{ 255, 255, 255, 255 } } });
	REQUIRE(bitmap.width == 3);
	CHECK(bitmap.rgba.at(0) == 255); // * red
	CHECK(bitmap.rgba.at(1) == 0);
	CHECK(bitmap.rgba.at(4 + 1) == 255); // w white
	CHECK_FALSE(bitmap.solidAt(2, 0)); // . clear
	CHECK_THROWS(rasterizeRows(rows, 1, Color{ 255, 0, 0, 255 }, {}));
}

TEST_CASE("crumbs: both schema checkers take the game", "[crumbs][schema]")
{
	auto weak = XmlDocumentFactory::create(XmlBackend::TinyXml2);
	REQUIRE(weak->load("descriptions/crumbs.xml"));
	XsdLiteValidator validator;
	REQUIRE(validator.loadSchema(findSchema("descriptions/volley.xml", "../xgedef.xsd").string(), XmlBackend::TinyXml2));
	CHECK(validator.validate(*weak->getRootElement()));

	auto strong = XmlDocumentFactory::create(XmlBackend::Xerces);
	CHECK(strong->load("descriptions/crumbs.xml"));
}
TEST_CASE("crumbs: the treat sits in the middle under the basket, and the mouse spins where it was drawn", "[crumbs]")
{
	CrumbsPlay maze;
	Object& treat = maze.game.object("playing.treat");
	maze.game.become("playing.treat", "cookieshown");
	CHECK(middleOf(treat).x == Approx(start().x));
	CHECK(middleOf(treat).y == Approx(tile(13, 17).y));

	maze.game.object("playing.status").variable["dying"] = 1.0f;
	maze.frames(1);
	REQUIRE(maze.state() == "dying");
	const Object& spin = maze.game.object("dying.spin");
	CHECK(middleOf(spin).x == Approx(middleOf(maze.mouse()).x));
	CHECK(middleOf(spin).y == Approx(middleOf(maze.mouse()).y));
}
