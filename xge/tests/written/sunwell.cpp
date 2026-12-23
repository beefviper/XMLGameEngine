// sunwell.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What sunwell.xml written out by windows-cpp must do.

#include "sunwell.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <cmath>

using sunwell::Game;
using sunwell::Screen;
using sunwell::Ship;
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

TEST_CASE("the ships go round the star, phased out for a second and a half", "[sunwell]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 60);
	CHECK(game.ship1.look == Ship::Look::Phased);
	CHECK_FALSE(game.ship1.touchable);
	play(game, 40);
	CHECK(game.ship1.look == Ship::Look::Ship);
	CHECK(game.ship1.touchable);

	// as far from the middle of the star as they started, half a round on
	const float x = game.ship1.position.x + game.ship1.size.x / 2 - windowWidth / 2;
	const float y = game.ship1.position.y + game.ship1.size.y / 2 - windowHeight / 2;
	CHECK_THAT(std::hypot(x, y), WithinAbs(200, 25));
	CHECK(y < -100);
}

TEST_CASE("a torpedo is pulled off its way, and is gone after its time", "[sunwell]")
{
	Game game;
	tap(game, Key::Num1);
	tap(game, Key::F);
	play(game, 2);
	REQUIRE(game.torpedo1s.size() == 1);
	CHECK(game.torpedo1s.front().velocity.y < -290);
	CHECK_THAT(game.torpedo1s.front().velocity.x, WithinAbs(1, 1));
	play(game, 40);
	CHECK(game.torpedo1s.front().velocity.x > 15);
	play(game, 60);
	CHECK(game.torpedo1s.empty());
}

TEST_CASE("a ship in the star scores for the other and starts again phased out", "[sunwell]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 100);
	game.ship1.heading = 90;
	game.ship1.position = { game.star.position.x - 40, game.star.position.y };
	game.ship1.velocity = { 200, 0 };
	for (int i = 0; i < 30 && game.ship2.hits == 0; ++i) { play(game, 1); }
	CHECK(game.ship2.hits == 1);
	CHECK(game.ship1.look == Ship::Look::Phased);
	CHECK_FALSE(game.ship1.touchable);
	CHECK(game.ship1.heading == 0);
	CHECK_THAT(game.ship1.velocity.y, WithinAbs(-110, 1));

	// the fifth ends it
	game.ship2.hits = 5;
	play(game, 2);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.winner.text == "MAGENTA WINS");
}
