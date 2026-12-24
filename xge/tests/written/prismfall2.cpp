// prismfall2.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What prismfall2.xml written out by windows-cpp must do.

#include "prismfall2.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using prismfall2::Game;
using prismfall2::Message;
using prismfall2::Screen;
using prismfall2::Shard;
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


	// How many pixels of it are drawn.
	float drawn(const Thing& thing)
	{
		float all = 0;
		for (const Box& part : thing.picture->solid) { all += part.size.x * part.size.y; }
		return all;
	}

	void shootFrom(Game& game, float middle)
	{
		game.lens.position.x = middle - game.lens.size.x / 2;
		tap(game, Key::Space);
		for (int i = 0; i < 60 && (i < 2 || !game.beams.empty()); ++i) { game.frame(1.0f / 60); }
	}
}

TEST_CASE("prismfall2: it glides, a picture every half second", "[prismfall2]")
{
	Game game(1);
	tap(game, Key::Num1);
	const float from = game.shards[0].position.x;
	play(game, 31);
	CHECK_THAT(game.shards[0].position.x, WithinAbs(from + 31, 0.01));
	for (const Shard& shard : game.shards) { CHECK(shard.at == 1); }
}

TEST_CASE("prismfall2: a drawing is as big as its part of the file, so many times over", "[prismfall2]")
{
	Game game(1);
	CHECK(game.lens.size == sf::Vector2f{ 49, 41 });
	CHECK(game.lens.picture->drawing.file == "assets/images/prismsheet.svg");
	CHECK(game.lens.picture->drawing.corner == sf::Vector2f{ 2, 2 });
	CHECK(game.shards[9].picture->drawing.corner != game.shards[0].picture->drawing.corner);
}

TEST_CASE("prismfall2: a lattice in four rows, each worth its own", "[prismfall2]")
{
	const Game game(1);
	CHECK(game.shards.size() == 36);
	CHECK(game.shards[0].worth == 40);
	CHECK(game.shards[9].worth == 25);
	CHECK(game.shards[18].worth == 15);
	CHECK(game.shards[27].worth == 15);
}

TEST_CASE("prismfall2: a beam breaks one, which leaves a flash", "[prismfall2]")
{
	Game game(1);
	tap(game, Key::Num1);
	for (Shard& shard : game.shards) { shard.timer = 1000; }
	for (Thing& pylon : game.pylons) { pylon.visible = false; }
	const Thing& target = game.shards[27];
	shootFrom(game, target.position.x + target.size.x / 2);
	CHECK_FALSE(target.visible);
	CHECK(game.lens.score == 15);
	CHECK(game.flashes.size() == 1);
	CHECK(game.beams.empty());
	play(game, 25);
	CHECK(game.flashes.empty());
}

TEST_CASE("prismfall2: at a side the whole block turns once, back inside and a step down", "[prismfall2]")
{
	Game game(1);
	tap(game, Key::Num1);
	for (Shard& shard : game.shards) { shard.timer = 1000; }
	const float top = game.shards[0].position.y;
	for (int i = 0; i < 1000 && game.shards[0].position.y == top; ++i) { game.frame(1.0f / 60); }
	CHECK(game.shards[0].position.y == top + 12);
	for (std::size_t i = 0; i < game.shards.size(); ++i)
	{
		CHECK(game.shards[i].velocity.x == -60);
		CHECK(game.shards[i].position.x + game.shards[i].size.x <= 960);
		CHECK(game.shards[i].position.y == game.shards[0].position.y + static_cast<float>(i / 9) * 69);
	}
	play(game, 40);
	CHECK(game.shards[0].position.y == top + 12);
}

TEST_CASE("prismfall2: a spark on the lens costs a life, and it is back a second later", "[prismfall2]")
{
	Game game(1);
	tap(game, Key::Num1);
	for (Shard& shard : game.shards) { shard.timer = 1000; }
	for (Thing& pylon : game.pylons) { pylon.visible = false; }
	game.shards[27].position = { game.lens.position.x, 400 };
	game.shards[27].timer = 0;
	for (int i = 0; i < 120 && game.screen() == Screen::Playing; ++i) { game.frame(1.0f / 60); }
	CHECK(game.screen() == Screen::Cracked);
	CHECK(game.lens.lives == 2);
	CHECK_FALSE(game.lens.visible);
	CHECK(game.shatter.position == game.lens.position);
	play(game, 61);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.lens.visible);
}

TEST_CASE("prismfall2: a new game has whole pylons and a full lattice", "[prismfall2]")
{
	Game game(1);
	tap(game, Key::Num1);
	const float whole = drawn(game.pylons[0]);
	shootFrom(game, game.pylons[0].position.x + 8);
	for (Shard& shard : game.shards) { shard.visible = false; }
	game.frame(1.0f / 60);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.message.look == Message::Look::Won);
	tap(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
	CHECK(drawn(game.pylons[0]) == whole);
	CHECK(game.shards[0].visible);
	CHECK(game.shards[0].at == 0);
	CHECK(game.pace.next == 18);
}
