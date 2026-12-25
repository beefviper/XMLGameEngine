// cannonhill.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What cannonhill.xml written out by windows-cpp must do.

#include "cannonhill.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <algorithm>

using cannonhill::Game;
using cannonhill::Screen;
using cannonhill::Table;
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

	void hold(Game& game, Key key, int frames)
	{
		game.key(key, true);
		play(game, frames);
		game.key(key, false);
	}
}

TEST_CASE("cannonhill: the barrel is raised while its key is down, no further than straight up", "[cannonhill]")
{
	Game game(1);
	tap(game, Key::Num2);
	hold(game, Key::W, 30);
	CHECK_THAT(game.barrel1.elevation, WithinAbs(75, 1.5));
	hold(game, Key::W, 60);
	CHECK_THAT(game.barrel1.elevation, WithinAbs(90, 0.01));
	CHECK_THAT(game.barrel2.elevation, WithinAbs(45, 0.01));
}

TEST_CASE("cannonhill: a charge let go fires, and the shell cuts a crater where it lands", "[cannonhill]")
{
	Game game(1);
	tap(game, Key::Num2);
	play(game, 2);
	hold(game, Key::Space, 40);
	CHECK(game.table.look == Table::Look::Flying);
	CHECK_THAT(game.barrel1.last, WithinAbs(30, 1.5));
	CHECK(game.barrel1.power == 0);
	int frames = 0;
	while (game.table.look == Table::Look::Flying && frames < 600)
	{
		play(game, 1);
		++frames;
	}
	CHECK(game.ground.picture->holes == 1);
	CHECK(game.table.score1 + game.table.score2 == 0);
	play(game, 30);
	CHECK(game.seat() == 2);
	CHECK(game.table.look == Table::Look::Aiming);
}

TEST_CASE("cannonhill: a cannon falls into a crater dug under it", "[cannonhill]")
{
	Game game(1);
	tap(game, Key::Num2);
	play(game, 30);
	const float stood = game.cannon2.position.y;
	Thing blast;
	blast.position = { 698, 440 };
	blast.size = { 4, 4 };
	std::mt19937 random(1);
	cutHole(game.ground, blast, 30, 0, random);
	play(game, 60);
	CHECK(game.cannon2.position.y > stood + 5);
}

TEST_CASE("cannonhill: three points win, with a new field after each", "[cannonhill]")
{
	Game game(1);
	tap(game, Key::Num0);
	int frames = 0;
	while (game.screen() != Screen::Over && frames < 36000)
	{
		play(game, 1);
		++frames;
	}
	CHECK(game.screen() == Screen::Over);
	CHECK(std::max(game.table.score1, game.table.score2) == 3);
}
