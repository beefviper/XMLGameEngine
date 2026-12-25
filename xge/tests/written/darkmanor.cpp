// darkmanor.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What darkmanor.xml written out by windows-cpp must do.

#include "darkmanor.h"

#include <catch2/catch_test_macros.hpp>

using darkmanor::Game;
using darkmanor::Screen;
using darkmanor::Player;
using darkmanor::Message;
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

	// Its middle on the middle of a tile, going nowhere.
	void put(Thing& thing, int column, int row)
	{
		thing.position = { (static_cast<float>(column) + 0.5f) * 40 - thing.size.x / 2, 40 + (static_cast<float>(row) + 0.5f) * 40 - thing.size.y / 2 };
		thing.velocity = {};
		thing.walk = {};
	}

	// What haunts a floor put out of the way.
	template <typename... Creature>
	void quiet(Creature&... creatures)
	{
		(put(creatures, 0, 0), ...);
		((creatures.timer = 1000), ...);
	}

	// A step that way, for what stands still touches nothing.
	void step(Game& game, Key key, int frames = 3)
	{
		game.key(key, true);
		play(game, frames);
		game.key(key, false);
	}

	int seen(const Game& game)
	{
		return static_cast<int>(std::count_if(game.floor1Walls.begin(), game.floor1Walls.end(), [](const Thing& wall) { return wall.lit; }));
	}
}

TEST_CASE("only what the candle lights is seen, a match further than before", "[darkmanor]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 1);
	quiet(game.floor1Rat);
	const int near = seen(game);
	CHECK(near > 0);
	CHECK(near < 8);
	CHECK(!game.floor1Rat.lit);

	tap(game, Key::Space);
	play(game, 1);
	CHECK(game.player.matches == 1);
	CHECK(game.player.light > 200);
	CHECK(seen(game) > near);
	play(game, 6 * 60);
	CHECK(game.player.light == 40);
	CHECK(seen(game) == near);
}

TEST_CASE("the key stays seen once found, is carried upstairs and opens the door", "[darkmanor]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 1);
	quiet(game.floor1Rat);
	CHECK(!game.key_.lit);

	put(game.player, 5, 5);
	step(game, Key::D);
	CHECK(game.key_.lit);
	CHECK(game.key_.dark == Dark::No);

	put(game.player, 18, 1);
	step(game, Key::S);
	CHECK(game.key_.here);
	CHECK(game.floor2Walls[0].here);
	CHECK(!game.floor1Walls[0].here);

	quiet(game.floor2Rat, game.floor2Moth);
	put(game.player, 13, 5);
	play(game, 1);
	CHECK(game.floor2Door.visible);
	step(game, Key::A, 20);
	CHECK(!game.floor2Door.visible);
	put(game.player, 9, 4);
	step(game, Key::D);
	CHECK(game.player.parts == 1);
	CHECK(!game.piece1.visible);
}

TEST_CASE("a creature that catches the candle takes a life and starts again", "[darkmanor]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 60);
	const sf::Vector2f start{ 15 * 40 + 8, 11 * 40 + 12 };
	CHECK(game.floor1Rat.velocity != sf::Vector2f{});
	game.floor1Rat.position = game.player.position + sf::Vector2f{ 5, 0 };
	play(game, 1);
	CHECK(game.player.lives == 8);
	CHECK(game.player.look == Player::Look::Scared);
	CHECK(std::abs(game.floor1Rat.position.x - start.x) < 2);
	CHECK(std::abs(game.floor1Rat.position.y - start.y) < 2);

	game.player.lives = 1;
	game.floor1Rat.position = game.player.position + sf::Vector2f{ 5, 0 };
	play(game, 2);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.message.look == Message::Look::Lost);
}

TEST_CASE("the whole locket back at the door wins, and a new game is dark again", "[darkmanor]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 1);
	quiet(game.floor1Rat);
	put(game.player, 5, 5);
	play(game, 2);
	game.player.parts = 3;
	play(game, 1);
	CHECK(game.screen() == Screen::Playing);
	put(game.player, 1, 11);
	play(game, 2);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.message.look == Message::Look::Won);

	tap(game, Key::Space);
	tap(game, Key::Num1);
	play(game, 1);
	CHECK(game.player.parts == 0);
	CHECK(!game.key_.lit);
}
