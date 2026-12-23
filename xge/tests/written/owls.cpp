// owls.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What owls.xml written out by windows-cpp must do.

#include "owls.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using owls::Game;
using owls::Sky;
using Key = sf::Keyboard::Key;
using Catch::Matchers::WithinAbs;

namespace
{
	void tap(Game& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	}

	void play(Game& game, int frames)
	{
		for (int i = 0; i < frames; ++i) { game.frame(1.0f / 60); }
	}
}

TEST_CASE("each gun shoots its own, the way it is turned, one at a time", "[owls]")
{
	Game game;
	tap(game, Key::A);
	tap(game, Key::A);
	tap(game, Key::B);
	play(game, 1);
	REQUIRE(game.stones.size() == 1);
	REQUIRE(game.pebbles.size() == 1);
	CHECK_THAT(game.stones.front().velocity.x, WithinAbs(200, 0.01));
	CHECK_THAT(game.pebbles.front().velocity.y, WithinAbs(200, 0.01));
	play(game, 180);
	CHECK(game.stones.empty());
	CHECK(game.pebbles.empty());
}

TEST_CASE("an owl at the lamp puts it out until the smoke has gone up", "[owls]")
{
	Game game;
	play(game, 121);
	REQUIRE(game.owls[0].visible);
	game.owls[0].position.x = 51;
	play(game, 3);
	CHECK_FALSE(game.owls[0].visible);
	CHECK_FALSE(game.lamp.visible);
	CHECK(game.smokes.size() == 1);
	play(game, 36);
	CHECK_FALSE(game.lamp.visible);
	play(game, 8);
	CHECK(game.lamp.visible);
	CHECK(game.smokes.empty());
}

TEST_CASE("the next night has another sky and two owls at once", "[owls]")
{
	Game game;
	CHECK(game.sky.size.y == 40);
	game.count.hit = 3;
	play(game, 1);
	CHECK(game.sky.look == Sky::Look::Night2);
	CHECK(game.sky.size.y == 60);
	CHECK(game.count.hit == 0);
	play(game, 93);
	CHECK(game.owls[0].visible);
	CHECK(game.owls[1].visible);
	CHECK(game.owls[1].velocity.x == -200);
	tap(game, Key::R);
	CHECK(game.sky.look == Sky::Look::Night1);
	CHECK_FALSE(game.owls[0].visible);
}
