// sparring.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What sparring.xml written out by windows-cpp must do.

#include "sparring.h"

#include <catch2/catch_test_macros.hpp>

using sparring::Game;
using Key = sf::Keyboard::Key;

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

TEST_CASE("a fist on the body scores for whoever threw it, and sends the other back", "[sparring]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 1);
	game.boxer1.position.x = 200;
	game.boxer2.position.x = 236;
	play(game, 2);
	CHECK(game.boxer1.points == 0);
	tap(game, Key::W);
	play(game, 2);
	CHECK(game.boxer1.points == 0); // the arm is not out yet
	play(game, 4);
	CHECK(game.boxer1.points == 1);
	CHECK(game.boxer2.points == 0);
	CHECK(game.boxer2.look == sparring::Boxer2::Look::Reeling);
	CHECK(game.boxer2.position.x >= 266);
	play(game, 30);
	CHECK(game.boxer1.points == 1);
	CHECK(game.boxer1.look == sparring::Boxer1::Look::Guard);
	CHECK(game.boxer2.look == sparring::Boxer2::Look::Guard);
}

TEST_CASE("one that guards is not scored on, though it is pushed", "[sparring]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 1);
	game.boxer1.position.x = 200;
	game.boxer2.position.x = 236;
	tap(game, Key::Down);
	tap(game, Key::W);
	play(game, 10);
	CHECK(game.boxer1.points == 0);
	CHECK(game.boxer2.position.x >= 266);
	// and reeling or guarding it throws nothing
	tap(game, Key::Up);
	CHECK(game.boxer2.look == sparring::Boxer2::Look::Guarding);
}

TEST_CASE("two bodies push each other apart", "[sparring]")
{
	Game game;
	tap(game, Key::Num1);
	game.boxer1.position.x = 300;
	game.boxer2.position.x = 316;
	game.key(Key::D, true);
	play(game, 60);
	CHECK(game.boxer1.position.x + 42 < game.boxer2.position.x + 22 + 8);
	CHECK(game.boxer1.points == 0);
}
