// mowline.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What mowline.xml written out by windows-cpp must do.

#include "mowline.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>

using mowline::Game;
using mowline::Screen;
using mowline::Snake;
using mowline::Sound;
using mowline::meadow;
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

	int left(const std::list<Thing>& things)
	{
		return static_cast<int>(std::count_if(things.begin(), things.end(), [](const Thing& each) { return !each.gone; }));
	}

	// The snakes stay where they are from now on.
	void park(Game& game)
	{
		for (Snake& snake : game.snakes)
		{
			snake.going = false;
			snake.headsTimer = 1000;
		}
	}

	// Playing, with the snakes parked.
	void begin(Game& game)
	{
		tap(game, Key::Num1);
		play(game, 2);
		park(game);
	}
}

TEST_CASE("a key steps the mower at once, then after a wait again and again", "[mowline]")
{
	Game game(1);
	begin(game);
	CHECK(left(game.mown) == 108);
	CHECK(game.snakes.size() == 11);
	CHECK(game.mower.cell == Cell{ 16, 24 });

	game.key(Key::A, true);
	CHECK(game.mower.cell == Cell{ 15, 24 });
	play(game, 7);
	CHECK(game.mower.cell == Cell{ 15, 24 });
	play(game, 1);
	CHECK(game.mower.cell == Cell{ 14, 24 });
	play(game, 12);
	CHECK(game.mower.cell == Cell{ 12, 24 });
	game.key(Key::A, false);
	play(game, 20);
	CHECK(game.mower.cell == Cell{ 12, 24 });
	CHECK(left(game.cut) == 0);
}

TEST_CASE("the line cannot be crossed, and what it shuts off is mown", "[mowline]")
{
	Game game(1);
	begin(game);
	for (const Key key : { Key::A, Key::A, Key::A, Key::A, Key::W, Key::W }) { tap(game, key); }
	CHECK(game.mower.cell == Cell{ 12, 22 });
	CHECK(left(game.cut) == 1);
	tap(game, Key::S);
	CHECK(game.mower.cell == Cell{ 12, 22 });

	for (const Key key : { Key::D, Key::D, Key::S }) { tap(game, key); }
	CHECK(game.mower.cell == Cell{ 14, 23 });
	CHECK(left(game.cut) == 4);
	game.heard.clear();
	const float before = game.status.score;
	tap(game, Key::S);
	CHECK(left(game.cut) == 0);
	CHECK(left(game.mown) == 108 + 6);
	CHECK(game.status.score == before + 60);
	CHECK(game.heard == std::vector<Sound>{ Sound::Claim });
	CHECK(std::any_of(game.mown.begin(), game.mown.end(), [](const Thing& each) { return each.cell == Cell{ 13, 23 }; }));
}

TEST_CASE("a snake bites the mower in the tall grass, and its line", "[mowline]")
{
	Game game(1);
	begin(game);
	for (const Key key : { Key::W, Key::W }) { tap(game, key); }
	Snake& head = *std::find_if(game.snakes.begin(), game.snakes.end(), [](const Snake& each) { return each.look == Snake::Look::Heads; });

	SECTION("the mower steps at it")
	{
		putInCell(head, meadow, { 16, 21 });
		tap(game, Key::W);
	}
	SECTION("it goes over the line")
	{
		putInCell(head, meadow, { 15, 23 });
		head.going = true;
		head.way = Side::Right;
		head.every = 1.0f / 6;
		head.wait = 0;
		play(game, 1);
	}
	play(game, 1);
	CHECK(game.screen() == Screen::Bitten);
	play(game, 92);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.status.lives == 2);
	CHECK(left(game.cut) == 0);
	CHECK(game.mower.cell == Cell{ 16, 24 });
}

TEST_CASE("three quarters of it mown brings the next meadow, and no mowers the end", "[mowline]")
{
	Game game(1);
	begin(game);
	game.status.percent = 75;
	play(game, 1);
	CHECK(game.screen() == Screen::Cleared);
	play(game, 125);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.status.level == 2);
	CHECK(game.status.speed == 7);
	CHECK(left(game.mown) == 108);
	CHECK(game.snakes.size() == 11);

	game.status.lives = 1;
	game.status.hit = 1;
	play(game, 100);
	CHECK(game.screen() == Screen::Over);
	tap(game, Key::Space);
	play(game, 1);
	CHECK(game.screen() == Screen::Title);
	CHECK(game.status.lives == 3);
	CHECK(game.status.score == 0);
}
