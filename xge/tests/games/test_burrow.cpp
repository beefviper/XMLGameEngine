// test_burrow.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026
//
// Catch2 tests for games/descriptions/burrow.xml, the digging game: a mole
// walks the map, and soil it touches dies (digging); bugs hunt it along the
// tunnels, or as eyes through the soil; a stone dug under drops.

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

	struct Burrow : Played
	{
		Burrow() : Played("descriptions/burrow.xml")
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			frames(1);
		}

		float status(const std::string& name) { return get("status").variable.at(name); }
		Object& mole() { return get("playing.mole"); }

		// The tile an object's middle is in.
		static int column(const Object& object) { return static_cast<int>(std::floor(middleOf(object).x / kTile)); }
		static int row(const Object& object) { return static_cast<int>(std::floor((middleOf(object).y - kTile) / kTile)); }

		// Whether that tile still holds soil.
		bool soilAt(int c, int r)
		{
			for (const Object& object : game.getCurrentObjects())
			{
				if (object.objClass == Name::of("soil") && object.isVisible && column(object) == c && row(object) == r) { return true; }
			}
			return false;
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
	};
}

TEST_CASE("burrow: the mole starts on the lawn, the bugs asleep in the soil", "[burrow]")
{
	Burrow play;
	CHECK(Burrow::column(play.mole()) == 7);
	CHECK(Burrow::row(play.mole()) == 1);
	CHECK(play.count("bugs") == 4);
	CHECK(play.count("stones") == 5);
	CHECK(play.soilAt(7, 2));
	CHECK_FALSE(play.soilAt(7, 1));
}

TEST_CASE("burrow: the mole digs the soil it walks into, and stops when let go", "[burrow]")
{
	Burrow play;
	play.hold(KeyCode::Down, 40);
	CHECK_FALSE(play.soilAt(7, 2));
	CHECK(play.status("score") >= 10.0f);
	CHECK(Burrow::row(play.mole()) >= 2);

	// Let go, it stands still.
	const Vector2f here = play.mole().position;
	play.frames(20);
	CHECK(play.mole().position.x == Approx(here.x));
	CHECK(play.mole().position.y == Approx(here.y));
}

TEST_CASE("burrow: an awake bug keeps to its pocket while no tunnel leads out", "[burrow]")
{
	Burrow play;
	Object& beetle = play.get("playing.ground.beetles.1");
	for (int i = 0; i < 180; ++i)
	{
		play.frames(1);
		REQUIRE(beetle.lookName() == "awake");
		REQUIRE(Burrow::row(beetle) == 4);
		REQUIRE(Burrow::column(beetle) >= 6);
		REQUIRE(Burrow::column(beetle) <= 9);
	}
}

TEST_CASE("burrow: a restless bug burrows through the soil as eyes and comes out into a tunnel", "[burrow]")
{
	Burrow play;
	// The beetles out of the way, so the grub is first to the mole.
	play.get("playing.ground.beetles.1").isVisible = false;
	play.get("playing.ground.beetles.2").isVisible = false;
	Object& grub = play.get("playing.ground.grubs.1");
	play.frames(4 * 60 + 10);
	CHECK(grub.lookName() == "eyes");

	// Through the soil, towards the mole on the lawn, then awake in the open.
	bool outInTunnel = false;
	for (int i = 0; i < 10 * 60 && play.state() == "playing"; ++i)
	{
		play.frames(1);
		if (grub.lookName() == "awake")
		{
			CHECK_FALSE(play.soilAt(Burrow::column(grub), Burrow::row(grub)));
			outInTunnel = true;
			break;
		}
	}
	CHECK(outInTunnel);
}

