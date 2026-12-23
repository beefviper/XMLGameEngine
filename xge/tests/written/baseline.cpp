// baseline.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What baseline.xml written out by windows-cpp must do.

#include "baseline.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using baseline::Game;
using baseline::Screen;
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

TEST_CASE("the ball flies over the court, its shadow under it, and springs up where it lands", "[baseline]")
{
	Game game;
	tap(game, Key::Num2);
	REQUIRE(game.screen() == Screen::Playing);
	CHECK_THAT(game.ball.altitude, WithinAbs(60, 0.01));
	play(game, 20);
	CHECK(game.ball.altitude > 60);
	CHECK_THAT(game.shadow.position.x, WithinAbs(game.ball.position.x, 0.01));
	CHECK_THAT(game.shadow.position.y, WithinAbs(game.ball.position.y, 0.01));

	float before = game.ball.rise;
	for (int i = 0; i < 60 && game.ball.rise <= before; ++i)
	{
		before = game.ball.rise;
		play(game, 1);
	}
	CHECK_THAT(game.ball.rise, WithinAbs(-0.7f * (before - 15), 0.01));
}

TEST_CASE("a ball is hit back only when it is low enough to reach", "[baseline]")
{
	Game game;
	tap(game, Key::Num2);
	game.ball.velocity = { 0, 180 };
	game.ball.position = { 400, 480 };
	game.ball.altitude = 200;
	game.ball.rise = 0;
	play(game, 20);
	CHECK(game.ball.velocity.y > 0);

	game.ball.position = { 400, 500 };
	game.ball.altitude = 20;
	play(game, 6);
	CHECK_THAT(game.ball.velocity.y, WithinAbs(-270, 0.01));
	CHECK(game.ball.rise > 0);
}

TEST_CASE("a fourth point against thirty or less takes the game, and from deuce it goes on", "[baseline]")
{
	Game game;
	tap(game, Key::Num2);
	game.player.points = 3;
	game.cpu.points = 2;
	game.ball.position = { 20, 2 };
	game.ball.velocity = { 0, -180 };
	play(game, 2);
	CHECK(game.player.games == 1);
	CHECK(game.player.points == 0);
	CHECK(game.cpu.points == 0);

	game.player.points = 4;
	game.cpu.points = 3;
	game.ball.position = { 20, 594 };
	game.ball.velocity = { 0, 180 };
	play(game, 2);
	CHECK(game.player.games == 1);
	CHECK(game.player.points == 3);
	CHECK(game.cpu.points == 3);
	CHECK(game.playerscore.text == "P1 1 40");
}
