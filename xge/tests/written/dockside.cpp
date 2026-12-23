// dockside.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What dockside.xml written out by windows-cpp must do.

#include "dockside.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <cmath>

using dockside::Game;
using dockside::Screen;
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

TEST_CASE("a fish that takes the hook is reeled up and landed for its weight", "[dockside]")
{
	Game game;
	tap(game, Key::Num2);
	game.shark.position.x = 600;
	game.herring1.position = { 195, 330 };
	game.herring1.velocity = {};
	game.herring2.position = { 500, 330 };
	game.bream2.position = { 500, 430 };
	game.grouper1.position = { 500, 480 };
	game.key(Key::S, true);
	play(game, 60);
	CHECK(game.hook1.line == 2);
	CHECK(game.herring1.by == 1);
	game.key(Key::S, false);

	// it hangs where it bit
	game.key(Key::W, true);
	const sf::Vector2f before = game.herring1.position - game.hook1.position;
	play(game, 10);
	CHECK_THAT(game.herring1.position.x - game.hook1.position.x, WithinAbs(before.x, 0.01));
	CHECK_THAT(game.herring1.position.y - game.hook1.position.y, WithinAbs(before.y, 0.01));

	game.shark.position.x = 600;
	play(game, 80);
	CHECK(game.left.score == 2);
	CHECK(game.hook1.line == 0);
	CHECK(game.herring1.by == 0);
	CHECK_THAT(std::abs(game.shark.velocity.x), WithinAbs(132, 0.01));
}

TEST_CASE("the shark eats a fish on a line, and the deeper are worth more", "[dockside]")
{
	Game game;
	tap(game, Key::Num2);
	CHECK(game.herring2.worth == 2);
	CHECK(game.bream1.worth == 4);
	CHECK(game.grouper2.worth == 6);

	game.bream1.position = { 215, 212 };
	game.bream1.velocity = { -120, 0 };
	play(game, 10);
	REQUIRE(game.bream1.by == 1);
	game.shark.position = { 100, 205 };
	game.shark.velocity = { 120, 0 };
	play(game, 30);
	CHECK(game.bream1.by == 0);
	CHECK(game.hook1.line == 0);
	CHECK(game.left.score == 0);
}

TEST_CASE("the first to 75 pounds wins, and the words say who", "[dockside]")
{
	Game game;
	tap(game, Key::Num2);
	game.right.score = 75;
	play(game, 2);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.winner.text == "PLAYER 2 WINS");
	tap(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
	CHECK(game.right.score == 0);
}

TEST_CASE("a computer at each dock lands fish", "[dockside]")
{
	Game game(3);
	tap(game, Key::Num0);
	play(game, 60 * 60);
	CHECK(game.left.score + game.right.score > 0);
}
