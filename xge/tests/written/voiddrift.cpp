// voiddrift.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What voiddrift.xml written out by windows-cpp must do.

#include "voiddrift.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>

using voiddrift::Game;
using voiddrift::Screen;
using voiddrift::Ship;
using voiddrift::Sound;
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

	void begin(Game& game)
	{
		tap(game, Key::Num1);
		REQUIRE(game.screen() == Screen::Playing);
	}

	// The big shards still and out of the way.
	void quiet(Game& game)
	{
		float x = 20;
		for (Thing* shard : game.shardsThings)
		{
			shard->position = { x, 20 };
			shard->velocity = { 0, 0 };
			x += 80;
		}
	}
}

TEST_CASE("the ship turns, is pushed the way it points with its flame out, and coasts on")
{
	Game game;
	begin(game);
	quiet(game);
	play(game, 1);
	CHECK(game.ship.look == Ship::Look::Coasting);
	game.key(Key::W, true);
	play(game, 10);
	CHECK(game.ship.look == Ship::Look::Burning);
	CHECK(game.ship.velocity.y < 0);
	game.key(Key::W, false);
	play(game, 1);
	CHECK(game.ship.look == Ship::Look::Coasting);
	const float gone = game.ship.position.y;
	play(game, 5);
	CHECK(game.ship.position.y < gone);
}

TEST_CASE("a shot cracks a big shard into two of the next size, each with a look of its own")
{
	Game game;
	begin(game);
	quiet(game);
	game.bigshards1.position = { game.ship.position.x - 12, 100 };
	tap(game, Key::Space);
	play(game, 1);
	REQUIRE(game.shots.size() == 1);
	play(game, 40);
	CHECK(game.shots.empty());
	CHECK_FALSE(game.bigshards1.visible);
	CHECK(game.ship.score == 20);
	REQUIRE(game.mediumshards.size() == 2);
	CHECK(game.mediumshards.front().picture != game.mediumshards.back().picture);
	CHECK(std::count(game.heard.begin(), game.heard.end(), Sound::Bangbig) == 1);

	// and each of those into two small ones, worth more
	Thing& medium = game.mediumshards.front();
	medium.velocity = { 0, 0 };
	medium.position = { game.ship.position.x, 150 };
	game.mediumshards.back().position = { 700, 500 };
	game.mediumshards.back().velocity = { 0, 0 };
	tap(game, Key::Space);
	play(game, 40);
	CHECK(game.mediumshards.size() == 1);
	CHECK(game.smallshards.size() == 2);
	CHECK(game.ship.score == 70);
}

TEST_CASE("a lost ship leaves a wreck, and comes back once nothing is near the middle")
{
	Game game;
	begin(game);
	quiet(game);
	game.bigshards2.position = { 390, 180 };
	game.bigshards1.position = { game.ship.position.x - 10, game.ship.position.y - 10 };
	play(game, 1);
	CHECK_FALSE(game.ship.visible);
	CHECK(game.ship.lives == 2);
	CHECK(game.wrecks.size() == 1);
	for (Thing& shard : game.mediumshards)
	{
		shard.position = { 700, 500 };
		shard.velocity = { 0, 0 };
	}
	play(game, 180);
	CHECK(game.wrecks.empty()); // its pictures have been shown once
	CHECK_FALSE(game.ship.visible);
	game.bigshards2.position = { 100, 400 };
	play(game, 2);
	CHECK(game.ship.visible);
	CHECK(game.ship.velocity == sf::Vector2f{});
}

TEST_CASE("the small hunter aims at where the ship is going to be")
{
	Game game;
	begin(game);
	quiet(game);
	game.hunting.due = 1;
	game.hunting.luck = -1;
	play(game, 1);
	REQUIRE(game.smallhunter.visible);
	CHECK_FALSE(game.hunter.visible);
	game.smallhunter.position = { 100, 500 };
	game.smallhunter.velocity = { 0, 0 };
	game.ship.position = { 300, 480 };
	game.ship.velocity = { 0, -60 };
	game.ship.drag = 0;
	play(game, 60);
	REQUIRE(game.huntershots.size() == 1);
	play(game, 90);
	CHECK(game.ship.lives == 2);
}

TEST_CASE("a new wave drifts in only when shards of every size are gone")
{
	Game game;
	begin(game);
	for (Thing* shard : game.shardsThings) { shard->visible = false; }
	play(game, 2);
	CHECK(game.bigshards1.visible);
	CHECK(game.bigshards4.visible);

	game.ship.score = 10000;
	play(game, 2);
	CHECK(game.ship.lives == 4);
	CHECK(game.ship.next == 20000);
}
