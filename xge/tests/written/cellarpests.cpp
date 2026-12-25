// cellarpests.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What cellarpests.xml written out by windows-cpp must do.

#include "cellarpests.h"

#include <catch2/catch_test_macros.hpp>

using cellarpests::Bang;
using cellarpests::Enemy;
using cellarpests::Game;
using cellarpests::Keeper;
using cellarpests::Screen;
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

	void start(Game& game, Key people = Key::Num1)
	{
		tap(game, people);
		play(game, 2);
	}

	// Still, on its feet on the low shelf, over whoever stands under it.
	void putOnShelf(Enemy& enemy)
	{
		enemy.visible = true;
		enemy.position = { 40, 150 };
		enemy.velocity = {};
	}

	void standUnder(Game& game, float x = 42)
	{
		game.tam.position = { x, 192 };
		game.tam.velocity = {};
		play(game, 2);
	}

	void bump(Game& game)
	{
		standUnder(game);
		tap(game, Key::W);
		play(game, 40);
	}

	int out(const Game& game)
	{
		int many = 0;
		for (const Enemy& enemy : game.beetles) { many += enemy.visible; }
		for (const Enemy& enemy : game.rats) { many += enemy.visible; }
		for (const Enemy& enemy : game.frogs) { many += enemy.visible; }
		return many;
	}
}

TEST_CASE("the pests come out of the pipes one after another, and walk off the shelves", "[cellarpests]")
{
	Game game;
	start(game);
	CHECK(out(game) == 0);
	play(game, 65);
	CHECK(out(game) == 1);
	CHECK(game.beetles[0].position.x < 10);
	play(game, 120);
	CHECK(out(game) == 2);
	CHECK(game.beetles[1].velocity.x < 0);
	CHECK(game.beetles[0].position.y == 54);
	play(game, 80);
	CHECK(game.beetles[0].position.y > 54);
}

TEST_CASE("a bump from below turns one over, and it can be kicked off", "[cellarpests]")
{
	Game game;
	start(game);
	Enemy& beetle = game.beetles[0];
	putOnShelf(beetle);
	bump(game);
	CHECK(beetle.look == Enemy::Look::Flipped);
	CHECK(beetle.position.y == 150);

	game.tam.position = { 42, 144 };
	play(game, 1);
	CHECK(beetle.look == Enemy::Look::Kicked);
	CHECK(game.tam.score == 800);
	CHECK(game.tally.kicked == 1);
	CHECK(game.allCoins.size() == 1);
	play(game, 40);
	CHECK_FALSE(beetle.visible);
}

TEST_CASE("one bumped again gets up, and one left lying gets up faster", "[cellarpests]")
{
	Game game;
	start(game);
	Enemy& beetle = game.beetles[0];
	putOnShelf(beetle);
	beetle.velocity.x = 1;
	bump(game);
	REQUIRE(beetle.look == Enemy::Look::Flipped);
	bump(game);
	CHECK(beetle.look == Enemy::Look::Walking);
	CHECK(beetle.speed == 30);
	putOnShelf(beetle);
	beetle.velocity.x = 1;
	bump(game);
	REQUIRE(beetle.look == Enemy::Look::Flipped);
	play(game, 8 * 60);
	CHECK(beetle.look == Enemy::Look::Walking);
	CHECK(beetle.speed == 45);
	CHECK(beetle.wears != nullptr);
}

TEST_CASE("a bump reaches only what stands over the brick that is hit", "[cellarpests]")
{
	Game game;
	start(game);
	Enemy& beetle = game.beetles[0];
	putOnShelf(beetle);
	standUnder(game, 8);
	tap(game, Key::W);
	play(game, 40);
	CHECK(beetle.look == Enemy::Look::Walking);
}

TEST_CASE("the crate turns over all that stand, three times", "[cellarpests]")
{
	Game game;
	start(game);
	putOnShelf(game.beetles[0]);
	putOnShelf(game.beetles[1]);
	game.beetles[1].position = { 210, 150 };
	standUnder(game, 123);
	tap(game, Key::W);
	play(game, 10);
	CHECK(game.bang.look == Bang::Look::Two);
	CHECK(game.beetles[0].look == Enemy::Look::Flipped);
	CHECK(game.beetles[1].look == Enemy::Look::Flipped);
	play(game, 60);
	tap(game, Key::W);
	play(game, 60);
	CHECK(game.bang.look == Bang::Look::One);
	tap(game, Key::W);
	play(game, 60);
	CHECK_FALSE(game.bang.visible);
}

TEST_CASE("a pest on its feet costs a life, and the keeper comes back blinking", "[cellarpests]")
{
	Game game;
	start(game);
	putOnShelf(game.beetles[0]);
	game.tam.position = { 42, 144 };
	play(game, 2);
	CHECK(game.screen() == Screen::Down);
	CHECK_FALSE(game.tam.visible);
	CHECK(game.downed.position.x == 42);
	const auto stood = game.beetles[0].position;
	play(game, 60);
	CHECK(game.beetles[0].position == stood); // it all stands still
	play(game, 60);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.tam.visible);
	CHECK(game.tam.lives == 2);
	CHECK(game.tam.blink > 0);
	game.tam.position = { 42, 144 };
	putOnShelf(game.beetles[0]);
	play(game, 2);
	CHECK(game.screen() == Screen::Playing); // safe while it blinks
}

TEST_CASE("two play, each with keys of their own, until both are out", "[cellarpests]")
{
	Game game;
	start(game, Key::Num2);
	CHECK(game.bess.visible);
	CHECK(game.bess.lives == 3);
	const auto stood = game.tam.position;
	const float was = game.bess.position.x;
	game.key(Key::Left, true);
	play(game, 30);
	game.key(Key::Left, false);
	CHECK(game.bess.position.x < was - 20);
	CHECK(game.tam.position == stood);
	CHECK(game.bess.look == Keeper::Look::Walking);

	game.tam.lives = 0;
	play(game, 2);
	CHECK_FALSE(game.tam.visible);
	CHECK(game.screen() == Screen::Playing);
	game.bess.lives = 0;
	play(game, 2);
	CHECK(game.screen() == Screen::Over);
}

TEST_CASE("the coin rush, the rats and the frogs", "[cellarpests]")
{
	Game game;
	start(game);
	game.tally.kicked = 10;
	play(game, 3);
	CHECK(game.coins1.visible);
	CHECK(game.clock.visible);
	game.tam.position = game.coins8.position;
	play(game, 1);
	CHECK_FALSE(game.coins8.visible);
	CHECK(game.tam.score == 800);
	play(game, 20 * 60);
	CHECK_FALSE(game.clock.visible);
	CHECK_FALSE(game.coins1.visible);

	play(game, 65);
	Enemy& rat = game.rats[0];
	REQUIRE(rat.visible);
	putOnShelf(rat);
	rat.velocity.x = 1;
	bump(game);
	CHECK(rat.look == Enemy::Look::Mad);
	putOnShelf(rat);
	bump(game);
	CHECK(rat.look == Enemy::Look::Flipped);

	game.tally.kicked = 20;
	play(game, 70);
	Enemy& frog = game.frogs[0];
	REQUIRE(frog.visible);
	const float from = frog.position.x;
	play(game, 64);
	CHECK(frog.position.y < 54); // it hops, and goes on as it lands
	play(game, 60);
	CHECK(frog.position.x > from + 50);
	game.tally.kicked = 24;
	play(game, 2);
	CHECK(game.screen() == Screen::Over);
}
