// vinerun.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What vinerun.xml written out by windows-cpp must do.

#include "vinerun.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using vinerun::Game;
using vinerun::Screen;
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

	constexpr float surface = 300;
	constexpr float floorOfCrypt = 440;

	float feet(const Game& game) { return game.ivy.position.y + game.ivy.size.y; }

	void standAt(Game& game, float x, float top = surface)
	{
		game.ivy.position = { x, top - game.ivy.size.y };
		game.ivy.velocity = {};
		play(game, 2);
	}

	void hold(Game& game, Key key, int frames)
	{
		game.key(key, true);
		play(game, frames);
		game.key(key, false);
	}

	void runRight(Game& game)
	{
		standAt(game, 600);
		hold(game, Key::D, 30);
		play(game, 2);
	}

	void runLeft(Game& game)
	{
		standAt(game, 20);
		hold(game, Key::A, 20);
		play(game, 2);
	}
}

TEST_CASE("Ivy stands on the path, and the garden goes round", "[written][vinerun]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 60);
	CHECK_THAT(feet(game), WithinAbs(surface, 0.01));
	CHECK(game.ivy.grounded);
	CHECK(game.wheels[0].here);
	runRight(game);
	CHECK(game.mud.here);
	CHECK_FALSE(game.wheels[0].here);
	CHECK(game.ivy.position.x < 100);
	runLeft(game);
	CHECK(game.wheels[0].here);
	CHECK(game.ivy.position.x > 500);
	runLeft(game);
	CHECK(game.ladder.here);
	runRight(game);
	CHECK(game.wheels[0].here);
}

TEST_CASE("a wheel knocks Ivy back and costs points, and a jump clears it", "[written][vinerun]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 5);
	standAt(game, game.wheels[0].position.x - 40);
	hold(game, Key::D, 60);
	CHECK(game.status.score < 2000);
	CHECK(game.status.lives == 3);
	CHECK(game.ivy.position.x < game.wheels[0].position.x + game.wheels[0].size.x);

	Game other;
	tap(other, Key::Num1);
	play(other, 5);
	standAt(other, other.wheels[0].position.x - 40);
	other.key(Key::D, true);
	tap(other, Key::Space);
	CHECK_FALSE(other.ivy.grounded);
	other.heard.clear();
	tap(other, Key::Space); // no second jump in the air
	CHECK(other.heard.empty());
	play(other, 30);
	other.key(Key::D, false);
	CHECK(other.ivy.position.x > other.wheels[0].position.x + other.wheels[0].size.x);
	CHECK(other.status.score == 2000);
}

TEST_CASE("the mud takes a life, unless it is jumped over", "[written][vinerun]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 5);
	runRight(game);
	standAt(game, 260);
	hold(game, Key::D, 30);
	CHECK(game.screen() == Screen::Caught);
	play(game, 100);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.status.lives == 2);
	CHECK(game.ivy.position.x < 100);

	standAt(game, 280);
	game.key(Key::D, true);
	play(game, 1);
	tap(game, Key::Space);
	play(game, 50);
	game.key(Key::D, false);
	play(game, 5);
	CHECK(game.status.lives == 2);
	CHECK(game.ivy.position.x > 348);
	CHECK_THAT(feet(game), WithinAbs(surface, 0.01));
}

TEST_CASE("a hippo is stood on until it opens its mouth", "[written][vinerun]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 5);
	runRight(game);
	runRight(game);
	REQUIRE(game.pool.here);
	const float top = game.hippos[0].position.y;
	standAt(game, game.hippos[0].position.x + 7, top);
	play(game, 60);
	CHECK_THAT(feet(game), WithinAbs(top, 0.01));
	CHECK(game.status.lives == 3);
	play(game, 230);
	CHECK(game.status.lives == 2);
}

TEST_CASE("the ladder goes down to the crypt and up again", "[written][vinerun]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 5);
	runLeft(game);
	REQUIRE(game.ladder.here);
	standAt(game, game.ladder.position.x + 2);
	play(game, 30);
	CHECK_THAT(feet(game), WithinAbs(surface, 0.01)); // too narrow to fall down
	hold(game, Key::S, 100);
	play(game, 5);
	CHECK_THAT(feet(game), WithinAbs(floorOfCrypt, 0.01));
	hold(game, Key::W, 100);
	play(game, 5);
	CHECK_THAT(feet(game), WithinAbs(surface, 0.01));
	CHECK(game.ivy.grounded);
}

TEST_CASE("a relic taken stays taken, and all four win", "[written][vinerun]")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 5);
	runRight(game);
	standAt(game, 540);
	hold(game, Key::D, 15);
	CHECK(game.status.score == 5000);
	CHECK(game.status.found == 1);
	CHECK_FALSE(game.screen2Treasure.visible);
	CHECK(game.best.score == 5000);
	runRight(game);
	runLeft(game);
	CHECK_FALSE(game.screen2Treasure.visible);
	runRight(game);
	standAt(game, 540);
	hold(game, Key::D, 15);
	CHECK(game.status.score == 9000);
	runRight(game);
	standAt(game, 540, floorOfCrypt);
	hold(game, Key::D, 15);
	CHECK(game.status.score == 14000);
	runRight(game);
	REQUIRE(game.wheels[0].here);
	game.wheels[0].position.x = 100;
	game.wheels[1].position.x = 200;
	standAt(game, 560);
	hold(game, Key::D, 15);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.message.look == vinerun::Message::Look::Won);
	CHECK(game.status.found == 4);
}
