// test_junkstorm.cpp
// XML Game Engine
// author: beefviper
// date: Oct 7, 2026
//
// Catch2 tests for games/descriptions/junkstorm.xml, played through a real xge::Engine
// with no window and the keys a player would press: a wave wrapping round
// the sides and letting oil drip, a zap scoring, a drip costing a tug, the
// fuel running out, the cans bouncing, the eight waves (the scenes of
// the playing state) won one after another, and the pause drawing the game
// still.
//
// Window::init() normally measures each object's size once a backend exists;
// the helper gives every shape the size its sprite implies instead.

#include "played.h"
#include "engine/engine.h"
#include "game/game.h"
#include "window/null.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <memory>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using Catch::Approx;

namespace
{
	struct Salvage
	{
		Game game{ "descriptions/junkstorm.xml" };
		Engine engine{ game, std::make_unique<NullWindow>() };

		Salvage()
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
			REQUIRE(wave() == "playing.wave1");
		}

		std::string state() { return game.getCurrentState().name; }
		std::string wave() { return game.currentScene("playing"); }
		Object& junk(const std::string& scene, int member) { return game.object("playing." + scene + ".junk." + std::to_string(member)); }
		Object& player() { return game.object("player"); }
		float fuel() { return game.object("fuel").variable.at("level"); }

		// Stops a wave (a scene: wave1, wave2, wave3) dropping drips, for the
		// tests that are not about them.
		void noDrips(const std::string& scene)
		{
			for (auto& object : game.getCurrentObjects())
			{
				if (object.groupName == "playing." + scene + ".junk") { if (auto* clocks = game.clocksOf(object)) { clocks->clear(); } }
			}
		}

		void clear(const std::string& scene)
		{
			for (auto& object : game.getCurrentObjects())
			{
				if (object.groupName == "playing." + scene + ".junk") { object.isVisible = false; }
			}
		}

		int dripsInPlay()
		{
			int n = 0;
			for (const auto& object : game.getCurrentObjects())
			{
				// a drip is the wave's, beside the junk that drips it
				const std::string& group = object.groupName;
				if (group.size() > 5 && group.compare(group.size() - 5, 5, ".drip") == 0 && object.isVisible && game.isShown(object)) { ++n; }
			}
			return n;
		}
	};
}

TEST_CASE("junkstorm.xml loads, and the bolts cross over and come round again", "[junkstorm]")
{
	Salvage play;
	CHECK(play.state() == "title");
	play.start();
	play.noDrips("wave1");

	Object& bolt = play.junk("wave1", 4);
	const float y = bolt.position.y;
	play.frames(120);
	CHECK(bolt.isVisible);
	CHECK(bolt.position.x < 300.0f); // gone off the right, back in on the left
	CHECK(bolt.position.y == Approx(y));
}

TEST_CASE("the wave drops drips, and a drip costs a tug", "[junkstorm]")
{
	Salvage play;
	play.start();
	int most = 0;
	for (int i = 0; i < 300; ++i)
	{
		play.frames(1);
		most = std::max(most, play.dripsInPlay());
	}
	CHECK(most > 0);

	play.noDrips("wave1");
	play.game.despawn("drip");
	play.frames(90); // a tug hit by then has burst and come back

	const float lives = play.player().variable.at("lives");
	Object* made = play.game.spawn("drip");
	INFO("drips in play " << play.dripsInPlay());
	REQUIRE(made);
	Object& drip = *made;
	drip.position = { play.player().position.x + 10.0f, play.player().position.y - 30.0f };
	drip.velocity = { 0.0f, 240.0f };
	play.game.settleSpawns();
	play.frames(15);
	// The tug bursts, out of play, and only then is it lost.
	CHECK_FALSE(play.player().isVisible);
	play.frames(70);
	CHECK(play.player().isVisible);
	CHECK(play.player().variable.at("lives") == lives - 1);
	CHECK(play.dripsInPlay() == 0);
}

TEST_CASE("a shot brings one down, one shot at a time", "[junkstorm]")
{
	Salvage play;
	play.start();
	play.noDrips("wave1");

	Object& bolt = play.junk("wave1", 5);
	bolt.velocity = { 0.0f, 0.0f };
	play.player().position.x = bolt.position.x + bolt.size.x / 2 - play.player().size.x / 2;
	play.tap(KeyCode::Space);
	play.frames(1);
	const Vector2f shot = play.game.object("zap.1").position;
	play.tap(KeyCode::Space);
	play.frames(1);
	CHECK(play.game.object("zap.1").position.y < shot.y);
	play.frames(60);
	CHECK_FALSE(bolt.isVisible);
	CHECK(play.player().variable.at("score") == 20);
}

TEST_CASE("the fuel runs down a second at a time, and running out costs a tug", "[junkstorm]")
{
	Salvage play;
	play.start();
	play.noDrips("wave1");

	const float full = play.fuel();
	play.frames(120);
	CHECK(play.fuel() == Approx(full - 2.0f));

	// Nearly out: the fuel's timer a second from going off.
	played::clocksOf(play.game, play.game.object("fuel")).at(0).counting = true; played::clocksOf(play.game, play.game.object("fuel")).at(0).secondsLeft = 1.0;
	play.frames(1);
	CHECK(play.fuel() == Approx(1));
	play.frames(130);
	CHECK(play.player().variable.at("lives") == 2);
	CHECK(play.fuel() == Approx(full));
}

