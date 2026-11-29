// test_cubehop.cpp
// XML Game Engine
// author: beefviper
// date: Nov 29, 2026
//
// Catch2 tests for games/descriptions/cubehop.xml, played frame by frame: a
// hop that arcs up and lands on the next block and turns it green, the
// mirror that turns Pip going left, a hop off the stack, the hornet
// hatching and hunting, and a balloon.

#include "played.h"
#include "play/executor.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

using namespace xge;
using namespace played;
using Catch::Approx;

namespace
{
	// The game started, with the pebble and the hornet out of the way.
	struct CubeHop : Played
	{
		CubeHop() : Played("descriptions/cubehop.xml")
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			for (const char* enemy : { "pebble", "hornet" })
			{
				get(enemy).isVisible = false;
				get(enemy).collisionsOn = false;
			}
			frames(2);
		}

		Object& pip() { return get("pip"); }
		float score() { return get("player").variable.at("score"); }
		float lives() { return get("player").variable.at("lives"); }

		// One hop, there and landed.
		void hop(KeyCode key)
		{
			tap(key);
			frames(20);
		}
	};
}

TEST_CASE("cubehop.xml: a hop arcs up off its way and lands on the next block, which grows moss", "[cubehop]")
{
	CubeHop play;
	const Vector2f start = play.pip().position;
	REQUIRE(play.score() == Approx(0.0f));

	play.tap(KeyCode::D);
	play.frames(9);
	CHECK(play.pip().isAirborne());
	CHECK(play.pip().altitude == Approx(10.0f).margin(0.5f));
	play.frames(11);
	CHECK_FALSE(play.pip().isAirborne());
	CHECK(play.pip().altitude == 0.0f);
	CHECK(play.pip().position.x == Approx(start.x + 16.0f));
	CHECK(play.pip().position.y == Approx(start.y + 24.0f));
	CHECK(play.pip().lookName() == "front");
	CHECK(play.score() == Approx(25.0f));
	CHECK(play.lives() == Approx(3.0f));

	// Back up turns the top green; down again onto a mossy block scores nothing.
	play.hop(KeyCode::A);
	CHECK(play.pip().position == start);
	play.hop(KeyCode::D);
	CHECK(play.score() == Approx(50.0f));
	CHECK(play.lives() == Approx(3.0f));
	CHECK(play.pip().lookName() == "front");
}

TEST_CASE("cubehop.xml: going left Pip is drawn the other way round", "[cubehop][mirror]")
{
	CubeHop play;
	CHECK_FALSE(play.pip().mirror.flipped);
	play.hop(KeyCode::S);
	CHECK(play.pip().mirror.flipped);
	CHECK(play.pip().lookName() == "front");
	play.hop(KeyCode::W);
	CHECK_FALSE(play.pip().mirror.flipped);
	CHECK(play.pip().lookName() == "back");
	play.hop(KeyCode::A);
	CHECK(play.pip().mirror.flipped);
	CHECK(play.pip().lookName() == "back");
}

TEST_CASE("cubehop.xml: a hop down a diagonal turns the block landed on green, and one off the stack costs a life", "[cubehop]")
{
	Played play("descriptions/cubehop.xml");
	play.tap(KeyCode::Num1);
	REQUIRE(play.state() == "playing");

	// The pebble and the hornet out of the way, where their hops go nowhere.
	for (const char* enemy : { "pebble", "hornet" })
	{
		play.get(enemy).position = { 232, 210 };
		play.game.startFor(play.get(enemy)).position = { 232, 210 };
	}

	// A hop takes 0.3 seconds, 18 frames, through the air.
	const auto hop = [&](KeyCode key)
	{
		play.tap(key);
		play.frames(19);
	};

	// The blocks above the bottom row are numbered in reading order: 1 the top,
	// 2 and 3 the row below.
	play.tap(KeyCode::D);
	play.frames(8);
	CHECK(play.get("pip").isAirborne());
	CHECK(play.get("upper.3").lookName() == "bare"); // not until Pip lands
	play.frames(11);
	CHECK(play.get("pip").position.x == Approx(136));
	CHECK(play.get("pip").position.y == Approx(62));
	CHECK(play.get("pip").lookName() == "front");
	CHECK(play.get("upper.3").lookName() == "mossy");
	CHECK(play.get("upper.2").lookName() == "bare");
	CHECK(play.get("upper.1").lookName() == "bare");
	CHECK(play.get("player").variable.at("score") == Approx(25));

	// Down and left: only the top Pip lands on is touched.
	hop(KeyCode::S);
	CHECK(play.get("upper.5").lookName() == "mossy");
	CHECK(play.get("upper.2").lookName() == "bare");
	CHECK(play.get("upper.1").lookName() == "bare");
	CHECK(play.get("player").variable.at("score") == Approx(50));

	// Back up onto the top, and a second landing on a mossy block scores nothing.
	hop(KeyCode::W);
	hop(KeyCode::A);
	CHECK(play.get("pip").lookName() == "back");
	CHECK(play.get("pip").mirror.flipped);
	CHECK(play.get("upper.1").lookName() == "mossy");
	CHECK(play.get("player").variable.at("score") == Approx(75));
	hop(KeyCode::D);
	hop(KeyCode::A);
	CHECK(play.get("player").variable.at("score") == Approx(75));

	// Up and left off the top: into the drop, and Pip falls away out of sight.
	hop(KeyCode::A);
	CHECK(play.state() == "fell");
	CHECK_FALSE(play.get("pip").isVisible);
	CHECK(play.get("player").variable.at("lives") == Approx(3));
	play.frames(75);
	CHECK(play.state() == "playing");
	CHECK(play.get("player").variable.at("lives") == Approx(2));
	CHECK(play.get("pip").position.x == Approx(120));
	CHECK(play.get("pip").position.y == Approx(38));
}

