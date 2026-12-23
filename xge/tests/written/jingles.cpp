// jingles.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What jingles.xml written out by windows-cpp must do.

#include "jingles.h"

#include <catch2/catch_test_macros.hpp>

using jingles::Game;
using jingles::Sound;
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

	int count(const Game& game, Sound sound) { return static_cast<int>(std::count(game.heard.begin(), game.heard.end(), sound)); }
}

TEST_CASE("a group's action is done by all of them, a pair's by that pair", "[jingles]")
{
	Game game;
	tap(game, Key::Up);
	play(game, 1);
	CHECK(game.goingRound().contains(Sound::Carol));
	CHECK(game.brass1.heading == 90);
	CHECK(game.brass2.heading == 0);
	CHECK(game.tin1.heading == 90);

	tap(game, Key::B);
	tap(game, Key::T);
	CHECK(game.brass1.rung == 1);
	CHECK(game.brass2.rung == 0);
	CHECK(game.tin1.rung == 2);
	CHECK(count(game, Sound::Bell) == 2);
}

TEST_CASE("the right starts the drone, the left ends it", "[jingles]")
{
	Game game;
	CHECK_FALSE(game.goingRound().contains(Sound::Drone));
	game.sleigh.position.x = 359;
	game.sleigh.velocity.x = 200;
	play(game, 3);
	CHECK(game.goingRound().contains(Sound::Drone));
	CHECK(game.sleigh.velocity.x == -200);
	game.sleigh.position.x = 1;
	play(game, 3);
	CHECK_FALSE(game.goingRound().contains(Sound::Drone));
}

TEST_CASE("the other screen has its own tune, once; and from the start all is as it was", "[jingles]")
{
	Game game;
	tap(game, Key::Space);
	play(game, 1);
	CHECK(count(game, Sound::Fanfare) == 1);
	CHECK_FALSE(game.goingRound().contains(Sound::Carol));
	tap(game, Key::Space);
	play(game, 1);
	CHECK(game.goingRound().contains(Sound::Carol));

	tap(game, Key::Up);
	tap(game, Key::B);
	game.sleigh.position.x = 359;
	game.sleigh.velocity.x = 200;
	play(game, 3);
	tap(game, Key::R);
	play(game, 1);
	CHECK(game.brass2.heading == 90);
	CHECK(game.brass1.rung == 0);
	CHECK_FALSE(game.goingRound().contains(Sound::Drone));
}
