// baseline.h
// XML Game Engine
// author: beefviper
// date: Dec 5, 2026
//
// What baseline.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title and how many play,
// the ball falling and bouncing with its shadow under it, walking and the
// window's edges, the computer's racket following the ball until a second
// person has it, a hit only when the ball is low enough, a ball out being a
// point and served again, love to game with deuce and advantage, the set,
// a pause and a new game. It shares no code with the engine, so this checks
// what happens, not every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <utility>

template <typename Baseline>
void baseline_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Matchers::WithinAbs;
	using Screen = decltype(std::declval<const Baseline&>().screen());
	using Sound = typename decltype(std::declval<Baseline&>().takeSounds())::value_type;
	using MessageLook = decltype(std::declval<Baseline&>().message.look);

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](Baseline& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](Baseline& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto hold = [&](Baseline& game, Key key, int count)
	{
		game.key(key, true);
		frames(game, count);
		game.key(key, false);
	};
	const auto heard = [](Baseline& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	const auto middleX = [](const auto& thing) { return thing.position.x + thing.size.x / 2; };
	const auto middleY = [](const auto& thing) { return thing.position.y + thing.size.y / 2; };
	const auto playing = [&](Key players)
	{
		Baseline game;
		tap(game, players);
		game.takeSounds();
		return game;
	};
	// the ball still, its middle at x, y, so high
	const auto put = [&](Baseline& game, float x, float y, float altitude)
	{
		game.ball.position = { x - game.ball.size.x / 2, y - game.ball.size.y / 2 };
		game.ball.velocity = {};
		game.ball.altitude = altitude;
		game.ball.rise = 0;
	};

	SECTION("the title waits for 1 or 2, how many play")
	{
		Baseline game;
		CHECK(game.screen() == Screen::Title);
		frames(game, 10);
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.people == 1);

		Baseline two;
		tap(two, Key::Num2);
		CHECK(two.screen() == Screen::Playing);
		CHECK(two.people == 2);
	}

	SECTION("the ball is tossed up, falls, bounces lower each time and settles, its shadow under it")
	{
		Baseline game = playing(Key::Num1);
		CHECK_THAT(game.ball.altitude, WithinAbs(60, 0.01));
		CHECK_THAT(game.ball.rise, WithinAbs(180, 0.01));
		CHECK(game.ball.velocity.y > 0);
		float landed = -1;
		float highest = 0;
		for (int i = 0; i < 90; ++i)
		{
			frames(game, 1);
			CHECK(game.ball.altitude >= 0);
			if (landed < 0 && game.ball.altitude == 0) { landed = static_cast<float>(i); }
			if (landed >= 0) { highest = std::max(highest, game.ball.altitude); }
			CHECK_THAT(middleX(game.shadow), WithinAbs(middleX(game.ball), 0.01));
			CHECK_THAT(middleY(game.shadow), WithinAbs(middleY(game.ball), 0.01));
		}
		CHECK(landed > 26); // up to 78 by 0.2 seconds, then about 0.4 seconds down
		CHECK(landed < 40);
		CHECK(highest > 10); // up again
		CHECK(highest < 80); // but lower

		put(game, 400, 300, 0);
		frames(game, 10);
		CHECK(game.ball.altitude == 0); // at rest, it stays down
	}

	SECTION("W A S D walk the player, who stops at the window's edges")
	{
		Baseline game = playing(Key::Num1);
		const float x = game.player.position.x;
		const float y = game.player.position.y;
		hold(game, Key::W, 30);
		CHECK_THAT(game.player.position.y, WithinAbs(y - 90, 1));
		hold(game, Key::A, 30);
		CHECK_THAT(game.player.position.x, WithinAbs(x - 90, 1));
		hold(game, Key::D, 60);
		CHECK_THAT(game.player.position.x, WithinAbs(x + 90, 1));
		hold(game, Key::S, 30);
		CHECK_THAT(game.player.position.y, WithinAbs(y, 1));

		game.player.position.x = -10;
		frames(game, 1);
		CHECK(game.player.position.x == 0);
		game.player.position.y = 700;
		frames(game, 1);
		CHECK_THAT(game.player.position.y, WithinAbs(600 - game.player.size.y, 0.01));
	}

	SECTION("the computer walks the far racket toward the ball, until a second player has it")
	{
		Baseline game = playing(Key::Num1);
		const float x = game.cpu.position.x;
		put(game, 650, 300, 0);
		frames(game, 30);
		CHECK(game.cpu.position.x > x + 60);
		put(game, 100, 300, 0);
		frames(game, 120);
		CHECK(game.cpu.position.x < 200);

		Baseline two = playing(Key::Num2);
		put(two, 650, 300, 0);
		frames(two, 30);
		CHECK(two.cpu.position.x == x);
		hold(two, Key::Right, 30);
		CHECK_THAT(two.cpu.position.x, WithinAbs(x + 90, 1));
		hold(two, Key::Up, 10);
		CHECK(two.cpu.position.y < 50);
	}

	SECTION("walking into a low ball hits it back up, angled by where on the racket; a high one goes past")
	{
		Baseline game = playing(Key::Num1);
		put(game, middleX(game.player), middleY(game.player), 10);
		frames(game, 1);
		CHECK(heard(game, Sound::Hit));
		CHECK_THAT(game.ball.velocity.y, WithinAbs(-270, 0.01));
		CHECK_THAT(game.ball.velocity.x, WithinAbs(0, 0.5));
		CHECK(game.ball.rise > 300);

		put(game, game.player.position.x + game.player.size.x, middleY(game.player), 10);
		frames(game, 1);
		CHECK(game.ball.velocity.x > 50); // off the right of the racket, to the right
		game.takeSounds();

		put(game, middleX(game.player), middleY(game.player), 70);
		frames(game, 1);
		CHECK_FALSE(heard(game, Sound::Hit));
		CHECK(game.ball.velocity.y == 0);

		put(game, middleX(game.cpu), middleY(game.cpu), 10);
		frames(game, 1);
		CHECK(heard(game, Sound::Hit));
		CHECK_THAT(game.ball.velocity.y, WithinAbs(270, 0.01));
	}

	SECTION("the ball bounces off the sides; out at an end is a point to the other player, and served again")
	{
		Baseline game = playing(Key::Num1);
		put(game, 3, 300, 0);
		game.ball.velocity = { -60, 0 };
		frames(game, 2);
		CHECK(game.ball.velocity.x > 0);

		put(game, 400, 2, 0);
		game.ball.velocity = { 0, -120 };
		frames(game, 2);
		CHECK(game.player.points == 1);
		CHECK(heard(game, Sound::Point));
		CHECK_THAT(game.ball.altitude, WithinAbs(63, 3));
		CHECK(game.ball.position.y < 100);

		put(game, 400, 598, 0);
		game.ball.velocity = { 0, 120 };
		frames(game, 2);
		CHECK(game.cpu.points == 1);
		CHECK(heard(game, Sound::Point));
	}

	SECTION("four points against thirty or less take the game; four all goes back to deuce; advantage then a point takes it")
	{
		Baseline game = playing(Key::Num1);
		game.player.points = 4;
		game.cpu.points = 2;
		frames(game, 1);
		CHECK(game.player.games == 1);
		CHECK(game.player.points == 0);
		CHECK(game.cpu.points == 0);

		game.player.points = 4;
		game.cpu.points = 3;
		frames(game, 1);
		CHECK(game.player.points == 4); // advantage
		CHECK(game.player.games == 1);

		game.cpu.points = 4;
		frames(game, 1);
		CHECK(game.player.points == 3); // deuce
		CHECK(game.cpu.points == 3);

		game.cpu.points = 5;
		frames(game, 1);
		CHECK(game.cpu.games == 1);
		CHECK(game.player.points == 0);
		CHECK(game.cpu.points == 0);
	}

	SECTION("six games take the set: the message says who, then Space plays again")
	{
		Baseline game = playing(Key::Num1);
		game.player.games = 6;
		frames(game, 1);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == MessageLook::Won);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.player.games == 0);

		Baseline lost = playing(Key::Num1);
		lost.cpu.games = 6;
		frames(lost, 1);
		CHECK(lost.screen() == Screen::Over);
		CHECK(lost.message.look == MessageLook::Lost);
	}

	SECTION("Pause stops the game and starts it again")
	{
		Baseline game = playing(Key::Num1);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const float y = game.ball.position.y;
		frames(game, 10);
		CHECK(game.ball.position.y == y);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);
		frames(game, 1);
		CHECK(game.ball.position.y > y);
	}
}
