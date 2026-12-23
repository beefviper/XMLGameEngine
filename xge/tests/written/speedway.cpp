// speedway.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What speedway.xml written out by windows-cpp must do.

#include "speedway.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using speedway::Game;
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

	// Past the title and the grid's "get ready".
	void start(Game& game)
	{
		tap(game, Key::Num1);
		play(game, 95);
	}
}

TEST_CASE("the computer's cars go round their lanes, facing the way they go", "[speedway]")
{
	Game game;
	start(game);
	play(game, 20);
	CHECK_THAT(game.cpu1.heading, WithinAbs(90, 0.01));
	CHECK_THAT(game.cpu1.velocity.x, WithinAbs(204, 0.1));
	play(game, 60);
	CHECK_THAT(game.cpu1.heading, WithinAbs(180, 0.01));
	CHECK_THAT(game.cpu1.velocity.y, WithinAbs(204, 0.1));
	play(game, 60 * 10);
	CHECK(game.cpu1.lap >= 2);
	CHECK(game.cpu2.lap >= 2);
}

TEST_CASE("a car goes where it points, and slides over oil", "[speedway]")
{
	Game game;
	start(game);
	game.p1.position = { 300, 300 };
	game.p1.velocity = { 0, 100 }; // facing right, going down
	play(game, 6);
	CHECK(game.p1.velocity.y < 20);
	game.p1.position = { 350, 440 };
	game.p1.velocity = { 0, 100 };
	play(game, 6);
	CHECK(game.p1.velocity.y > 80);
}

TEST_CASE("grass slows a car more than the tarmac does", "[speedway]")
{
	Game game;
	start(game);
	game.p1.position = { 200, 130 };
	game.p1.velocity = { 100, 0 };
	play(game, 12);
	const float tarmac = game.p1.velocity.x;
	game.p1.position = { 200, 90 };
	game.p1.velocity = { 100, 0 };
	play(game, 12);
	CHECK(game.p1.velocity.x < tarmac * 0.7f);
}

TEST_CASE("a car comes back off a barrier with some of its speed", "[speedway]")
{
	Game game;
	start(game);
	game.p1.position = { 736, 300 };
	game.p1.velocity = { 200, 0 };
	play(game, 4);
	CHECK(game.p1.velocity.x < -50);
	CHECK(game.p1.velocity.x > -80);
}

TEST_CASE("a gate counts only when it is the next one", "[speedway]")
{
	Game game;
	start(game);
	game.p1.position = { 660, 480 };
	game.p1.velocity = { 0, 0 };
	game.p1.position = { 410, 450 }; // over the third
	game.p1.velocity = { -60, 0 };
	play(game, 5);
	CHECK(game.p1.next == 2);
	game.p1.position = { 650, 300 };
	game.p1.velocity = { 0, 200 };
	game.p1.heading = 180;
	play(game, 12);
	CHECK(game.p1.next == 3);
}
