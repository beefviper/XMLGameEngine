// kettles.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What kettles.xml written out by windows-cpp must do.

#include "kettles.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using kettles::Game;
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

	void pass(Game& game, float seconds) { play(game, static_cast<int>(seconds * 60 + 0.5f)); }
}

TEST_CASE("the kitchen has its cup and its three flies", "[kettles]")
{
	Game game;
	CHECK(game.cup.position == sf::Vector2f{ 30, 200 });
	CHECK(game.flies[0].position == sf::Vector2f{ 20, 40 });
	CHECK(game.flies[1].position == sf::Vector2f{ 150, 60 });
	CHECK(game.flies[2].position == sf::Vector2f{ 300, 80 });
	CHECK(game.flies[1].velocity == sf::Vector2f{ 60, 0 });
	CHECK(game.flies[1].size.x == 8);
}

TEST_CASE("the clock counts down to the kettle's boiling, again and again", "[kettles]")
{
	Game game;
	CHECK(game.clock.text == "3");
	pass(game, 1);
	CHECK(game.clock.text == "2");
	pass(game, 1.5f);
	CHECK(game.clock.text == "1");
	CHECK(game.tally.boiled == 0);
	pass(game, 0.6f);
	CHECK(game.clock.text == "3");
	CHECK(game.tally.boiled == 1);
	CHECK(game.steams.size() == 1);

	// started again it takes its whole time
	pass(game, 1.5f);
	tap(game, Key::K);
	pass(game, 2.9f);
	CHECK(game.tally.boiled == 1);
	pass(game, 0.2f);
	CHECK(game.tally.boiled == 2);
}

TEST_CASE("a puff takes a fly, with none left it is the pantry, and from the start the kitchen again", "[kettles]")
{
	Game game;
	pass(game, 4.6f);
	tap(game, Key::K);
	pass(game, 3.1f);
	for (auto& fly : game.flies)
	{
		fly.position = { 196, 100 };
		fly.velocity.x = 0;
	}
	pass(game, 1.5f);
	CHECK(game.tally.steamed == 3);
	CHECK(game.cup.position == sf::Vector2f{ 340, 220 });
	CHECK(game.flies[0].visible);
	CHECK(game.flies[0].size.x == 12);
	CHECK_THAT(game.flies[0].velocity.x * 30 + game.flies[0].velocity.y * 40, WithinAbs(0, 0.1));

	tap(game, Key::R);
	CHECK(game.cup.position == sf::Vector2f{ 30, 200 });
	CHECK(game.flies[0].size.x == 8);
	CHECK(game.tally.steamed == 0);
}
