// nightwings.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What nightwings.xml written out by windows-cpp must do.

#include "nightwings.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using nightwings::Game;
using nightwings::Screen;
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
}

TEST_CASE("a wave is over when its moths and their mothlings are gone", "[nightwings]")
{
	Game game(3);
	tap(game, Key::Num1);
	play(game, 2);
	CHECK(game.wave1Moths[5].visible);
	CHECK_FALSE(game.wave2Moths[0].visible);
	game.player.lives = 6;
	for (auto& moth : game.wave1Moths) { moth.visible = false; }
	play(game, 2);
	CHECK(game.player.lives == 6);
	REQUIRE(game.wave2Moths[3].visible);
	CHECK_FALSE(game.wave3Moths[0].visible);

	// the last one hit leaves two mothlings, and the wave waits for them
	for (std::size_t i = 1; i < 4; ++i) { game.wave2Moths[i].visible = false; }
	auto& moth = game.wave2Moths[0];
	game.player.position.x = 20;
	tap(game, Key::Space);
	play(game, 1);
	REQUIRE(game.beams.size() == 1);
	moth.position = { 19, game.beams.front().position.y - 24 };
	moth.velocity = {};
	play(game, 3);
	CHECK_FALSE(moth.visible);
	CHECK(game.player.score == 50);
	CHECK(game.mothlings.size() == 2);
	CHECK(game.wave2Moths[0].timer1 > 0);
	CHECK_FALSE(game.wave3Moths[0].visible);
	game.mothlings.clear();
	play(game, 2);
	CHECK(game.wave3Moths[2].visible);
}

TEST_CASE("the beam goes where the cart goes", "[nightwings]")
{
	Game game(3);
	tap(game, Key::Num1);
	for (auto& moth : game.wave1Moths) { moth.position.y = -200; }
	play(game, 1);
	tap(game, Key::Space);
	game.key(Key::D, true);
	play(game, 5);
	REQUIRE(game.beams.size() == 1);
	CHECK_THAT(game.beams.front().position.x, WithinAbs(game.player.position.x + 18, 0.01));
	const float before = game.player.position.x;
	play(game, 5);
	CHECK(game.player.position.x > before + 20);
	CHECK_THAT(game.beams.front().position.x, WithinAbs(game.player.position.x + 18, 0.01));
}

TEST_CASE("a spore past the cart's side misses it, one on its body puts it out", "[nightwings]")
{
	Game game(3);
	tap(game, Key::Num1);
	play(game, 1);
	game.spores.clear();
	Thing spore;
	spore.size = { 4, 12 };
	spore.position = { game.player.position.x - 2, game.player.position.y - 2 };
	spore.velocity = { 0, 240 };
	spore.visible = true;
	game.spores.push_back(spore);
	play(game, 1);
	CHECK(game.player.visible);
	game.spores.front().position = { game.player.position.x + 15, game.player.position.y - 2 };
	play(game, 1);
	CHECK_FALSE(game.player.visible);
	play(game, 80);
	CHECK(game.player.visible);
	CHECK(game.player.lives == 2);
}
