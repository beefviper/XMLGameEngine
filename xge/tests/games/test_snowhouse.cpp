// test_snowhouse.cpp
// XML Game Engine
// author: beefviper
// date: Oct 3, 2026
//
// Catch2 tests for games/descriptions/snowhouse.xml, played through a real xge::Engine
// with no window and the keys a player would press. Pim hops (<hop>)
// between the shore and four rows of drifting ice; a row it lands on while
// it is white turns blue (<become>, and a rule with sprite="white") and puts
// a block on the house (<reveal>); the water drowns it unless it is on a
// floe; a state <timer> takes a degree a second off the thermometer.
//
// Window::init() normally measures each object's size once a backend exists;
// the helper gives every shape the size its sprite implies instead.

#include "engine/engine.h"
#include "game/game.h"
#include "window/null.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <memory>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using Catch::Approx;

namespace
{
	constexpr int kFramerate = 60;
	constexpr int kJumpFrames = 21; // 0.35 seconds
	constexpr float kRowGap = 90.0f;


	struct Shore
	{
		Game game{ "descriptions/snowhouse.xml" };
		Engine engine{ game, std::make_unique<NullWindow>() };

		Shore()
		{
			for (auto& object : game.getCurrentObjects())
			{
				object.size = measureShapeSize(object.drawn.picture);
			}
		}

		// Starts a game with the ice, the gulls and the fish held still, so a
		// test is about Pim and not about where a floe has drifted to.
		void startStill()
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			for (auto& object : game.getCurrentObjects())
			{
				if (object.objClass == "floe" || object.objClass == "gull" || object.objClass == "fish") { object.velocity = { 0, 0 }; }
			}
		}

		void tap(KeyCode key)
		{
			engine.handleKeyPressed(key);
			engine.handleKeyReleased(key);
		}

		void frames(int count)
		{
			for (int i = 0; i < count; ++i) { engine.input(); engine.update(xge::kSixtieth); }
		}

		// One jump, all the way to its landing and a frame after.
		void jump(KeyCode key)
		{
			tap(key);
			frames(kJumpFrames + 1);
		}

		std::string state() { return game.getCurrentState().name; }
		Object& pim() { return game.object("pim"); }
		float variable(const char* name) { return pim().variable.at(name); }
		float degrees() { return game.object("thermometer").variable.at("degrees"); }

		int visible(const std::string& group)
		{
			int n = 0;
			for (const auto& object : game.getCurrentObjects())
			{
				if (object.inGroup("playing.night1." + group) && object.isVisible) { ++n; }
			}
			return n;
		}

		// Every floe of a row shows this look (the rows are the first night's
		// groups, playing.night1.row1 and so on).
		bool rowIs(const std::string& row, const std::string& look)
		{
			for (const auto& object : game.getCurrentObjects())
			{
				if (object.inGroup("playing.night1." + row) && object.lookName() != look) { return false; }
			}
			return true;
		}

		// Puts Pim on the shore, right above the first floe of a row, so
		// that jumping down `rows` times lands on that floe's row.
		void standAbove(const std::string& floe)
		{
			Object& target = game.object(floe);
			pim().position.x = target.position.x + 40.0f;
		}
	};
}

TEST_CASE("snowhouse.xml loads a shore, four rows of white ice, a hidden house and door, and Pim", "[snowhouse]")
{
	Shore play;
	CHECK(play.state() == "title");

	for (const char* row : { "row1", "row2", "row3", "row4" })
	{
		CHECK(play.visible(row) == 3);
		CHECK(play.rowIs(row, "white"));
	}
	CHECK(play.visible("house") == 0);
	CHECK_FALSE(play.game.object("night1.door").isVisible);
	CHECK(play.degrees() == 45);
	CHECK(play.variable("lives") == 4);

	// Pim stands on the shore, clear of the water.
	CHECK(play.pim().position.y + play.pim().size.y <= 125.0f);
}

TEST_CASE("a jump down lands on the ice a row below, taking its time, and the row turns blue and builds a block", "[snowhouse]")
{
	Shore play;
	play.startStill();
	play.standAbove("night1.row1.1.1");
	const float startY = play.pim().position.y;

	play.tap(KeyCode::S);
	play.frames(10);
	CHECK(play.pim().isAirborne());
	CHECK(play.pim().position.y > startY);
	CHECK(play.pim().position.y < startY + kRowGap);
	CHECK(play.rowIs("row1", "white"));

	play.frames(kJumpFrames - 10 + 1);
	CHECK_FALSE(play.pim().isAirborne());
	CHECK(play.pim().position.y == Approx(startY + kRowGap));
	CHECK(play.variable("lives") == 4); // on the ice, not in the water

	CHECK(play.rowIs("row1", "blue"));
	CHECK(play.rowIs("row2", "white"));
	CHECK(play.variable("score") == 10);
	CHECK(play.visible("house") == 1);

	// Standing on it, or landing on it again, earns nothing more.
	play.frames(60);
	CHECK(play.variable("score") == 10);
	play.jump(KeyCode::W);
	play.jump(KeyCode::S);
	CHECK(play.variable("score") == 10);
	CHECK(play.visible("house") == 1);
}

