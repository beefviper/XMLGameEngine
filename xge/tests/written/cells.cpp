// cells.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What cells.xml written out by windows-cpp must do: the words of snake,
// arranged another way.

#include "cells.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using cells::Game;
using Key = sf::Keyboard::Key;
using Catch::Matchers::WithinAbs;

namespace
{
	void frames(Game& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(1.0f / 60); }
	}

	void tap(Game& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	}
}

TEST_CASE("cells wider than high, and letters with a meaning of their own")
{
	const Game game;
	CHECK(game.worm.position == sf::Vector2f(64, 61));
	CHECK(game.posts.front().cell == Cell{ 2, 2 });
	CHECK(game.bars.front().cell == Cell{ 4, 2 });
	CHECK(game.things.size() == 1 + 1 + 1 + 3 + 3);
}

TEST_CASE("what follows is found round a corner, the first beside it in reading order")
{
	const Game game;
	REQUIRE(game.worm.links.size() == 3);
	CHECK(game.worm.links[0]->cell == Cell{ 3, 3 });
	CHECK(game.worm.links[1]->cell == Cell{ 2, 3 });
	CHECK(game.worm.links[2]->cell == Cell{ 2, 4 });
}

TEST_CASE("nothing goes until told, but the ball; a coin is taken, and there is another")
{
	Game game;
	frames(game, 30);
	CHECK(game.worm.cell == Cell{ 3, 4 });
	CHECK_THAT(game.ball.position.x, WithinAbs(120, 0.01));

	tap(game, Key::G);
	tap(game, Key::D);
	frames(game, 45);
	CHECK(game.worm.cell == Cell{ 6, 4 });
	CHECK(game.tally.taken == 1);
	CHECK(game.coins.size() == 1);
	CHECK(game.worm.links.size() == 4);
	CHECK(game.things.size() == 1 + 1 + 1 + 4 + 3);
}

TEST_CASE("the map's edge is touched at each step refused")
{
	Game game;
	tap(game, Key::W);
	frames(game, 24);
	CHECK(game.worm.cell == Cell{ 3, 4 }); // its own tail is in the way
	CHECK(game.tally.edges == 0);

	tap(game, Key::D);
	frames(game, 15);
	tap(game, Key::W);
	frames(game, 24);
	CHECK(game.worm.cell == Cell{ 4, 3 }); // a bar is in the way

	tap(game, Key::D);
	frames(game, 90);
	CHECK(game.worm.cell == Cell{ 8, 3 });
	CHECK(game.tally.edges == 2);
}

TEST_CASE("the other goes on its own, stopped and told by a post")
{
	Game game;
	tap(game, Key::Left);
	frames(game, 72);
	CHECK(game.mole.cell == Cell{ 2, 6 });
	tap(game, Key::Up);
	frames(game, 13);
	CHECK(game.mole.cell == Cell{ 2, 5 });
	CHECK(game.mole.speed == 5); // the tail is no post
}
