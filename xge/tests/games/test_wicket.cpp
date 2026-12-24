// test_wicket.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026
//
// Catch2 tests for games/descriptions/wicket.xml, the maze game of swinging
// gates: a gate's bar is a wall to a fox, the rabbit walks through it, and
// its touch swings the gate round.
//
// What games/tests/wicket.xml cannot say yet.

#include "played.h"
#include "play/verbs.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <cmath>
#include <string>

using namespace xge;
using played::Played;
using Catch::Approx;

namespace
{
	constexpr float kTile = 32.0f;

	struct Wicket : Played
	{
		Wicket() : Played("descriptions/wicket.xml")
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			frames(1);
		}

		float status(const std::string& name) { return get("status").variable.at(name); }
		Object& rabbit() { return get("playing.rabbit"); }
		Object& fox(const std::string& name) { return get("playing.garden." + name + ".1"); }

		// The tile an object's middle is in.
		static int column(const Object& object) { return static_cast<int>(std::floor(middleOf(object).x / kTile)); }
		static int row(const Object& object) { return static_cast<int>(std::floor((middleOf(object).y - kTile) / kTile)); }

		// The gate's arm on that tile.
		Object& armAt(int c, int r)
		{
			Object* found = nullptr;
			for (Object& object : game.getCurrentObjects())
			{
				if (object.objClass == Name::of("arm") && column(object) == c && row(object) == r) { found = &object; break; }
			}
			INFO("no arm at " << c << ", " << r);
			REQUIRE(found != nullptr);
			return *found;
		}

		// Whether the arm there is part of the bar: showing it and touching.
		bool bar(int c, int r)
		{
			Object& arm = armAt(c, r);
			return arm.lookName() == "bar" && arm.collisionsOn;
		}

		void put(Object& object, int c, int r)
		{
			object.position = Vector2f{ static_cast<float>(c) * kTile + kTile / 2.0f, kTile + static_cast<float>(r) * kTile + kTile / 2.0f } - sizeOf(object) * 0.5f;
			object.velocity = {};
		}

		void foxesAway(const std::string& keep = "")
		{
			for (const char* name : { "tod", "vixen", "russet", "cub" })
			{
				if (name != keep) { fox(name).isVisible = false; }
			}
		}
	};
}

TEST_CASE("wicket: a fox goes round a bar, never through it", "[wicket]")
{
	Wicket play;
	play.foxesAway("tod");
	Object& tod = play.fox("tod");
	// The rabbit west of the south-west gate, whose bar is across.
	play.put(play.rabbit(), 1, 10);
	bool caught = false;
	for (int i = 0; i < 15 * 60; ++i)
	{
		play.frames(1);
		if (play.state() != "playing") { caught = true; break; }
		REQUIRE_FALSE((Wicket::row(tod) == 10 && Wicket::column(tod) >= 3 && Wicket::column(tod) <= 5));
	}
	CHECK(caught);
	CHECK(play.state() == "caught");
}
