// fourinarow.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What fourinarow.xml written out by windows-cpp must do.

#include "fourinarow.h"

#include <catch2/catch_test_macros.hpp>

using fourinarow::Game;
using fourinarow::Screen;
using fourinarow::Winner;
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

	// The disc over a column, let go.
	void drop(Game& game, int column)
	{
		while (game.cursor.cell.column < column) { tap(game, Key::D); }
		while (game.cursor.cell.column > column) { tap(game, Key::A); }
		tap(game, Key::Space);
		play(game, 1);
	}
}

TEST_CASE("fourinarow: a disc falls on what is in its column, and is marked", "[fourinarow]")
{
	Game game(1);
	tap(game, Key::Num2);
	drop(game, 4);
	drop(game, 4);
	CHECK(game.red.front().cell == Cell{ 4, 6 });
	CHECK(game.yellow.front().cell == Cell{ 4, 5 });
	REQUIRE(game.lastmark.size() == 1);
	CHECK(game.lastmark.front().cell == Cell{ 4, 5 });
	for (int i = 0; i < 4; ++i) { drop(game, 4); }
	CHECK(game.red.size() + game.yellow.size() == 6);
	drop(game, 4); // full
	CHECK(game.red.size() + game.yellow.size() == 6);
	CHECK(game.seat() == 1);
}

TEST_CASE("fourinarow: four on a slant win", "[fourinarow]")
{
	Game game(1);
	tap(game, Key::Num2);
	for (const int column : { 1, 2, 2, 3, 3, 4, 3, 4, 4, 6 }) { drop(game, column); }
	CHECK(game.screen() == Screen::Playing);
	drop(game, 4);
	play(game, 1);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.winner.look == Winner::Look::Red);
}

TEST_CASE("fourinarow: the computer stops three in a row", "[fourinarow]")
{
	Game game(1);
	tap(game, Key::Num1);
	for (int column = 4; game.seat() == 1; ++column) { drop(game, column); }
	play(game, 240);
	REQUIRE(game.seat() == 1);
	CHECK(game.yellow.size() == 1);
	const Cell cell = game.cursor.cell;
	tap(game, Key::Space);
	play(game, 1);
	CHECK(game.seat() == 2);
	tap(game, Key::A);
	CHECK(game.cursor.cell == cell); // not a person's to move now
}
