// test_nightwings.cpp
// XML Game Engine
// author: beefviper
// date: Oct 10, 2026
//
// Catch2 tests for games/descriptions/nightwings.xml: three waves of moths (fluttering
// ones, ones that split in two when shot, and big ones that take two hits),
// the spores they drop, and the lantern's three lives. The waves are the scenes
// of the playing state, and every moth is of the class moth. It is played frame by
// frame through a real xge::Engine with no window, with the keys a player
// would press: Space starts, A and D (or the arrows) move, Space fires.
//
// Window::init() normally measures each object's size once a backend exists;
// measure() gives every shape the size its sprite implies instead.

#include "engine/engine.h"
#include "game/game.h"
#include "window/null.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <cmath>
#include <memory>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using Catch::Approx;

namespace
{
	struct Play
	{
		Game game;
		Engine engine;

		explicit Play(const char* file)
			: game(file), engine(game, std::make_unique<NullWindow>())
		{
			for (auto& object : game.getCurrentObjects())
			{
				object.size = measureShapeSize(object.drawn.picture);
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

		std::string state() { return game.getCurrentState().name; }
		std::string wave() { return game.currentScene("playing"); }
		Object& object(const std::string& name) { return game.object(name); }

		// The moths of a wave (playing.wave2.), not hidden or dead.
		int alive(const std::string& wave)
		{
			int n = 0;
			for (auto& object : game.getCurrentObjects())
			{
				if (inWave(object, wave) && object.isVisible) { ++n; }
			}
			return n;
		}

		static bool inWave(const Object& object, const std::string& wave)
		{
			return object.objClass == "moth" && object.name.str().rfind("playing." + wave + ".", 0) == 0;
		}

		// Holds still every moth of a wave, so a test is not about a lane
		// drifting into the thing it checks.
		void freeze(const std::string& wave)
		{
			for (auto& object : game.getCurrentObjects())
			{
				if (inWave(object, wave)) { object.velocity = { 0.0f, 0.0f }; }
			}
		}
	};
}

// -------------------------------------------------------------- Night Wings

namespace
{
	// Takes every moth of a wave out, as shooting them all would, and lets the
	// condition that sees none left move the game on.
	void clearWave(Play& play, const std::string& wave)
	{
		for (auto& object : play.game.getCurrentObjects())
		{
			if (Play::inWave(object, wave)) { object.isVisible = false; object.collisionsOn = false; }
		}
		play.frames(2);
	}

