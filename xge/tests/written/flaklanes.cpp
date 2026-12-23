// flaklanes.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What flaklanes.xml written out by windows-cpp must do.

#include "flaklanes.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using flaklanes::Game;
using flaklanes::Outcome;
using flaklanes::Screen;
using flaklanes::Sound;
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


TEST_CASE("a gun points where its key says and fires along it, two shells at a time", "[flaklanes]")
{
	Game game;
	tap(game, Key::Num1);
	REQUIRE(game.people == 2);
	tap(game, Key::A);
	CHECK(game.gun1.heading == 315);
	for (int i = 0; i < 3; ++i) { tap(game, Key::W); }
	play(game, 1);
	REQUIRE(game.shell1s.size() == 2);
	const sf::Vector2f way = game.shell1s.front().velocity;
	CHECK_THAT(way.x, WithinAbs(-254.56, 0.01));
	CHECK_THAT(way.y, WithinAbs(-254.56, 0.01));
	tap(game, Key::Up);
	play(game, 1);
	CHECK(game.shell2s.front().velocity == sf::Vector2f{ 0, -360 });
}

TEST_CASE("a flier shot down scores, and comes back where it started", "[flaklanes]")
{
	Game game;
	tap(game, Key::Num2);
	play(game, 60);
	tap(game, Key::W);
	play(game, 1);
	game.shell1s.front().position = game.gliders[1].position + game.gliders[1].size / 2.0f;
	play(game, 1);
	CHECK(game.gun1.score == 1);
	CHECK_FALSE(game.gliders[1].visible);
	CHECK(game.shell1s.empty());
	play(game, 28);
	CHECK(game.gliders[1].visible);
	CHECK_THAT(game.gliders[1].position.x, WithinAbs(680 + game.gliders[1].size.x + 180, 3));
}

TEST_CASE("the hum goes round while the lanes are on, and most fliers wins", "[flaklanes]")
{
	Game game;
	CHECK(game.goingRound().empty());
	tap(game, Key::Num1);
	CHECK(game.goingRound().contains(Sound::Hum));
	tap(game, Key::Pause);
	CHECK(game.goingRound().empty());
	tap(game, Key::Pause);
	game.gun2.score = 3;
	game.status.time = 0;
	play(game, 1);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.outcome.look == Outcome::Look::White);
	tap(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
	CHECK(game.gun2.score == 0);
}
