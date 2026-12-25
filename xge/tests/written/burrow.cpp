// burrow.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What burrow.xml written out by windows-cpp must do.

#include "burrow.h"

#include <catch2/catch_test_macros.hpp>

using burrow::Game;
using burrow::Screen;
using burrow::Bug;
using burrow::Stone;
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

	// In the middle of a tile, going nowhere.
	void put(Thing& thing, int column, int row)
	{
		thing.position = { (static_cast<float>(column) + 0.5f) * 32 - thing.size.x / 2, 64 + (static_cast<float>(row) + 0.5f) * 32 - thing.size.y / 2 };
		thing.velocity = {};
		thing.walk = {};
	}

	std::size_t soilLeft(Game& game)
	{
		const auto left = [](const auto& layer) { return static_cast<std::size_t>(std::count_if(layer.begin(), layer.end(), [](const Thing& lump) { return lump.visible; })); };
		return left(game.topsoil) + left(game.loam) + left(game.clay) + left(game.subsoil);
	}

	// Playing with the bugs away from everything, out of the soil.
	void begin(Game& game)
	{
		tap(game, Key::Num1);
		play(game, 1);
		for (Bug& bug : game.beetles) { bug.visible = false; }
		for (Bug& bug : game.grubs) { put(bug, 1, 0); }
	}

	void dig(Game& game, Key key, int frames)
	{
		game.key(key, true);
		play(game, frames);
		game.key(key, false);
	}
}

TEST_CASE("the mole digs the way its keys say, turned so, and stops as they are let go", "[burrow]")
{
	Game game;
	begin(game);
	for (Bug& bug : game.grubs) { bug.visible = false; }
	game.beetles[0].visible = true;
	put(game.beetles[0], 14, 0);
	put(game.mole, 7, 0);
	const std::size_t whole = soilLeft(game);

	dig(game, Key::S, 60);
	CHECK(game.mole.heading == 180);
	CHECK(soilLeft(game) < whole - 1);
	CHECK(game.status.score == 10 * static_cast<int>(whole - soilLeft(game)));

	const float stood = game.mole.position.y;
	play(game, 10);
	CHECK(game.mole.position.y == stood);
}

TEST_CASE("three puffs from the mole's nose clear a bug, and one alone wears off", "[burrow]")
{
	Game game;
	begin(game);
	put(game.mole, 7, 0);
	dig(game, Key::D, 2);
	Bug& bug = game.beetles[0];
	bug.visible = true;
	put(bug, 9, 0);

	tap(game, Key::Space);
	tap(game, Key::Space);
	play(game, 1);
	CHECK(game.puffs.size() == 1);
	play(game, 20);
	CHECK(bug.look == Bug::Look::Dazed);
	CHECK(bug.hits == 1);
	put(game.mole, 2, 0);
	play(game, 120);
	CHECK(bug.look == Bug::Look::Awake);
	CHECK(bug.hits == 0);

	put(game.mole, 7, 0);
	put(bug, 9, 0);
	for (int i = 0; i < 3; ++i)
	{
		tap(game, Key::Space);
		play(game, 20);
	}
	CHECK(!bug.visible);
	CHECK(game.status.score == 200);
}

TEST_CASE("soil is a wall to a bug only while it is awake", "[burrow]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 6 * 60);
	CHECK(game.beetles[0].look == Bug::Look::Awake);
	CHECK(game.beetles[0].position.y == 166); // along its pocket still

	play(game, 100);
	CHECK(game.beetles[0].look == Bug::Look::Eyes);
	CHECK(game.beetles[0].position.y != 166);
}

TEST_CASE("a stone dug out from under rocks, falls, crushes a bug and breaks", "[burrow]")
{
	Game game;
	begin(game);
	Stone& stone = game.stones[0]; // at 3, 2
	Bug& bug = game.beetles[0];
	for (Thing& lump : game.topsoil)
	{
		if (lump.position.x == 96 && lump.position.y >= 160) { lump.visible = false; }
	}
	bug.visible = true;
	put(bug, 3, 4);
	bug.look = Bug::Look::Dazed;
	put(game.mole, 3, 3);
	play(game, 2);
	CHECK(stone.look == Stone::Look::Rocking);
	put(game.mole, 7, 0);
	const int score = game.status.score;

	play(game, 120);
	CHECK(!stone.visible);
	CHECK(!bug.visible);
	CHECK(game.status.score == score + 1000);
}

TEST_CASE("caught, the soil stays dug; with every bug gone the garden is whole again", "[burrow]")
{
	Game game;
	begin(game);
	dig(game, Key::S, 10);
	const std::size_t left = soilLeft(game);
	game.beetles[0].visible = true;
	game.beetles[0].position = game.mole.position;
	play(game, 2);
	CHECK(game.screen() == Screen::Caught);
	play(game, 100);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.status.lives == 2);
	CHECK(soilLeft(game) == left);
	CHECK(game.beetles[0].position.y == 166);

	for (Bug& bug : game.beetles) { bug.visible = false; }
	for (Bug& bug : game.grubs) { bug.visible = false; }
	play(game, 1);
	CHECK(game.screen() == Screen::Cleared);
	play(game, 130);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.status.garden == 2);
	CHECK(soilLeft(game) == 177);
}
