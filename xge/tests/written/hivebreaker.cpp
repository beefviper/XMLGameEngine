// hivebreaker.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What hivebreaker.xml written out by windows-cpp must do.

#include "hivebreaker.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <cmath>

using hivebreaker::Game;
using hivebreaker::Screen;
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

TEST_CASE("the cells are in the middle of the map's tiles, the queen in its hollow", "[hivebreaker]")
{
	Game game(3);
	// the first # is the fifth letter of the first row
	CHECK_THAT(game.cells[0].position.x, WithinAbs(668 + 4 * 12 + 0.5, 0.01));
	CHECK_THAT(game.cells[0].position.y, WithinAbs(60.5, 0.01));
	CHECK_THAT(game.queen.position.x, WithinAbs(668 + 6 * 12 + (12 - game.queen.size.x) / 2, 0.01));
	CHECK_THAT(game.queen.position.y, WithinAbs(60 + 5 * 14 + (14 - game.queen.size.y) / 2, 0.01));
	tap(game, Key::Num1);
	play(game, 60);
	CHECK_THAT(game.queen.position.y - game.cells[0].position.y, WithinAbs(5 * 14 + (13 - game.queen.size.y) / 2, 0.01));
}

TEST_CASE("the guard turns towards the wasp, and does nothing in the haze", "[hivebreaker]")
{
	Game game(3);
	tap(game, Key::Num1);
	play(game, 2);
	// behind it: so many degrees a second, and no faster than it was
	game.wasp.position = { 100, 500 };
	game.guard.position = { 100, 100 };
	game.guard.velocity = { 0, -96 };
	play(game, 30);
	CHECK_THAT(std::hypot(game.guard.velocity.x, game.guard.velocity.y), WithinAbs(96, 0.1));
	CHECK_THAT(game.guard.velocity.y, WithinAbs(-48, 1));
	play(game, 90);
	CHECK(game.guard.velocity.y > 90);

	game.wasp.position = { 310, 300 };
	game.guard.position = { 315, 305 };
	play(game, 5);
	CHECK(game.screen() == Screen::Playing);
	game.wasp.position = { 100, 300 };
	game.guard.position = { 110, 305 };
	play(game, 1);
	CHECK(game.screen() == Screen::Hit);
	// it bursts where it was, and is back with one life less
	CHECK_THAT(game.wreck.position.x, WithinAbs(100, 0.01));
	play(game, 90);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.player.lives == 3);
	CHECK(game.wasp.visible);
	CHECK(game.wreck.animation != nullptr);
}

TEST_CASE("the dart goes the way the wasp last flew", "[hivebreaker]")
{
	Game game(3);
	tap(game, Key::Num1);
	play(game, 1);
	const auto shot = [&game]
	{
		game.darts.clear();
		tap(game, Key::Space);
		play(game, 1);
		REQUIRE(game.darts.size() == 1);
		return game.darts.front().velocity;
	};
	CHECK(shot() == sf::Vector2f{ 420, 0 });
	game.key(Key::W, true);
	play(game, 1);
	CHECK(shot() == sf::Vector2f{ 0, -420 });
	game.key(Key::A, true);
	const sf::Vector2f between = shot();
	CHECK_THAT(between.x, WithinAbs(-297, 0.1));
	CHECK_THAT(between.y, WithinAbs(-297, 0.1));
	game.key(Key::W, false);
	game.key(Key::A, false);
	CHECK(shot() == sf::Vector2f{ -420, 0 });
}

TEST_CASE("a bite brings the stinger, whose blast takes the queen", "[hivebreaker]")
{
	Game game(3);
	tap(game, Key::Num1);
	play(game, 1);
	tap(game, Key::Space);
	play(game, 1);
	CHECK(game.blasts.empty()); // the stinger is not there
	game.wasp.position = game.cells[20].position - sf::Vector2f{ 30, 5 };
	game.key(Key::D, true);
	play(game, 10);
	game.key(Key::D, false);
	CHECK(game.player.score >= 69);
	REQUIRE(game.stinger.visible);
	CHECK_THAT(game.stinger.position.y, WithinAbs(game.wasp.position.y + 4, 0.01));
	tap(game, Key::Space);
	play(game, 1);
	REQUIRE(game.blasts.size() == 1);
	CHECK_FALSE(game.stinger.visible);

	const int score = game.player.score;
	game.blasts.front().position = game.queen.position + sf::Vector2f{ 4, 4 };
	play(game, 2);
	CHECK(game.player.score == score + 1000);
	CHECK(game.screen() == Screen::Destroyed);
	play(game, 125);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.queen.visible);
	for (const auto& cell : game.cells) { CHECK(cell.visible); }
}
