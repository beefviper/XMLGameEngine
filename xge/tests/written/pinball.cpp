// pinball.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What pinball.xml written out by windows-cpp must do.

#include "pinball.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using pinball::Game;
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

	// A game with the ball in play.
	void begin(Game& game)
	{
		tap(game, Key::Num1);
		play(game, 3);
	}

	// The ball's middle put there, going that way.
	void put(Game& game, sf::Vector2f middle, sf::Vector2f velocity)
	{
		game.ball.position = middle - game.ball.size / 2.0f;
		game.ball.velocity = velocity;
	}

	sf::Vector2f middleOfBall(const Game& game) { return game.ball.position + game.ball.size / 2.0f; }
}

TEST_CASE("space held then let go shoots the ball up the lane", "[pinball]")
{
	Game game;
	begin(game);
	CHECK_THAT(middleOfBall(game).x, WithinAbs(445, 0.5));
	CHECK_THAT(middleOfBall(game).y, WithinAbs(594, 0.5));
	game.key(Key::Space, true);
	play(game, 80);
	CHECK_THAT(game.plunger.power, WithinAbs(100, 0.5));
	CHECK_THAT(middleOfBall(game).y, WithinAbs(614, 1));
	game.key(Key::Space, false);
	CHECK_THAT(game.ball.velocity.y, WithinAbs(-1080, 0.5));
	for (int i = 0; i < 80 && middleOfBall(game).x > 430; ++i) { play(game, 1); }
	CHECK(middleOfBall(game).x < 430);
	CHECK(middleOfBall(game).y < 130);
}

TEST_CASE("a flipper turns in one eased stroke, and sends the ball back up", "[pinball]")
{
	Game game;
	begin(game);
	put(game, { 185, 520 }, { 0, 180 });
	game.key(Key::A, true);
	for (const float heading : { 25.98f, 15.0f, 0.0f, -15.0f, -25.98f, -30.0f })
	{
		play(game, 1);
		CHECK_THAT(game.leftflipper.heading, WithinAbs(heading, 0.05));
	}
	CHECK(game.ball.velocity.y < -360);
	game.key(Key::A, false);
	play(game, 20);
	CHECK_THAT(game.leftflipper.heading, WithinAbs(30, 0.5));
	CHECK(middleOfBall(game).y < 400);
}

TEST_CASE("a ball on a flipper at rest rolls off it and down the drain", "[pinball]")
{
	Game game;
	begin(game);
	put(game, { 170, 540 }, {});
	play(game, 200);
	CHECK(game.table.balls == 2);
	CHECK_THAT(middleOfBall(game).x, WithinAbs(445, 0.5));
}

TEST_CASE("a ball on a raised flipper comes to lie still, and rolls on once it drops", "[pinball]")
{
	Game game;
	begin(game);
	game.key(Key::A, true);
	play(game, 6);
	put(game, { 185, 500 }, {});
	play(game, 120);
	const sf::Vector2f settled = middleOfBall(game);
	CHECK(settled.x < 155);
	play(game, 60);
	CHECK(middleOfBall(game) == settled);
	game.key(Key::A, false);
	play(game, 20);
	CHECK(middleOfBall(game).x > settled.x + 10);
	game.key(Key::A, true);
	play(game, 8);
	CHECK(game.ball.velocity.y < -480);
}

TEST_CASE("a bumper scores and kicks the ball off faster, three lanes give a bonus", "[pinball]")
{
	Game game;
	begin(game);
	put(game, { 225, 220 }, { 0, 240 });
	for (int i = 0; i < 10 && game.ball.velocity.y > 0; ++i) { play(game, 1); }
	CHECK(game.table.score == 100);
	CHECK(game.ball.velocity.y < -240);
	for (const float x : { 185.0f, 225.0f, 265.0f })
	{
		put(game, { x, 62 }, { 0, 120 });
		play(game, 8);
	}
	CHECK(game.table.score == 1250);
	CHECK(game.table.lit == 0);
}
