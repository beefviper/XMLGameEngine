// drift.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What drift.xml written out by windows-cpp must do: the words of cometrun,
// arranged another way.

#include "drift.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using drift::Game;
using drift::Sound;
using Key = sf::Keyboard::Key;
using Catch::Matchers::WithinAbs;

namespace
{
	void play(Game& game, int frames)
	{
		for (int i = 0; i < frames; ++i) { game.frame(1.0f / 60); }
	}

	void fly(Game& game, sf::Vector2f position, sf::Vector2f velocity)
	{
		game.dart.position = position;
		game.dart.velocity = velocity;
		game.dart.struck = 0;
	}
}

TEST_CASE("a picture is as big as its rows and its scale say, and has its own colors")
{
	const Game game;
	CHECK(game.gate.position == sf::Vector2f{ 140, 90 });
	CHECK(game.gate.size == sf::Vector2f{ 20, 20 });
	CHECK(game.left.size == sf::Vector2f{ 8, 6 });
	CHECK(game.dart.size == sf::Vector2f{ 3, 1 });
	CHECK(game.left.picture->colors.at('*') == drift::orange);
	CHECK(game.right.picture->colors.at('*') == drift::cyan);
	CHECK(game.right.picture->rows.front() == "...*");
	CHECK(game.over.picture->rows.front() == "****");
}

TEST_CASE("each row goes at its own speed, the fifth by its number")
{
	Game game;
	CHECK(game.flakes[0].velocity == sf::Vector2f{ 60, 20 });
	CHECK(game.flakes[3].velocity.x == -30);
	CHECK(game.flakes[6].velocity.x == 60);
	CHECK(game.flakes[9].velocity.x == -30);
	CHECK(game.flakes[12].velocity.x == 0);

	play(game, 10);
	game.key(Key::R, true);
	CHECK(game.flakes[0].position == sf::Vector2f{ 10, 0 });
	CHECK(game.flakes[4].position == sf::Vector2f{ 96, 20 });
}

TEST_CASE("round at every side, only once wholly out")
{
	Game game;
	fly(game, { 20, 60 }, {});
	game.flakes[0].position.x = 297;
	play(game, 1);
	CHECK_THAT(game.flakes[0].position.x, WithinAbs(298, 0.01));
	play(game, 3);
	CHECK_THAT(game.flakes[0].position.x, WithinAbs(-5, 1.01));
	game.flakes[12].position.y = 197;
	play(game, 12);
	CHECK_THAT(game.flakes[12].position.y, WithinAbs(-5, 1));
}

TEST_CASE("the side of a ring is met however fast, and its middle not at all")
{
	Game game;
	fly(game, { 5, 99 }, { 60000, 0 });
	play(game, 1);
	CHECK_THAT(game.dart.position.x, WithinAbs(137, 0.01));
	CHECK(game.dart.struck == 1);

	fly(game, { 150, 99 }, { 60, 0 });
	play(game, 1);
	CHECK(game.dart.struck == 0);
	play(game, 20);
	CHECK_THAT(game.dart.position.x, WithinAbs(153, 0.01));
	CHECK(game.dart.struck == 1);

	// a smaller look of it is no longer in the way there
	game.key(Key::O, true);
	CHECK(game.gate.size == sf::Vector2f{ 5, 5 });
	fly(game, { 150, 99 }, { 60, 0 });
	play(game, 20);
	CHECK(game.dart.struck == 0);
}

TEST_CASE("a hook is met where it is drawn, turned its own way round")
{
	Game game;
	fly(game, { 23, 151 }, { 60, 0 });
	play(game, 1);
	CHECK(game.dart.struck == 0);
	fly(game, { 61, 151 }, { 60, 0 });
	play(game, 1);
	CHECK(game.dart.struck == 0);
	fly(game, { 66, 146 }, { 0, 600 });
	play(game, 1);
	CHECK(game.dart.struck == 1);
	CHECK(game.right.hits == 1);
	CHECK(game.left.hits == 0);
	REQUIRE(game.heard.size() == 1);
	CHECK(game.heard.front() == Sound::Knock);

	// one that leaves goes back to its own place, its number kept
	game.right.velocity.x = 60000;
	play(game, 1);
	CHECK(game.right.position == sf::Vector2f{ 60, 150 });
	CHECK(game.right.velocity.x == 0);
	CHECK(game.right.hits == 1);
}
