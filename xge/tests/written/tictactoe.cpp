// tictactoe.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What tictactoe.xml written out by windows-cpp must do.

#include "tictactoe.h"

#include <catch2/catch_test_macros.hpp>

using tictactoe::Game;
using tictactoe::Screen;
using tictactoe::Winner;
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

	// The cursor of the one on turn, walked to a cell, and the button.
	void mark(Game& game, Cell cell)
	{
		while (game.cursor.cell.column < cell.column) { tap(game, Key::D); }
		while (game.cursor.cell.column > cell.column) { tap(game, Key::A); }
		while (game.cursor.cell.row < cell.row) { tap(game, Key::S); }
		while (game.cursor.cell.row > cell.row) { tap(game, Key::W); }
		tap(game, Key::Space);
	}
}

TEST_CASE("tictactoe: marks go down in turn, one to a square", "[tictactoe]")
{
	Game game(1);
	tap(game, Key::Num2);
	mark(game, { 2, 2 });
	CHECK(game.x.size() == 1);
	CHECK(game.seat() == 2);
	mark(game, { 2, 2 }); // taken
	CHECK(game.o.empty());
	CHECK(game.seat() == 2);
	mark(game, { 1, 1 });
	CHECK(game.o.front().cell == Cell{ 1, 1 });
	CHECK(game.seat() == 1);
}

TEST_CASE("tictactoe: three in a row win", "[tictactoe]")
{
	Game game(1);
	tap(game, Key::Num2);
	for (const Cell cell : { Cell{ 1, 1 }, Cell{ 1, 2 }, Cell{ 2, 1 }, Cell{ 2, 2 } }) { mark(game, cell); }
	play(game, 1);
	CHECK(game.screen() == Screen::Playing);
	mark(game, { 3, 1 });
	play(game, 1);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.winner.look == Winner::Look::X);
	tap(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
	CHECK(game.x.empty());
}

TEST_CASE("tictactoe: the computer's turn is the computer's alone, and it stops a line", "[tictactoe]")
{
	Game game(1);
	tap(game, Key::Num1);
	mark(game, { 1, 1 });
	const Cell before = game.cursor.cell;
	tap(game, Key::D);
	CHECK(game.cursor.cell == before);
	play(game, 180);
	REQUIRE(game.seat() == 1);
	CHECK(game.o.front().cell == Cell{ 2, 2 }); // any other loses
	mark(game, { 2, 1 });
	play(game, 180);
	CHECK(game.o.back().cell == Cell{ 3, 1 });
}

TEST_CASE("tictactoe: two that look to the end draw", "[tictactoe]")
{
	Game game(1);
	tap(game, Key::Num0);
	for (int i = 0; i < 60 * 30 && game.screen() == Screen::Playing; ++i) { play(game, 1); }
	CHECK(game.screen() == Screen::Over);
	CHECK(game.winner.look == Winner::Look::Draw);
}
