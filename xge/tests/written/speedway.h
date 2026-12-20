// speedway.h
// XML Game Engine
// author: beefviper
// date: Dec 4, 2026
//
// What speedway.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, a moment's ready
// and the grid as it starts, a car driven the way it points and steered, the
// grass slowing it, the oil letting it slide, the barriers turning it back,
// two cars knocking each other, laps counted only through the gates in
// order, the computer's cars round their lanes facing the way they go and
// winning if left alone, a pause and a new game. It shares no code with the
// engine, so this checks what happens, not every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <cmath>
#include <utility>

template <typename Speedway>
void speedway_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Matchers::WithinAbs;
	using Screen = decltype(std::declval<const Speedway&>().screen());
	using Sound = typename decltype(std::declval<Speedway&>().takeSounds())::value_type;
	using WinnerLook = decltype(std::declval<Speedway&>().winner.look);

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](Speedway& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](Speedway& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto hold = [&](Speedway& game, Key key, int count)
	{
		game.key(key, true);
		frames(game, count);
		game.key(key, false);
	};
	const auto heard = [](Speedway& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	const auto speed = [](const auto& car) { return std::hypot(car.velocity.x, car.velocity.y); };
	// started, past the ready screen, the computer's cars out of the way
	const auto racing = [&](bool computers = true)
	{
		Speedway game;
		tap(game, Key::Num1);
		frames(game, 1);
		frames(game, 91);
		if (!computers)
		{
			game.cpu1.position = { 2000, 2000 };
			game.cpu2.position = { 2000, 3000 };
		}
		game.takeSounds();
		return game;
	};
	// a car put still with its middle at x, y, pointing the way given
	const auto put = [](auto& car, float x, float y, float heading)
	{
		car.position = { x - car.size.x / 2, y - car.size.y / 2 };
		car.velocity = { 0, 0 };
		car.heading = heading;
	};

	SECTION("the title waits for 1; ready for a moment; the grid as it starts")
	{
		Speedway game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		frames(game, 1);
		CHECK(game.screen() == Screen::Ready);
		const float x = game.p1.position.x;
		hold(game, Key::W, 60);
		CHECK(game.p1.position.x == x);
		CHECK(game.screen() == Screen::Ready);
		frames(game, 31);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.barriers.size() == 2 * 20 + 2 * 12 + 16);
		CHECK(game.p1.heading == 90);
		CHECK(game.p1.lap == 1);
		CHECK(game.p1.next == 2);
		CHECK(game.p2.position.y > game.p1.position.y);
	}

	SECTION("a car goes the way it points and steers; the grass slows it")
	{
		Speedway game = racing(false);
		const float startY = game.p1.position.y;
		const float startX = game.p1.position.x;
		hold(game, Key::W, 30);
		CHECK(game.p1.position.x > startX + 30);
		CHECK_THAT(game.p1.position.y, WithinAbs(startY, 0.5));
		const float tarmacSpeed = speed(game.p1);

		hold(game, Key::D, 30);
		CHECK_THAT(game.p1.heading, WithinAbs(195, 0.5));
		frames(game, 120);
		CHECK(speed(game.p1) < 5);
		hold(game, Key::S, 30); // backs the other way
		const float pointing = game.p1.velocity.x * std::sin(game.p1.heading * 3.14159265f / 180) - game.p1.velocity.y * std::cos(game.p1.heading * 3.14159265f / 180);
		CHECK(pointing < -20);

		put(game.p2, 400, 100, 90); // on the grass along the top
		hold(game, Key::Up, 30);
		CHECK(speed(game.p2) < tarmacSpeed * 0.7f);
	}

	SECTION("the oil lets a car slide where it was going; tarmac grips")
	{
		Speedway game = racing(false);
		put(game.p1, 400, 450, 90); // on the oil
		game.p1.velocity = { 0, 200 };
		put(game.p2, 300, 410, 90); // on tarmac
		game.p2.velocity = { 0, 200 };
		frames(game, 6);
		CHECK(game.p1.velocity.y > 150);
		CHECK(game.p2.velocity.y < 50);
	}

	SECTION("a barrier turns a car back, slower; two cars knock each other on")
	{
		Speedway game = racing(false);
		put(game.p1, 400, 92, 0);
		game.p1.velocity = { 0, -200 };
		frames(game, 1);
		CHECK(heard(game, Sound::Bump));
		CHECK(game.p1.velocity.y > 0);
		CHECK(game.p1.velocity.y < 100);

		put(game.p1, 300, 380, 90);
		put(game.p2, 321, 380, 90);
		game.p1.velocity = { 200, 0 };
		frames(game, 2);
		CHECK(heard(game, Sound::Bump));
		CHECK(game.p2.velocity.x > 50);
		CHECK(game.p1.velocity.x < game.p2.velocity.x);
	}

	SECTION("a lap counts only through the gates in order; the first home after three wins")
	{
		Speedway game = racing(false);
		const auto through = [&](float x, float y)
		{
			put(game.p1, x, y, 90);
			frames(game, 1);
			put(game.p1, 300, 380, 90); // off every gate
			frames(game, 1);
		};
		through(383, 180); // the finish line first: cutting back counts nothing
		CHECK(game.p1.next == 2);
		CHECK(game.p1.lap == 1);
		through(660, 322);
		through(140, 322); // the fourth before the third: nothing
		CHECK(game.p1.next == 3);
		through(402, 460);
		through(140, 322);
		CHECK(game.p1.next == 1);
		game.takeSounds();
		through(383, 180);
		CHECK(heard(game, Sound::Lap));
		CHECK(game.p1.lap == 2);
		CHECK(game.p1.next == 2);

		game.p1.lap = 3;
		game.p1.next = 1;
		put(game.p1, 383, 180, 90);
		frames(game, 1);
		REQUIRE(game.screen() == Screen::Over);
		CHECK(heard(game, Sound::Win));
		CHECK(game.winner.look == WinnerLook::P1);
	}

	SECTION("the computer's cars go round their lanes, facing the way they go, and win if no one races")
	{
		Speedway game = racing();
		const float x = game.cpu1.position.x;
		frames(game, 20);
		CHECK(game.cpu1.position.x > x + 30);
		CHECK_THAT(game.cpu1.heading, WithinAbs(90, 0.5));
		frames(game, 70);
		CHECK_THAT(game.cpu1.heading, WithinAbs(180, 0.5));
		frames(game, 60);
		CHECK(game.cpu1.next == 3);

		for (int second = 0; second < 60 && game.screen() == Screen::Playing; ++second) { frames(game, 60); }
		REQUIRE(game.screen() == Screen::Over);
		CHECK(game.winner.look == WinnerLook::Cpu);
	}

	SECTION("pause holds the race; space starts again from the title")
	{
		Speedway game = racing(false);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const float x = game.p1.position.x;
		hold(game, Key::W, 30);
		CHECK(game.p1.position.x == x);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);

		game.p1.lap = 3;
		game.p1.next = 1;
		put(game.p1, 383, 180, 90);
		frames(game, 1);
		REQUIRE(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.p1.lap == 1);
	}
}
