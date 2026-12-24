// tinrow.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What tinrow.xml written out by windows-cpp must do.

#include "tinrow.h"

#include <catch2/catch_test_macros.hpp>

using tinrow::Game;
using tinrow::Screen;
using Button = sf::Mouse::Button;
using Key = sf::Keyboard::Key;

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

	// a shot at the middle of that thing, and so much to the right of it
	void shootAt(Game& game, const Thing& thing, float off = 0)
	{
		const sf::Vector2f middle = thing.position + thing.size / 2.0f;
		game.mouse({ middle.x + off, middle.y });
		game.click(Button::Left, true);
		game.click(Button::Left, false);
		play(game, 1);
	}
}

TEST_CASE("tinrow: a hit pays its worth, and more the nearer its middle")
{
	Game game;
	start(game);
	REQUIRE(game.targets.size() == 18);
	CHECK(game.targets[0].cut == sf::Vector2i{ 1, 1 });
	CHECK(game.targets[6].cut == sf::Vector2i{ 2, 1 });
	CHECK(game.targets[0].velocity.x == 90);
	CHECK(game.targets[6].velocity.x == -90);

	shootAt(game, game.targets[2]);
	CHECK_FALSE(game.targets[2].visible);
	CHECK(game.targets[3].visible);
	CHECK(game.status.score > 19);
	CHECK(game.status.score <= 20);
	CHECK(game.status.shells == 5);

	const float before = game.status.score;
	shootAt(game, game.targets[14], 20);
	CHECK_FALSE(game.targets[14].visible);
	CHECK(game.status.score - before > 35);
	CHECK(game.status.score - before < 37);
}

TEST_CASE("tinrow: a rack knocked down is set up again")
{
	Game game;
	start(game);
	for (auto& target : game.targets) { target.visible = &target == &game.targets.back(); }
	shootAt(game, game.targets.back());
	play(game, 1);
	CHECK(game.status.racks == 1);
	CHECK(game.status.score > 130);
	for (const auto& target : game.targets) { CHECK(target.visible); }
}

TEST_CASE("tinrow: ten loads of six, and that is all")
{
	Game game;
	start(game);
	game.mouse({ 400, 580 });
	for (int i = 0; i < 59; ++i)
	{
		tap(game, Key::Space);
		play(game, 6);
	}
	CHECK(game.status.shells == 1);
	CHECK(game.screen() == Screen::Playing);
	tap(game, Key::Space);
	play(game, 10);
	CHECK(game.screen() == Screen::Over);
}

TEST_CASE("tinrow: a bell crosses now and then, worth 50")
{
	Game game;
	start(game);
	CHECK_FALSE(game.bell.visible);
	play(game, 60 * 9 + 60);
	REQUIRE(game.bell.visible);
	shootAt(game, game.bell);
	CHECK_FALSE(game.bell.visible);
	CHECK(game.status.score > 59);
}
