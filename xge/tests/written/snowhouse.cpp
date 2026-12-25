// snowhouse.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What snowhouse.xml written out by windows-cpp must do.

#include "snowhouse.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using snowhouse::Game;
using snowhouse::Floe;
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

TEST_CASE("a white row turns blue when it is landed on, and puts a block on the house", "[written][snowhouse]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 60);
	game.pim.position.x = game.row1[0].position.x + 20;
	tap(game, Key::S);
	play(game, 25);
	CHECK(game.pim.lives == 4);
	CHECK(game.pim.score == 10);
	CHECK(game.pim.blocks == 1);
	for (const Floe& floe : game.row1) { CHECK(floe.look == Floe::Look::Blue); }
	CHECK(game.row2[0].look == Floe::Look::White);
	CHECK(game.course1[0].visible);
	CHECK_FALSE(game.course1[1].visible);
	// carried along by the ice
	const float x = game.pim.position.x;
	play(game, 10);
	CHECK_THAT(game.pim.position.x - x, WithinAbs(12, 0.1));
}

TEST_CASE("the water takes a life, and the next one is on the shore, as warm as at first", "[written][snowhouse]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 65);
	CHECK(game.thermometer.degrees == 44);
	game.pim.position.x = game.row1[0].position.x + 200; // between two floes
	tap(game, Key::S);
	play(game, 23);
	CHECK_FALSE(game.pim.visible);
	play(game, 90);
	CHECK(game.pim.visible);
	CHECK(game.pim.lives == 3);
	CHECK(game.pim.position == sf::Vector2f(110, 80));
	CHECK(game.thermometer.degrees >= 44);
}

TEST_CASE("home by the door is the next night, all of it as it starts, and faster ice", "[written][snowhouse]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 2);
	CHECK_THAT(game.row1[0].velocity.x, WithinAbs(72, 0.01));
	game.pim.blocks = 15;
	play(game, 2);
	CHECK(game.door.visible);
	const float score = game.thermometer.degrees * 10;
	game.pim.position.x = game.door.position.x;
	game.key(Key::D, true);
	play(game, 2);
	game.key(Key::D, false);
	CHECK(game.pim.nights == 1);
	CHECK(game.pim.score == score);
	CHECK(game.pim.blocks == 0);
	CHECK_FALSE(game.door.visible);
	CHECK_THAT(game.row1[0].velocity.x, WithinAbs(72 * 1.4, 0.01));
	CHECK(game.row1[0].look == Floe::Look::White);
}

TEST_CASE("four blue rows are white again, and what carries Pim takes it no further than the edge", "[written][snowhouse]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 2);
	for (Floe& floe : game.row2) { floe.look = Floe::Look::Blue; }
	game.pim.blue = 4;
	play(game, 1);
	CHECK(game.row2[0].look == Floe::Look::White);
	CHECK(game.pim.blue == 0);
	game.row1[2].position.x = 700;
	game.pim.position = { 770, game.row1[2].position.y - 22 };
	game.pim.velocity = {};
	play(game, 30);
	CHECK(game.pim.position.x == 800 - game.pim.size.x);
}
