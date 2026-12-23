// bubbles.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What bubbles.xml written out by windows-cpp must do.

#include "bubbles.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <cmath>

using bubbles::Game;
using Key = sf::Keyboard::Key;
using Catch::Matchers::WithinAbs;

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

	bool near(sf::Vector2f one, sf::Vector2f two) { return std::hypot(one.x - two.x, one.y - two.y) < 0.01f; }
}

TEST_CASE("each bubble starts in its place, rising at a speed of its own", "[bubbles]")
{
	Game game(1);
	for (std::size_t i = 0; i < game.bubbles.size(); ++i)
	{
		const sf::Vector2f place{ 60 + 100 * static_cast<float>(i % 3), 200 + 40 * static_cast<float>(i / 3) };
		CHECK(near(game.bubbles[i].position, place));
		CHECK(game.bubbles[i].velocity.x == 0);
		CHECK(game.bubbles[i].velocity.y >= -90);
		CHECK(game.bubbles[i].velocity.y <= -30);
	}
}

TEST_CASE("at the top a bubble is back in its own place", "[bubbles]")
{
	Game game(1);
	game.bubbles[5].position.y = 1;
	game.bubbles[5].velocity.y = -60;
	play(game, 2);
	CHECK(game.bubbles[5].position.x == 260);
	CHECK_THAT(game.bubbles[5].position.y, WithinAbs(240, 3));
}

TEST_CASE("a bubble the fish has is out of play for a while, and the crab steps aside", "[bubbles]")
{
	Game game(1);
	auto& popped = game.bubbles[1];
	popped.position = game.fish.position + sf::Vector2f{ 5, 13 };
	popped.velocity.y = -60;
	play(game, 2);
	CHECK_FALSE(popped.visible);
	CHECK(game.fish.popped == 3);
	CHECK(game.crab.position.x == 35);
	play(game, 120);
	CHECK(popped.visible);
	CHECK(popped.position.x == 160);
	CHECK(popped.position.y > 150);

	game.key(Key::Left, true);
	play(game, 30);
	game.key(Key::Left, false);
	CHECK_THAT(game.fish.position.x, WithinAbs(80, 0.1));
	tap(game, Key::R);
	CHECK(near(game.bubbles[4].position, { 160, 240 }));
	CHECK(game.fish.position.x == 180);
	CHECK(game.fish.popped == 0);
	CHECK(game.crab.position.x == 20);
}
