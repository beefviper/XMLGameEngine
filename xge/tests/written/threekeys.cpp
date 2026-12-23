// threekeys.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What threekeys.xml written out by windows-cpp must do.

#include "threekeys.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using threekeys::Game;
using threekeys::Screen;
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

TEST_CASE("the hero takes the sword along, and it fells the troll of the next room", "[threekeys]")
{
	Game game;
	tap(game, Key::Num1);
	REQUIRE(game.screen() == Screen::Playing);
	game.magpie.velocity = {};
	game.hero.position = { 90, 385 };
	game.key(Key::Right, true);
	play(game, 10);
	CHECK(game.hero.carries == &game.sword);
	const sf::Vector2f held = game.sword.position - game.hero.position;

	// out by the east side, in at the west of the meadow, the sword with it
	game.hero.position.x = 620;
	play(game, 10);
	CHECK(game.lump.here);
	CHECK(game.sword.here);
	CHECK(game.sword.position == sf::Vector2f{ 100, 380 });
	CHECK_FALSE(game.sun.here);
	CHECK(game.hero.position.x < 60);
	CHECK_THAT(game.sword.position.x - game.hero.position.x, WithinAbs(held.x, 0.01));

	game.key(Key::Right, false);
	game.hero.position = { 330, 180 };
	play(game, 60);
	CHECK(game.lump.awake == 1);
	game.key(Key::Right, true);
	play(game, 60);
	CHECK_FALSE(game.lump.visible);
	CHECK(game.hero.visible);
}

TEST_CASE("a wall stops the hero until a key is pressed again, or one is let go", "[threekeys]")
{
	Game game;
	tap(game, Key::Num1);
	game.hero.position = { 60, 300 };
	game.key(Key::Up, true);
	game.key(Key::Left, true);
	play(game, 60);
	const sf::Vector2f stopped = game.hero.position;
	CHECK(game.hero.velocity == sf::Vector2f{});
	play(game, 10);
	CHECK(game.hero.position == stopped);

	game.key(Key::Left, false);
	play(game, 10);
	CHECK(game.hero.position.y < stopped.y);
}

TEST_CASE("the sun key opens the sun tower, and the star key brought in wins", "[threekeys]")
{
	Game game;
	tap(game, Key::Num1);
	game.sunkey.position = { 300, 160 };
	game.key(Key::Right, true);
	game.hero.position = { 620, 300 };
	play(game, 10);
	game.key(Key::Right, false);
	game.magpie.velocity = {};
	game.magpie.position = { 500, 400 };
	game.sunkey.position = { 60, 300 };
	game.key(Key::Right, true);
	play(game, 10);
	REQUIRE(game.hero.carries == &game.sunkey);
	game.key(Key::Right, false);
	game.key(Key::Left, true);
	play(game, 30);
	CHECK(game.sun.here);
	game.key(Key::Left, false);

	game.hero.position = { 310, 230 };
	game.key(Key::Up, true);
	play(game, 60);
	CHECK_FALSE(game.sundoor.visible);
	CHECK(game.home.here);
}

TEST_CASE("a new game puts everything back in its own room", "[threekeys]")
{
	Game game;
	tap(game, Key::Num1);
	game.hero.position = { 90, 385 };
	game.key(Key::Right, true);
	play(game, 10);
	game.hero.position.x = 620;
	play(game, 10);
	game.key(Key::Right, false);
	game.hero.position = game.lump.position;
	game.sword.position = { 60, 60 };
	tap(game, Key::Space);
	game.hero.position = { 380, 180 };
	game.key(Key::Right, true);
	play(game, 60);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.status.caught == 1);
	game.key(Key::Right, false);

	tap(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
	tap(game, Key::Num1);
	CHECK(game.sword.here);
	CHECK(game.sword.position == sf::Vector2f{ 100, 380 });
	CHECK(game.hero.carries == nullptr);
	CHECK_FALSE(game.lump.here);
}