TEST_CASE("a jump into the water costs a life, the warmth comes back, and Pim is home again", "[snowhouse]")
{
	Shore play;
	play.startStill();
	const Vector2f home = play.game.startOf(play.pim()).position;

	// Between the first two floes of the top row.
	play.pim().position.x = 200;
	play.frames(90);
	REQUIRE(play.degrees() < 45);

	play.jump(KeyCode::S);
	CHECK(play.state() == "sinking");
	CHECK(play.variable("lives") == 4);
	play.frames(85); // Pim sinks first, everything standing still
	CHECK(play.state() == "playing");
	CHECK(play.variable("lives") == 3);
	CHECK(play.degrees() == 45);
	CHECK(play.pim().position.x == Approx(home.x));
	CHECK(play.pim().position.y == Approx(home.y));
}

TEST_CASE("nothing is touched in mid-air: jumping across a row with a gull in it is safe", "[snowhouse]")
{
	Shore play;
	play.startStill();
	play.standAbove("night1.row1.1.1");
	play.jump(KeyCode::S);
	REQUIRE(play.variable("lives") == 4);

	// The first gull sits on row 2, right where Pim would pass by and land.
	Object& gull = play.game.object("gulls.1");
	Object& floe = play.game.object("night1.row2.1.1");
	floe.position.x = play.pim().position.x - 40.0f;
	gull.position.x = play.pim().position.x + 30.0f;

	const float x = play.pim().position.x;
	play.tap(KeyCode::S);
	play.frames(kJumpFrames - 1);
	CHECK(play.pim().position.x == Approx(x));
}

TEST_CASE("up from the shore goes nowhere", "[snowhouse]")
{
	Shore play;
	play.startStill();
	const float y = play.pim().position.y;

	play.jump(KeyCode::W);
	CHECK(play.pim().position.y == Approx(y));
	CHECK(play.variable("lives") == 4);
}

TEST_CASE("Pim rides a floe, and a gull pushes it", "[snowhouse]")
{
	Shore play;
	play.tap(KeyCode::Num1);
	play.standAbove("night1.row1.1.1");
	play.game.object("night1.row1.1.1").position.x = play.pim().position.x - 40.0f;
	play.jump(KeyCode::S);
	REQUIRE(play.variable("lives") == 4);

	const float x = play.pim().position.x;
	play.frames(30);
	CHECK(play.pim().position.x == Approx(x + 30 * 1.2f).margin(2));

	// A gull catching Pim takes it along at the gull's own speed (Pim rides it).
	Object& gull = play.game.object("gulls.1");
	gull.position = { play.pim().position.x - 30.0f, play.pim().position.y + 10.0f };
	const float before = play.pim().position.x;
	play.frames(5);
	CHECK(play.pim().position.x > before + 5 * 1.2f + 1.0f);
}

TEST_CASE("once all four rows are blue, they all turn white again, and the one it stands on is its again", "[snowhouse]")
{
	Shore play;
	play.startStill();

	// Line a floe of every row up under Pim, and jump down through them.
	for (const char* floe : { "night1.row1.1.1", "night1.row2.1.1", "night1.row3.1.1", "night1.row4.1.1" })
	{
		play.game.object(floe).position.x = play.pim().position.x - 40.0f;
	}

	for (int row = 1; row <= 3; ++row)
	{
		play.jump(KeyCode::S);
		REQUIRE(play.variable("lives") == 4);
	}
	CHECK(play.rowIs("row3", "blue"));

	play.jump(KeyCode::S);
	play.frames(1);
	// All white again: the row Pim stands on turned white under it, so the
	// touch counts at once, as if it had just landed.
	play.frames(1);
	CHECK(play.variable("score") == 50);
	CHECK(play.visible("house") == 5);
	for (const char* row : { "row1", "row2", "row3" })
	{
		CHECK(play.rowIs(row, "white"));
	}
	CHECK(play.rowIs("row4", "blue"));
	CHECK(play.variable("blue") == 1);
}

TEST_CASE("the cold takes a degree a second; at zero Pim freezes, loses a life and starts warm on the shore", "[snowhouse]")
{
	Shore play;
	play.startStill();

	play.frames(kFramerate * 3);
	CHECK(play.degrees() == 42);

	play.pim().position.x = 300;
	play.game.object("thermometer").variable.at("degrees") = 1;
	play.frames(kFramerate + 1);
	CHECK(play.state() == "frozen");
	CHECK(play.variable("lives") == 4);
	play.frames(95); // Pim freezes blue and shivers first

	CHECK(play.variable("lives") == 3);
	CHECK(play.degrees() >= 44);
	CHECK(play.pim().position.x == Approx(play.game.startOf(play.pim()).position.x));
}

