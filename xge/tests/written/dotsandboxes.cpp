// dotsandboxes.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What dotsandboxes.xml written out by windows-cpp must do.

#include "dotsandboxes.h"

#include <catch2/catch_test_macros.hpp>

using dotsandboxes::Game;
using dotsandboxes::Screen;
using dotsandboxes::Winner;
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

	// The line of the one on turn, on a place the cursor stands on.
	void draw(Game& game, Cell cell)
	{
		putInCell(game.cursor, dotsandboxes::pointer_, cell);
		tap(game, Key::Space);
		play(game, 1);
	}
}

TEST_CASE("dotsandboxes: the cursor goes only to places a line can still go", "[dotsandboxes]")
{
	Game game(1);
	tap(game, Key::Num2);
	CHECK(game.cursor.cell == Cell{ 2, 1 });
	tap(game, Key::D);
	CHECK(game.cursor.cell == Cell{ 4, 1 });
	tap(game, Key::S);
	CHECK(game.cursor.cell == Cell{ 3, 2 });
	tap(game, Key::S);
	CHECK(game.cursor.cell == Cell{ 4, 3 }); // the column it set out from
	tap(game, Key::Space);
	play(game, 1);
	CHECK(game.redacross.size() == 1);
	CHECK(game.seat() == 2);
	tap(game, Key::A);
	tap(game, Key::D);
	CHECK(game.cursor.cell == Cell{ 6, 3 });
}

TEST_CASE("dotsandboxes: closing a box claims it, and the same player goes again", "[dotsandboxes]")
{
	Game game(1);
	tap(game, Key::Num2);
	draw(game, { 2, 1 });
	draw(game, { 1, 2 });
	draw(game, { 3, 2 });
	CHECK(game.seat() == 2);
	draw(game, { 2, 3 });
	CHECK(game.seat() == 2);
	REQUIRE(game.bluebox.size() == 1);
	CHECK(game.bluebox.front().cell == Cell{ 2, 2 });
	CHECK(game.score.blue == 1);
	CHECK(game.score.open == 24);
}

TEST_CASE("dotsandboxes: the computer against itself claims every box", "[dotsandboxes]")
{
	Game game(1);
	tap(game, Key::Num0);
	for (int i = 0; i < 60 * 300 && game.screen() == Screen::Playing; ++i) { play(game, 1); }
	CHECK(game.screen() == Screen::Over);
	CHECK(game.score.red + game.score.blue == 25);
	CHECK((game.winner.look == Winner::Look::Red) == (game.score.red > game.score.blue));
}
