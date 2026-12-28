// puttpark.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What puttpark.xml written out by windows-cpp must do.

#include "puttpark.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using puttpark::Game;
using Key = sf::Keyboard::Key;
using Catch::Matchers::WithinAbs;

// Every letter half as wide as it is high: the font is main.cpp's.
sf::Vector2f measured(const std::string& text, unsigned size)
{
	return { static_cast<float>(text.size()) * static_cast<float>(size) / 2, static_cast<float>(size) };
}

namespace
{
	void play(Game& game, int frames)
	{
		for (int i = 0; i < frames; ++i) { game.frame(1.0f / 60); }
	}

	void start(Game& game)
	{
		game.key(Key::Num1, true);
		game.key(Key::Num1, false);
		play(game, 3);
	}

	void putt(Game& game, int held)
	{
		game.key(Key::Space, true);
		play(game, held);
		game.key(Key::Space, false);
	}

	bool ready(const Game& game) { return game.arrow.look == puttpark::Arrow::Look::Ready; }

	// Until the ball lies still again.
	void rollOut(Game& game)
	{
		for (int i = 0; i < 900 && !ready(game); ++i) { play(game, 1); }
	}
}

TEST_CASE("the ball waits on the first tee, the arrow on it", "[puttpark]")
{
	Game game;
	start(game);
	CHECK(game.ball.position == sf::Vector2f{ 145, 295 });
	CHECK(ready(game));
	CHECK_THAT(game.arrow.position.x + game.arrow.size.x / 2, WithinAbs(150, 1));
	CHECK_THAT(game.arrow.position.y + game.arrow.size.y / 2, WithinAbs(300, 1));
	CHECK(game.holeshown.text == "HOLE 1");
}

TEST_CASE("the key held builds the putt up, let go it strikes along the arrow", "[puttpark]")
{
	Game game;
	start(game);
	game.key(Key::Space, true);
	play(game, 20);
	CHECK_THAT(game.arrow.power, WithinAbs(40, 0.01));
	play(game, 100);
	CHECK(game.arrow.power == 100);
	CHECK(game.ball.velocity == sf::Vector2f{});
	game.key(Key::Space, false);
	CHECK_THAT(game.ball.velocity.x, WithinAbs(600, 0.01));
	CHECK_THAT(game.ball.velocity.y, WithinAbs(0, 0.01));
	CHECK_FALSE(ready(game));
	CHECK(game.card.strokes == 1);

	// while it rolls nothing strikes it, and the arrow does not turn
	putt(game, 10);
	game.key(Key::A, true);
	play(game, 10);
	CHECK(game.card.strokes == 1);
	CHECK(game.arrow.heading == 90);
}

TEST_CASE("a key held since another screen strikes nothing", "[puttpark]")
{
	Game game;
	game.key(Key::Space, true);
	start(game);
	play(game, 20);
	game.key(Key::Space, false);
	CHECK(game.arrow.power == 0);
	CHECK(game.card.strokes == 0);
}

TEST_CASE("straight at the cup drops in, and the next hole's tee is played from", "[puttpark]")
{
	Game game;
	start(game);
	putt(game, 35);
	for (int i = 0; i < 600 && game.card.total == 0; ++i) { play(game, 1); }
	play(game, 2);
	CHECK(game.holeshown.text == "HOLE 2");
	CHECK(game.card.total == 1);
	CHECK(game.card.strokes == 0);
	CHECK(game.ball.position == sf::Vector2f{ 145, 175 });

	// down off the bank
	rollOut(game);
	putt(game, 60);
	bool turned = false;
	for (int i = 0; i < 200 && !turned; ++i)
	{
		play(game, 1);
		turned = game.ball.velocity.y > std::abs(game.ball.velocity.x);
	}
	CHECK(turned);
}

TEST_CASE("a putt too fast runs across the cup", "[puttpark]")
{
	Game game;
	start(game);
	putt(game, 120);
	for (int i = 0; i < 120 && game.ball.position.x < 665; ++i) { play(game, 1); }
	CHECK(game.ball.position.x >= 665);
	CHECK(game.holeshown.text == "HOLE 1");
}
