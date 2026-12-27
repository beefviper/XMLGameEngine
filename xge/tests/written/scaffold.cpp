// scaffold.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What scaffold.xml written out by windows-cpp must do.

#include "scaffold.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using scaffold::Game;
using scaffold::Screen;
using scaffold::Sound;
using scaffold::Tyre;
using Key = sf::Keyboard::Key;
using Catch::Matchers::WithinAbs;

// Every letter half as wide as it is high: the font is main.cpp's.
sf::Vector2f measured(const std::string& text, unsigned size, Font)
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

	void begin(Game& game)
	{
		tap(game, Key::Num1);
		REQUIRE(game.screen() == Screen::Playing);
	}

	// A tyre the goat has kicked, the only one there will be for a while.
	Tyre& kicked(Game& game)
	{
		play(game, 170);
		REQUIRE(game.tyres.size() == 1);
		game.goat.timer = 100;
		return game.tyres.front();
	}
}

TEST_CASE("the planks slope, each piece a little lower or higher than the one before")
{
	Game game;
	begin(game);
	CHECK(game.first[1].position.y - game.first[0].position.y == 0.5f);
	CHECK(game.second[1].position.y - game.second[0].position.y == -0.5f);
	CHECK(game.perch[12].position.y == game.perch[0].position.y);

	// and the builder walks up and down them
	const float feet = game.builder.position.y;
	game.key(Key::D, true);
	play(game, 120);
	game.key(Key::D, false);
	CHECK(game.builder.position.y < feet - 2);
	CHECK(game.builder.position.x > 390);
}

TEST_CASE("an unlucky tyre goes down one ladder by itself, and rolls on the other way")
{
	Game game;
	begin(game);
	Tyre& tyre = kicked(game);
	game.builder.position.x = 780; // far across: the chance is small
	tyre.luck = 0;
	tyre.position = { 540, 150 };
	tyre.velocity = { 150, 0 };
	play(game, 20);
	CHECK(tyre.look == Tyre::Look::Down);
	CHECK(tyre.climbing);
	play(game, 80);
	CHECK(tyre.look == Tyre::Look::Rolling);
	CHECK(tyre.velocity.x == -150);
	CHECK(tyre.position.y > 220);
}

TEST_CASE("a tyre is likelier to come down toward a builder below it and near")
{
	Game game;
	begin(game);
	Tyre& tyre = kicked(game);
	game.builder.position = { tyre.position.x + 300, 600 };
	play(game, 1);
	CHECK_THAT(tyre.chance, WithinAbs(0.2, 0.001));
	game.builder.position = { tyre.position.x + 20, 600 };
	play(game, 1);
	CHECK_THAT(tyre.chance, WithinAbs(0.8, 0.001));
}

TEST_CASE("a tyre jumped scores as the builder lands")
{
	Game game;
	begin(game);
	Tyre& tyre = kicked(game);
	game.builder.position.x = 300;
	play(game, 5);
	tyre.position = { game.builder.position.x + 38, game.builder.position.y + 8 };
	tyre.velocity = { -150, 0 };
	tyre.luck = 1;
	tap(game, Key::Space);
	play(game, 60);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.builder.score == 100);
}

TEST_CASE("the wrench smashes for nine seconds, and then is gone")
{
	Game game;
	begin(game);
	Tyre& tyre = kicked(game);
	game.builder.position = game.wrench.position;
	play(game, 2);
	CHECK(game.builder.wrench == 1);
	CHECK_FALSE(game.wrench.visible);
	CHECK(game.goingRound().count(Sound::Clatter) == 1);
	tyre.position = game.builder.position;
	play(game, 2);
	CHECK(game.tyres.empty());
	CHECK(game.builder.score == 300);
	play(game, 9 * 60);
	CHECK(game.builder.wrench == 0);
	CHECK(game.goingRound().count(Sound::Clatter) == 0);
}

TEST_CASE("hit, the builder tumbles and loses a life")
{
	Game game;
	begin(game);
	Tyre& tyre = kicked(game);
	tyre.position = game.builder.position;
	play(game, 2);
	REQUIRE(game.screen() == Screen::Fallen);
	CHECK_FALSE(game.builder.visible);
	play(game, 155);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.builder.lives == 2);
	CHECK(game.builder.visible);
	CHECK(game.tyres.empty());
}
