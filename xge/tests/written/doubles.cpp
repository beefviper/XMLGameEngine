// doubles.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What doubles.xml written out by windows-cpp must do.

#include "doubles.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using doubles::Game;
using doubles::Screen;
using doubles::Tile;
using Key = sf::Keyboard::Key;
using Catch::Matchers::WithinAbs;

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

	using Rows = std::vector<std::vector<float>>;

	Rows laid(const Game& game)
	{
		Rows rows(4, std::vector<float>(4, 0.0f));
		for (const Tile& tile : game.tiles) { rows.at(static_cast<std::size_t>(tile.cell.row - 1)).at(static_cast<std::size_t>(tile.cell.column - 1)) = tile.value; }
		return rows;
	}

	// Those numbers and no others.
	void lay(Game& game, const Rows& rows)
	{
		for (Tile& tile : game.tiles) { tile.gone = true; }
		Cell cell{ 0, 0 };
		for (const std::vector<float>& row : rows)
		{
			++cell.row;
			cell.column = 0;
			for (const float value : row)
			{
				++cell.column;
				if (value == 0) { continue; }
				Tile& tile = game.tiles.emplace_back();
				tile.value = value;
				putInCell(tile, doubles::board, cell);
			}
		}
		game.tiles.remove_if([](const Tile& tile) { return tile.gone; });
	}

	void begin(Game& game)
	{
		tap(game, Key::Num1);
		play(game, 1);
		REQUIRE(game.tiles.size() == 2);
	}
}

TEST_CASE("the written doubles: all slide, and two that are equal add up once a slide", "[written]")
{
	Game game(7);
	begin(game);
	for (const Tile& tile : game.tiles) { CHECK((tile.value == 2 || tile.value == 4)); }
	const Rows before{ { 2, 2, 2, 2 }, { 4, 0, 2, 2 }, { 0, 8, 0, 4 }, { 0, 0, 0, 0 } };
	lay(game, before);
	tap(game, Key::A);
	play(game, 1);
	const Rows after = laid(game);
	CHECK(after[0][0] == 4);
	CHECK(after[0][1] == 4);
	CHECK(after[1][0] == 4);
	CHECK(after[1][1] == 4);
	CHECK(after[2][0] == 8);
	CHECK(after[2][1] == 4);
	CHECK(game.tiles.size() == 7); // and a new one
	CHECK(game.status.score == 12);

	// in the middle of its square
	for (const Tile& tile : game.tiles)
	{
		CHECK_THAT(tile.position.x + tile.size.x / 2, WithinAbs(40 + 100 * (static_cast<float>(tile.cell.column) - 0.5f), 0.01));
		CHECK(tile.text == std::to_string(static_cast<int>(tile.value)));
	}

	tap(game, Key::U);
	play(game, 1);
	CHECK(laid(game) == before);
	CHECK(game.status.score == 0);
}

TEST_CASE("the written doubles: a key that moves nothing brings no number", "[written]")
{
	Game game(7);
	begin(game);
	lay(game, { { 2, 4, 0, 0 }, { 8, 0, 0, 0 }, { 0, 0, 0, 0 }, { 0, 0, 0, 0 } });
	tap(game, Key::Left);
	play(game, 1);
	CHECK(game.tiles.size() == 3);
}

TEST_CASE("the written doubles: no move left is the end, and 2048 is won", "[written]")
{
	Game game(7);
	begin(game);
	lay(game, { { 0, 512, 1024, 512 }, { 4, 8, 16, 32 }, { 8, 16, 32, 64 }, { 16, 32, 64, 128 } });
	tap(game, Key::A);
	play(game, 1);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.message.look == doubles::Message::Look::Lost);

	tap(game, Key::Space);
	begin(game);
	lay(game, { { 1024, 1024, 0, 0 }, { 0, 0, 0, 0 }, { 0, 0, 0, 0 }, { 0, 0, 0, 0 } });
	tap(game, Key::D);
	play(game, 1);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.message.look == doubles::Message::Look::Won);
	CHECK(game.status.score == 2048);
}
