// test_pinball.cpp
// XML Game Engine
// author: beefviper
// date: Oct 31, 2026
//
// Catch2 tests for pinball.xml: the ball waits on the plunger, Space held
// pulls it back and let go shoots the ball up the lane, a flipper sends a
// ball coming down onto it back up the table, bumpers and lanes score, and
// a ball down the drain costs one of three. A ball comes to rest at ten
// frames a second as at sixty.

#include "played.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <cmath>

using namespace xge;
using Catch::Approx;
using played::Played;

namespace
{
	struct Table : Played
	{
		Table() : Played("descriptions/pinball.xml")
		{
			tap(KeyCode::Num1);
			frames(3);
		}

		Object& ball() { return get("ball"); }
		float table(const char* name) { return get("table").variable.at(name); }
		Vector2f middle(const Object& object) { return object.position + object.size * 0.5f; }

		// count frames, each a tenth of a second: a slow computer's.
		void tenths(int count)
		{
			for (int i = 0; i < count; ++i) { engine.input(); engine.update(0.1f); }
		}

		// The ball's middle put at x, y, going by vx, vy.
		void put(float x, float y, float vx, float vy)
		{
			ball().position = { x - 6.0f, y - 6.0f };
			ball().velocity = { vx, vy };
		}
	};
}

TEST_CASE("pinball.xml: the ball waits on the plunger, and Space held then let go shoots it", "[pinball]")
{
	Table table;
	REQUIRE(table.state() == "playing");
	CHECK(table.middle(table.ball()).x == Approx(445.0f));
	CHECK(table.middle(table.ball()).y == Approx(594.0f));
	CHECK(table.get("plunger").lookName() == "loaded");

	table.engine.handleKeyPressed(KeyCode::Space);
	table.frames(80);
	// Pulled back as far as it goes, the ball sitting on it as it goes.
	CHECK(table.get("plunger").variable.at("power") == Approx(100.0f));
	CHECK(table.middle(table.ball()).y == Approx(614.0f).margin(1.0f));
	table.engine.handleKeyReleased(KeyCode::Space);
	CHECK(table.get("plunger").lookName() == "empty");
	CHECK(table.ball().velocity.y == Approx(-1080.0f));

	// Up the lane, and off the curve at the top into the table.
	for (int i = 0; i < 80 && table.middle(table.ball()).x > 430.0f; ++i) { table.frames(1); }
	CHECK(table.middle(table.ball()).x < 430.0f);
	CHECK(table.middle(table.ball()).y < 130.0f);
	CHECK(table.ball().velocity.x < 0.0f);
}

TEST_CASE("pinball.xml: a flipper sends a ball coming down onto it back up the table", "[pinball]")
{
	Table table;
	// Falling onto the middle of the left flipper.
	table.put(185.0f, 520.0f, 0.0f, 180.0f);
	table.engine.handleKeyPressed(KeyCode::A);
	// One eased stroke of six frames: slow, fast through level, slow again
	// up to 30 above it.
	const Object& flipper = table.get("leftflipper");
	for (const float heading : { 25.98f, 15.0f, 0.0f, 345.0f, 334.02f, 330.0f })
	{
		table.frames(1);
		CHECK(flipper.heading == Approx(heading).margin(0.05f));
	}
	CHECK(table.ball().velocity.y < -360.0f);

	table.frames(20);
	CHECK(table.middle(table.ball()).y < 400.0f);
}

TEST_CASE("pinball.xml: a ball lying on a flipper rolls off it, and through the gap at the bottom", "[pinball]")
{
	Table table;
	table.put(170.0f, 540.0f, 0.0f, 0.0f);
	const float balls = table.table("balls");
	table.frames(200);
	CHECK(table.table("balls") == balls - 1.0f);
	// The next ball, on the plunger.
	CHECK(table.middle(table.ball()).x == Approx(445.0f));
	CHECK(table.get("plunger").lookName() == "loaded");
}

