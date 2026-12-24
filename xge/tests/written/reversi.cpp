// reversi.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What reversi.xml written out by windows-cpp must do.

#include "reversi.h"

#include <catch2/catch_test_macros.hpp>

using reversi::Game;
using reversi::Screen;
using reversi::Winner;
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
	void put(Game& game, Cell cell)
	{
		while (game.cursor.cell.column < cell.column) { tap(game, Key::D); }
		while (game.cursor.cell.column > cell.column) { tap(game, Key::A); }
		while (game.cursor.cell.row < cell.row) { tap(game, Key::S); }
		while (game.cursor.cell.row > cell.row) { tap(game, Key::W); }
		tap(game, Key::Space);
	}
}

TEST_CASE("reversi: a disc turns over those it traps, and must trap some", "[reversi]")
{
	Game game(1);
	tap(game, Key::Num2);
	CHECK(game.putmark.size() == 4);
	put(game, { 1, 1 }); // traps none
	CHECK(game.seat() == 1);
	put(game, { 4, 3 });
	play(game, 1);
	CHECK(game.seat() == 2);
	CHECK(game.score.black == 4);
	CHECK(game.score.white == 1);
	CHECK(game.black.size() == 4);
	REQUIRE(game.lastmark.size() == 1);
	CHECK(game.lastmark.front().cell == Cell{ 4, 3 });
}

TEST_CASE("reversi: where a disc can go is shown only when asked", "[reversi]")
{
	Game game(1);
	tap(game, Key::M);
	tap(game, Key::Num2);
	play(game, 1);
	CHECK(game.putmark.empty());
}

TEST_CASE("reversi: played by the computer to the end, every cell counted", "[reversi]")
{
	Game game(1);
	tap(game, Key::Num0);
	for (int i = 0; i < 60 * 240 && game.screen() == Screen::Playing; ++i) { play(game, 1); }
	CHECK(game.screen() == Screen::Over);
	CHECK(game.score.black + game.score.white == static_cast<float>(game.black.size() + game.white.size()));
	const bool black = game.score.black > game.score.white;
	const bool white = game.score.white > game.score.black;
	CHECK((game.winner.look == Winner::Look::Black) == black);
	CHECK((game.winner.look == Winner::Look::White) == white);
}
