// crosswise.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What crosswise.xml written out by windows-cpp must do.

#include "crosswise.h"

#include <catch2/catch_test_macros.hpp>

using crosswise::Game;
using crosswise::Board;
using crosswise::Screen;
using crosswise::Winner;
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

	// The cursor on a cell, and the button.
	void press(Game& game, Cell cell)
	{
		game.cursor.cell = cell;
		tap(game, Key::Space);
		play(game, 1);
	}
}

TEST_CASE("crosswise: red's stones from the top to the bottom win, blue's do not", "[crosswise]")
{
	Game game(1);
	tap(game, Key::Num2);
	for (int row = 1; row <= 10; ++row)
	{
		press(game, { 5, row });
		press(game, { 6, row }); // blue's own from top to bottom, which is no chain of its
	}
	CHECK(game.screen() == Screen::Playing);
	press(game, { 4, 11 }); // beside the tenth: a row lies half a cell further right than the one above
	CHECK(game.winner.look == Winner::Look::Red);
	CHECK(game.screen() == Screen::Over);
}

TEST_CASE("crosswise: a stone goes in no cell that has one", "[crosswise]")
{
	Game game(1);
	tap(game, Key::Num2);
	press(game, { 6, 6 });
	press(game, { 6, 6 });
	CHECK(game.seat() == 2);
	CHECK(game.red.size() == 1);
	CHECK(game.blue.empty());
}

TEST_CASE("crosswise: a chain that is one stone short is made", "[crosswise]")
{
	Board board;
	for (int column = 1; column <= 10; ++column) { board.at({ column, 6 }) = 2; }
	CHECK_FALSE(board.hasChain(2));
	const crosswise::Choices choices = crosswise::choose(board, 2, crosswise::blueSkill);
	for (const Cell cell : choices.best)
	{
		Board after = board;
		after.put(2, cell);
		CHECK(after.hasChain(2));
	}
	CHECK(choices.best.size() == 2); // straight on, or the cell beside it in the row above
}

TEST_CASE("crosswise: one of the computers wins", "[crosswise]")
{
	Game game(1);
	tap(game, Key::Num0);
	for (int i = 0; i < 300 && game.screen() == Screen::Playing; ++i) { play(game, 60); }
	CHECK(game.screen() == Screen::Over);
}
