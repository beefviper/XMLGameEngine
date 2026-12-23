// marmots.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What marmots.xml written out by windows-cpp must do.

#include "marmots.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <algorithm>
#include <string_view>

using marmots::Game;
using marmots::Boulder;
using marmots::Thistle;
using marmots::hillside;
using Key = sf::Keyboard::Key;
using Catch::Matchers::WithinAbs;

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

	Cell tileOf(const Thing& thing) { return tileUnder(hillside, thing); }
	void put(Thing& thing, int column, int row)
	{
		thing.position = { static_cast<float>(column * 20 + 4), static_cast<float>(24 + row * 20) };
		thing.velocity = {};
		thing.walk = {};
	}
	void hold(Game& game, Key key, int frames)
	{
		game.key(key, true);
		play(game, frames);
		game.key(key, false);
	}
}

TEST_CASE("Those that wander keep out of the ledges", "[marmots]")
{
	Game game(1);
	CHECK(tileOf(game.marmot) == Cell{ 3, 4 });
	const std::string_view ledges[]{ ".w...tt...", "==v====.==", "..v.......", "..v...oo..", "..v@..oo.w", "LLLLLLLLLL" };
	int within = 0;
	for (int i = 0; i < 600; ++i)
	{
		game.frame(1.0f / 60);
		for (const auto& wanderer : game.wanderers)
		{
			const Cell tile = tileOf(wanderer);
			const char there = ledges[tile.row][tile.column];
			within += there == '=' || there == 'L';
		}
	}
	CHECK(within == 0);
}

TEST_CASE("A marmot climbs a vine and springs over a thistle", "[marmots]")
{
	Game game(1);
	for (auto& wanderer : game.wanderers) { put(wanderer, 9, 4); }
	hold(game, Key::Left, 20);
	CHECK(tileOf(game.marmot).column == 2);
	hold(game, Key::Up, 180);
	CHECK(tileOf(game.marmot) == Cell{ 2, 0 });

	put(game.marmot, 4, 0);
	tap(game, Key::T);
	tap(game, Key::X);
	tap(game, Key::Z);
	play(game, 15);
	CHECK_THAT(game.marmot.position.x, WithinAbs(104, 0.8));
	CHECK(game.tally.stung == 0);

	play(game, 18);
	CHECK_THAT(game.marmot.position.x, WithinAbs(124, 0.01));
	CHECK(game.tally.stung == 1);
	CHECK(game.thistles[0].look == Thistle::Look::Up);
	CHECK(game.thistles[1].look == Thistle::Look::Flat);
}

TEST_CASE("When the last boulder is flat, the bell falls", "[marmots]")
{
	Game game(1);
	put(game.marmot, 7, 1);
	play(game, 6);
	CHECK(game.marmot.velocity.y == 80);
	play(game, 120);
	CHECK(tileOf(game.marmot) == Cell{ 7, 4 });
	CHECK(game.marmot.velocity.y == 0);
	const auto isFlat = [](const Boulder& boulder) { return boulder.look == Boulder::Look::Flat; };
	CHECK(std::count_if(game.boulders.begin(), game.boulders.end(), isFlat) == 2);
	CHECK(game.bell.velocity.y == 0);

	hold(game, Key::Left, 24);
	put(game.marmot, 6, 3);
	hold(game, Key::Right, 6);
	CHECK(std::all_of(game.boulders.begin(), game.boulders.end(), isFlat));
	play(game, 120);
	CHECK_THAT(game.bell.position.y, WithinAbs(game.low_[0].position.y - 10, 0.01));
	CHECK(game.bell.velocity.y == 0);
	CHECK(game.tally.landed > 0);

	tap(game, Key::N);
	tap(game, Key::R);
	CHECK(tileOf(game.marmot) == Cell{ 3, 4 });
	CHECK(std::none_of(game.boulders.begin(), game.boulders.end(), isFlat));
	CHECK(std::none_of(game.thistles.begin(), game.thistles.end(), [](const Thistle& thistle) { return thistle.touchable; }));
}
