// tankduel.h
// XML Game Engine
// author: beefviper
// date: Dec 4, 2026
//
// What tankduel.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title and the yard as it
// starts, a tank driven the way it points and slowed to a stop, turned on
// the spot, its engine sounding while it is driven, one shell in the air
// from its gun, a hit scoring and knocking the other tank back, a shell
// stopped by a log, a tank turned back by one, the window's edges holding a
// tank, the duel's two minutes, a pause and a new game. It shares no code
// with the engine, so this checks what happens, not every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <cmath>
#include <utility>

template <typename TankDuel>
void tankduel_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Matchers::WithinAbs;
	using Screen = decltype(std::declval<const TankDuel&>().screen());
	using Sound = typename decltype(std::declval<TankDuel&>().takeSounds())::value_type;
	using WinnerLook = decltype(std::declval<TankDuel&>().winner.look);

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](TankDuel& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](TankDuel& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto hold = [&](TankDuel& game, Key key, int count)
	{
		game.key(key, true);
		frames(game, count);
		game.key(key, false);
	};
	const auto heard = [](TankDuel& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	const auto playing = [&]()
	{
		TankDuel game;
		tap(game, Key::Num1);
		game.takeSounds();
		return game;
	};

	SECTION("the title waits for 1; the yard as it starts")
	{
		TankDuel game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.walls.size() == 7);
		CHECK(game.tank1.position.x < game.tank2.position.x);
		CHECK(game.tank1.heading == 90);
		CHECK(game.tank2.heading == 270);
		CHECK(game.tank1.hits == 0);
		CHECK(game.tank2.hits == 0);
		CHECK(game.shell1s.empty());
	}

	SECTION("a tank drives the way it points, slows to a stop, and turns on the spot; its engine sounds while it drives")
	{
		TankDuel game = playing();
		const float startX = game.tank1.position.x;
		const float startY = game.tank1.position.y;
		game.key(Key::W, true);
		frames(game, 30);
		CHECK(game.engineSounding());
		game.key(Key::W, false);
		CHECK_FALSE(game.engineSounding());
		CHECK(game.tank1.position.x > startX + 30);
		CHECK_THAT(game.tank1.position.y, WithinAbs(startY, 0.5));
		frames(game, 60);
		CHECK(std::hypot(game.tank1.velocity.x, game.tank1.velocity.y) < 0.05f);

		const float forward = game.tank1.position.x;
		hold(game, Key::S, 30);
		frames(game, 60);
		CHECK(game.tank1.position.x < forward - 10);

		hold(game, Key::D, 30);
		CHECK_THAT(game.tank1.heading, WithinAbs(180, 0.5));
		const float y = game.tank1.position.y;
		hold(game, Key::W, 20);
		CHECK(game.tank1.position.y > y + 15);
	}

	SECTION("a shell flies from the gun, one at a time; a hit scores and knocks the other tank back")
	{
		TankDuel game = playing();
		game.walls.erase(game.walls.begin()); // the log between them
		tap(game, Key::F);
		CHECK(heard(game, Sound::Fire));
		REQUIRE(game.shell1s.size() == 1);
		CHECK_THAT(game.shell1s[0].velocity.x, WithinAbs(360, 0.01));
		CHECK_THAT(game.shell1s[0].velocity.y, WithinAbs(0, 0.01));
		frames(game, 1);
		CHECK(game.shell1s[0].position.x > game.tank1.position.x + game.tank1.size.x / 2);
		tap(game, Key::F);
		CHECK(game.shell1s.size() == 1);

		bool hit = false;
		for (int frame = 0; frame < 120 && !hit; ++frame)
		{
			frames(game, 1);
			hit = heard(game, Sound::Hit);
		}
		CHECK(hit);
		CHECK(game.tank1.hits == 1);
		CHECK(game.shell1s.empty());
		CHECK(game.tank2.velocity.x > 0);
		CHECK(game.tank2.heading == 270);
	}

	SECTION("a log stops a shell and turns a tank back; the window's edges hold a tank")
	{
		TankDuel game = playing();
		tap(game, Key::RShift);
		frames(game, 120);
		CHECK(game.shell2s.empty());
		CHECK(game.tank1.hits == 0);
		CHECK(game.tank2.hits == 0);

		const auto& wall = game.walls[0];
		game.key(Key::W, true);
		bool thud = false;
		for (int frame = 0; frame < 240; ++frame)
		{
			frames(game, 1);
			thud = heard(game, Sound::Thud) || thud;
		}
		game.key(Key::W, false);
		CHECK(thud);
		CHECK(game.tank1.position.x + game.tank1.size.x < wall.position.x + 20); // a little way in at most, held there

		game.tank2.velocity = { 2000, 0 };
		frames(game, 10);
		CHECK(game.tank2.position.x + game.tank2.size.x <= 640);
	}

	SECTION("after two minutes the most hits win; pause holds the yard; space starts again from the title")
	{
		TankDuel game = playing();
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const float x = game.tank1.position.x;
		hold(game, Key::W, 30);
		CHECK(game.tank1.position.x == x);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);

		game.tank2.hits = 3;
		frames(game, 119 * 60);
		CHECK(game.screen() == Screen::Playing);
		frames(game, 62);
		REQUIRE(game.screen() == Screen::Over);
		CHECK(game.winner.look == WinnerLook::White);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.tank2.hits == 0);
		CHECK(game.winner.look == WinnerLook::Draw);
	}
}
