// test_vinerun.cpp
// XML Game Engine
// author: beefviper
// date: Nov 29, 2026
//
// Catch2 tests for games/descriptions/vinerun.xml, played through a real xge::Engine with
// no window and the keys a player would press: Ivy running from screen to
// screen (the scenes of the playing state, entered through the unseen strip
// down each side), a screen kept as it was when left, the stone wheels, the mud
// pit jumped over and fallen into, the hippos opening their mouths, the ladder
// down to the crypt, the relics, the clock, and the garden still under the
// pause.
//
// Window::init() normally measures each object's size once a backend exists;
// the helper gives every shape the size its sprite implies instead.

#include "played.h"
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
	constexpr float kSurface = 300.0f;
	constexpr float kFloor = 440.0f;


	struct VineRun
	{
		Game game{ "descriptions/vinerun.xml" };
		Engine engine{ game, std::make_unique<NullWindow>() };

		VineRun()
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

		void start()
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			REQUIRE(screen() == "playing.screen1");
			frames(5);
		}

		std::string state() { return game.getCurrentState().name; }
		std::string screen() { return game.currentScene("playing"); }
		Object& ivy() { return game.object("ivy"); }
		float feet() { return ivy().position.y + ivy().size.y; }
		float status(const char* name) { return game.object("status").variable.at(name); }

		// Puts Ivy standing at `x`, on the path or the crypt floor.
		void standAt(float x, float top = kSurface)
		{
			ivy().position = { x, top - ivy().size.y };
			ivy().velocity = { 0.0f, 0.0f };
			frames(2);
		}

		// Runs `count` frames one way, then stops.
		void hold(KeyCode key, int count)
		{
			engine.handleKeyPressed(key);
			frames(count);
			engine.handleKeyReleased(key);
		}

		// Goes to a screen as if run into, Ivy where Ivy is.
		void enter(const char* scene)
		{
			game.enterScene(scene);
			frames(5);
			REQUIRE(screen() == scene);
		}

		// Runs off the right of the screen.
		void runRight()
		{
			standAt(600.0f);
			engine.handleKeyPressed(KeyCode::D);
			frames(30);
			engine.handleKeyReleased(KeyCode::D);
			frames(2);
		}
	};
}

TEST_CASE("vinerun.xml loads, and Ivy stands on the garden path", "[vinerun]")
{
	VineRun play;
	CHECK(play.state() == "title");
	play.start();

	play.frames(60);
	CHECK(play.feet() == Approx(kSurface));
	CHECK(play.ivy().footing.grounded);
	CHECK(play.status("lives") == 3);
	CHECK(play.status("score") == 2000);
}

TEST_CASE("running off one side of a screen is the next screen, and the garden goes round", "[vinerun]")
{
	VineRun play;
	play.start();

	play.runRight();
	CHECK(play.state() == "playing");
	CHECK(play.screen() == "playing.screen2");
	CHECK(play.ivy().position.x < 100.0f);
	CHECK(play.feet() == Approx(kSurface));

	// Back the way Ivy came.
	play.standAt(10.0f);
	play.engine.handleKeyPressed(KeyCode::A);
	play.frames(20);
	play.engine.handleKeyReleased(KeyCode::A);
	play.frames(2);
	CHECK(play.screen() == "playing.screen1");
	CHECK(play.ivy().position.x > 500.0f);

	// Left of the first screen is the fourth.
	play.standAt(10.0f);
	play.engine.handleKeyPressed(KeyCode::A);
	play.frames(20);
	play.engine.handleKeyReleased(KeyCode::A);
	play.frames(2);
	CHECK(play.screen() == "playing.screen4");

	// And right of the fourth is the first again.
	play.runRight();
	CHECK(play.screen() == "playing.screen1");
	CHECK(play.state() == "playing");
}

