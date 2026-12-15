// test_sunwell.cpp
// XML Game Engine
// author: beefviper
// date: Dec 15, 2026
//
// Catch2 tests for games/descriptions/sunwell.xml, the duel round a star:
// ships and torpedoes pulled by it (<pull>), ships written <off /> that
// start phased out and turn <touchable /> on a timer, and <untouchable />
// to phase out through the star, a torpedo or the other ship.

#include "played.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <cmath>
#include <string>

using namespace xge;
using played::Played;
using Catch::Approx;

namespace
{
	// sunwell.xml's phasetime, 1.5 seconds, and a little over.
	constexpr int kPhaseFrames = 100;

	struct Duel : Played
	{
		Duel() : Played("descriptions/sunwell.xml")
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			frames(1);
		}

		float hits(const std::string& ship) { return get(ship).variable.at("hits"); }
		float phases(const std::string& ship) { return get(ship).variable.at("phases"); }

		// The ship's middle on the star's.
		void intoStar(const std::string& ship)
		{
			Object& it = get(ship);
			const Object& star = get("star");
			it.position.x = star.position.x + star.size.x / 2.0f - it.size.x / 2.0f;
			it.position.y = star.position.y + star.size.y / 2.0f - it.size.y / 2.0f;
			frames(2);
		}
	};
}

TEST_CASE("each ship falls round the star from the start, phased out until it is touchable", "[sunwell]")
{
	Duel play;
	Object& ship = play.get("ship1");
	CHECK(ship.lookName() == "phased");
	CHECK_FALSE(ship.collisionsOn);
	// The star's pull bends its course: it swings toward the middle.
	const float startX = ship.velocity.x;
	play.frames(30);
	CHECK(ship.velocity.x > startX + 20.0f);

	play.frames(kPhaseFrames);
	CHECK(ship.lookName() == "ship");
	CHECK(ship.collisionsOn);
	CHECK(play.get("ship2").collisionsOn);
}

TEST_CASE("a ship flown into the star is a point for the other, and comes back phased", "[sunwell]")
{
	Duel play;
	play.frames(kPhaseFrames);
	const float startX = play.game.startOf(play.get("ship1")).position.x;
	play.intoStar("ship1");
	CHECK(play.hits("ship2") == Approx(1.0f));
	CHECK(play.hits("ship1") == Approx(0.0f));
	Object& ship = play.get("ship1");
	CHECK(std::abs(ship.position.x - startX) < 10.0f);
	CHECK(ship.lookName() == "phased");
	CHECK_FALSE(ship.collisionsOn);

	// A phased ship passes through the star.
	play.intoStar("ship1");
	CHECK(play.hits("ship2") == Approx(1.0f));
}

TEST_CASE("phased out, a ship passes through the star; a second and a half on it is touchable again", "[sunwell]")
{
	Duel play;
	play.frames(kPhaseFrames);
	play.tap(KeyCode::S);
	play.frames(1);
	Object& ship = play.get("ship1");
	CHECK(ship.lookName() == "phased");
	CHECK_FALSE(ship.collisionsOn);
	CHECK(play.phases("ship1") == Approx(2.0f));
	play.intoStar("ship1");
	CHECK(play.hits("ship2") == Approx(0.0f));

	play.frames(kPhaseFrames);
	CHECK(ship.lookName() == "ship");
	CHECK(ship.collisionsOn);
}

TEST_CASE("a torpedo that hits the other ship is a point for the one that fired it", "[sunwell]")
{
	Duel play;
	play.frames(kPhaseFrames);
	Object& shooter = play.get("ship1");
	Object& target = play.get("ship2");
	// The other ship just ahead of the nose, both still.
	shooter.velocity = {};
	target.velocity = {};
	target.position = { shooter.position.x, shooter.position.y - 50.0f };
	play.tap(KeyCode::F);
	play.frames(8);
	CHECK(play.hits("ship1") == Approx(1.0f));
	CHECK(target.lookName() == "phased");
}

TEST_CASE("a ship phases out three times a round, and no more", "[sunwell]")
{
	Duel play;
	for (int phase = 0; phase < 3; ++phase)
	{
		play.frames(kPhaseFrames);
		play.tap(KeyCode::Down);
		play.frames(1);
		CHECK(play.get("ship2").lookName() == "phased");
	}
	CHECK(play.phases("ship2") == Approx(0.0f));
	play.frames(kPhaseFrames);
	play.tap(KeyCode::Down);
	play.frames(1);
	CHECK(play.get("ship2").lookName() == "ship");
	CHECK(play.get("ship2").collisionsOn);
	CHECK(play.phases("ship2") == Approx(0.0f));
}

TEST_CASE("five points win, and the win screen names the winner", "[sunwell]")
{
	{
		Duel play;
		play.get("ship1").variable["hits"] = 5.0f;
		play.frames(2);
		CHECK(play.state() == "over");
		CHECK(play.get("winner").lookName() == "cyan");
	}
	{
		Duel play;
		play.get("ship2").variable["hits"] = 5.0f;
		play.frames(2);
		CHECK(play.state() == "over");
		CHECK(play.get("winner").lookName() == "magenta");
	}
}
