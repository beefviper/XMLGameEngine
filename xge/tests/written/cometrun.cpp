// cometrun.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What cometrun.xml written out by windows-cpp must do.

#include "cometrun.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <algorithm>

using cometrun::Game;
using cometrun::Screen;
using cometrun::Sound;
using cometrun::Winner;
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

	void start(Game& game)
	{
		tap(game, Key::Num1);
		play(game, 1);
	}
}

TEST_CASE("eight comets to a row, a window and one of them apart in all")
{
	const Game game;
	REQUIRE(game.comets.size() == 96);
	CHECK(game.comets[1].position.x - game.comets[0].position.x == 101);
	CHECK(game.comets[8].position.y == 82);
	CHECK(game.comets[0].velocity.x == 90);
	CHECK(game.comets[8].velocity.x == -150);
	CHECK(game.comets[95].velocity.x == -60);
	CHECK(game.rocket1.size == sf::Vector2f{ 15, 21 });
	CHECK(game.rocket1.picture == game.rocket2.picture);
}

TEST_CASE("each flies by its own keys, and stops at the bottom")
{
	Game game;
	start(game);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.rocket1.position.x == 192.5f);
	game.key(Key::W, true);
	play(game, 20);
	CHECK_THAT(game.rocket1.position.y, WithinAbs(519, 0.1));
	CHECK(game.rocket2.position.y == 569);
	game.key(Key::W, false);
	game.key(Key::Down, true);
	play(game, 60);
	CHECK(game.rocket2.position.y == 579);
}

TEST_CASE("a comet touches a rocket where it is drawn, and nowhere else")
{
	Game game;
	start(game);
	Thing& comet = game.comets[88];
	game.rocket1.position = { 192.5f, 450 };
	comet.velocity = { 6, 0 };

	// over the shoulder, beside the nose
	comet.position = { 189, 448 };
	play(game, 1);
	CHECK(game.rocket1.position.y == 450);

	comet.position = { 192, 448 };
	play(game, 1);
	CHECK(game.rocket1.position.y == 569);
	CHECK(std::find(game.heard.begin(), game.heard.end(), Sound::Smash) != game.heard.end());
}

TEST_CASE("off the top is a point and another run; the most runs win")
{
	Game game;
	start(game);
	game.rocket1.position.y = 1;
	game.key(Key::W, true);
	play(game, 1);
	CHECK(game.rocket1.score == 1);
	CHECK_THAT(game.rocket1.position.y, WithinAbs(569, 3));
	game.key(Key::W, false);

	game.clock.position.y = 599.9f;
	play(game, 2);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.winner.look == Winner::Look::Player1);

	// again from the start, the comets too
	tap(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
	CHECK(game.rocket1.score == 0);
	CHECK(game.winner.look == Winner::Look::Draw);
	CHECK(game.comets[88].position.x == 0);
	CHECK(game.clock.position.y == 0);
}

TEST_CASE("comets go off one side and on at the other")
{
	Game game;
	start(game);
	game.comets[0].position.x = 799;
	play(game, 1);
	CHECK(game.comets[0].position.x == 800.5f);
	play(game, 1);
	CHECK_THAT(game.comets[0].position.x, WithinAbs(-6, 1.6));
}
