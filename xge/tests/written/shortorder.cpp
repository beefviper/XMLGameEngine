// shortorder.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What shortorder.xml written out by windows-cpp must do.

#include "shortorder.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <limits>

using shortorder::Game;
using shortorder::Screen;
using shortorder::Mouse;
using shortorder::Slice;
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

	void put(Thing& thing, sf::Vector2f place)
	{
		thing.position = place;
		thing.velocity = {};
		thing.walk = {};
	}

	// Playing, the mice where they started and going nowhere.
	void begin(Game& game)
	{
		tap(game, Key::Num1);
		play(game, 5);
		for (Mouse& mouse : game.mice)
		{
			mouse.timer = std::numeric_limits<float>::infinity();
			put(mouse, { 0, 32 });
		}
	}

	// The cook walks the layer from end to end.
	void walkOver(Game& game, const Slice& first)
	{
		put(game.cook, first.position - sf::Vector2f{ 0, 24 });
		game.key(Key::D, true);
		for (int i = 0; i < 120 && first.look != Slice::Look::Tipping; ++i) { play(game, 1); }
		game.key(Key::D, false);
	}
}

TEST_CASE("A layer walked from end to end drops a shelf", "[shortorder]")
{
	Game game;
	begin(game);
	const float shelf = game.tops[0].position.y;
	walkOver(game, game.tops[0]);
	CHECK(game.status.score == 100);
	for (std::size_t i = 0; i < 4; ++i) { CHECK(game.tops[i].look == Slice::Look::Tipping); }
	CHECK(game.tops[4].look == Slice::Look::Up);
	play(game, 12);
	CHECK(game.tops[3].leap.has_value());
	play(game, 30);
	CHECK_THAT(game.tops[0].position.y, WithinAbs(shelf + 64, 0.01));
	CHECK(game.tops[0].look == Slice::Look::Up);
}

TEST_CASE("A mouse on a layer rides it down, and it goes a shelf further", "[shortorder]")
{
	Game game;
	begin(game);
	const float shelf = game.tops[0].position.y;
	Mouse& mouse = game.mice[0];
	put(mouse, game.tops[1].position - sf::Vector2f{ 0, 24 });
	mouse.look = Mouse::Look::Dazed;
	mouse.dazedTimer = 60;
	walkOver(game, game.tops[0]);
	play(game, 3);
	CHECK(mouse.look == Mouse::Look::Riding);
	CHECK_FALSE(mouse.touchable);
	CHECK(game.tops[0].riders == 1);
	play(game, 36);
	CHECK(mouse.look == Mouse::Look::Away);
	CHECK(game.status.score >= 1100);
	play(game, 60);
	CHECK(game.tops[0].position.y > shelf + 64);
	play(game, 240);
	CHECK(mouse.look == Mouse::Look::Run);
	CHECK(mouse.touchable);
}

TEST_CASE("A layer dropped off the lowest shelf lies on its plate", "[shortorder]")
{
	Game game;
	begin(game);
	walkOver(game, game.bottoms[0]);
	play(game, 120);
	CHECK(game.bottoms[0].look == Slice::Look::Served);
	CHECK_THAT(game.bottoms[0].position.y, WithinAbs(game.plates[0].position.y - 8, 0.01));
}

TEST_CASE("Flour dazes a mouse, and one that runs catches the cook", "[shortorder]")
{
	Game game;
	begin(game);
	Mouse& mouse = game.mice[0];
	put(game.cook, { 224, 352 });
	put(mouse, { 256, 352 });
	tap(game, Key::E);
	tap(game, Key::E);
	CHECK(game.status.flour == 4);
	play(game, 3);
	CHECK(mouse.look == Mouse::Look::Dazed);
	play(game, 180);
	CHECK(mouse.look == Mouse::Look::Run);
	play(game, 60);
	CHECK(game.screen() == Screen::Caught);
	play(game, 100);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.status.lives == 2);
}

TEST_CASE("When all is served the next order begins", "[shortorder]")
{
	Game game;
	begin(game);
	const float shelf = game.tops[0].position.y;
	for (auto* layers : { &game.tops, &game.greens, &game.meats, &game.bottoms })
	{
		for (Slice& slice : *layers) { slice.look = Slice::Look::Served; }
	}
	play(game, 2);
	CHECK(game.screen() == Screen::Served);
	play(game, 130);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.status.order == 2);
	CHECK(game.tops[0].look == Slice::Look::Up);
	CHECK(game.tops[0].position.y == shelf);
}
