// lilyrun.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What lilyrun.xml written out by windows-cpp must do.

#include "lilyrun.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using lilyrun::Game;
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

TEST_CASE("the duckling rides a lily pad, hops as it goes, and drowns off it", "[lilyrun]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 1);
	const auto on = [&game](const auto& pads)
	{
		game.duckling.position = pads[1].position + sf::Vector2f{ 10, 0 };
		play(game, 1);
	};
	on(game.lilyrow6);
	const float gap = game.duckling.position.x - game.lilyrow6[1].position.x;
	play(game, 30);
	CHECK(game.duckling.visible);
	CHECK_THAT(game.duckling.position.x - game.lilyrow6[1].position.x, WithinAbs(gap, 0.01));

	// the next row up goes the other way
	on(game.logrow5);
	const float at = game.duckling.position.x;
	play(game, 30);
	CHECK_THAT(game.duckling.position.x - at, WithinAbs(30, 0.1));

	// a dive takes it down with it
	game.duckling.position = game.lilyrow3[2].position + sf::Vector2f{ 20, 0 };
	for (int i = 0; i < 300 && game.duckling.visible; ++i) { play(game, 1); }
	play(game, 1);
	CHECK(game.lilyrow3[2].look != decltype(game.lilyrow3[2].look){});
	CHECK(game.splashes.size() == 1);
	play(game, 140);
	CHECK(game.duckling.lives == 2);
	CHECK(game.duckling.visible);
}

TEST_CASE("the water between the pads drowns it, and a car runs it over", "[lilyrun]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 1);
	game.duckling.position = { game.logrow5[0].position.x + game.logrow5[0].size.x + 30, game.logrow5[0].position.y };
	play(game, 1);
	CHECK_FALSE(game.duckling.visible);
	CHECK(game.splats.empty());
	play(game, 140);
	REQUIRE(game.duckling.visible);
	game.duckling.position = game.carrow9[0].position;
	play(game, 2);
	CHECK(game.splats.size() == 1);
}

TEST_CASE("a nest is home, once; the reeds beside it are not", "[lilyrun]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 1);
	const sf::Vector2f start = game.duckling.position;
	game.duckling.position = game.nests[2].position + sf::Vector2f{ 4, 4 };
	play(game, 1);
	CHECK(game.duckling.homes == 1);
	CHECK(game.duckling.score > 100);
	CHECK(game.duckling.position == start);
	CHECK(game.duckling.lives == 3);

	game.duckling.position = game.nests[2].position + sf::Vector2f{ 4, 4 };
	play(game, 1);
	CHECK(game.duckling.homes == 1);
	CHECK_FALSE(game.duckling.visible);
}