TEST_CASE("a wheel knocks Ivy back and costs points; a jump clears it", "[vinerun]")
{
	VineRun play;
	play.start();
	Object& wheel = play.game.object("playing.screen1.wheels.1");

	// Running at it, Ivy is thrown back the way it rolls, again and again,
	// and never gets past it.
	play.standAt(wheel.position.x - 40.0f);
	for (int i = 0; i < 60; ++i)
	{
		play.engine.handleKeyPressed(KeyCode::D);
		play.frames(1);
		CHECK(play.ivy().position.x < wheel.position.x + wheel.size.x);
	}
	play.engine.handleKeyReleased(KeyCode::D);
	CHECK(play.status("score") < 2000);
	CHECK(play.status("lives") == 3);

	// Jumping while running at it, Ivy lands past it with nothing taken.
	VineRun jump;
	jump.start();
	Object& rolling = jump.game.object("playing.screen1.wheels.1");
	jump.standAt(rolling.position.x - 40.0f);
	jump.engine.handleKeyPressed(KeyCode::D);
	jump.tap(KeyCode::Space);
	jump.frames(30);
	jump.engine.handleKeyReleased(KeyCode::D);
	jump.frames(2);
	CHECK(jump.ivy().position.x > rolling.position.x + rolling.size.x);
	CHECK(jump.status("score") == 2000);
}

TEST_CASE("the mud pit costs a life, unless Ivy jumps over it", "[vinerun]")
{
	VineRun play;
	play.start();
	play.runRight();
	REQUIRE(play.screen() == "playing.screen2");
	const float mud = play.game.object("mud").position.x;

	// Walking in.
	play.standAt(mud - 40.0f);
	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(30);
	play.engine.handleKeyReleased(KeyCode::D);
	CHECK(play.game.getCurrentState().name == "caught");
	play.frames(100); // Ivy flickers first, the garden standing still
	CHECK(play.status("lives") == 2);
	CHECK(play.ivy().position.x < 100.0f);

	// Jumping from just short of it.
	play.standAt(mud - 20.0f);
	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(1);
	play.tap(KeyCode::Space);
	play.frames(50);
	play.engine.handleKeyReleased(KeyCode::D);
	play.frames(5);
	CHECK(play.status("lives") == 2);
	CHECK(play.ivy().position.x > mud + 48.0f);
	CHECK(play.feet() == Approx(kSurface));
}

TEST_CASE("a hippo can be stood on until its mouth opens; the water drowns", "[vinerun]")
{
	VineRun play;
	play.start();
	play.enter("playing.screen3");

	// On the first head, between bites.
	const Object& hippo = play.game.object("hippos.1");
	play.standAt(hippo.position.x + 7.0f, hippo.position.y);
	play.frames(60);
	CHECK(play.status("lives") == 3);
	CHECK(play.feet() == Approx(hippo.position.y));

	// The mouth opens every three seconds.
	play.frames(130);
	play.frames(100); // Ivy flickers first, the garden standing still
	CHECK(play.status("lives") == 2);
	CHECK(play.ivy().position.x < 100.0f);

	// And off the bank into the pool.
	play.standAt(190.0f);
	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(40);
	play.engine.handleKeyReleased(KeyCode::D);
	play.frames(100); // Ivy flickers first, the garden standing still
	CHECK(play.status("lives") == 1);
}

TEST_CASE("the ladder takes Ivy down to the crypt and back up", "[vinerun]")
{
	VineRun play;
	play.start();
	play.enter("playing.screen4");

	// The hole is too narrow to fall down.
	const Object& ladder = play.game.object("ladder");
	play.standAt(ladder.position.x + 2.0f);
	play.frames(30);
	CHECK(play.feet() == Approx(kSurface));

	play.engine.handleKeyPressed(KeyCode::S);
	play.frames(100);
	play.engine.handleKeyReleased(KeyCode::S);
	play.frames(5);
	CHECK(play.feet() == Approx(kFloor));

	play.engine.handleKeyPressed(KeyCode::W);
	play.frames(100);
	play.engine.handleKeyReleased(KeyCode::W);
	play.frames(5);
	CHECK(play.feet() == Approx(kSurface));
	CHECK(play.ivy().footing.grounded);
}

