// junkstorm.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What junkstorm.xml written out by windows-cpp must do.

#include "junkstorm.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using junkstorm::Game;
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

TEST_CASE("the fuel runs down, its cover slides over the gauge, and none of it costs a tug", "[junkstorm]")
{
	Game game(3);
	tap(game, Key::Num1);
	play(game, 1);
	const float covered = game.cover.position.x;
	game.fuel.levelTimer = 20;
	play(game, 70);
	CHECK(game.cover.position.x < covered);
	CHECK_THAT(game.cover.position.x, WithinAbs(game.bar.position.x + 360.0f * 19 / 45, 0.01));
	game.fuel.levelTimer = 0.01f;
	play(game, 2);
	CHECK_FALSE(game.player.visible);
	play(game, 100);
	CHECK(game.player.visible);
	CHECK(game.player.lives == 2);
	CHECK(game.fuel.levelTimer > 40);
}

TEST_CASE("a wave gone is a bonus of the fuel left, a full tank and the next wave", "[junkstorm]")
{
	Game game(3);
	tap(game, Key::Num1);
	play(game, 2);
	CHECK(game.wave1Junk[7].visible);
	game.fuel.levelTimer = 30.5f;
	for (auto& junk : game.wave1Junk) { junk.visible = false; }
	play(game, 1);
	CHECK(game.player.score == 310);
	CHECK_THAT(game.fuel.levelTimer, WithinAbs(45, 0.1));
	CHECK(game.wave2Junk[0].visible);
	CHECK(game.wave2Junk[0].velocity.y > 0);
}
