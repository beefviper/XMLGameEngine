// test_ravine.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026
//
// Catch2 tests for games/descriptions/ravine.xml, the swinging game: ropes
// that <sway> about their pivots by themselves, a knot that <carry>s the
// explorer round with the rope, and letting go flinging it at the knot's
// speed.

#include "played.h"
#include "play/verbs.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <cmath>
#include <string>

using namespace xge;
using played::Played;
using Catch::Approx;

namespace
{
	// From a rope's pivot to the middle of its knot, hanging straight down.
	constexpr float kToKnot = 172.0f;

	struct Ravine : Played
	{
		Ravine() : Played("descriptions/ravine.xml")
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			frames(1);
		}

		float status(const std::string& name) { return get("status").variable.at(name); }
		Object& explorer() { return get("playing.explorer"); }
		Object& rope(const std::string& name) { return get("playing." + name + ".1"); }

		// Where the rope's knot is now.
		static Vector2f knotOf(const Object& rope) { return rope.pivotOnScreen() + turnedBy(Vector2f{ 0.0f, kToKnot }, rope.heading); }

		// The explorer's middle put on a point, still.
		void putAt(const Vector2f& middle)
		{
			explorer().position = middle - sizeOf(explorer()) * 0.5f;
			explorer().velocity = {};
		}

		// The rope's heading as a turn from straight down, -180 to 180.
		static float swayOf(const Object& rope) { return rope.heading > 180.0f ? rope.heading - 360.0f : rope.heading; }
	};
}

TEST_CASE("ravine: the explorer on the near cliff, three ropes, three fruit", "[ravine]")
{
	Ravine play;
	CHECK(play.explorer().position.x < 100.0f);
	CHECK(play.count("ropes") == 3);
	CHECK(play.count("fruit") == 3);
	CHECK(play.explorer().variable.at("hanging") == Approx(0.0f));
}

TEST_CASE("ravine: a rope sways by itself, as far each way, and back in its time", "[ravine]")
{
	Ravine play;
	Object& first = play.rope("first");
	float least = 0.0f;
	float most = 0.0f;
	const Vector2f pivot = first.pivotOnScreen();
	// 2.4 seconds there and back.
	for (int i = 0; i < 144; ++i)
	{
		play.frames(1);
		least = std::min(least, Ravine::swayOf(first));
		most = std::max(most, Ravine::swayOf(first));
		// Turning about its top, which stays where it is.
		REQUIRE(first.pivotOnScreen().x == Approx(pivot.x).margin(2.0f));
		REQUIRE(first.pivotOnScreen().y == Approx(pivot.y).margin(2.0f));
	}
	CHECK(most == Approx(35.0f).margin(1.0f));
	CHECK(least == Approx(-35.0f).margin(1.0f));
	CHECK(std::abs(Ravine::swayOf(first)) < 3.0f);
}

TEST_CASE("ravine: caught by the knot, the explorer goes round with the rope", "[ravine]")
{
	Ravine play;
	Object& second = play.rope("second");
	play.putAt(Ravine::knotOf(second));
	play.frames(2);
	REQUIRE(play.explorer().variable.at("hanging") == Approx(1.0f));

	for (int i = 0; i < 90; ++i)
	{
		play.frames(1);
		const Vector2f fromPivot = middleOf(play.explorer()) - second.pivotOnScreen();
		REQUIRE(std::sqrt(fromPivot.x * fromPivot.x + fromPivot.y * fromPivot.y) == Approx(kToKnot).margin(12.0f));
	}
	CHECK(play.state() == "playing");
}

TEST_CASE("ravine: let go, the explorer flies off as fast as the knot was going", "[ravine]")
{
	Ravine play;
	Object& second = play.rope("second");
	// No other rope to catch it.
	play.rope("first").collisionsOn = false;
	play.rope("third").collisionsOn = false;
	// Caught at the bottom of the sway, going fastest.
	play.putAt(Ravine::knotOf(second));
	play.frames(2);
	REQUIRE(play.explorer().variable.at("hanging") == Approx(1.0f));
	const Vector2f knotSpeed = play.explorer().velocity;
	REQUIRE(std::abs(knotSpeed.x) > 50.0f);

	play.tap(KeyCode::Space);
	CHECK(play.explorer().variable.at("hanging") == Approx(0.0f));
	// Sideways it keeps the knot's speed as it falls.
	const float x = play.explorer().position.x;
	play.frames(10);
	CHECK((play.explorer().position.x - x) * knotSpeed.x > 0.0f);
	CHECK(std::abs(play.explorer().velocity.x) == Approx(std::abs(knotSpeed.x)).margin(30.0f));

	// Nothing under it: into the river.
	for (int i = 0; i < 120 && play.state() == "playing"; ++i) { play.frames(1); }
	CHECK(play.state() == "fallen");
	play.frames(100);
	CHECK(play.status("lives") == Approx(2.0f));
	CHECK(play.explorer().position.x < 100.0f);
}

TEST_CASE("ravine: down on the far cliff, the crossing banks the bonus", "[ravine]")
{
	Ravine play;
	play.frames(60);
	const float bonus = play.status("bonus");
	REQUIRE(bonus < 1000.0f);
	play.putAt(Vector2f{ 580.0f, 260.0f });
	for (int i = 0; i < 60 && play.state() == "playing"; ++i) { play.frames(1); }
	CHECK(play.state() == "crossed");
	CHECK(play.status("score") >= bonus - 10.0f);
	CHECK(play.status("crossings") == Approx(1.0f));
	play.frames(125);
	CHECK(play.state() == "playing");
	CHECK(play.status("bonus") >= 990.0f);
}

TEST_CASE("ravine: run, jump to the first rope, and on across the gorge", "[ravine]")
{
	Ravine play;
	// Timed as a person would: off the cliff's edge with a run, and let go
	// as each rope swings forward.
	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(36);
	play.tap(KeyCode::Space);
	play.frames(3);
	play.engine.handleKeyReleased(KeyCode::D);
	bool held = false;
	for (int i = 0; i < 60 && !held; ++i)
	{
		play.frames(1);
		held = play.explorer().variable.at("hanging") == 1.0f;
	}
	CHECK(held);
	CHECK(play.state() == "playing");
}
