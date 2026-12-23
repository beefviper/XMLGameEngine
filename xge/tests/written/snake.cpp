// snake.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What snake written out by windows-cpp must do.

#include "snake.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>

#include <algorithm>

using snake::Game;
using snake::Screen;
using snake::Sound;
using Key = sf::Keyboard::Key;

// Every letter half as wide as it is high: the font is main.cpp's.
sf::Vector2f measured(const std::string& text, unsigned size)
{
	return { static_cast<float>(text.size()) * static_cast<float>(size) / 2, static_cast<float>(size) };
}

namespace
{
	void frames(Game& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(1.0f / 60); }
	}

	void tap(Game& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	}

	std::vector<Cell> cells(const std::vector<Thing*>& things)
	{
		std::vector<Cell> found;
		for (const Thing* thing : things) { found.push_back(thing->cell); }
		return found;
	}

	bool draws(const Game& game, const Thing& thing)
	{
		return std::count(game.things().begin(), game.things().end(), &thing) == 1;
	}
}

TEST_CASE("the field is laid out by its rows, each thing in the middle of its cell")
{
	const Game game;
	CHECK(game.walls.size() == 104);
	CHECK(game.head.cell == Cell{ 10, 12 });
	CHECK(cells(game.head.links) == std::vector<Cell>{ { 9, 12 }, { 8, 12 }, { 7, 12 } });
	CHECK(game.head.position == sf::Vector2f(181, 261));
	CHECK(game.food.front().position == sf::Vector2f(442, 262));
	CHECK(game.food.front().round);
}

TEST_CASE("the snake is off by itself, eight cells a second, its body along its trail")
{
	Game game;
	tap(game, Key::Num1);
	frames(game, 8);
	CHECK(game.head.cell == Cell{ 11, 12 });
	frames(game, 8);
	CHECK(game.head.cell == Cell{ 12, 12 });
	CHECK(cells(game.head.links) == std::vector<Cell>{ { 11, 12 }, { 10, 12 }, { 9, 12 } });

	SECTION("never straight back, and a turn is taken at the next step")
	{
		tap(game, Key::A);
		CHECK(game.head.way == Side::Right);
		tap(game, Key::Up);
		frames(game, 8);
		CHECK(game.head.cell == Cell{ 12, 11 });
	}

	SECTION("paused, nothing goes on")
	{
		tap(game, Key::Pause);
		frames(game, 60);
		CHECK(game.screen() == Screen::Paused);
		CHECK(game.head.cell == Cell{ 12, 12 });
		CHECK(draws(game, game.head));
		CHECK(draws(game, game.paused));
	}
}

TEST_CASE("food makes it one longer and a little faster, and there is more; the wall ends it")
{
	Game game;
	tap(game, Key::Num1);
	game.heard.clear();
	for (int i = 0; i < 200 && game.status.score == 0; ++i) { frames(game, 1); }
	CHECK(game.head.cell == Cell{ 23, 12 });
	CHECK(game.head.links.size() == 4);
	CHECK(game.status.speed == 8.25f);
	CHECK(game.heard == std::vector<Sound>{ Sound::Eat });
	REQUIRE(game.food.size() == 1);
	CHECK(game.food.front().cell != Cell{ 23, 12 });
	CHECK(draws(game, game.food.front()));
	CHECK(draws(game, *game.head.links.back()));
	CHECK(game.things().size() == 104 + 4 + 1 + 1 + 1);

	frames(game, 120);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.head.cell == Cell{ 31, 12 });
	CHECK(game.heard.back() == Sound::Over);

	tap(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
	CHECK(game.head.cell == Cell{ 10, 12 });
	CHECK(game.body.size() == 3);
	CHECK(game.status.speed == 8);
}

TEST_CASE("into its own body: the last piece makes room, any other does not")
{
	Game game;
	tap(game, Key::Num1);
	frames(game, 1);
	const bool longer = GENERATE(false, true);
	if (longer)
	{
		game.head.growing = 2;
		frames(game, 24);
	}
	for (const Key key : { Key::S, Key::A, Key::W })
	{
		REQUIRE(game.screen() == Screen::Playing);
		tap(game, key);
		frames(game, 8);
	}
	CHECK(game.screen() == (longer ? Screen::Over : Screen::Playing));
}

TEST_CASE("left alone, the demo plays: the same game each time")
{
	Game game;
	frames(game, 600);
	frames(game, 1790);
	CHECK(game.status.score == 120);
	CHECK(game.body.size() == 15);
	const Cell food = game.food.front().cell;

	frames(game, 120);
	CHECK(game.screen() == Screen::Title);
	frames(game, 600);
	tap(game, Key::Q);
	CHECK(game.status.score == 0);
	frames(game, 600);
	frames(game, 1790);
	CHECK(game.status.score == 120);
	CHECK(game.food.front().cell == food);
}
