// hounds.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What hounds.xml written out by windows-cpp must do.

#include "hounds.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <cmath>

using hounds::Game;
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

TEST_CASE("the hounds come for the fox, turned to it, and stop a little way off", "[hounds]")
{
	Game game;
	play(game, 2);
	CHECK_THAT(game.closer[0].heading, WithinAbs(133, 5));
	for (Thing& dart : game.darts) { dart.position = { 0, 299 }; }
	for (int i = 0; i < 300; ++i)
	{
		game.gun.timer = 1;
		play(game, 1);
	}
	CHECK_THAT(distance(game.closer[0], game.fox), WithinAbs(40, 0.5));
	CHECK(game.closer[0].velocity == sf::Vector2f{});
	CHECK_FALSE(game.farther[0].visible);
}

TEST_CASE("the gun turns to the nearest hound and shoots, the second dart on the wire", "[hounds]")
{
	Game game;
	play(game, 49);
	REQUIRE(game.darts.size() == 1);
	CHECK(game.darts.front().number == 1);
	CHECK_FALSE(game.wire.visible);
	CHECK(game.gun.heading > 270);
	CHECK_THAT(std::hypot(game.darts.front().velocity.x, game.darts.front().velocity.y), WithinAbs(150, 0.01));
	for (int i = 0; i < 48; ++i)
	{
		game.darts.front().position = { 390, 290 };
		play(game, 1);
	}
	REQUIRE(game.darts.size() == 2);
	CHECK(game.wire.visible);
	// the first gone, the second is the second still
	game.darts.front().position = { -10, 0 };
	play(game, 1);
	CHECK(game.wire.visible);
}

TEST_CASE("a hound hit runs from its kennel again", "[hounds]")
{
	Game game;
	play(game, 49);
	REQUIRE(game.darts.size() == 1);
	game.closer[1].position = { 100, 100 };
	game.darts.front().position = game.closer[1].position + game.closer[1].size / 2.0f;
	play(game, 1);
	CHECK(game.tally.hit == 1);
	CHECK(game.closer[1].position == sf::Vector2f{ 20, 20 });
	CHECK(game.darts.empty());
}

TEST_CASE("at dusk the kite is down and the far ones are out", "[hounds]")
{
	Game game;
	CHECK(game.string.visible);
	play(game, 481);
	CHECK_FALSE(game.kite.visible);
	CHECK_FALSE(game.string.visible);
	CHECK(game.farther[2].visible);
	tap(game, Key::R);
	CHECK(game.kite.visible);
	CHECK_FALSE(game.farther[2].visible);
}