TEST_CASE("burrow: three puffs before it comes round clear a bug", "[burrow]")
{
	Burrow play;
	// A tunnel from the lawn down to the beetles' pocket; the mole stays up
	// at its top, facing down.
	play.hold(KeyCode::Down, 40);
	REQUIRE_FALSE(play.soilAt(7, 3));
	play.hold(KeyCode::Up, 40);
	REQUIRE(Burrow::row(play.mole()) == 1);
	play.hold(KeyCode::Down, 1);

	Object& beetle = play.get("playing.ground.beetles.1");
	play.put(beetle, 7, 3);
	play.tap(KeyCode::Space);
	play.frames(20);
	CHECK(beetle.lookName() == "dazed");
	CHECK(beetle.variable.at("hits") == Approx(1.0f));
	play.tap(KeyCode::Space);
	play.frames(20);
	play.tap(KeyCode::Space);
	play.frames(20);
	CHECK_FALSE(beetle.isVisible);
	CHECK(play.status("score") >= 200.0f);
	CHECK(play.state() == "playing");
}

TEST_CASE("burrow: a dazed bug comes round", "[burrow]")
{
	Burrow play;
	play.hold(KeyCode::Down, 40);
	play.hold(KeyCode::Up, 40);
	play.hold(KeyCode::Down, 1);
	Object& beetle = play.get("playing.ground.beetles.1");
	play.put(beetle, 7, 3);
	play.tap(KeyCode::Space);
	play.frames(20);
	REQUIRE(beetle.lookName() == "dazed");
	play.frames(110);
	CHECK(beetle.lookName() == "awake");
	CHECK(beetle.variable.at("hits") == Approx(0.0f));
}

TEST_CASE("burrow: dug under, a stone rocks, drops and breaks on the soil below", "[burrow]")
{
	Burrow play;
	Object& stone = play.get("playing.ground.stones.1");
	REQUIRE(Burrow::column(stone) == 3);
	REQUIRE(Burrow::row(stone) == 3);

	// Down a tile, left to column 2, down to row 4, then right under the stone and on.
	play.hold(KeyCode::Down, 20);
	play.hold(KeyCode::Left, 100);
	REQUIRE(Burrow::column(play.mole()) == 2);
	play.hold(KeyCode::Down, 40);
	REQUIRE(Burrow::row(play.mole()) == 4);
	play.hold(KeyCode::Right, 15);
	CHECK(stone.lookName() == "rocking");
	play.hold(KeyCode::Right, 25);
	REQUIRE(Burrow::column(play.mole()) == 4);

	play.frames(60);
	CHECK_FALSE(stone.isVisible);
	CHECK(play.state() == "playing");
}

TEST_CASE("burrow: a falling stone crushes a bug under it", "[burrow]")
{
	Burrow play;
	Object& stone = play.get("playing.ground.stones.1");
	play.hold(KeyCode::Down, 20);
	play.hold(KeyCode::Left, 100);
	play.hold(KeyCode::Down, 40);
	play.hold(KeyCode::Right, 15);
	REQUIRE(stone.lookName() == "rocking");

	// The mole away up on the lawn; as the stone drops, a beetle comes
	// along under it.
	play.put(play.mole(), 12, 1);
	for (int i = 0; i < 60 && stone.lookName() != "falling"; ++i) { play.frames(1); }
	REQUIRE(stone.lookName() == "falling");
	Object& beetle = play.get("playing.ground.beetles.1");
	play.put(beetle, 3, 4);
	play.frames(30);
	CHECK_FALSE(beetle.isVisible);
	CHECK(play.status("score") >= 1000.0f);
}

TEST_CASE("burrow: an awake bug touching the mole catches it", "[burrow]")
{
	Burrow play;
	Object& beetle = play.get("playing.ground.beetles.1");
	play.put(beetle, 9, 1);
	play.frames(60);
	CHECK(play.state() == "caught");
	play.frames(100);
	CHECK(play.state() == "playing");
	CHECK(play.status("lives") == Approx(2.0f));
	CHECK(Burrow::row(play.get("playing.ground.beetles.1")) == 4);
}
