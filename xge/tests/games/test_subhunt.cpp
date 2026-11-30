// test_subhunt.cpp
// XML Game Engine
// author: beefviper
// date: Sept 30, 2026
//
// Catch2 tests for games/descriptions/subhunt.xml, played through a real
// xge::Engine with no window and the keys a player would press: a pair of
// barrels <spawn>ed off both sides of the boat, submarines in four lanes
// worth more the deeper they run, the mines they lay rising under the
// boat, a plume where a submarine goes down, the clock and the boats.

#include "played.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <string>

using namespace xge;
using namespace played;
using Catch::Approx;

namespace
{
	struct Hunt : Played
	{
		Hunt() : Played("descriptions/subhunt.xml")
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
		}

		float status(const char* name) { return get("status").variable.at(name); }

		// Every submarine held still where it is.
		void stillWater()
		{
			for (auto& object : game.getCurrentObjects())
			{
				if (object.objClass == "sub") { object.velocity = {}; }
			}
		}
	};
}

TEST_CASE("subhunt.xml loads a boat, ten submarines in four lanes, and no barrels or mines until they are spawned", "[subhunt]")
{
	Hunt hunt;

	int subs = 0;
	for (const auto& object : hunt.game.getCurrentObjects())
	{
		if (object.objClass == "sub") { ++subs; }
	}
	CHECK(subs == 10);
	CHECK(hunt.count("barrel") == 0);
	CHECK(hunt.count("mine") == 0);
	CHECK_FALSE(hunt.get("barrel").exists);
	CHECK(hunt.status("time") == 90.0f);
	CHECK(hunt.status("boats") == 3.0f);

	// Deeper lanes are worth more.
	CHECK(hunt.get("lane1.1.1").variable.at("worth") == 20.0f);
	CHECK(hunt.get("lane4.1.1").variable.at("worth") == 80.0f);
	CHECK(hunt.get("lane4.1.1").position.y > hunt.get("lane1.1.1").position.y);
}

TEST_CASE("Space drops a pair, one off each side of the boat, sinking slowly", "[subhunt]")
{
	Hunt hunt;
	const Object& boat = hunt.get("boat");

	hunt.tap(KeyCode::Space);
	hunt.frames(1);

	REQUIRE(hunt.count("barrel") == 2);
	const Object& left = hunt.get("barrel.1");
	const Object& right = hunt.get("barrel.2");
	CHECK(left.objClass == "barrel");
	CHECK(left.position.x + left.size.x / 2 == Approx(boat.position.x + 6));
	CHECK(right.position.x + right.size.x / 2 == Approx(boat.position.x + boat.size.x - 6));
	CHECK(left.velocity.y == Approx(120));

	// Three pairs in the water at most.
	hunt.tap(KeyCode::Space);
	hunt.tap(KeyCode::Space);
	hunt.tap(KeyCode::Space);
	hunt.frames(1);
	CHECK(hunt.count("barrel") == 6);
	CHECK(hunt.has("barrel.6"));
	CHECK_FALSE(hunt.has("barrel.7"));
}

TEST_CASE("held keys slide the boat, and it stops at the sides", "[subhunt]")
{
	Hunt hunt;
	const Object& boat = hunt.get("boat");
	const float start = boat.position.x;

	hunt.engine.handleKeyPressed(KeyCode::A);
	hunt.frames(10);
	CHECK(boat.position.x == Approx(start - 40));
	hunt.frames(200);
	hunt.engine.handleKeyReleased(KeyCode::A);
	CHECK(boat.position.x == Approx(0));
}

TEST_CASE("a barrel sinks a submarine for its lane's worth, with a plume where it went down", "[subhunt]")
{
	Hunt hunt;
	hunt.stillWater();
	Object& deep = hunt.get("lane4.1.1");
	deep.position.x = 300;

	hunt.tap(KeyCode::Space);
	hunt.frames(1);
	hunt.get("barrel.1").position = { deep.position.x + deep.size.x / 2, deep.position.y - 10 };
	hunt.game.despawn(hunt.get("barrel.2")); // out of the way
	hunt.frames(10);

	CHECK_FALSE(deep.isVisible);
	CHECK(hunt.status("score") == 80.0f);
	CHECK_FALSE(hunt.has("barrel.1"));
	CHECK(hunt.count("barrel") == 0);
	CHECK(hunt.has("plume.1"));
	hunt.frames(40);
	CHECK_FALSE(hunt.has("plume.1"));

	// It comes back into its lane, on the playing state's timer at two seconds.
	hunt.frames(80);
	CHECK(deep.isVisible);
	CHECK(deep.position.y == Approx(440));
}

TEST_CASE("a mine laid by a submarine rises, and one under the boat costs a boat", "[subhunt]")
{
	Hunt hunt;
	hunt.stillWater();
	const Object& boat = hunt.get("boat");

	// Out in the open it goes off at the top of the water.
	const auto lay = [&](float x)
	{
		Object* mine = hunt.game.spawn("mine");
		REQUIRE(mine);
		mine->position = { x, 130 };
		const std::string name = mine->name;
		hunt.game.settleSpawns();
		return name;
	};
	const std::string open = lay(20);
	CHECK(hunt.get(open).velocity.y == Approx(-72.0f));
	hunt.frames(40);
	CHECK_FALSE(hunt.has(open));
	CHECK(hunt.status("boats") == 3.0f);

	// Under the boat it costs a boat.
	const std::string under = lay(boat.position.x + boat.size.x / 2);
	hunt.frames(40);
	CHECK_FALSE(hunt.has(under));
	CHECK(hunt.status("boats") == 2.0f);

	// The submarines lay them on their own.
	int laid = 0;
	for (int frame = 0; frame < 600 && laid == 0; ++frame)
	{
		hunt.frames(1);
		laid = hunt.count("mine");
	}
	CHECK(laid > 0);
}

TEST_CASE("the hunt ends when the clock runs out or the boats are gone, Space goes back to the title, and 1 starts again", "[subhunt]")
{
	Hunt hunt;
	hunt.frames(120);
	CHECK(hunt.status("time") == 88.0f);

	hunt.get("status").variable.at("boats") = 0;
	hunt.frames(1);
	CHECK(hunt.state() == "over");
	CHECK(hunt.game.isStill(hunt.get("boat")));

	hunt.tap(KeyCode::Space);
	CHECK(hunt.state() == "title");
	CHECK(hunt.status("boats") == 3.0f);
	CHECK(hunt.status("time") == 90.0f);

	hunt.tap(KeyCode::Num1);
	hunt.get("status").variable.at("time") = 1;
	hunt.frames(61);
	CHECK(hunt.state() == "over");
}

TEST_CASE("paused, the sea is drawn still", "[subhunt]")
{
	Hunt hunt;
	const Object& sub = hunt.get("lane1.1.1");
	hunt.frames(5);
	const float x = sub.position.x;

	hunt.tap(KeyCode::Pause);
	REQUIRE(hunt.state() == "paused");
	hunt.frames(30);
	CHECK(sub.position.x == x);
	CHECK(hunt.game.isStill(sub));

	hunt.tap(KeyCode::Pause);
	hunt.frames(5);
	CHECK(sub.position.x != x);
}
