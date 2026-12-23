// homefold.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What homefold.xml written out by windows-cpp must do.

#include "homefold.h"

#include <catch2/catch_test_macros.hpp>

using homefold::Game;
using homefold::Lamb;
using homefold::Screen;
using homefold::Wolf;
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

namespace
{
	// Playing, one lamb where it is said and the others in a corner, the wolves far off.
	void start(Game& game, sf::Vector2f lamb)
	{
		tap(game, Key::Num1);
		for (Lamb& each : game.lambs) { each.position = { 20, 20 }; }
		game.lambs[0].position = lamb;
		for (Wolf* wolf : { &game.wolf1, &game.wolf2 }) { wolf->position = { -4000, -4000 }; }
	}
}

TEST_CASE("a lamb near the shepherd comes, and stops a step short")
{
	Game game;
	start(game, { 260, 300 });
	play(game, 120);
	const float apart = distance(game.lambs[0], game.shepherd);
	CHECK(apart > 40);
	CHECK(apart < 48);
	CHECK(game.lambs[1].position == sf::Vector2f{ 20, 20 });
}

TEST_CASE("a lamb in the fold is safe, and gone from the field")
{
	Game game;
	start(game, { 700, 300 });
	play(game, 1);
	game.lambs[0].velocity.x = 100;
	play(game, 5);
	CHECK(game.status.saved == 1);
	CHECK(game.status.score == 100);
	CHECK_FALSE(game.lambs[0].visible);
}

TEST_CASE("a taken lamb is untouchable, sends the others off and is soon gone")
{
	Game game;
	start(game, { 200, 100 });
	game.lambs[1].position = { 150, 100 };
	game.wolf1.position = { 200, 100 };
	game.wolf1.velocity.x = 10;
	play(game, 1);
	CHECK(game.status.lost == 1);
	CHECK(game.lambs[0].look == Lamb::Look::Taken);
	CHECK_FALSE(game.lambs[0].touchable);
	CHECK(game.lambs[1].velocity.x < -50);
	CHECK(game.wolf1.position.x < 0);
	play(game, 20);
	CHECK_FALSE(game.lambs[0].visible);
	CHECK(game.status.lost == 1);
}

TEST_CASE("a field cleared brings a new flock and faster wolves; five lost ends it")
{
	Game game;
	start(game, { 200, 100 });
	for (Lamb& lamb : game.lambs) { lamb.visible = false; }
	play(game, 1);
	CHECK(game.status.pace == 75);
	CHECK(game.lambs[7].visible);
	game.status.lost = 5;
	play(game, 1);
	CHECK(game.screen() == Screen::Over);
}
