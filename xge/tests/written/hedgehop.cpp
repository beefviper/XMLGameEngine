// hedgehop.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What hedgehop.xml written out by windows-cpp must do.

#include "hedgehop.h"

#include <catch2/catch_test_macros.hpp>

using hedgehop::Game;
using hedgehop::Screen;
using hedgehop::Sound;
using hedgehop::Winner;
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

TEST_CASE("a press is one hop, and none is made out of the window")
{
	Game game;
	tap(game, Key::Num1);
	game.key(Key::W, true);
	play(game, 30);
	CHECK(game.hedgehog1.position.y == 509);
	CHECK(game.hedgehog2.position.y == 559);
	tap(game, Key::Down);
	CHECK(game.hedgehog2.position.y == 559);
}

TEST_CASE("one that is hit is back a lane, once a car")
{
	Game game;
	tap(game, Key::Num1);
	game.lane10[0].position.x = game.hedgehog1.position.x + 40;
	game.lane10[0].velocity.x = -60;
	tap(game, Key::W);
	game.heard.clear();
	play(game, 30);
	CHECK(game.hedgehog1.position.y == 559);
	CHECK(game.heard == std::vector{ Sound::Hit });
}

TEST_CASE("across is a point, and back to the start")
{
	Game game;
	tap(game, Key::Num1);
	game.hedgehog1.position.y = 59;
	for (Thing& car : game.lane1) { car.position.x = 600; }
	tap(game, Key::W);
	play(game, 1);
	CHECK(game.hedgehog1.score == 1);
	CHECK(game.hedgehog1.position == sf::Vector2f{ 184, 559 });
}

TEST_CASE("two minutes, then who crossed more often has won")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 60);
	CHECK(game.clock.text == "119");
	game.hedgehog2.score = 1;
	play(game, 119 * 60 + 2);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.winner.look == Winner::Look::Player2);
	tap(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
	CHECK(game.clock.seconds == 120);
	CHECK(game.hedgehog2.score == 0);
}
