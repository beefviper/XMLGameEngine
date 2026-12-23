// geese.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What geese.xml written out by windows-cpp must do.

#include "geese.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using geese::Game;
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
}

TEST_CASE("the flag is on the boat, and the bread goes where the boat goes", "[geese]")
{
	Game game(3);
	game.key(Key::S, true);
	play(game, 10);
	CHECK(game.boat.position.y > 150);
	CHECK_THAT(game.flag.position.y, WithinAbs(game.boat.position.y - 4, 0.01));
	CHECK_THAT(game.flag.position.x, WithinAbs(24, 0.01));
	tap(game, Key::Space);
	play(game, 5);
	REQUIRE(game.crumbs.size() == 1);
	CHECK_THAT(game.crumbs.front().position.y, WithinAbs(game.boat.position.y + 8, 0.01));
}

TEST_CASE("a goose fed leaves three goslings, and the evening waits for them", "[geese]")
{
	Game game(3);
	play(game, 1);
	game.morningGeese[1].visible = false;
	game.morningGeese[2].visible = false;
	auto& goose = game.morningGeese[0];
	tap(game, Key::Space);
	play(game, 1);
	REQUIRE(game.crumbs.size() == 1);
	goose.position = game.crumbs.front().position + sf::Vector2f{ 8, -4 };
	goose.velocity = {};
	play(game, 2);
	CHECK_FALSE(goose.visible);
	CHECK(game.tally.fed == 1);
	CHECK(game.goslings.size() == 3);
	CHECK_FALSE(game.swan.visible);
	game.goslings.clear();
	play(game, 2);
	CHECK(game.swan.visible);
	CHECK(game.eveningGeese[5].visible);
	CHECK_THAT(game.eveningGeese[5].position.x, WithinAbs(356, 0.01));
	CHECK_THAT(game.eveningGeese[5].position.y, WithinAbs(164, 0.01));

	// the first piece only wakes one
	auto& asleep = game.eveningGeese[0];
	tap(game, Key::Space);
	play(game, 1);
	game.crumbs.front().position.x = asleep.position.x - 8;
	game.boat.position.y = asleep.position.y - 4;
	play(game, 3);
	CHECK(asleep.visible);
	CHECK(asleep.look != game.eveningGeese[3].look);
	CHECK(game.tally.fed == 1);
}
