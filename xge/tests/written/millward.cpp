// millward.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What millward.xml written out by windows-cpp must do.

#include "millward.h"

#include <catch2/catch_test_macros.hpp>

using millward::Game;
using millward::Board;
using millward::Cursor;
using millward::Piece;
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

	// The cursor on a point, and the button.
	void press(Game& game, Cell cell)
	{
		game.cursor.cell = cell;
		tap(game, Key::Space);
		play(game, 1);
	}

	// Red has a mill of the top line, and has still to take for it.
	void makeMill(Game& game)
	{
		tap(game, Key::Num2);
		press(game, { 1, 1 });
		press(game, { 3, 3 });
		press(game, { 7, 1 });
		press(game, { 11, 3 });
		press(game, { 13, 1 });
	}
}

TEST_CASE("millward: three along a line take a stone, and the turn waits for it", "[millward]")
{
	Game game(1);
	makeMill(game);
	CHECK(game.reds.supply == 6);
	CHECK(game.cursor.look == Cursor::Look::Taking);
	CHECK(game.cursor.look == Cursor::Look::Taking);
	CHECK(game.seat() == 1);
	press(game, { 7, 1 }); // its own
	press(game, { 5, 5 }); // nothing there
	CHECK(game.cursor.look == Cursor::Look::Taking);
	press(game, { 3, 3 });
	CHECK(game.cursor.look != Cursor::Look::Taking);
	CHECK(game.blue.size() == 1);
	CHECK(game.blues.lost == 1);
	CHECK(game.seat() == 2);
}

TEST_CASE("millward: a stone in a mill is spared while another is in none", "[millward]")
{
	Game game(1);
	makeMill(game);
	press(game, { 3, 3 });
	press(game, { 11, 7 });
	press(game, { 1, 13 });
	press(game, { 11, 11 }); // the right of the middle ring
	CHECK(game.cursor.look == Cursor::Look::Taking);
	press(game, { 7, 1 }); // in red's mill
	CHECK(game.cursor.look == Cursor::Look::Taking);
	press(game, { 1, 13 });
	CHECK(game.cursor.look != Cursor::Look::Taking);
	CHECK(game.red.size() == 3);
	CHECK(game.reds.lost == 1);
}

TEST_CASE("millward: three stones left go anywhere, more only along the lines", "[millward]")
{
	Board board;
	board.at({ 1, 1 }) = Piece::Red;
	board.at({ 7, 1 }) = Piece::Red;
	board.at({ 3, 3 }) = Piece::Red;
	CHECK(board.hops({ 1, 1 }).size() == 21);
	board.at({ 13, 13 }) = Piece::Red;
	REQUIRE(board.hops({ 1, 1 }).size() == 1);
	CHECK(board.hops({ 1, 1 })[0].to == Cell{ 1, 7 });
}

TEST_CASE("millward: the computer puts its stones, and plays on when they are out", "[millward]")
{
	Game game(1);
	tap(game, Key::Num0);
	play(game, 60 * 60);
	CHECK(game.reds.supply == 0);
	CHECK(game.blues.supply == 0);
	CHECK(game.red.size() + static_cast<std::size_t>(game.reds.lost) == 9);
	CHECK(game.blue.size() + static_cast<std::size_t>(game.blues.lost) == 9);
}
