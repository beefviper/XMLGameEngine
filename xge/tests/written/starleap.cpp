// starleap.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What starleap.xml written out by windows-cpp must do.

#include "starleap.h"

#include <catch2/catch_test_macros.hpp>

using starleap::Game;
using starleap::Screen;
using starleap::Cursor;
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

	// The cursor of the one on turn, walked to a cell across the middle of the
	// star and then up or down, and the button.
	void press(Game& game, Cell cell)
	{
		while (game.cursor.cell.column < cell.column) { tap(game, Key::Right); }
		while (game.cursor.cell.column > cell.column) { tap(game, Key::Left); }
		while (game.cursor.cell.row < cell.row) { tap(game, Key::Down); }
		while (game.cursor.cell.row > cell.row) { tap(game, Key::Up); }
		tap(game, Key::Space);
		play(game, 1);
	}
}

TEST_CASE("starleap: each row of holes is half a hole further right", "[starleap]")
{
	const Map& map = starleap::holes;
	CHECK(map.middleOf({ 5, 6 }).x - map.middleOf({ 5, 5 }).x == map.tile.x / 2);
	CHECK(map.middleOf({ 5, 6 }).y - map.middleOf({ 5, 5 }).y == map.tile.y);
}

TEST_CASE("starleap: the cursor stays on the star, and goes on over what is not", "[starleap]")
{
	Game game(1);
	tap(game, Key::Num2);
	for (int i = 0; i < 20; ++i) { tap(game, Key::Up); }
	const Cell top = game.cursor.cell;
	CHECK(starleap::pointer_.has(top));
	tap(game, Key::Up);
	CHECK(game.cursor.cell == top);
	for (int i = 0; i < 20; ++i) { tap(game, Key::Left); }
	CHECK(starleap::pointer_.has(game.cursor.cell));
}

TEST_CASE("starleap: a marble steps to one of six holes, or leaps", "[starleap]")
{
	Game game(1);
	tap(game, Key::Num2);
	press(game, { 10, 4 });
	CHECK(game.cursor.look == Cursor::Look::Held);
	CHECK(game.movemark.size() == 2);
	press(game, { 10, 5 });
	CHECK(game.seat() == 2);
}

TEST_CASE("starleap: played by the computer until a point is filled", "[starleap]")
{
	Game game(1);
	tap(game, Key::Num0);
	for (int i = 0; i < 60 * 1800 && game.screen() == Screen::Playing; ++i) { play(game, 1); }
	CHECK(game.screen() == Screen::Over);
}