TEST_CASE("cubehop.xml: the hornet hatches on the bottom row and hunts Pip a hop at a time", "[cubehop]")
{
	Played play("descriptions/cubehop.xml");
	play.tap(KeyCode::Num1);
	REQUIRE(play.state() == "playing");
	play.get("pebble").position = { 232, 210 };
	play.game.startFor(play.get("pebble")).position = { 232, 210 };

	// The egg, on the left of the sixth row, hops down and left onto the
	// bottom row (that block's top centred at 32, 196) and hatches there.
	Object& hornet = play.get("hornet");
	hornet.position = { 40, 150 };
	CHECK(hornet.lookName() == "egg");
	CommandExecutor executor(play.game);
	executor.executeInput(CmdTriggerAction{ "hornet", "left" }, true);
	play.frames(23);
	CHECK(hornet.position.x == Approx(24));
	CHECK(hornet.position.y == Approx(174));
	CHECK(hornet.lookName() == "hornet");
	CHECK(hornet.variable.at("hatched") == Approx(1));

	// The hornet's hops go the diagonal that lands nearest Pip, up on the
	// top block: up and right each time, a row nearer.
	play.frames(70);
	CHECK(hornet.position.y < 174.0f);
	CHECK(hornet.position.x > 24.0f);
	CHECK(hornet.mirror.flipped); // its pictures face left, and it goes right
	CHECK(play.get("player").variable.at("lives") == Approx(3));

	// Until it lands on Pip: a yelp, everything standing still, then a
	// life, and the hornet back to an egg at the start.
	for (int i = 0; i < 400 && play.state() == "playing"; ++i) { play.frames(1); }
	CHECK(play.state() == "caught");
	CHECK(play.get("player").variable.at("lives") == Approx(3));
	play.frames(95);
	CHECK(play.state() == "playing");
	CHECK(play.get("player").variable.at("lives") < 3.0f);
	CHECK(hornet.lookName() == "egg");
}

TEST_CASE("cubehop.xml: a balloon lifts Pip back to the top once, and the hornet chasing is blown away", "[cubehop]")
{
	Played play("descriptions/cubehop.xml");
	play.tap(KeyCode::Num1);
	REQUIRE(play.state() == "playing");
	for (const char* enemy : { "pebble", "hornet" })
	{
		play.get(enemy).position = { 232, 210 };
		play.game.startFor(play.get(enemy)).position = { 232, 210 };
	}
	Object& pip = play.get("pip");
	Object& hornet = play.get("hornet");

	// On the left block of the sixth row, up and left onto the balloon
	// beside the fifth: back on the top, no life lost, and the hornet,
	// hatched by now, after Pip.
	hornet.variable.at("hatched") = 1.0f;
	pip.position = { 40, 158 };
	play.frames(2);
	const float before = play.get("player").variable.at("score");
	play.tap(KeyCode::A);
	play.frames(20);
	CHECK(pip.position.x == Approx(120));
	CHECK(pip.position.y == Approx(38));
	CHECK(play.get("player").variable.at("lives") == Approx(3));
	CHECK(play.get("balloons.1").lookName() == "used");
	CHECK(play.get("balloons.2").lookName() == "ready");
	// 500 for the hornet, and 25 for the top block Pip is set down on: put
	// there, Pip has moved, so it lands on it as from a hop.
	CHECK(play.get("player").variable.at("score") - before == Approx(525));
	CHECK(hornet.variable.at("hatched") == Approx(0));

	// The balloon is gone: the same hop again falls.
	pip.position = { 40, 158 };
	play.frames(2);
	play.tap(KeyCode::A);
	play.frames(20 + 75);
	CHECK(play.get("player").variable.at("lives") == Approx(2));
}