TEST_CASE("a finished house opens its door; walking in is a bonus and the next night, and the third wins", "[snowhouse]")
{
	Shore play;
	play.startStill();

	play.pim().variable.at("blocks") = 15;
	play.frames(1);
	Object& door = play.game.object("night1.door");
	REQUIRE(door.isVisible);
	const float degrees = play.degrees();

	// Waddle right along the shore until Pim reaches the door.
	play.engine.handleKeyPressed(KeyCode::D);
	for (int frame = 0; frame < 400 && play.variable("nights") == 0; ++frame) { play.frames(1); }
	play.engine.handleKeyReleased(KeyCode::D);
	CHECK(play.variable("nights") == 1);
	CHECK(play.variable("score") >= (degrees - 7) * 10);
	CHECK(play.variable("blocks") == 0);
	CHECK(play.game.currentScene("playing") == "playing.night2");
	CHECK(play.pim().position.x == Approx(play.game.startOf(play.pim()).position.x).margin(4)); // the held key waddles on
	CHECK(play.state() == "playing");

	// The ice of the second night drifts faster.
	CHECK(std::abs(play.game.object("night2.row1.1.1").velocity.x) == Approx(72.0f * 1.4f));

	// Two nights home, and in at the third night's door: a win.
	play.pim().variable.at("nights") = 2;
	play.pim().variable.at("blocks") = 15;
	play.frames(1);
	REQUIRE(play.game.object("night2.door").isVisible);
	play.engine.handleKeyPressed(KeyCode::D);
	for (int frame = 0; frame < 400 && play.state() == "playing"; ++frame) { play.frames(1); }
	play.engine.handleKeyReleased(KeyCode::D);
	CHECK(play.state() == "over");
	CHECK(play.game.object("over.message").lookName() == "won");
}

TEST_CASE("the fish is worth a bonus, and comes back a while later", "[snowhouse]")
{
	Shore play;
	play.startStill();
	Object& fish = play.game.object("fish");
	fish.velocity = play.game.startOf(fish).velocity; // swimming: touches are only checked for what moves

	// Put Pim on the ice of the third row, on the fish.
	Object& floe = play.game.object("night1.row3.1.1");
	play.pim().position = { fish.position.x, floe.position.y - 2.0f };
	floe.position.x = fish.position.x - 40.0f;
	play.frames(2);

	CHECK(play.variable("score") >= 100);
	CHECK_FALSE(fish.isVisible);

	play.pim().position = play.game.startOf(play.pim()).position;
	play.frames(12 * kFramerate);
	CHECK(fish.isVisible);
}

TEST_CASE("no lives left is game over, and Space starts over with the ice white and the house gone", "[snowhouse]")
{
	Shore play;
	play.startStill();
	play.standAbove("night1.row1.1.1");
	play.jump(KeyCode::S);
	REQUIRE(play.rowIs("row1", "blue"));

	play.pim().variable.at("lives") = 0;
	play.frames(1);
	CHECK(play.state() == "over");
	CHECK(play.game.object("over.message").lookName() == "lost");

	play.tap(KeyCode::Space);
	CHECK(play.state() == "title");
	CHECK(play.rowIs("row1", "white"));
	CHECK(play.visible("house") == 0);
	CHECK(play.variable("lives") == 4);
	CHECK(play.degrees() == 45);
}

TEST_CASE("paused, the shore and the ice are drawn still and nothing drifts", "[snowhouse]")
{
	Shore play;
	play.tap(KeyCode::Num1);
	REQUIRE(play.state() == "playing");
	Object& floe = play.game.object("night1.row1.1.1");
	const float floeAt = floe.position.x;
	const float degrees = play.degrees();

	play.tap(KeyCode::Pause);
	REQUIRE(play.state() == "paused");
	play.frames(3 * kFramerate);
	CHECK(floe.position.x == floeAt);
	CHECK(play.degrees() == degrees);
	CHECK(play.game.isStill(floe));
	CHECK(play.game.isStill(play.pim()));
	CHECK(play.game.isStill(play.game.object("snow")));
	CHECK_FALSE(play.game.isShown(play.pim()));
	CHECK(play.game.isShown(play.game.object("paused")));
	CHECK_FALSE(play.game.isStill(play.game.object("night1.door"))); // still hidden

	play.tap(KeyCode::Pause);
	REQUIRE(play.state() == "playing");
	play.frames(1);
	CHECK(floe.position.x != floeAt);
}

TEST_CASE("each state owns what it draws, and frozen draws the ice still under its message", "[snowhouse]")
{
	Shore play;
	CHECK(play.pim().ownerState == "playing");
	CHECK(play.game.object("title").ownerState == "title");
	CHECK(play.game.object("over.again").ownerState == "over");
	CHECK(play.game.isShown(play.game.object("title")));
	CHECK_FALSE(play.game.isShown(play.pim()));
	CHECK_FALSE(play.game.isStill(play.pim()));

	play.startStill();
	play.pim().variable.at("lives") = 0;
	play.frames(1);
	REQUIRE(play.state() == "over");
	CHECK(play.game.object("over.message").lookName() == "lost");
	CHECK(play.game.isStill(play.game.object("score")));
	CHECK(play.game.isStill(play.game.object("night1.row4.3.1")));
	CHECK(play.game.isShown(play.game.object("over.message")));
	CHECK(play.game.isShown(play.game.object("over.again")));
}
