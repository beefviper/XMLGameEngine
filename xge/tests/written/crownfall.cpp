// crownfall.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What crownfall.xml written out by windows-cpp must do.

#include "crownfall.h"

#include <catch2/catch_test_macros.hpp>

using crownfall::Game;
using crownfall::Screen;
using crownfall::Cursor;
using crownfall::Winner;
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

	// The cursor walked to a cell, and the button.
	void press(Game& game, Cell cell)
	{
		while (game.cursor.cell.column < cell.column) { tap(game, Key::D); }
		while (game.cursor.cell.column > cell.column) { tap(game, Key::A); }
		while (game.cursor.cell.row < cell.row) { tap(game, Key::S); }
		while (game.cursor.cell.row > cell.row) { tap(game, Key::W); }
		tap(game, Key::Space);
		play(game, 1);
	}
}

TEST_CASE("crownfall: a footman goes a row on, and nothing else can move yet", "[crownfall]")
{
	Game game(1);
	tap(game, Key::Num2);
	press(game, { 1, 6 }); // a tower, shut in
	CHECK(game.cursor.look == Cursor::Look::Free);
	press(game, { 4, 5 });
	CHECK(game.cursor.look == Cursor::Look::Held);
	CHECK(game.movemark.size() == 3);
	press(game, { 4, 4 });
	CHECK(game.seat() == 2);
	CHECK(game.lastmark.size() == 2);
}

TEST_CASE("crownfall: a piece takes the one it ends on", "[crownfall]")
{
	Game game(1);
	tap(game, Key::Num2);
	press(game, { 4, 5 });
	press(game, { 4, 4 });
	press(game, { 5, 2 });
	press(game, { 5, 3 });
	press(game, { 4, 4 });
	press(game, { 5, 3 });
	CHECK(game.silverfootmen.size() == 5);
	CHECK(game.goldfootmen.size() == 6);
	CHECK(game.seat() == 2);
}

TEST_CASE("crownfall: played by the computer to its end", "[crownfall]")
{
	Game game(1);
	tap(game, Key::Num0);
	for (int i = 0; i < 60 * 1200 && game.screen() == Screen::Playing; ++i) { play(game, 1); }
	REQUIRE(game.screen() == Screen::Over);
	CHECK((!game.silvercrown.empty() || game.winner.look == Winner::Look::Gold));
	CHECK((!game.goldcrown.empty() || game.winner.look == Winner::Look::Silver));
}
