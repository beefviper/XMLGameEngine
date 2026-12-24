// beaddrop.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What beaddrop.xml written out by windows-cpp must do.

#include "beaddrop.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>

using beaddrop::Bead;
using beaddrop::Game;
using beaddrop::Piece;
using beaddrop::Screen;
using beaddrop::board;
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

	Piece& falling(Game& game)
	{
		for (Piece& piece : game.pieces)
		{
			if (piece.map == &board && !piece.gone) { return piece; }
		}
		throw std::runtime_error("nothing falls");
	}

	// Beads of one colour down a column, from that row to the floor.
	void lie(Game& game, int column, int row, Bead::Look look)
	{
		Bead& bead = game.beads.emplace_back();
		bead.look = look;
		putInCell(bead, board, { column, row });
	}

	void begin(Game& game)
	{
		tap(game, Key::Num1);
		play(game, 2);
	}
}

TEST_CASE("beaddrop: a rod of three comes down, and the next waits on its peg", "[beaddrop]")
{
	Game game(1);
	begin(game);
	CHECK(game.pieces.size() == 2);
	CHECK(falling(game).cell == Cell{ 4, 1 });
	CHECK(falling(game).parts.size() == 3);
	CHECK(game.pieces.back().map != &board);
	play(game, 46);
	CHECK(falling(game).cell == Cell{ 4, 2 });
}

TEST_CASE("beaddrop: a key turns the beads round in it", "[beaddrop]")
{
	Game game(1);
	begin(game);
	Piece& piece = falling(game);
	std::vector<Bead::Look> before;
	for (const Bead& bead : piece.parts) { before.push_back(bead.look); }
	const auto lookIn = [&piece](int row) { return inCell(piece.parts, Cell{ 4, row })->look; };
	tap(game, Key::W);
	CHECK(lookIn(2) == before[0]);
	CHECK(lookIn(3) == before[1]);
	CHECK(lookIn(1) == before[2]);
	tap(game, Key::Q);
	CHECK(lookIn(1) == before[0]);
}

TEST_CASE("beaddrop: three alike in a line go, however they lie", "[beaddrop]")
{
	const int way = GENERATE(0, 1, 2);
	Game game(1);
	begin(game);
	for (int i = 0; i < 3; ++i) { lie(game, 1 + (way == 1 ? 0 : i), 12 - (way == 0 ? 0 : i), Bead::Look::White); }
	game.key(Key::S, true);
	for (int i = 0; i < 90 && game.status.lines == 0; ++i) { play(game, 1); }
	CHECK(game.status.lines >= 1);
	CHECK(game.status.score >= 25);
	CHECK(inCell(game.beads, Cell{ 1, 12 }) == nullptr);
}

TEST_CASE("beaddrop: what falls into line goes too, for more", "[beaddrop]")
{
	Game game(1);
	begin(game);
	// three white in a pile, under a gold one that comes down beside two more
	for (int row = 10; row <= 12; ++row) { lie(game, 1, row, Bead::Look::White); }
	lie(game, 1, 9, Bead::Look::Gold);
	lie(game, 2, 12, Bead::Look::Gold);
	lie(game, 3, 12, Bead::Look::Gold);
	tap(game, Key::D);
	tap(game, Key::D);
	tap(game, Key::D);
	game.key(Key::S, true);
	for (int i = 0; i < 90 && game.status.lines == 0; ++i) { play(game, 1); }
	CHECK(game.status.lines >= 2);
	CHECK(game.status.score >= 75);
	CHECK(inCell(game.beads, Cell{ 1, 12 }) == nullptr);
	CHECK(inCell(game.beads, Cell{ 2, 12 }) == nullptr);
}

TEST_CASE("beaddrop: every eight matches are a level, and faster", "[beaddrop]")
{
	Game game(1);
	begin(game);
	game.status.lines = 8;
	play(game, 1);
	CHECK(game.status.level == 2);
	CHECK(game.status.next == 16);
	CHECK(std::abs(game.status.gravity - 0.6f) < 0.001f);
}

TEST_CASE("beaddrop: a full tray ends it", "[beaddrop]")
{
	Game game(1);
	begin(game);
	for (int row = 4; row <= 12; ++row) { lie(game, 4, row, row % 2 == 0 ? Bead::Look::White : Bead::Look::Gold); }
	play(game, 60);
	CHECK(game.screen() == Screen::Over);
	tap(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
	CHECK(game.beads.empty());
}