TEST_CASE("a relic is taken once, a screen left keeps it taken, and all four win", "[vinerun]")
{
	VineRun play;
	play.start();

	play.runRight();
	REQUIRE(play.screen() == "playing.screen2");
	const Object& scroll = play.game.object("playing.screen2.treasure");
	CHECK(scroll.position.x == Approx(570.0f));
	CHECK(scroll.position.y + scroll.size.y == Approx(kSurface));
	play.standAt(540.0f);
	play.hold(KeyCode::D, 15);
	CHECK(play.status("score") == 5000);
	CHECK(play.status("found") == 1);
	CHECK_FALSE(scroll.isVisible);

	// On to the pool and back: the scroll scroll is still gone, and the screen
	// left is away, its pieces out of play.
	play.runRight();
	REQUIRE(play.screen() == "playing.screen3");
	CHECK(play.game.isAway(scroll));
	play.standAt(10.0f);
	play.hold(KeyCode::A, 20);
	play.frames(2);
	REQUIRE(play.screen() == "playing.screen2");
	CHECK_FALSE(scroll.isVisible);
	CHECK(play.status("found") == 1);
	CHECK(play.status("score") == 5000);

	// The gold crown on the far bank, and the star gem in the crypt.
	play.enter("playing.screen3");
	play.standAt(540.0f);
	play.hold(KeyCode::D, 15);
	CHECK(play.status("score") == 9000);
	play.enter("playing.screen4");
	const Object& gem = play.game.object("playing.screen4.treasure");
	CHECK(gem.position.y + gem.size.y == Approx(kFloor));
	play.standAt(540.0f, kFloor);
	play.hold(KeyCode::D, 15);
	CHECK(play.status("score") == 14000);
	CHECK(play.status("found") == 3);
	CHECK(play.state() == "playing");

	// The jade idol, past the wheels, is the fourth, once they have rolled by.
	play.enter("playing.screen1");
	play.game.object("playing.screen1.wheels.1").position.x = 100.0f;
	play.game.object("playing.screen1.wheels.2").position.x = 200.0f;
	play.standAt(560.0f);
	play.hold(KeyCode::D, 15);
	CHECK(play.state() == "over");
	CHECK(play.game.object("over.message").lookName() == "won");
	CHECK(play.status("found") == 4);
}

TEST_CASE("the clock counts down a second at a time, and running out ends the game", "[vinerun]")
{
	VineRun play;
	play.start();
	const float time = play.status("time");
	play.frames(120);
	CHECK(play.status("time") == Approx(time - 2.0f));

	play.game.object("status").variable.at("time") = 1;
	play.frames(61);
	CHECK(play.state() == "over");
	CHECK(play.game.object("over.message").lookName() == "lost");

	play.tap(KeyCode::Space);
	CHECK(play.state() == "title");
	CHECK(play.status("time") == 180);
	CHECK(play.screen() == "playing.screen1");
}

TEST_CASE("the pool can be crossed by jumping from head to head between bites", "[vinerun]")
{
	VineRun play;
	play.start();
	play.enter("playing.screen3");
	// The next bite a good while off, so the crossing is clear.
	for (const char* hippo : { "hippos.1", "hippos.2", "hippos.3" })
	{
		played::clocksOf(play.game, play.game.object(hippo)).at(0).counting = true; played::clocksOf(play.game, play.game.object(hippo)).at(0).secondsLeft = 170.0 / 60.0;
	}

	// From the edge of the bank, one jump to each head and one to the far bank.
	play.standAt(200.0f);
	play.engine.handleKeyPressed(KeyCode::D);
	for (int jump = 0; jump < 4; ++jump)
	{
		play.tap(KeyCode::Space);
		play.frames(32);
	}
	play.engine.handleKeyReleased(KeyCode::D);
	play.frames(5);
	CHECK(play.status("lives") == 3);
	CHECK(play.ivy().position.x > 490.0f);
	CHECK(play.feet() == Approx(kSurface));
}

TEST_CASE("paused, the garden is drawn still underneath and the clock stops", "[vinerun]")
{
	VineRun play;
	play.start();
	play.frames(30);
	const float time = play.status("time");
	const float x = play.ivy().position.x;

	play.tap(KeyCode::Pause);
	REQUIRE(play.state() == "paused");
	CHECK(play.game.isStill(play.ivy()));
	CHECK(play.game.isStill(play.game.object("playing.screen1.wheels.1")));
	play.frames(180);
	CHECK(play.status("time") == Approx(time));
	CHECK(play.ivy().position.x == Approx(x));

	play.tap(KeyCode::Pause);
	CHECK(play.state() == "playing");
	CHECK_FALSE(play.game.isStill(play.ivy()));
}
