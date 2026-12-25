// touchdown.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What touchdown.xml written out by windows-cpp must do.

#include "touchdown.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using touchdown::Game;
using touchdown::LandedMessage;
using touchdown::Screen;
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

	void begin(Game& game)
	{
		tap(game, Key::Num1);
		REQUIRE(game.screen() == Screen::Playing);
	}

	// Falling straight at the middle of the widest pad, that fast.
	void fallOn(Game& game, float speed, float heading = 0)
	{
		game.pod.position = { game.pad2.position.x + 28, 470 };
		game.pod.velocity = { 0, speed };
		game.pod.heading = heading;
		play(game, 120);
	}
}

TEST_CASE("the pod falls, turns, and is pushed the way it points while there is fuel")
{
	Game game;
	begin(game);
	const float fall = game.pod.velocity.y;
	play(game, 30);
	CHECK_THAT(game.pod.velocity.y - fall, WithinAbs(18, 0.1));

	game.key(Key::D, true);
	play(game, 30);
	game.key(Key::D, false);
	CHECK_THAT(game.pod.heading, WithinAbs(90, 0.1));
	CHECK(game.pod.fuel == 1000);

	const float speed = game.pod.velocity.x;
	game.key(Key::W, true);
	play(game, 60);
	CHECK_THAT(game.pod.velocity.x - speed, WithinAbs(108, 0.5));
	CHECK_THAT(game.pod.fuel, WithinAbs(940, 0.1));

	game.pod.fuel = 0;
	const float coasting = game.pod.velocity.x;
	play(game, 10);
	CHECK(game.pod.velocity.x == coasting);
	CHECK(game.goingRound().empty());
	game.key(Key::W, false);
}

TEST_CASE("the engine is heard while its key is held")
{
	Game game;
	begin(game);
	game.key(Key::W, true);
	play(game, 1);
	CHECK(game.goingRound().size() == 1);
	game.key(Key::W, false);
	CHECK(game.goingRound().empty());
}

TEST_CASE("a slow landing is worth the pad, a fast one half of it and some fuel")
{
	Game soft;
	begin(soft);
	fallOn(soft, 10);
	REQUIRE(soft.screen() == Screen::Landed);
	CHECK(soft.status.score == 100);
	CHECK(soft.pod.fuel == 1000);
	CHECK(soft.landedMessage.look == LandedMessage::Look::Soft);

	// the next pod has the fuel that this one had left
	soft.pod.fuel = 700;
	while (soft.screen() == Screen::Landed) { play(soft, 1); }
	CHECK(soft.screen() == Screen::Playing);
	CHECK(soft.pod.fuel == 700);
	CHECK(soft.pod.position.y < 60);

	Game hard;
	begin(hard);
	fallOn(hard, 85);
	REQUIRE(hard.screen() == Screen::Landed);
	CHECK(hard.status.score == 50);
	CHECK(hard.pod.fuel == 900);
	CHECK(hard.landedMessage.look == LandedMessage::Look::Hard);
}

TEST_CASE("too fast, leaning, or anywhere but a pad it is scrap, and the next one comes")
{
	Game game;
	begin(game);
	fallOn(game, 200);
	CHECK(game.screen() == Screen::Playing);
	CHECK_FALSE(game.pod.visible);
	CHECK(game.pod.fuel == 800);
	CHECK(game.wrecked.visible);
	REQUIRE(game.scraps.size() == 4);
	CHECK(game.scraps.front().velocity.x == -96);
	CHECK(game.scraps.back().velocity.x == 48);

	play(game, 60);
	CHECK(game.pod.visible);
	CHECK(game.pod.fuel == 800);
	CHECK(game.scraps.empty());
	CHECK_FALSE(game.wrecked.visible);

	fallOn(game, 10, 45);
	CHECK_FALSE(game.pod.visible);
	CHECK(game.status.score == 0);
}

TEST_CASE("the game is over when the last pod is down with no fuel left")
{
	Game game;
	begin(game);
	game.pod.fuel = 150;
	fallOn(game, 200);
	CHECK(game.pod.fuel == 0);
	play(game, 60);
	CHECK(game.screen() == Screen::Over);
	tap(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
}
