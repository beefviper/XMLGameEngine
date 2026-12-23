// tankduel.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What tankduel.xml written out by windows-cpp must do.

#include "tankduel.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using tankduel::Game;
using tankduel::Sound;
using Key = sf::Keyboard::Key;
using Catch::Matchers::WithinAbs;

// Every letter half as wide as it is high: the font is main.cpp's.
sf::Vector2f measured(const std::string& text, unsigned size)
{
	return { static_cast<float>(text.size()) * static_cast<float>(size) / 2, static_cast<float>(size) };
}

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

TEST_CASE("a tank drives the way it is turned, hums as it does, and slows down let go", "[tankduel]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 1);
	CHECK(game.goingRound().empty());
	game.key(Key::W, true);
	play(game, 30);
	CHECK(game.tank1.velocity.x > 50);
	CHECK_THAT(game.tank1.velocity.y, WithinAbs(0, 0.01));
	CHECK(game.goingRound().contains(Sound::Engine));
	tap(game, Key::Pause);
	CHECK(game.goingRound().empty());
	tap(game, Key::Pause);
	CHECK(game.goingRound().contains(Sound::Engine));
	game.key(Key::W, false);
	CHECK(game.goingRound().empty());
	play(game, 60);
	CHECK_THAT(game.tank1.velocity.x, WithinAbs(0, 1));

	// round to the left, from facing right to facing up
	game.key(Key::A, true);
	for (int i = 0; i < 200 && game.tank1.heading > 3; ++i) { play(game, 1); }
	game.key(Key::A, false);
	game.key(Key::W, true);
	play(game, 20);
	CHECK(game.tank1.velocity.y < -40);
}

TEST_CASE("a shell scores, is gone, and knocks the tank it hits", "[tankduel]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 1);
	game.tank1.position = { 480, game.tank2.position.y };
	tap(game, Key::F);
	play(game, 1);
	REQUIRE(game.shell1s.size() == 1);
	CHECK(game.shell1s.front().velocity.x > 300);
	for (int i = 0; i < 30 && game.tank1.hits == 0; ++i) { play(game, 1); }
	CHECK(game.tank1.hits == 1);
	CHECK(game.tank2.velocity.x > 20);
	play(game, 1);
	CHECK(game.shell1s.empty());
}

TEST_CASE("a log is as heavy as can be", "[tankduel]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 1);
	game.key(Key::W, true);
	play(game, 400);
	CHECK(game.tank1.position.x + game.tank1.size.x < game.walls[0].position.x + 10);
	CHECK_THAT(game.walls[0].position.x, WithinAbs(310, 0.01));
}
