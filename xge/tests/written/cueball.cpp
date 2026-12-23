// cueball.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What cueball.xml written out by windows-cpp must do.

#include "cueball.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using cueball::Game;
using cueball::Message;
using cueball::Screen;
using Key = sf::Keyboard::Key;
using Catch::Matchers::WithinAbs;

// Every letter half as wide as it is high: the font is main.cpp's.
sf::Vector2f measured(const std::string& text, unsigned size)
{
	return { static_cast<float>(text.size()) * static_cast<float>(size) / 2, static_cast<float>(size) };
}

namespace
{
	void play(Game& game, int frames)
	{
		for (int i = 0; i < frames; ++i) { game.frame(1.0f / 60); }
	}

	void start(Game& game)
	{
		game.key(Key::Num1, true);
		game.key(Key::Num1, false);
		play(game, 1);
	}
}

TEST_CASE("a straight hit stops the white ball and sends the other on")
{
	Game game;
	start(game);
	game.rack1.position = { 300, 400 };
	game.cueball.position = { 260, 400 };
	game.cueball.velocity = { 300, 0 };
	play(game, 6);
	CHECK_THAT(game.cueball.velocity.x, WithinAbs(0, 0.5));
	CHECK(game.rack1.velocity.x > 200);
	CHECK(game.rack2.velocity == sf::Vector2f{});
}

TEST_CASE("the cue has no mass: it goes on, and the ball at up to twice its speed")
{
	Game game;
	start(game);
	game.key(Key::D, true);
	game.key(Key::D, false);
	game.cue.position = { 180, 293 };
	game.cueball.position = { 200, 288 };
	game.key(Key::D, true);
	play(game, 3);
	CHECK(game.cue.velocity.x == 240);
	CHECK_THAT(game.cueball.velocity.x, WithinAbs(480, 25));

	// it passes over the others
	game.cue.position = game.rack1.position - sf::Vector2f{ 20, -5 };
	play(game, 10);
	CHECK(game.rack1.velocity == sf::Vector2f{});
}

TEST_CASE("a pocket takes a ball for a point, and gives the white one back for one")
{
	Game game;
	start(game);
	game.rack1.position = game.pockets5.position + sf::Vector2f{ 10, -40 };
	game.rack1.velocity = { 0, 300 };
	play(game, 10);
	CHECK(game.player.score == 1);
	CHECK(!game.rack1.visible);
	game.cueball.position = game.pockets5.position + sf::Vector2f{ 10, -40 };
	game.cueball.velocity = { 0, 300 };
	play(game, 10);
	CHECK(game.player.score == 0);
	CHECK(game.cueball.position == sf::Vector2f{ 200, 288 });
}

TEST_CASE("all six sunk is won, and two minutes gone is lost")
{
	Game game;
	start(game);
	for (Thing* ball : { &game.rack1, &game.rack2, &game.rack3, &game.rack4, &game.rack5, &game.rack6 }) { ball->visible = false; }
	play(game, 1);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.message.look == Message::Look::Won);

	game.key(Key::Space, true);
	CHECK(game.rack1.visible);
	start(game);
	game.player.time = 1;
	play(game, 61);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.message.look == Message::Look::Lost);
}
