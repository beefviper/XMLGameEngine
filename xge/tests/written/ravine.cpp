// ravine.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What ravine.xml written out by windows-cpp must do.

#include "ravine.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using ravine::Game;
using ravine::Screen;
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

	void begin(Game& game)
	{
		tap(game, Key::Num1);
		REQUIRE(game.screen() == Screen::Playing);
	}

	// Caught on the first rope's knot, which hangs straight down as it is.
	void catchFirst(Game& game)
	{
		game.explorer.position = { 190, 215 };
		play(game, 1);
		REQUIRE(game.first.carries == &game.explorer);
	}
}

TEST_CASE("the ropes sway about their tops, each in its own time")
{
	Game game;
	begin(game);
	play(game, 36);
	CHECK_THAT(game.first.heading, WithinAbs(35, 0.1));
	CHECK(game.second.heading < 35);
	const sf::Vector2f top = hingeOf(game.first);
	CHECK_THAT(top.x, WithinAbs(204, 0.01));
	CHECK_THAT(top.y, WithinAbs(60, 0.01));
	play(game, 72);
	CHECK_THAT(game.first.heading, WithinAbs(-35, 0.1));
}

TEST_CASE("only the knot catches, and takes the explorer round with it")
{
	Game game;
	begin(game);
	game.explorer.position = { 196, 100 };
	play(game, 2);
	CHECK(game.explorer.hanging == 0); // the rope itself does not

	Game other;
	begin(other);
	catchFirst(other);
	CHECK(other.explorer.hanging == 1);
	const sf::Vector2f top = hingeOf(other.first);
	const sf::Vector2f caught = other.explorer.position + other.explorer.size / 2.0f - top;
	const float x = other.explorer.position.x;
	play(other, 30);
	CHECK(std::abs(other.explorer.position.x - x) > 40);
	const sf::Vector2f now = other.explorer.position + other.explorer.size / 2.0f - top;
	CHECK_THAT(std::hypot(now.x, now.y), WithinAbs(std::hypot(caught.x, caught.y), 0.1));
}

TEST_CASE("let go, the explorer flies off as fast as the knot went, and is not caught again at once")
{
	Game game;
	begin(game);
	catchFirst(game);
	play(game, 10);
	const sf::Vector2f speed = game.explorer.velocity;
	CHECK(std::hypot(speed.x, speed.y) > 100);
	tap(game, Key::Space);
	CHECK(game.first.carries == nullptr);
	const float x = game.explorer.position.x;
	play(game, 6);
	CHECK(game.first.carries == nullptr);
	CHECK_THAT(game.explorer.position.x - x, WithinAbs(speed.x / 10, 0.5));
}

TEST_CASE("a miss is a drop into the river and a life")
{
	Game game;
	begin(game);
	game.explorer.position = { 300, 380 };
	play(game, 40);
	REQUIRE(game.screen() == Screen::Fallen);
	play(game, 95);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.status.lives == 2);
	CHECK(game.explorer.position.x == 40);
}

TEST_CASE("into the cliff's face it slides down, and on its top it is across")
{
	Game game;
	begin(game);
	game.explorer.position = { 490, 330 };
	game.explorer.velocity = { 200, 0 };
	play(game, 5);
	CHECK(game.explorer.velocity.x == 0);
	CHECK(game.explorer.velocity.y > 0);

	Game other;
	begin(other);
	other.explorer.position = { 540, 260 };
	play(other, 20);
	REQUIRE(other.screen() == Screen::Crossed);
	CHECK(other.status.score == other.status.bonus);
}
