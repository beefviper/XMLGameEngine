// skiff.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What skiff.xml written out by windows-cpp must do.

#include "skiff.h"
#include "verbs.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using skiff::Game;
using Key = sf::Keyboard::Key;
using Catch::Matchers::WithinAbs;

namespace
{
	void play(Game& game, int frames)
	{
		for (int i = 0; i < frames; ++i) { game.frame(1.0f / 60); }
	}

	void pass(Game& game, float seconds) { play(game, static_cast<int>(seconds * 60 + 0.5f)); }

	void put(Thing& thing, sf::Vector2f position, sf::Vector2f velocity)
	{
		thing.position = position;
		thing.velocity = velocity;
	}
}

TEST_CASE("the current draws the skiff down, and it is rowed the way it points", "[skiff]")
{
	Game game;
	const sf::Vector2f start = game.skiff.position;
	pass(game, 1);
	CHECK_THAT(game.skiff.velocity.y, WithinAbs(20, 0.01));
	CHECK_THAT(game.skiff.position.y - start.y, WithinAbs(10, 0.05));

	game.key(Key::Right, true);
	pass(game, 1);
	game.key(Key::Right, false);
	CHECK_THAT(game.skiff.heading, WithinAbs(90, 0.01));
	put(game.skiff, { 100, 100 }, {});
	game.key(Key::Up, true);
	pass(game, 0.5f);
	game.key(Key::Up, false);
	CHECK_THAT(game.skiff.velocity.x, WithinAbs(60, 0.01));
	CHECK_THAT(game.skiff.velocity.y, WithinAbs(10, 0.01));

	// its side pushes are the window's, whichever way it points
	game.key(Key::A, true);
	pass(game, 1);
	game.key(Key::A, false);
	CHECK_THAT(game.skiff.velocity.x, WithinAbs(10, 0.01));
}

TEST_CASE("one key turns both the vanes", "[skiff]")
{
	Game game;
	game.key(Key::V, true);
	pass(game, 0.5f);
	game.key(Key::V, false);
	CHECK_THAT(game.near_.heading, WithinAbs(330, 0.01));
	CHECK_THAT(game.far_.heading, WithinAbs(330, 0.01));
}

TEST_CASE("the skiff comes off the slanted reef with half its speed", "[skiff]")
{
	Game game;
	put(game.skiff, { 280, 130 }, { 0, 60 });
	for (int i = 0; i < 90 && game.log.scrapes == 0; ++i) { play(game, 1); }
	CHECK(game.log.scrapes == 1);
	CHECK(game.skiff.velocity.x < -20);

	// within the reef's square, but where nothing of it is drawn
	put(game.skiff, { 252, 160 }, {});
	play(game, 1);
	CHECK(game.log.scrapes == 1);
}

TEST_CASE("the buoy, a third of its weight, goes off faster than the skiff then goes", "[skiff]")
{
	Game game;
	put(game.buoy, { 200, 60 }, {});
	put(game.skiff, { 160, 50 }, { 60, 0 });
	for (int i = 0; i < 90 && game.buoy.velocity.x == 0; ++i) { play(game, 1); }
	CHECK(game.skiff.velocity.x > 0);
	CHECK(game.buoy.velocity.x > game.skiff.velocity.x);
	CHECK_THAT(3 * game.skiff.velocity.x + game.buoy.velocity.x, WithinAbs(180, 0.1));
}
