// test_flaklanes.cpp
// XML Game Engine
// author: beefviper
// date: Oct 7, 2026
//
// Catch2 tests for games/descriptions/flaklanes.xml, played through a real
// xge::Engine with no window and the keys two players would press: the
// lanes of fliers going round, a gun pointed one of three ways (<set> of
// its heading) and fired along it, a flier brought down scoring for the right player and coming back
// (<reveal>), and the clock ending the round.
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
	struct Flak
	{
		Game game{ "descriptions/flaklanes.xml" };
		Engine engine{ game, std::make_unique<NullWindow>() };

		Flak()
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

		void hold(KeyCode key, int count)
		{
			engine.handleKeyPressed(key);
			frames(count);
			engine.handleKeyReleased(key);
		}

		void start()
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
		}

		std::string state() { return game.getCurrentState().name; }
		float score(const char* gun) { return game.object(gun).variable.at("score"); }
	};
}

TEST_CASE("flaklanes.xml loads, and the fliers fly in and go round", "[flaklanes]")
{
	Flak play;
	CHECK(play.state() == "title");
	play.start();

	// The lead biplane: the last of its lane's three, the one nearest in.
	Object& biplane = play.game.object("biplanes.3.1");
	CHECK(biplane.position.x < 0.0f);
	play.frames(120);
	CHECK(biplane.position.x > 0.0f);
	CHECK(biplane.position.x < 640.0f);

	// Off the right and back in from the left, in its own lane.
	play.frames(240);
	CHECK(biplane.isVisible);
	CHECK(biplane.position.x < 400.0f);
	CHECK(biplane.position.y == Approx(60.0f));

	Object& glider = play.game.object("gliders.1.1");
	CHECK(glider.velocity.x < 0.0f);
}

TEST_CASE("a gun points left, up or right, and fires along the way it points", "[flaklanes]")
{
	Flak play;
	play.start();

	play.tap(KeyCode::W);
	play.frames(1);
	const Object& straight = play.game.object("shell1.1");
	REQUIRE(straight.isVisible);
	CHECK(straight.velocity.x == Approx(0.0f).margin(0.01f));
	CHECK(straight.velocity.y == Approx(-360.0f));

	// To the right, at once: 45 degrees, however long the key is held.
	play.hold(KeyCode::D, 15);
	CHECK(play.game.object("gun1").heading == Approx(45.0f));
	play.tap(KeyCode::W);
	play.frames(1);
	const Object& slanted = play.game.object("shell1.2");
	REQUIRE(slanted.isVisible);
	CHECK(slanted.velocity.x == Approx(254.56f).margin(0.05f));
	CHECK(slanted.velocity.y == Approx(-254.56f).margin(0.05f));

	// Two in the air is all there is.
	play.tap(KeyCode::W);
	play.frames(1);
	CHECK(play.game.object("shell1.1").isVisible);
	CHECK(play.game.object("shell1.2").isVisible);
	CHECK(play.game.find("shell1.3") == nullptr);

	// Left and back up; player two's gun is its own.
	play.tap(KeyCode::A);
	CHECK(play.game.object("gun1").heading == Approx(315.0f));
	play.tap(KeyCode::S);
	CHECK(play.game.object("gun1").heading == Approx(0.0f));
	play.tap(KeyCode::Right);
	CHECK(play.game.object("gun2").heading == Approx(45.0f));
	CHECK(play.game.object("gun1").heading == Approx(0.0f));
}

TEST_CASE("a flier shot down scores for whoever shot it, and comes back", "[flaklanes]")
{
	Flak play;
	play.start();

	// A balloon over player two's gun.
	Object& balloon = play.game.object("balloons.1.1");
	const Object& gun = play.game.object("gun2");
	balloon.position.x = gun.position.x + gun.size.x / 2 - balloon.size.x / 2;
	balloon.velocity = { 0.0f, 0.0f };
	play.tap(KeyCode::Up);
	play.frames(60);
	CHECK(play.score("gun2") == 1);
	CHECK(play.score("gun1") == 0);
	CHECK_FALSE(balloon.isVisible);

	// Back off the side it came from.
	play.frames(90);
	CHECK(balloon.isVisible);
	CHECK(balloon.position.x < 30.0f);
	CHECK(balloon.position.y == Approx(200.0f));
}

