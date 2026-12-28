// skyshield.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What skyshield.xml written out by windows-cpp must do.

#include "skyshield.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <cmath>

using skyshield::Game;
using skyshield::meteor2Picture;
using skyshield::Screen;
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

TEST_CASE("meteors make for the hamlets, four of them in the first shower", "[skyshield]")
{
	Game game(3);
	tap(game, Key::Num1);
	play(game, 20);
	CHECK(game.salvo[3].visible);
	CHECK_FALSE(game.more[0].visible);
	CHECK_FALSE(game.most[1].visible);
	const Thing& meteor = game.salvo[0];
	CHECK_THAT(std::hypot(meteor.velocity.x, meteor.velocity.y), WithinAbs(48, 0.01));
	game.status.spent = 12;
	play(game, 1);
	CHECK(game.label.text == "SHOWER 2");
	CHECK(game.status.spent == 0);
	CHECK(game.more[1].visible);
	CHECK_FALSE(game.most[1].visible);
	CHECK(game.salvo[0].picture == &meteor2Picture);
}

TEST_CASE("a flare goes to the sight on a trail of light, and opens a shield there", "[skyshield]")
{
	Game game(3);
	tap(game, Key::Num1);
	game.sight.position = { 500, 100 };
	play(game, 4);
	tap(game, Key::Space);
	play(game, 2);
	REQUIRE(game.flares.size() == 1);
	const Thing& flare = game.flares.front();
	CHECK(flare.velocity.x > 0);
	CHECK(flare.velocity.y < 0);
	CHECK(game.trail1.visible);
	CHECK_FALSE(game.trail2.visible);
	const sf::Vector2f end = game.trail1.position + game.trail1.size;
	CHECK_THAT(end.x, WithinAbs(flare.position.x + 2, 0.01));
	CHECK_THAT(end.y, WithinAbs(flare.position.y + 2, 0.01));
	for (int i = 0; i < 180 && game.shields.empty(); ++i) { play(game, 1); }
	CHECK(game.flares.empty());
	REQUIRE(game.shields.size() == 1);
	CHECK_FALSE(game.trail1.visible);

	// a meteor in it is spent, and starts again
	const int spent = game.status.spent;
	game.salvo[0].position = game.shields.front().position + (game.shields.front().size - game.salvo[0].size) / 2.0f;
	play(game, 1);
	CHECK(game.status.score >= 25);
	CHECK(game.status.spent > spent);
	CHECK(game.salvo[0].position.y < 0);
	play(game, 70);
	CHECK(game.shields.empty());
}

TEST_CASE("every hamlet gone is the end", "[skyshield]")
{
	Game game(3);
	tap(game, Key::Num1);
	for (Thing& hamlet : game.hamlets) { hamlet.visible = false; }
	play(game, 1);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.message.text == "THE END");
}
