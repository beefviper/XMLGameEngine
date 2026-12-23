// hose.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What hose.xml written out by windows-cpp must do.

#include "hose.h"

#include <catch2/catch_test_macros.hpp>

using hose::Game;
using Key = sf::Keyboard::Key;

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

TEST_CASE("drops leave the hose's top, three at most, the fourth unheard", "[hose]")
{
	Game game(3);
	for (int i = 0; i < 4; ++i) { tap(game, Key::Space); }
	CHECK(game.heard.size() == 3);
	const float top = game.hose.position.y;
	play(game, 1);
	REQUIRE(game.drops.size() == 3);
	CHECK(game.drops.front().position.y == top - 5);
	play(game, 57);
	CHECK(game.drops.empty());
}

TEST_CASE("the bee drops a seed a second, and one that lands takes them all", "[hose]")
{
	Game game(3);
	play(game, 121);
	REQUIRE(game.seeds.size() == 2);
	game.seeds.front().position.y = 291;
	play(game, 3);
	CHECK(game.seeds.empty());
}

TEST_CASE("a hit takes both away and leaves a puff that goes", "[hose]")
{
	Game game(3);
	play(game, 61);
	REQUIRE(game.seeds.size() == 1);
	tap(game, Key::Space);
	play(game, 1);
	game.seeds.front().position = { 100, 200 };
	game.drops.front().position = { 102, 209 };
	play(game, 2);
	CHECK(game.hose.hits == 1);
	CHECK(game.drops.empty());
	CHECK(game.seeds.empty());
	REQUIRE(game.puffs.size() == 1);
	play(game, 40);
	CHECK(game.puffs.empty());
}

TEST_CASE("started over, nothing made is left", "[hose]")
{
	Game game(3);
	play(game, 240);
	REQUIRE(game.clouds.size() == 1);
	CHECK(game.clouds.front().velocity.x >= 20);
	CHECK(game.clouds.front().velocity.x <= 90);
	tap(game, Key::R);
	play(game, 1);
	CHECK(game.clouds.empty());
	CHECK(game.seeds.empty());
}
