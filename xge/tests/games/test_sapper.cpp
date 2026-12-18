// test_sapper.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026
//
// Catch2 tests for games/descriptions/sapper.xml, the side-on digging game:
// an upright maze, where walkers climb only on ladders and fall where
// nothing holds them up; holes dug in the earth that fill back in; guards
// that hunt over ladders and fall into the holes.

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

	struct Sapper : Played
	{
		Sapper() : Played("descriptions/sapper.xml")
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			frames(1);
		}

		float status(const std::string& name) { return get("status").variable.at(name); }
		Object& sapper() { return get("playing.sapper"); }
		Object& guard(int n) { return get("playing.floors.guards." + std::to_string(n)); }

		// The tile an object's middle is in.
		static int column(const Object& object) { return static_cast<int>(std::floor(middleOf(object).x / kTile)); }
		static int row(const Object& object) { return static_cast<int>(std::floor((middleOf(object).y - kTile) / kTile)); }

		// The earth on that tile.
		Object& earthAt(int c, int r)
		{
			Object* found = nullptr;
			for (Object& object : game.getCurrentObjects())
			{
				if (object.objClass == Name::of("earth") && column(object) == c && row(object) == r) { found = &object; break; }
			}
			INFO("no earth at " << c << ", " << r);
			REQUIRE(found != nullptr);
			return *found;
		}

		// Puts an object in the middle of a tile.
		void put(Object& object, int c, int r)
		{
			object.position = Vector2f{ static_cast<float>(c) * kTile + kTile / 2.0f, kTile + static_cast<float>(r) * kTile + kTile / 2.0f } - sizeOf(object) * 0.5f;
			object.velocity = {};
		}

		void hold(KeyCode key, int count)
		{
			engine.handleKeyPressed(key);
			frames(count);
			engine.handleKeyReleased(key);
			frames(1);
		}

		// The guards out of the way.
		void noGuards()
		{
			guard(1).isVisible = false;
			guard(2).isVisible = false;
		}
	};
}

TEST_CASE("sapper: the sapper starts on the bottom floor, two guards and six kegs about", "[sapper]")
{
	Sapper play;
	CHECK(Sapper::column(play.sapper()) == 7);
	CHECK(Sapper::row(play.sapper()) == 12);
	CHECK(play.count("guards") == 2);
	CHECK(play.count("kegs") == 6);
	CHECK(play.get("playing.door").lookName() == "shut");
}

TEST_CASE("sapper: up only on a ladder, and off the top of it onto the floor above", "[sapper]")
{
	Sapper play;
	play.noGuards();
	// No ladder here: up does nothing.
	play.hold(KeyCode::W, 30);
	CHECK(Sapper::row(play.sapper()) == 12);

	// Along to the ladder, then up it to the floor above.
	play.hold(KeyCode::D, 65);
	REQUIRE(Sapper::column(play.sapper()) == 10);
	play.hold(KeyCode::W, 70);
	CHECK(Sapper::row(play.sapper()) == 9);
	CHECK(Sapper::column(play.sapper()) == 10);

	// Standing on the ladder's top, it does not fall.
	play.frames(30);
	CHECK(Sapper::row(play.sapper()) == 9);
}

TEST_CASE("sapper: a dug hole is open, and fills back in", "[sapper]")
{
	Sapper play;
	play.noGuards();
	Object& earth = play.earthAt(6, 13);
	play.tap(KeyCode::Q);
	play.frames(5);
	CHECK(earth.lookName() == "dug");
	CHECK_FALSE(earth.collisionsOn);

	// Walked into, the hole lets the sapper fall in.
	play.hold(KeyCode::A, 15);
	play.frames(30);
	CHECK(Sapper::column(play.sapper()) == 6);
	CHECK(Sapper::row(play.sapper()) == 13);

	// Out of it before it fills: it fills with nobody in it.
	play.put(play.sapper(), 7, 12);
	play.frames(5 * 60);
	CHECK(earth.lookName() == "whole");
	CHECK(earth.collisionsOn);
	CHECK(play.state() == "playing");
}

TEST_CASE("sapper: caught in a hole as it fills, the sapper loses a life", "[sapper]")
{
	Sapper play;
	play.noGuards();
	play.tap(KeyCode::Q);
	play.frames(5);
	play.hold(KeyCode::A, 15);
	play.frames(5 * 60);
	CHECK(play.state() == "caught");
}

TEST_CASE("sapper: the guards come for the sapper, down the ladders", "[sapper]")
{
	Sapper play;
	for (int i = 0; i < 8 * 60 && play.state() == "playing"; ++i) { play.frames(1); }
	CHECK(play.state() == "caught");
}

TEST_CASE("sapper: a guard falls into a hole, the sapper walks over it, and the earth buries it", "[sapper]")
{
	Sapper play;
	// Guard 2 comes down the left ladder and along the bottom floor.
	play.guard(1).isVisible = false;
	Object& guard = play.guard(2);
	const Vector2f start = guard.position;
	play.frames(100);
	play.tap(KeyCode::Q);
	for (int i = 0; i < 4 * 60 && Sapper::row(guard) != 13; ++i) { play.frames(1); }
	REQUIRE(Sapper::row(guard) == 13);
	REQUIRE(Sapper::column(guard) == 6);
	play.frames(20);

	// Over its head, and on along the floor.
	play.hold(KeyCode::A, 30);
	CHECK(Sapper::row(play.sapper()) == 12);
	CHECK(Sapper::column(play.sapper()) <= 5);
	CHECK(play.state() == "playing");

	// The earth fills in: the guard is buried, and back at the barracks.
	for (int i = 0; i < 5 * 60 && play.status("score") < 300.0f; ++i) { play.frames(1); }
	CHECK(play.status("score") == Approx(300.0f));
	CHECK(guard.position.x == Approx(start.x).margin(4.0f));
	CHECK(play.state() == "playing");
}

TEST_CASE("sapper: the last keg opens the door, and the door leads to the next fort", "[sapper]")
{
	Sapper play;
	play.noGuards();
	const int kegs[][2]{ { 6, 0 }, { 2, 3 }, { 7, 6 }, { 12, 9 }, { 1, 12 }, { 14, 12 } };
	for (const auto& keg : kegs)
	{
		play.put(play.sapper(), keg[0], keg[1]);
		play.frames(2);
	}
	CHECK(play.status("score") == Approx(600.0f));
	CHECK(play.get("playing.door").lookName() == "open");

	play.put(play.sapper(), 0, 0);
	play.frames(2);
	CHECK(play.state() == "cleared");
	play.frames(2 * 60 + 5);
	CHECK(play.state() == "playing");
	CHECK(play.status("fort") == Approx(2.0f));
	CHECK(play.count("kegs") == 6);
}
