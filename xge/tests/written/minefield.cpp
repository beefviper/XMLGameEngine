// minefield.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What minefield.xml written out by windows-cpp must do.

#include "minefield.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <set>

using minefield::Game;
using minefield::Message;
using minefield::Screen;
using minefield::Square;
using Button = sf::Mouse::Button;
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

	Square& square(Game& game, int column, int row)
	{
		return *std::ranges::find_if(game.squares, [&](const Square& each) { return each.cell == Cell{ column, row }; });
	}

	void start(Game& game)
	{
		tap(game, Key::Num1);
		play(game, 1);
	}

	// puts the mines where the test wants them
	void lay(Game& game, const std::vector<Cell>& cells)
	{
		game.status.laid = 1;
		for (const Cell cell : cells) { game.mine.emplace_back().cell = cell; }
	}

	void click(Game& game, Button button)
	{
		game.click(button, true);
		game.click(button, false);
	}

	void over(Game& game, float column, float row)
	{
		game.mouse({ 24 + 48 * (column - 0.5f), 104 + 48 * (row - 0.5f) });
	}

	auto opened(const Game& game)
	{
		return std::ranges::count_if(game.squares, [](const Square& each) { return each.open == 1; });
	}
}

TEST_CASE("minefield: the first square opened never holds a mine")
{
	for (int i = 0; i < 40; ++i)
	{
		Game game;
		REQUIRE(game.screen() == Screen::Title);
		start(game);
		REQUIRE(game.squares.size() == 81);
		REQUIRE(game.cursor.cell == Cell{ 5, 5 });
		tap(game, Key::Space);
		play(game, 1);
		std::set<std::pair<int, int>> cells;
		for (const Thing& each : game.mine) { cells.emplace(each.cell.column, each.cell.row); }
		REQUIRE(cells.size() == 10);
		REQUIRE(game.guard.empty());
		REQUIRE(square(game, 5, 5).mine == 0);
		REQUIRE(square(game, 5, 5).open == 1);
	}
}

TEST_CASE("minefield: a square with no mine about it opens those about it")
{
	Game game;
	start(game);
	lay(game, { { 4, 1 }, { 4, 2 }, { 4, 3 }, { 3, 3 }, { 2, 3 }, { 1, 3 }, { 9, 9 } });
	over(game, 1, 1);
	CHECK(game.cursor.cell == Cell{ 1, 1 });
	click(game, Button::Left);
	CHECK(opened(game) == 6);
	CHECK(game.status.opened == 6);
	CHECK(square(game, 1, 1).look == Square::Look::N0);
	CHECK(square(game, 2, 1).look == Square::Look::N0);
	CHECK(square(game, 3, 1).look == Square::Look::N2);
	CHECK(square(game, 2, 2).look == Square::Look::N3);
	CHECK(square(game, 3, 2).look == Square::Look::N5);
	CHECK(square(game, 3, 2).text == "5");

	// a flag goes on and off, and a square under one does not open
	over(game, 4, 1);
	click(game, Button::Right);
	CHECK(square(game, 4, 1).look == Square::Look::Flag);
	CHECK(game.status.flags == 1);
	click(game, Button::Left);
	play(game, 1);
	CHECK(square(game, 4, 1).look == Square::Look::Flag);
	CHECK(game.screen() == Screen::Playing);
	tap(game, Key::F);
	CHECK(square(game, 4, 1).look == Square::Look::Closed);
	CHECK(square(game, 4, 1).text.empty());
	CHECK(game.status.flags == 0);

	// the keys walk, and not over the edge
	tap(game, Key::W);
	tap(game, Key::D);
	tap(game, Key::Down);
	tap(game, Key::A);
	CHECK(game.cursor.cell == Cell{ 4, 2 });

	// a mine opened ends the game and shows the others
	tap(game, Key::Space);
	play(game, 1);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.message.look == Message::Look::Lost);
	CHECK(square(game, 4, 2).look == Square::Look::Boom);
	CHECK(square(game, 9, 9).look == Square::Look::Mine);
	CHECK(square(game, 9, 1).look == Square::Look::Closed);
	tap(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
}

TEST_CASE("minefield: all but the mines opened is won")
{
	Game game;
	start(game);
	std::vector<Cell> cells{ { 2, 1 } };
	for (int row = 1; row <= 9; ++row) { cells.push_back({ 1, row }); }
	lay(game, cells);
	over(game, 9, 9);
	click(game, Button::Left);
	play(game, 1);
	CHECK(game.status.opened == 71);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.message.look == Message::Look::Won);
}
