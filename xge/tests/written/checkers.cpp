// checkers.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What checkers.xml written out by windows-cpp must do.

#include "checkers.h"

#include <catch2/catch_test_macros.hpp>

using checkers::Game;
using checkers::Screen;
using checkers::Red;
using checkers::Cursor;
using checkers::Winner;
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

	// The cursor of the one on turn, walked over the dark cells to one, and the button.
	void press(Game& game, Cell cell)
	{
		while (game.cursor.cell.row < cell.row) { tap(game, Key::S); }
		while (game.cursor.cell.row > cell.row) { tap(game, Key::W); }
		while (game.cursor.cell.column < cell.column) { tap(game, Key::D); }
		while (game.cursor.cell.column > cell.column) { tap(game, Key::A); }
		tap(game, Key::Space);
		play(game, 1);
	}

	template <typename Pieces>
	bool stands(const Pieces& pieces, Cell cell)
	{
		return std::ranges::any_of(pieces, [&](const Thing& piece) { return piece.cell == cell; });
	}
}

TEST_CASE("checkers: a man is picked up, shown where it can go, and put down", "[checkers]")
{
	Game game(1);
	tap(game, Key::Num2);
	press(game, { 1, 6 });
	CHECK(game.cursor.look == Cursor::Look::Held);
	CHECK(game.heldmark.size() == 1);
	CHECK(game.movemark.size() == 1);
	press(game, { 3, 4 }); // two rows on: it may not
	CHECK(game.seat() == 1);
	press(game, { 2, 5 });
	CHECK(game.cursor.look == Cursor::Look::Free);
	CHECK(game.seat() == 2);
	CHECK(stands(game.red, { 2, 5 }));
	CHECK_FALSE(stands(game.red, { 1, 6 }));
	CHECK(game.lastmark.size() == 2);
}

TEST_CASE("checkers: one that can jump must, and takes what it jumps over", "[checkers]")
{
	Game game(1);
	tap(game, Key::Num2);
	press(game, { 3, 6 });
	press(game, { 4, 5 });
	press(game, { 6, 3 });
	press(game, { 5, 4 });
	press(game, { 1, 6 }); // another could jump
	CHECK(game.cursor.look == Cursor::Look::Free);
	press(game, { 4, 5 });
	press(game, { 6, 3 });
	CHECK(game.white.size() == 11);
	CHECK(game.seat() == 2);
	CHECK(stands(game.red, { 6, 3 }));
}

TEST_CASE("checkers: the only piece that can move is taken up by itself, when asked", "[checkers]")
{
	Game game(1);
	tap(game, Key::W); // round to the last of the title's lines
	tap(game, Key::Space);
	tap(game, Key::Num2);
	press(game, { 3, 6 });
	press(game, { 4, 5 });
	press(game, { 6, 3 });
	press(game, { 5, 4 });
	play(game, 1);
	CHECK(game.cursor.look == Cursor::Look::Held);
	REQUIRE(game.heldmark.size() == 1);
	CHECK(game.heldmark.front().cell == Cell{ 4, 5 });
}

TEST_CASE("checkers: put back where it was, and another of its own taken up instead", "[checkers]")
{
	Game game(1);
	tap(game, Key::Num2);
	press(game, { 1, 6 });
	tap(game, Key::X);
	CHECK(game.cursor.look == Cursor::Look::Free);
	press(game, { 1, 6 });
	press(game, { 3, 6 });
	CHECK(game.heldmark.front().cell == Cell{ 3, 6 });
	CHECK(game.seat() == 1);
}

TEST_CASE("checkers: played by the computer to its end", "[checkers]")
{
	Game game(1);
	tap(game, Key::Num0);
	bool kings = false;
	for (int i = 0; i < 60 * 1200 && game.screen() == Screen::Playing; ++i)
	{
		play(game, 1);
		kings = kings || std::ranges::any_of(game.red, [](const Red& piece) { return piece.look == Red::Look::King; });
	}
	REQUIRE(game.screen() == Screen::Over);
	CHECK(kings);
	CHECK(game.red.size() + game.white.size() < 24);
}
