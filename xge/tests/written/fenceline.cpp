// fenceline.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What fenceline.xml written out by windows-cpp must do.

#include "fenceline.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using fenceline::Game;
using fenceline::Screen;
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

	// A new field, the wisp and the sparks standing still.
	void start(Game& game)
	{
		tap(game, Key::Num1);
		play(game, 3);
		game.hunter.speed = game.rover.speed = 0;
		game.wisp.velocity = {};
	}

	sf::Vector2f middle(const Game& game) { return placeIn(game.field, game.marker); }
}

TEST_CASE("along the fence the marker stops at the corner", "[fenceline]")
{
	Game game{ 1 };
	start(game);
	hold(game, Key::A, 180);
	CHECK(middle(game) == sf::Vector2f{ 0, 383 });
	CHECK(game.marker.heading == 270);
	CHECK(game.marker.drawing == 0);
}

TEST_CASE("a new fence claims the side without the wisp", "[fenceline]")
{
	Game game{ 1 };
	start(game);
	hold(game, Key::A, 180);
	hold(game, Key::W, 61);
	CHECK_THAT(middle(game).y, WithinAbs(262, 2));
	const int up = static_cast<int>(383 - middle(game).y);
	hold(game, Key::D, 60);
	CHECK(game.marker.drawing == 1);
	hold(game, Key::D, 190);
	CHECK(game.marker.drawing == 0);
	CHECK(game.field.claimed == up * 100 / 383);
	CHECK(game.status.score == game.field.claimed * 100);
	CHECK(game.field.parts.size() == 1);

	// the wisp comes back off it
	const float fence = game.field.position.y + 383 - static_cast<float>(up);
	game.wisp.position.y = fence - game.wisp.size.y - 3;
	game.wisp.velocity = { 0, 70 };
	play(game, 12);
	CHECK(game.wisp.velocity.y == -70);
	CHECK(game.wisp.position.y + game.wisp.size.y <= fence);
}

TEST_CASE("standing still out drawing the fuse burns to the marker", "[fenceline]")
{
	Game game{ 1 };
	start(game);
	hold(game, Key::W, 31);
	play(game, 30);
	CHECK_THAT(game.marker.burnt, WithinAbs(30, 0.01));
	hold(game, Key::W, 6);
	CHECK(game.marker.burnt == 0);
	play(game, 90);
	REQUIRE(game.screen() == Screen::Caught);
	play(game, 92);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.status.lives == 2);
	CHECK(game.marker.drawing == 0);
}

TEST_CASE("the wisp on the new fence catches the marker", "[fenceline]")
{
	Game game{ 1 };
	start(game);
	hold(game, Key::W, 31);
	game.wisp.position = game.marker.position + sf::Vector2f{ -10, 12 };
	play(game, 2);
	CHECK(game.screen() == Screen::Caught);
}

TEST_CASE("a spark hunts the marker the shortest way along the fence", "[fenceline]")
{
	Game game{ 1 };
	start(game);
	hold(game, Key::D, 180);
	hold(game, Key::W, 60);
	game.hunter.going.reset();
	game.hunter.speed = 80;
	play(game, 60);
	CHECK(game.hunter.going == Side::Right);
}

TEST_CASE("three quarters claimed is the next field, its sparks faster", "[fenceline]")
{
	Game game{ 1 };
	start(game);
	game.wisp.position = game.field.position + sf::Vector2f{ 200, 20 };
	hold(game, Key::A, 180);
	game.key(Key::W, true);
	while (middle(game).y > 85) { play(game, 1); }
	game.key(Key::W, false);
	hold(game, Key::D, 260);
	CHECK(game.field.claimed >= 75);
	REQUIRE(game.screen() == Screen::Cleared);
	play(game, 125);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.field.claimed == 0);
	CHECK(game.status.speed == 95);
}
