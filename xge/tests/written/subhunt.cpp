// subhunt.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What subhunt.xml written out by windows-cpp must do.

#include "subhunt.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using subhunt::Game;
using subhunt::Screen;
using subhunt::Sound;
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


TEST_CASE("the boat rolls two barrels, one off each end, and six are in the water at most", "[subhunt]")
{
	Game game;
	tap(game, Key::Num1);
	tap(game, Key::Space);
	play(game, 1);
	REQUIRE(game.barrels.size() == 2);
	CHECK(game.barrels.front().position.x == game.boat.position.x);
	CHECK(game.barrels.back().position.x == game.boat.position.x + game.boat.size.x - 12);
	for (int i = 0; i < 5; ++i) { tap(game, Key::Space); }
	play(game, 1);
	CHECK(game.barrels.size() == 6);
}

TEST_CASE("a submarine sunk is worth its lane, and is back at the lane's start", "[subhunt]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 100);
	tap(game, Key::Space);
	play(game, 1);
	game.barrels.front().position = game.lane3[1].position + (game.lane3[1].size - game.barrels.front().size) / 2.0f;
	play(game, 1);
	CHECK(game.status.score == 60);
	CHECK_FALSE(game.lane3[1].visible);
	CHECK(game.barrels.size() == 1);
	play(game, 1);
	CHECK(game.plumes.size() == 1);
	play(game, 17);
	CHECK(game.lane3[1].visible);
	CHECK_THAT(game.lane3[1].position.x, WithinAbs(-10 + game.lane3[1].size.x + 340, 3));
	play(game, 30);
	CHECK(game.plumes.empty());
}

TEST_CASE("the sonar pings while the hunt is on", "[subhunt]")
{
	Game game;
	tap(game, Key::Num1);
	CHECK(game.goingRound().contains(Sound::Sonar));
	game.status.boats = 0;
	play(game, 1);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.goingRound().empty());
}
