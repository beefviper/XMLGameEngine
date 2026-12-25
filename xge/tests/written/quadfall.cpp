// quadfall.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What quadfall.xml written out by windows-cpp must do.

#include "quadfall.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>

using quadfall::Game;
using quadfall::Pebble;
using quadfall::Piece;
using quadfall::Screen;
using quadfall::board;
using quadfall::hold;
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

	// What is lying in a row of the board.
	int lyingIn(const Game& game, int row)
	{
		return static_cast<int>(std::count_if(game.pebbles.begin(), game.pebbles.end(), [row](const Pebble& pebble) { return !pebble.gone && pebble.cell.row == row; }));
	}

	// The one in the well.
	Piece& falling(Game& game)
	{
		for (Piece& piece : game.pieces)
		{
			if (piece.map == &board && !piece.gone) { return piece; }
		}
		throw std::runtime_error("nothing falls");
	}
}

TEST_CASE("quadfall: a piece comes in at the top, and the next one waits", "[quadfall]")
{
	Game game(1);
	tap(game, Key::Num1);
	play(game, 2);
	REQUIRE(game.screen() == Screen::Playing);
	CHECK(game.pieces.size() == 2);
	CHECK(falling(game).cell == Cell{ 5, 1 });
	CHECK(game.pieces.back().map != &board);
	CHECK(game.pieces.back().parts.size() == 4);
	CHECK(game.bag.held() == 5);
	CHECK(game.ghost.size() == 4);
}

TEST_CASE("quadfall: it falls a cell at a time", "[quadfall]")
{
	Game game(1);
	tap(game, Key::Num1);
	play(game, 2);
	const Pebble& pebble = falling(game).parts.front();
	const float from = pebble.position.y;
	play(game, 50);
	CHECK(pebble.position.y == from);
	play(game, 6);
	CHECK(pebble.position.y == from + 32);
	play(game, 54);
	CHECK(pebble.position.y == from + 64);
}

TEST_CASE("quadfall: a key held steps at once, and after a wait goes on", "[quadfall]")
{
	Game game(1);
	tap(game, Key::Num1);
	play(game, 2);
	game.key(Key::A, true);
	CHECK(falling(game).cell.column == 4);
	play(game, 10);
	CHECK(falling(game).cell.column == 4);
	play(game, 3);
	CHECK(falling(game).cell.column == 3);
	play(game, 5);
	CHECK(falling(game).cell.column == 2);
	game.key(Key::A, false);
	play(game, 20);
	CHECK(falling(game).cell.column == 2);
}

TEST_CASE("quadfall: four quarter turns are none", "[quadfall]")
{
	Game game(3);
	tap(game, Key::Num1);
	play(game, 2);
	Piece& piece = falling(game);
	const Cell first = piece.parts.front().cell;
	for (int i = 0; i < 4; ++i) { tap(game, Key::W); }
	CHECK(piece.quarter == 0);
	CHECK(piece.parts.front().cell == first);
	tap(game, Key::Q);
	CHECK(piece.quarter == 3);
	tap(game, Key::W);
	CHECK(piece.parts.front().cell == first);
}

TEST_CASE("quadfall: dropped, it lies where its shadow was, and the next comes", "[quadfall]")
{
	Game game(1);
	tap(game, Key::Num1);
	play(game, 2);
	std::vector<Cell> marks;
	for (const Thing& each : game.ghost) { marks.push_back(each.cell); }
	tap(game, Key::Space);
	REQUIRE(game.pebbles.size() == 4);
	for (const Pebble& pebble : game.pebbles) { CHECK(std::count(marks.begin(), marks.end(), pebble.cell) == 1); }
	CHECK(falling(game).cell == Cell{ 5, 1 });
	play(game, 1);
	CHECK(game.pieces.size() == 2);
}

TEST_CASE("quadfall: a full row goes, and what is above it comes down", "[quadfall]")
{
	Game game(1);
	tap(game, Key::Num1);
	play(game, 2);
	while (lyingIn(game, 18) == 0) { tap(game, Key::Space); }
	// the rest of the row, put there by hand, and one over it
	const auto lie = [&game](Cell cell) { putInCell(game.pebbles.emplace_back(), board, cell); };
	std::vector<Cell> above;
	for (const Pebble& pebble : game.pebbles) { if (pebble.cell.row < 18) { above.push_back(pebble.cell); } }
	for (int column = 1; column <= 12; ++column) { if (!inCell(game.pebbles, Cell{ column, 18 })) { lie({ column, 18 }); } }
	CHECK(lyingIn(game, 18) == 12);
	tap(game, Key::Space);
	CHECK(game.status.lines == 1);
	CHECK(game.status.score == 100);
	CHECK(lyingIn(game, 18) >= static_cast<int>(std::count_if(above.begin(), above.end(), [](Cell cell) { return cell.row == 17; })));
	CHECK(lyingIn(game, 18) < 12);
}

TEST_CASE("quadfall: a piece can be held, once until the next lands", "[quadfall]")
{
	Game game(1);
	tap(game, Key::Num1);
	play(game, 2);
	const Piece* first = &falling(game);
	tap(game, Key::C);
	CHECK(first->map == &hold);
	const Piece* second = &falling(game);
	CHECK(second != first);
	tap(game, Key::C);
	CHECK(&falling(game) == second);
	tap(game, Key::Space);
	tap(game, Key::C);
	CHECK(&falling(game) == first);
}

TEST_CASE("quadfall: a full well ends it", "[quadfall]")
{
	Game game(1);
	tap(game, Key::Num1);
	play(game, 2);
	for (int i = 0; i < 40 && game.screen() == Screen::Playing; ++i) { tap(game, Key::Space); play(game, 1); }
	CHECK(game.screen() == Screen::Over);
	tap(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
	CHECK(game.pebbles.empty());
	CHECK(game.pieces.empty());
}
