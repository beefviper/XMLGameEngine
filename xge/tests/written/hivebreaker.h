// hivebreaker.h
// XML Game Engine
// author: beefviper
// date: Dec 6, 2026
//
// What hivebreaker.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, the guard turning
// toward the wasp and bursting it outside the haze but not in it, a life
// lost and everything back, the comb and the queen going up and down
// together, a bite of the comb bringing the stinger level with the wasp,
// its blast taking the queen and the comb coming back whole, the fury
// leaving the queen and flying at the wasp, the last life losing, and a
// pause. It shares no code with the engine, so this checks what happens,
// not every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <cmath>
#include <utility>

template <typename HiveBreaker>
void hivebreaker_plays()
{
	using Key = sf::Keyboard::Key;
	using Screen = decltype(std::declval<const HiveBreaker&>().screen());
	using Sound = typename decltype(std::declval<HiveBreaker&>().takeSounds())::value_type;

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](HiveBreaker& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](HiveBreaker& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto heard = [](HiveBreaker& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	const auto playing = [&]()
	{
		HiveBreaker game;
		tap(game, Key::Num1);
		game.takeSounds();
		return game;
	};

	SECTION("the title waits for 1; the wasp starts at the left, the comb whole")
	{
		HiveBreaker game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.wasp.position.x == 60);
		CHECK(game.player.lives == 4);
		CHECK(game.player.score == 0);
		CHECK(game.cells.size() == 40);
		CHECK(game.zone.size() == 10);
	}

	SECTION("the guard turns toward the wasp; in the haze it does nothing, out of it the wasp bursts")
	{
		HiveBreaker game = playing();
		game.wasp.position = { 100, 500 };
		frames(game, 30);
		CHECK(game.guard.velocity.y > 0.5f);

		game.wasp.position = { 320, 300 };
		game.guard.position = { 322, 302 };
		frames(game, 2);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.player.lives == 4);

		game.wasp.position = { 100, 300 };
		game.guard.position = { 104, 304 };
		frames(game, 2);
		CHECK(game.screen() == Screen::Hit);
		CHECK(heard(game, Sound::Hit));
		CHECK(game.player.lives == 4);
		frames(game, 90);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.player.lives == 3);
		CHECK(game.wasp.position.x == 60);
		CHECK(game.guard.position.x > 600);
	}

	SECTION("off the top, the wasp comes in at the bottom")
	{
		HiveBreaker game = playing();
		game.guard.position = { 700, 500 };
		game.wasp.position = { 100, 4 };
		game.key(Key::W, true);
		frames(game, 20);
		game.key(Key::W, false);
		CHECK(game.wasp.position.y > 400);
	}

	SECTION("the comb and the queen go up and down together, and turn round together")
	{
		HiveBreaker game = playing();
		game.guard.position = { 10, 10 };
		const float gap = game.queen.position.y - game.cells.front().position.y;
		const float top = game.cells.front().position.y;
		frames(game, 180);
		CHECK(game.cells.front().position.y > top + 100);
		CHECK(std::abs(game.queen.position.y - game.cells.front().position.y - gap) < 0.5f);
		frames(game, 300);
		CHECK(game.cells.front().velocity.y < 0);
		CHECK(game.queen.velocity.y < 0);
		CHECK(std::abs(game.queen.position.y - game.cells.front().position.y - gap) < 0.5f);
	}

	SECTION("a bite brings the stinger level with the wasp, and its blast takes the queen")
	{
		HiveBreaker game = playing();
		game.guard.position = { 10, 10 };
		tap(game, Key::Space);
		frames(game, 1);
		CHECK(game.darts.size() == 1);
		CHECK(game.blasts.empty());
		CHECK_FALSE(game.stinger.inPlay);
		game.darts.clear();

		const std::size_t whole = game.cells.size();
		game.wasp.position = game.cells.front().position - sf::Vector2f{ 26, 0 };
		game.key(Key::D, true);
		frames(game, 3);
		game.key(Key::D, false);
		CHECK(game.cells.size() < whole);
		CHECK(game.player.score >= 69);
		CHECK(heard(game, Sound::Nibble));
		REQUIRE(game.stinger.inPlay);
		CHECK(game.stinger.position.x == 0);
		game.wasp.position = { 120, 400 };
		frames(game, 2);
		CHECK(game.stinger.position.y == 404);

		tap(game, Key::Space);
		frames(game, 1);
		REQUIRE(game.blasts.size() == 1);
		CHECK_FALSE(game.stinger.inPlay);
		CHECK(heard(game, Sound::Stinger));

		game.blasts.front().position = { game.queen.position.x - 25, game.queen.position.y + 4 };
		frames(game, 5);
		CHECK_FALSE(game.queen.inPlay);
		CHECK(game.player.score >= 1069);
		CHECK(game.screen() == Screen::Destroyed);
		frames(game, 130);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.queen.inPlay);
		CHECK(game.cells.size() == whole);
	}

	SECTION("a dart takes a cell of the comb")
	{
		HiveBreaker game = playing();
		game.guard.position = { 10, 10 };
		const std::size_t whole = game.cells.size();
		game.wasp.position = { game.cells.front().position.x - 60, game.cells.front().position.y };
		tap(game, Key::Space);
		frames(game, 20);
		CHECK(game.cells.size() == whole - 1);
		CHECK(game.darts.empty());
	}

	SECTION("the fury leaves the queen after a while and flies at where the wasp is")
	{
		HiveBreaker game = playing();
		int waited = 0;
		for (; waited < 600 && game.furys.empty(); ++waited)
		{
			game.guard.position = { 10, 10 };
			frames(game, 1);
		}
		REQUIRE(game.furys.size() == 1);
		CHECK(waited >= 5 * 60 - 1);
		CHECK(heard(game, Sound::Fury));
		CHECK(game.furys.front().position.x > 600);
		CHECK(game.furys.front().velocity.x == 0);
		game.guard.position = { 10, 10 };
		frames(game, 61);
		REQUIRE(game.furys.size() == 1);
		CHECK(game.furys.front().velocity.x < -3);
	}

	SECTION("the last life lost, the game is over; Space plays again")
	{
		HiveBreaker game = playing();
		game.player.lives = 1;
		game.wasp.position = { 100, 300 };
		game.guard.position = { 104, 304 };
		frames(game, 2);
		CHECK(game.screen() == Screen::Hit);
		frames(game, 90);
		CHECK(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
	}

	SECTION("Pause stops everything until it is pressed again")
	{
		HiveBreaker game = playing();
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const float y = game.queen.position.y;
		frames(game, 30);
		CHECK(game.queen.position.y == y);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);
	}
}
