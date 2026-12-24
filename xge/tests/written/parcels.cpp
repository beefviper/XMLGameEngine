// parcels.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What parcels.xml written out by windows-cpp must do.

#include "parcels.h"

#include <catch2/catch_test_macros.hpp>

#include <cmath>
#include <vector>

using parcels::Count;
using parcels::Game;
using parcels::Screen;
using parcels::Sound;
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

	// each held for a frame
	void walk(Game& game, const std::vector<Key>& keys)
	{
		for (const Key key : keys)
		{
			game.key(key, true);
			play(game, 1);
			game.key(key, false);
		}
	}
}

TEST_CASE("parcels: a push, a step taken back, and the next floor")
{
	Game game;
	play(game, 1);

	// what follows a step is done only if it was made
	game.heard.clear();
	walk(game, { Key::Left, Key::Left });
	CHECK(game.tally.steps == 1);
	CHECK(game.heard == std::vector<Sound>{ Sound::Roll });

	// the fifth step of the first floor is late already
	walk(game, { Key::Right, Key::Up, Key::Down });
	CHECK(game.count.look == Count::Look::Calm);
	walk(game, { Key::Up });
	play(game, 1);
	CHECK(game.count.look == Count::Look::Hurry);

	// taken back: the steps, not where the lamp has swung to
	const float swung = game.lamp.position.x;
	walk(game, { Key::Z, Key::Z, Key::Z, Key::Z, Key::Z });
	CHECK(game.tally.steps == 0);
	CHECK(std::abs(game.lamp.position.x - (swung + 10)) < 0.01f);

	// two pushes end the floor; nothing is taken back into it
	walk(game, { Key::Right, Key::Right });
	CHECK(game.parcels.size() == 2);
	CHECK(game.tally.steps == 0);
	CHECK(game.tally.pushes == 2);
	CHECK(std::abs(game.lamp.position.x - 100) < 0.01f);
	walk(game, { Key::Z });
	CHECK(game.parcels.size() == 2);

	// one against the floor's end stays
	walk(game, { Key::Up });
	CHECK(game.cart.cell.row == 2);
	CHECK(game.tally.steps == 0);

	for (int i = 0; i < 6; ++i) { walk(game, { Key::Left, Key::Right }); }
	CHECK(game.screen() == Screen::Working);
	walk(game, { Key::Left });
	play(game, 1);
	CHECK(game.screen() == Screen::Done);
	tap(game, Key::Space);
	play(game, 1);
	CHECK(game.screen() == Screen::Working);
	CHECK(game.parcels.size() == 1);
	CHECK(game.count.look == Count::Look::Calm);
}
