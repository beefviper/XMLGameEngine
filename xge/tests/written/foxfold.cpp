// foxfold.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What foxfold.xml written out by windows-cpp must do.

#include "foxfold.h"

#include <catch2/catch_test_macros.hpp>

using foxfold::Game;
using foxfold::Screen;
using foxfold::Cursor;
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

	// The cursor walked from point to point to a cell, and the button.
	void press(Game& game, Cell cell)
	{
		while (game.cursor.cell.row > 5 && game.cursor.cell.row > cell.row) { tap(game, Key::W); }
		while (game.cursor.cell.row < 5) { tap(game, Key::S); }
		while (game.cursor.cell.column < cell.column) { tap(game, Key::D); }
		while (game.cursor.cell.column > cell.column) { tap(game, Key::A); }
		while (game.cursor.cell.row > cell.row) { tap(game, Key::W); }
		while (game.cursor.cell.row < cell.row) { tap(game, Key::S); }
		tap(game, Key::Space);
		play(game, 1);
	}
}

TEST_CASE("foxfold: a piece goes along the lines drawn from its point", "[foxfold]")
{
	Game game(1);
	tap(game, Key::Num2);
	press(game, { 1, 5 });
	CHECK(game.cursor.look == Cursor::Look::Held);
	CHECK(game.movemark.size() == 2); // down, and down the slant
	press(game, { 1, 7 });
	CHECK(game.seat() == 2);
	press(game, { 7, 9 });
	press(game, { 5, 7 }); // no line goes there
	CHECK(game.seat() == 2);
	press(game, { 5, 9 });
	CHECK(game.seat() == 1);
	CHECK(game.hen.size() == 13);
}

TEST_CASE("foxfold: the fox jumps a hen and takes it, and the hens left are counted", "[foxfold]")
{
	Game game(1);
	tap(game, Key::Num2);
	press(game, { 7, 5 });
	press(game, { 7, 7 }); // beside the fox, and nothing behind it
	press(game, { 7, 9 });
	press(game, { 7, 5 });
	CHECK(game.hen.size() == 12);
	CHECK(game.hens.left == 12);
}

TEST_CASE("foxfold: played by the computer, each side its own way", "[foxfold]")
{
	Game game(1);
	tap(game, Key::Num0);
	for (int i = 0; i < 60 * 240 && game.screen() == Screen::Playing; ++i) { play(game, 1); }
	CHECK(game.hen.size() < 13);
	CHECK(game.hens.left == static_cast<float>(game.hen.size()));
	CHECK((game.screen() == Screen::Playing) == (game.hen.size() > 6));
}