	// The lantern under a moth, a shot fired and given time to arrive.
	void shoot(Play& play, const std::string& moth)
	{
		play.object("player").position.x = play.object(moth).position.x;
		play.tap(KeyCode::Space);
		play.frames(80);
	}
}

TEST_CASE("nightwings.xml loads a lantern, a shot and three waves of moths", "[nightwings]")
{
	Play play("descriptions/nightwings.xml");

	CHECK(play.state() == "title");
	CHECK(play.alive("wave1") == 6);
	CHECK(play.alive("wave2") == 4);
	CHECK(play.alive("wave3") == 3);
	CHECK_FALSE(play.object("beam").isVisible);
	CHECK(play.object("player").variable.at("lives") == 3.0f);
}

TEST_CASE("the lantern slides on A and D and the arrows", "[nightwings]")
{
	Play play("descriptions/nightwings.xml");
	play.tap(KeyCode::Num1);
	CHECK(play.state() == "playing");
	CHECK(play.wave() == "playing.wave1");

	const float x = play.object("player").position.x;
	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(5);
	play.engine.handleKeyReleased(KeyCode::D);
	CHECK(play.object("player").position.x > x);

	const float after = play.object("player").position.x;
	play.engine.handleKeyPressed(KeyCode::Left);
	play.frames(5);
	play.engine.handleKeyReleased(KeyCode::Left);
	CHECK(play.object("player").position.x < after);
}

TEST_CASE("a shot kills a fluttering moth and scores thirty, and the last one moves on to the second wave", "[nightwings]")
{
	Play play("descriptions/nightwings.xml");
	play.tap(KeyCode::Num1);
	play.freeze("wave1");

	shoot(play, "playing.wave1.moths.1");
	CHECK_FALSE(play.object("playing.wave1.moths.1").isVisible);
	CHECK(play.object("player").variable.at("score") == 30.0f);
	CHECK(play.alive("wave1") == 5);

	clearWave(play, "wave1");
	CHECK(play.wave() == "playing.wave2");
	CHECK(play.object("player").variable.at("lives") == 4.0f);
}

TEST_CASE("the shot follows the lantern as it flies", "[nightwings]")
{
	Play play("descriptions/nightwings.xml");
	play.tap(KeyCode::Num1);
	play.freeze("wave1");

	Object& player = play.object("player");
	play.tap(KeyCode::Space);
	play.frames(2);
	Object& beam = play.object("beam.1");
	REQUIRE(beam.isVisible);
	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(10);
	play.engine.handleKeyReleased(KeyCode::D);
	play.frames(1);
	CHECK(beam.position.x == Approx(player.position.x + 18.0f));
}

TEST_CASE("a moth of the second wave splits in two mothlings, which score when shot", "[nightwings]")
{
	Play play("descriptions/nightwings.xml");
	play.tap(KeyCode::Num1);
	clearWave(play, "wave1");
	REQUIRE(play.wave() == "playing.wave2");

	// the moths stand still; the mothlings, which are of the class too, are not yet in play
	for (const char* name : { "playing.wave2.moths.1", "playing.wave2.moths.2", "playing.wave2.moths.3", "playing.wave2.moths.4" }) { play.object(name).velocity = { 0.0f, 0.0f }; }

	shoot(play, "playing.wave2.moths.1");
	CHECK_FALSE(play.object("playing.wave2.moths.1").isVisible);
	CHECK(play.object("player").variable.at("score") == 50.0f);

	// three moths and the two mothlings where it was
	CHECK(play.alive("wave2") == 5);
	CHECK(play.object("playing.wave2.mothling.1").isVisible);
	CHECK(play.object("playing.wave2.mothling.2").isVisible);
	CHECK(play.object("playing.wave2.mothling.1").velocity.y > 0.0f);

	// the wave is not over until the mothlings are gone too
	for (const char* name : { "playing.wave2.moths.2", "playing.wave2.moths.3", "playing.wave2.moths.4" }) { play.object(name).isVisible = false; play.object(name).collisionsOn = false; }
	play.frames(2);
	CHECK(play.wave() == "playing.wave2");

	// they dive to the bottom of the window and are put away
	play.frames(400);
	CHECK(play.wave() == "playing.wave3");
}

TEST_CASE("the second wave goes on when its last moth splits", "[nightwings]")
{
	Play play("descriptions/nightwings.xml");
	play.tap(KeyCode::Num1);
	clearWave(play, "wave1");
	REQUIRE(play.wave() == "playing.wave2");

	play.object("playing.wave2.moths.1").velocity = { 0.0f, 0.0f };
	for (const char* name : { "playing.wave2.moths.2", "playing.wave2.moths.3", "playing.wave2.moths.4" }) { play.object(name).isVisible = false; play.object(name).collisionsOn = false; }
	shoot(play, "playing.wave2.moths.1");
	CHECK(play.wave() == "playing.wave2");
	CHECK(play.alive("wave2") == 2);
}

TEST_CASE("a hawk moth of the third wave takes two shots", "[nightwings]")
{
	Play play("descriptions/nightwings.xml");
	play.tap(KeyCode::Num1);
	clearWave(play, "wave1");
	clearWave(play, "wave2");
	REQUIRE(play.wave() == "playing.wave3");
	play.freeze("wave3");

	shoot(play, "playing.wave3.moths.1");
	CHECK(play.object("playing.wave3.moths.1").isVisible);
	CHECK(play.object("player").variable.at("score") == 20.0f);

	shoot(play, "playing.wave3.moths.1");
	CHECK_FALSE(play.object("playing.wave3.moths.1").isVisible);
	CHECK(play.object("player").variable.at("score") == 120.0f);

	clearWave(play, "wave3");
	CHECK(play.state() == "over");
	CHECK(play.game.object("over.message").lookName() == "won");
}

TEST_CASE("a moth on the lantern costs a life, and three is game over", "[nightwings]")
{
	Play play("descriptions/nightwings.xml");
	play.tap(KeyCode::Num1);
	play.freeze("wave1");

	Object& player = play.object("player");
	Object& moth = play.object("playing.wave1.moths.4");
	player.position = { moth.position.x - 40.0f, moth.position.y };
	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(8);
	play.engine.handleKeyReleased(KeyCode::D);
	// The lantern goes out, out of play, and only then is the life gone.
	CHECK_FALSE(player.isVisible);
	CHECK(player.variable.at("lives") == 3.0f);
	play.frames(70);
	CHECK(player.isVisible);
	CHECK(player.variable.at("lives") == 2.0f);

	player.variable.at("lives") = 0.0f;
	play.frames(2);
	CHECK(play.state() == "over");
	CHECK(play.game.object("over.message").lookName() == "lost");

	play.tap(KeyCode::Space);
	CHECK(play.state() == "title");
	CHECK(player.variable.at("lives") == 3.0f);
}

TEST_CASE("the moths shake down spores on the lantern, and a hit costs a life", "[nightwings]")
{
	Play play("descriptions/nightwings.xml");
	play.tap(KeyCode::Num1);
	Object& player = play.object("player");

	// Wait for a spore, then put the lantern under it.
	Object* spore = nullptr;
	for (int frame = 0; frame < 900 && !spore; ++frame)
	{
		play.frames(1);
		for (auto& object : play.game.getCurrentObjects())
		{
			if (object.objClass == "spore" && object.isVisible) { spore = &object; break; }
		}
	}
	REQUIRE(spore);
	CHECK(spore->velocity.y > 0);

	const float lives = player.variable.at("lives");
	player.position.x = spore->position.x - 15.0f;
	play.frames(250);
	CHECK(player.variable.at("lives") < lives);
}

TEST_CASE("only the wave being played runs: the later waves wait where they start, at their own speeds", "[nightwings][scenes]")
{
	Play play("descriptions/nightwings.xml");
	play.tap(KeyCode::Num1);

	Object& waiting = play.object("playing.wave2.moths.1");
	const float x = waiting.position.x;
	play.frames(120);
	CHECK(play.game.isAway(waiting));
	CHECK(waiting.position.x == Approx(x));

	CHECK(std::abs(play.object("playing.wave1.moths.1").velocity.x) == Approx(120));
	CHECK(std::abs(waiting.velocity.x) == Approx(150));
	CHECK(std::abs(play.object("playing.wave3.moths.1").velocity.x) == Approx(180));

	// A new game starts at the first wave again, everything as it was.
	clearWave(play, "wave1");
	REQUIRE(play.wave() == "playing.wave2");
	play.object("player").variable.at("lives") = 0.0f;
	play.frames(2);
	REQUIRE(play.state() == "over");
	CHECK(play.game.object("over.message").lookName() == "lost");
	play.tap(KeyCode::Space);
	CHECK(play.state() == "title");
	CHECK(play.wave() == "playing.wave1");
	CHECK(play.alive("wave1") == 6);
}

TEST_CASE("paused, the wave is drawn still underneath and nothing moves", "[nightwings][scenes]")
{
	Play play("descriptions/nightwings.xml");
	play.tap(KeyCode::Num1);
	play.frames(30);

	play.tap(KeyCode::Pause);
	REQUIRE(play.state() == "paused");
	Object& moth = play.object("playing.wave1.moths.1");
	const float x = moth.position.x;
	CHECK(play.game.isStill(moth));
	CHECK(play.game.isStill(play.object("player")));
	CHECK(play.game.isStill(play.object("score")));
	CHECK_FALSE(play.game.isStill(play.object("playing.wave2.moths.1")));
	play.frames(60);
	CHECK(moth.position.x == Approx(x));

	play.tap(KeyCode::Pause);
	CHECK(play.state() == "playing");
	play.frames(5);
	CHECK(moth.position.x != Approx(x));
}
