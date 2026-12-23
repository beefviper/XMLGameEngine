// volley_min.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What volley_min.xml written out by windows-cpp must do. The program shares no
// code with the engine, so this checks what happens, not every number.

#include "volley_min.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <cmath>

using volley_min::Game;
using Key = sf::Keyboard::Key;
using Catch::Matchers::WithinAbs;

namespace
{
	constexpr float speed = 360; // pixels a second
	constexpr float sixtieth = 1.0f / 60;

	float speedOf(const Thing& thing) { return std::hypot(thing.velocity.x, thing.velocity.y); }

	bool nearMiddle(const Thing& ball, float within)
	{
		return std::abs(ball.position.x - (windowWidth - 16) / 2) <= within && std::abs(ball.position.y - (windowHeight - 16) / 2) <= within;
	}
}

TEST_CASE("served from the middle, within 30 degrees of straight left or right, either way")
{
	int left = 0;
	for (unsigned seed = 0; seed < 30; ++seed)
	{
		const Game game(seed);
		CHECK(nearMiddle(game.ball, 0));
		CHECK_THAT(speedOf(game.ball), WithinAbs(speed, 0.01));
		CHECK(std::abs(game.ball.velocity.y) <= speed / 2 + 0.01f);
		if (game.ball.velocity.x < 0) { ++left; }
	}
	CHECK(left > 0);
	CHECK(left < 30);
}

TEST_CASE("off the top and the bottom, at the wall and not past it")
{
	Game game(1);
	game.ball.position = { 600, 3 };
	game.ball.velocity = { 180, -300 };
	game.frame(sixtieth); // 3 up to the wall, 2 back
	CHECK(game.ball.velocity.y == 300);
	CHECK_THAT(game.ball.position.y, WithinAbs(2, 0.001));
	CHECK_THAT(game.ball.position.x, WithinAbs(603, 0.001));
	game.ball.position = { 600, windowHeight - 16 - 3 };
	game.frame(sixtieth);
	CHECK(game.ball.velocity.y == -300);
	CHECK_THAT(game.ball.position.y, WithinAbs(windowHeight - 16 - 2, 0.001));
}

TEST_CASE("past either side it is served again")
{
	Game game(1);
	for (const float side : { 3.0f, windowWidth - 16 - 3 })
	{
		game.ball.position = { side, 100 };
		game.ball.velocity = { side < 100 ? -speed : speed, 0 };
		game.frame(sixtieth);
		CHECK(nearMiddle(game.ball, speed * sixtieth));
		CHECK_THAT(speedOf(game.ball), WithinAbs(speed, 0.01));
	}
}

TEST_CASE("W and S move the left paddle, Up and Down the right, while held, as far as the edge")
{
	Game game(1);
	game.ball.velocity = {};
	const float middle = game.paddle1.position.y;
	game.key(Key::W, true);
	game.frame(sixtieth);
	CHECK_THAT(game.paddle1.position.y, WithinAbs(middle - 5, 0.001));
	game.key(Key::S, true); // both: neither
	game.frame(sixtieth);
	CHECK_THAT(game.paddle1.position.y, WithinAbs(middle - 5, 0.001));
	game.key(Key::S, false); // the one still held goes on
	for (int i = 0; i < 100; ++i) { game.frame(sixtieth); }
	CHECK(game.paddle1.position.y == 0);
	game.key(Key::W, false);
	game.key(Key::Down, true);
	for (int i = 0; i < 100; ++i) { game.frame(sixtieth); }
	CHECK(game.paddle2.position.y == windowHeight - 120);
	CHECK(game.paddle1.position.y == 0);
}

TEST_CASE("a second goes as far at 8 frames as at 60")
{
	Game slow(1);
	Game quick(1);
	slow.ball.velocity = {};
	quick.ball.velocity = {};
	slow.key(Key::S, true);
	quick.key(Key::S, true);
	for (int i = 0; i < 8; ++i) { slow.frame(0.125f); }
	for (int i = 0; i < 60; ++i) { quick.frame(sixtieth); }
	CHECK_THAT(slow.paddle1.position.y, WithinAbs(windowHeight / 2 - 60 + 300, 0.01));
	CHECK_THAT(quick.paddle1.position.y, WithinAbs(windowHeight / 2 - 60 + 300, 0.01));
}

TEST_CASE("a paddle sends it back at the same speed, up off its top half and down off its bottom")
{
	for (const float along : { 0.0f, 52.0f, 104.0f })
	{
		Game game(1);
		const Thing& paddle = game.paddle1;
		game.ball.position = { paddle.position.x + 20 + 2, paddle.position.y + along };
		game.ball.velocity = { -speed, 0 };
		game.frame(sixtieth);
		CHECK(game.ball.velocity.x > 0);
		CHECK_THAT(speedOf(game.ball), WithinAbs(speed, 0.01));
		CHECK(game.ball.position.x >= paddle.position.x + 20);
		// 45 degrees at the ends, less by how far from the middle
		const float angle = std::atan2(game.ball.velocity.y, game.ball.velocity.x) * 180 / 3.14159265f;
		CHECK_THAT(angle, WithinAbs(45 * (along + 8 - 60) / 60, 0.01));
	}
}

TEST_CASE("a slow frame or a fast ball does not take it through a paddle")
{
	for (const float fast : { speed, 4000.0f, 8000.0f })
	{
		Game game(1);
		game.ball.position = { 200, game.paddle1.position.y + 52 };
		game.ball.velocity = { -fast, 0 };
		for (int i = 0; i < 4 && game.ball.velocity.x < 0; ++i) { game.frame(0.125f); }
		CHECK_THAT(game.ball.velocity.x, WithinAbs(fast, 0.1));
	}
}

TEST_CASE("played a minute, it is returned and served and never leaves the window")
{
	Game game(7);
	const Key keys[] = { Key::W, Key::Down, Key::S, Key::Up };
	int returns = 0;
	int serves = 0;
	for (int frame = 0; frame < 3600; ++frame)
	{
		const Key key = keys[(frame / 30) % 4];
		if (frame % 30 == 0) { game.key(key, true); }
		if (frame % 30 == 20) { game.key(key, false); }
		const float before = game.ball.velocity.x;
		game.frame(sixtieth);
		if ((before > 0) != (game.ball.velocity.x > 0)) { ++(nearMiddle(game.ball, 10) ? serves : returns); }
		REQUIRE(game.ball.position.x > -0.01f);
		REQUIRE(game.ball.position.x < windowWidth - 16 + 0.01f);
		REQUIRE(game.ball.position.y > -0.01f);
		REQUIRE(game.ball.position.y < windowHeight - 16 + 0.01f);
	}
	CHECK(returns > 0);
	CHECK(serves > 0);
}