TEST_CASE("pinball.xml: a bumper scores, lights and kicks the ball away faster", "[pinball]")
{
	Table table;
	// Straight down onto the top of the lowest bumper.
	table.put(225.0f, 220.0f, 0.0f, 240.0f);
	for (int i = 0; i < 10 && table.ball().velocity.y > 0.0f; ++i) { table.frames(1); }
	CHECK(table.table("score") == 100.0f);
	CHECK(table.get("bumper3").lookName() == "lit");
	CHECK(table.ball().velocity.y < -240.0f);
	table.frames(12);
	CHECK(table.get("bumper3").lookName() == "dark");
}

TEST_CASE("pinball.xml: the three lanes lit give a bonus, flash and go dark again", "[pinball]")
{
	Table table;
	for (const char* lane : { "lane1", "lane2", "lane3" })
	{
		const Object& it = table.get(lane);
		table.put(it.position.x + 4.0f, it.position.y - 10.0f, 0.0f, 120.0f);
		table.frames(8);
	}
	CHECK(table.table("score") == 1150.0f);
	CHECK(table.table("lit") == 0.0f);
	CHECK(table.get("lane3").lookName() == "flash");
	table.frames(40);
	CHECK(table.get("lane1").lookName() == "dark");
	CHECK(table.table("score") == 1150.0f);
}

TEST_CASE("pinball.xml: the third ball down the drain ends the game", "[pinball]")
{
	Table table;
	for (int i = 0; i < 3; ++i)
	{
		table.put(225.0f, 610.0f, 0.0f, 360.0f);
		table.frames(10);
	}
	CHECK(table.state() == "over");
	table.tap(KeyCode::Space);
	CHECK(table.state() == "title");
}

TEST_CASE("pinball.xml: a ball dropped onto a flipper is never thrown further than it was going", "[pinball]")
{
	Table table;
	table.put(185.0f, 530.0f, 0.0f, 0.0f);
	for (int i = 0; i < 40; ++i)
	{
		const Vector2f was = table.ball().position;
		const float speed = std::hypot(table.ball().velocity.x, table.ball().velocity.y);
		table.frames(1);
		const Vector2f moved = table.ball().position - was;
		CHECK(std::hypot(moved.x, moved.y) <= speed / 60.0f + 1.0f);
	}
}

TEST_CASE("pinball.xml: a ball caught on a raised flipper rolls down to the hinge and comes to rest there", "[pinball]")
{
	Table table;
	table.engine.handleKeyPressed(KeyCode::A);
	table.frames(6);
	table.put(185.0f, 500.0f, 0.0f, 0.0f);
	table.frames(120);
	// Wedged between the flipper and the slope above it: still, not a hair
	// of jitter.
	REQUIRE(table.game.parts().rests.get(table.ball().id).resting);
	const Vector2f settled = table.ball().position;
	CHECK(table.middle(table.ball()).x < 155.0f);
	for (int i = 0; i < 60; ++i)
	{
		table.frames(1);
		CHECK(table.ball().position == settled);
	}

	// Let go, it rolls down the flipper toward the tip, and the next flip
	// sends it up the table.
	table.engine.handleKeyReleased(KeyCode::A);
	table.frames(20);
	CHECK_FALSE(table.game.parts().rests.get(table.ball().id).resting);
	CHECK(table.middle(table.ball()).x > settled.x + 10.0f);
	table.engine.handleKeyPressed(KeyCode::A);
	table.frames(8);
	CHECK(table.ball().velocity.y < -480.0f);
}

TEST_CASE("pinball.xml: at ten frames a second, a ball on a raised flipper still comes to rest", "[pinball]")
{
	Table table;
	table.engine.handleKeyPressed(KeyCode::A);
	table.tenths(2);
	table.put(185.0f, 500.0f, 0.0f, 0.0f);
	table.tenths(40);
	REQUIRE(table.game.parts().rests.get(table.ball().id).resting);
	const Vector2f settled = table.ball().position;
	CHECK(table.middle(table.ball()).x < 155.0f);
	for (int i = 0; i < 20; ++i)
	{
		table.tenths(1);
		CHECK(table.ball().position == settled);
	}
}
