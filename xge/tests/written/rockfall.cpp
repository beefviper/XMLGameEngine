// rockfall.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What rockfall.xml written out by windows-cpp must do.

#include "rockfall.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using rockfall::Game;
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

TEST_CASE("stones start above the screen, each in its column, and start over when they land", "[rockfall]")
{
	Game game(3);
	tap(game, Key::Num1);
	play(game, 1);
	for (std::size_t i = 0; i < 4; ++i)
	{
		const auto column = static_cast<float>(i);
		CHECK_THAT(game.boulders[i].start.x, WithinAbs(50 + column * (game.boulders[i].size.x + 140), 0.01));
		CHECK_THAT(game.pebbles[i].position.x, WithinAbs(game.pebbles[i].start.x, 2));
		CHECK(game.pebbles[i].position.y < 0);
		CHECK(game.pebbles[i].velocity.y >= 120);
	}
	game.cart.score = 30;
	auto& pebble = game.pebbles[2];
	pebble.position = { 20, game.ground.position.y - pebble.size.y - 1 };
	pebble.velocity = { 0, 200 };
	play(game, 2);
	CHECK(game.cart.score == 20);
	CHECK(pebble.position.y < 0);
	CHECK_THAT(pebble.position.x, WithinAbs(pebble.start.x, 2));
}

TEST_CASE("a boulder shot breaks into two chips and the peak goes up with the score", "[rockfall]")
{
	Game game(3);
	tap(game, Key::Num1);
	play(game, 1);
	tap(game, Key::Space);
	play(game, 1);
	REQUIRE(game.shots.size() == 1);
	auto& boulder = game.boulders[0];
	boulder.position = game.shots.front().position - sf::Vector2f{ boulder.size.x / 2, boulder.size.y + 4 };
	boulder.velocity = {};
	play(game, 2);
	CHECK(game.chips.size() == 2);
	CHECK(game.cart.score == 10);
	CHECK(game.cart.peak == 10);
	CHECK(boulder.position.y < 0);
}

TEST_CASE("a burr on the ground wrecks the cart, and the next one finds the canyon clear", "[rockfall]")
{
	Game game(3);
	tap(game, Key::Num1);
	play(game, 1);
	auto& burr = game.burrs[1];
	burr.position = { 20, game.ground.position.y - burr.size.y - 1 };
	play(game, 2);
	CHECK_FALSE(game.cart.visible);
	play(game, 90);
	CHECK(game.cart.visible);
	CHECK(game.cart.lives == 3);
	CHECK(burr.position.y < 0);
}
