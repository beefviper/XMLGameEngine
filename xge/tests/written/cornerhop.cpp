// cornerhop.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What cornerhop.xml written out by windows-cpp must do.

#include "cornerhop.h"

#include <catch2/catch_test_macros.hpp>

using cornerhop::Game;
using cornerhop::Screen;
using cornerhop::Cursor;
using cornerhop::Winner;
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
	void press(Game& game, Cell cell)
	{
		while (game.cursor.cell.row < cell.row) { tap(game, Key::Down); }
		while (game.cursor.cell.row > cell.row) { tap(game, Key::Up); }
		while (game.cursor.cell.column < cell.column) { tap(game, Key::Right); }
		while (game.cursor.cell.column > cell.column) { tap(game, Key::Left); }
		tap(game, Key::Space);
		play(game, 1);
	}
}

TEST_CASE("cornerhop: a step ends the move, a hop may go on until it is ended", "[cornerhop]")
{
	Game game(1);
	tap(game, Key::Num2);
	press(game, { 4, 1 });
	CHECK(game.cursor.look == Cursor::Look::Held);
	CHECK(game.movemark.size() == 3);
	press(game, { 5, 2 });
	CHECK(game.seat() == 2);
	press(game, { 8, 5 });
	press(game, { 7, 5 });
	CHECK(game.seat() == 1);

	press(game, { 3, 2 });
	press(game, { 4, 3 });
	CHECK(game.seat() == 2);
}

TEST_CASE("cornerhop: a hop goes over any piece, and on from there", "[cornerhop]")
{
	Game game(1);
	tap(game, Key::Num2);
	press(game, { 3, 1 });
	press(game, { 5, 1 }); // over 4, 1
	CHECK(game.seat() == 1);
	CHECK(game.cursor.look == Cursor::Look::Held);
	press(game, { 5, 2 }); // a step may not follow
	CHECK(game.seat() == 1);
	press(game, { 5, 1 });
	CHECK(game.seat() == 2);
	CHECK(game.cursor.look == Cursor::Look::Free);
	CHECK(game.red.size() == 10);
}

TEST_CASE("cornerhop: played by the computer until a corner is filled", "[cornerhop]")
{
	Game game(1);
	tap(game, Key::Num0);
	for (int i = 0; i < 60 * 1200 && game.screen() == Screen::Playing; ++i) { play(game, 1); }
	CHECK(game.screen() == Screen::Over);
}