TEST_CASE("the round lasts two minutes", "[flaklanes]")
{
	Flak play;
	play.start();
	play.frames(120);
	CHECK(play.game.object("status").variable.at("time") == Approx(118.0f));

	play.tap(KeyCode::Pause);
	CHECK(play.state() == "paused");
	play.frames(120);
	play.tap(KeyCode::Pause);
	CHECK(play.game.object("status").variable.at("time") == Approx(118.0f));

	play.game.object("status").variable.at("time") = 1;
	play.frames(61);
	CHECK(play.state() == "over");
	CHECK(play.game.object("over.outcome").lookName() == "draw"); // no hits either side
	play.tap(KeyCode::Space);
	CHECK(play.state() == "title");
}

TEST_CASE("at time up the scores are compared, and the screen says who won", "[flaklanes][conditions]")
{
	const auto endWith = [](float orange, float white)
	{
		Flak play;
		play.start();
		play.game.object("gun1").variable.at("score") = orange;
		play.game.object("gun2").variable.at("score") = white;
		play.game.object("status").variable.at("time") = 1;
		play.frames(62);
		REQUIRE(play.state() == "over");
		return play.game.object("over.outcome").lookName();
	};

	CHECK(endWith(7, 3) == "orange");
	CHECK(endWith(3, 7) == "white");
	CHECK(endWith(5, 5) == "draw");
	CHECK(endWith(0, 1) == "white");
}

TEST_CASE("paused, the round is drawn still: the fliers stop and the clock never shows", "[flaklanes]")
{
	Flak play;
	play.start();
	play.frames(30);
	Object& biplane = play.game.object("biplanes.1.1");
	const Vector2f biplaneAt = biplane.position;

	play.tap(KeyCode::Pause);
	REQUIRE(play.state() == "paused");
	play.frames(60);
	CHECK(biplane.position == biplaneAt);
	CHECK(play.game.isStill(biplane));
	CHECK(play.game.isStill(play.game.object("gun1")));
	CHECK(play.game.isStill(play.game.object("clock")));
	CHECK_FALSE(play.game.isShown(biplane));
	CHECK(play.game.isShown(play.game.object("paused")));
	CHECK_FALSE(play.game.isStill(play.game.object("shell1"))); // never fired itself

	// The clock's holder runs in the round but is never drawn.
	Object& status = play.game.object("status");
	CHECK(status.ownerState == "playing");
	CHECK_FALSE(status.isDrawn);

	play.tap(KeyCode::Pause);
	REQUIRE(play.state() == "playing");
	play.frames(1);
	CHECK(biplane.position != biplaneAt);
}

TEST_CASE("each end screen draws the round still under TIME UP and its message", "[flaklanes]")
{
	Flak play;
	CHECK(play.game.object("keys.1").ownerState == "title");
	CHECK(play.game.object("timeup").ownerState.empty());
	CHECK_FALSE(play.game.isShown(play.game.object("timeup")));

	play.start();
	play.game.object("gun1").variable.at("score") = 7;
	play.game.object("status").variable.at("time") = 1;
	play.frames(62);
	REQUIRE(play.state() == "over");
	CHECK(play.game.isStill(play.game.object("score1")));
	CHECK(play.game.isStill(play.game.object("hill")));
	CHECK(play.game.isShown(play.game.object("timeup")));
	CHECK(play.game.isShown(play.game.object("again")));
	CHECK(play.game.isShown(play.game.object("outcome")));
	CHECK(play.game.object("outcome").lookName() == "orange");
}