TEST_CASE("the cans come down at a slant and bounce back up", "[junkstorm]")
{
	Salvage play;
	play.start();
	play.noDrips("wave1");
	play.clear("wave1");
	play.frames(2);
	REQUIRE(play.wave() == "playing.wave2");
	play.noDrips("wave2");

	Object& can = play.junk("wave2", 1);
	CHECK(can.velocity.y > 0.0f);
	can.position.y = 450.0f;
	play.frames(20);
	CHECK(can.velocity.y < 0.0f);
}

TEST_CASE("each wave cleared is the next with the fuel full, and the eighth wins", "[junkstorm]")
{
	Salvage play;
	play.start();
	play.noDrips("wave1"); // a drip that hits fills the fuel again
	play.frames(300);
	CHECK(play.fuel() < 45.0f);

	CHECK_FALSE(play.game.isShown(play.junk("wave2", 1)));

	play.clear("wave1");
	play.frames(2);
	CHECK(play.state() == "playing");
	CHECK(play.wave() == "playing.wave2");
	CHECK(play.fuel() == Approx(45.0f));
	CHECK(play.game.isShown(play.junk("wave2", 1)));
	CHECK(play.game.isAway(play.junk("wave1", 1)));

	for (int wave = 2; wave < 8; ++wave)
	{
		play.clear("wave" + std::to_string(wave));
		play.frames(2);
		CHECK(play.wave() == "playing.wave" + std::to_string(wave + 1));
	}
	play.clear("wave8");
	play.frames(2);
	CHECK(play.state() == "over");
	CHECK(play.game.object("over.message").lookName() == "won");
	CHECK(play.game.isStill(play.player()));

	play.tap(KeyCode::Space);
	CHECK(play.state() == "title");
	CHECK(play.wave() == "playing.wave1");
	CHECK(play.junk("wave1", 1).isVisible);
}

TEST_CASE("each wave is the formation piece with its own speed, rows and score", "[junkstorm]")
{
	Salvage play;
	CHECK(play.junk("wave1", 1).velocity.x == Approx(120.0f));
	CHECK(play.junk("wave1", 1).velocity.y == Approx(0.0f));
	CHECK(play.junk("wave1", 5).position.y == Approx(150.0f));
	CHECK(play.junk("wave2", 1).velocity.x == Approx(120.0f));
	CHECK(play.junk("wave2", 1).velocity.y == Approx(60.0f));
	CHECK(play.junk("wave2", 1).position.y == Approx(60.0f));
	CHECK(play.junk("wave3", 1).velocity.x == Approx(-180.0f));
	CHECK(play.junk("wave3", 8).position.y == Approx(170.0f));

	// a bug scores 40
	play.start();
	play.noDrips("wave1");
	play.clear("wave1");
	play.frames(2);
	play.clear("wave2");
	play.frames(2);
	REQUIRE(play.wave() == "playing.wave3");
	play.noDrips("wave3");
	Object& bug = play.junk("wave3", 5);
	bug.velocity = { 0.0f, 0.0f };
	play.player().position.x = bug.position.x + bug.size.x / 2 - play.player().size.x / 2;
	const float before = play.player().variable.at("score");
	play.tap(KeyCode::Space);
	play.frames(60);
	CHECK_FALSE(bug.isVisible);
	CHECK(play.player().variable.at("score") == before + 40);
}

TEST_CASE("paused, the game is drawn still underneath and does not move", "[junkstorm]")
{
	Salvage play;
	play.start();
	play.noDrips("wave1");
	play.frames(5);

	Object& bolt = play.junk("wave1", 1);
	const float x = bolt.position.x;
	const float fuel = play.fuel();
	play.tap(KeyCode::Pause);
	REQUIRE(play.state() == "paused");
	play.frames(120);
	CHECK(bolt.position.x == Approx(x));
	CHECK(play.fuel() == Approx(fuel));
	CHECK(play.game.isStill(bolt));
	CHECK(play.game.isStill(play.player()));

	play.tap(KeyCode::Pause);
	play.frames(1);
	CHECK(play.state() == "playing");
	CHECK(bolt.position.x != Approx(x));
}

TEST_CASE("the fuel left is a bonus, and its bar is covered as it runs down", "[junkstorm]")
{
	Salvage play;
	play.start();
	play.noDrips("wave1");

	Object& cover = play.game.object("cover");
	const float full = cover.position.x;
	play.frames(600);
	CHECK(cover.position.x < full);
	CHECK(cover.position.x == Approx(full - 360.0f * (45.0f - play.fuel()) / 45.0f).margin(9.0f));

	const float left = play.fuel();
	play.clear("wave1");
	play.frames(2);
	CHECK(play.player().variable.at("score") == Approx(left * 10.0f));
}

TEST_CASE("the shot is steered with the tug", "[junkstorm]")
{
	Salvage play;
	play.start();
	play.noDrips("wave1");

	play.tap(KeyCode::Space);
	play.frames(2);
	Object& zap = play.game.object("zap.1");
	REQUIRE(zap.isVisible);
	play.engine.handleKeyPressed(KeyCode::A);
	play.frames(10);
	play.engine.handleKeyReleased(KeyCode::A);
	play.frames(1);
	CHECK(zap.position.x == Approx(play.player().position.x + 16.5f));
}
