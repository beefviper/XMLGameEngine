// backgammon.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What backgammon.xml written out by windows-cpp must do.

#include "backgammon.h"

#include <catch2/catch_test_macros.hpp>

using backgammon::Game;
using backgammon::Screen;
using backgammon::Table;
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

	// Rolled, and what the two dice show.
	void roll(Game& game, int one, int other)
	{
		tap(game, Key::Space);
		game.rolled.has = { &game.dice3, &game.dice4 };
		game.dice3.worth = one;
		game.dice4.worth = other;
		play(game, 1);
	}

	// A checker of the side on turn from a cell to another.
	void move(Game& game, Cell from, Cell to)
	{
		for (const Cell cell : { from, to })
		{
			game.cursor.cell = cell;
			tap(game, Key::Space);
			play(game, 1);
		}
	}
}

TEST_CASE("backgammon: a checker alone is hit and has to come in again", "[backgammon]")
{
	Game game(1);
	tap(game, Key::Num2);
	play(game, 1);
	roll(game, 3, 1);
	CHECK(game.table.look == Table::Look::Moving);
	move(game, { 13, 2 }, { 10, 2 });
	CHECK(game.rolled.held() == 1);
	CHECK(game.seat() == 1);
	move(game, { 13, 2 }, { 12, 2 });
	CHECK(game.seat() == 2);
	roll(game, 2, 6);
	move(game, { 8, 2 }, { 10, 2 });
	CHECK(inCell(game.whites, { 10, 2 }));
	CHECK_FALSE(inCell(game.reds, { 10, 2 }));
	CHECK(inCell(game.reds, { 7, 2 }));
}

TEST_CASE("backgammon: no checker goes where two of the other side stand", "[backgammon]")
{
	Game game(1);
	tap(game, Key::Num2);
	play(game, 1);
	roll(game, 5, 5);
	move(game, { 13, 2 }, { 8, 2 }); // five of white's are there
	CHECK(game.rolled.held() == 2);
	CHECK_FALSE(inCell(game.reds, { 8, 2 }));
}

TEST_CASE("backgammon: the last checker off wins, for three when white has some at red's home", "[backgammon]")
{
	Game game(1);
	tap(game, Key::Num2);
	play(game, 1);
	for (auto& red : game.reds) { red.cell = { 14, 1 }; }
	game.reds.front().cell = { 12, 1 };
	roll(game, 2, 1);
	move(game, { 12, 1 }, { 14, 1 });
	CHECK(game.score.red == 3);
	CHECK(game.score.white == 0);
	CHECK(game.screen() == Screen::Over);
}

TEST_CASE("backgammon: a double that is taken doubles the cube, and is the taker's", "[backgammon]")
{
	Game game(1);
	tap(game, Key::Num2);
	play(game, 2);
	tap(game, Key::C);
	play(game, 2);
	CHECK(game.screen() == Screen::Offered);
	tap(game, Key::Y);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.cube.value == 2);
	CHECK(game.cube.owner == 2);
	play(game, 2);
	tap(game, Key::C);
	play(game, 2);
	CHECK(game.screen() == Screen::Playing);
}

TEST_CASE("backgammon: the computer plays its dice and passes the turn", "[backgammon]")
{
	Game game(1);
	tap(game, Key::Num1);
	play(game, 1);
	roll(game, 3, 1);
	move(game, { 13, 2 }, { 10, 2 });
	move(game, { 13, 2 }, { 12, 2 });
	int frames = 0;
	while (game.seat() == 2 && frames < 3600)
	{
		play(game, 1);
		++frames;
	}
	CHECK(game.seat() == 1);
	CHECK(frames > 60);
}
