// sparring.h
// XML Game Engine
// author: beefviper
// date: Dec 4, 2026
//
// What sparring.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, stepping and the
// ring's edges, a jab or a guard thrown only from the guard, the fist out
// only in the middle of the jab, a jab on the body scoring and knocking the
// other back reeling, a guarded jab only knocking back, no point while
// reeling, bodies shoving apart, ten points the win, a pause and a new
// game. It shares no code with the engine, so this checks what happens, not
// every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <utility>

template <typename Sparring>
void sparring_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Matchers::WithinAbs;
	using Screen = decltype(std::declval<const Sparring&>().screen());
	using Sound = typename decltype(std::declval<Sparring&>().takeSounds())::value_type;
	using BoxerLook = decltype(std::declval<Sparring&>().boxer1.look);
	using WinnerLook = decltype(std::declval<Sparring&>().winner.look);

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](Sparring& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](Sparring& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto heard = [](Sparring& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	const auto playing = [&]()
	{
		Sparring game;
		tap(game, Key::Num1);
		game.takeSounds();
		return game;
	};
	// player 1 in reach of player 2: its fist out lands on the other's body
	const auto inReach = [](Sparring& game)
	{
		game.boxer1.position.x = 370;
		game.boxer2.position.x = 400;
	};

	SECTION("the title waits for 1; the boxers start apart on guard")
	{
		Sparring game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.boxer1.position.x == 180);
		CHECK(game.boxer2.position.x == 400);
		CHECK(game.boxer1.look == BoxerLook::Guard);
		CHECK(game.boxer1.points == 0);
		CHECK(game.boxer2.points == 0);
	}

	SECTION("A and D step; the ring's edges hold")
	{
		Sparring game = playing();
		const float at = game.boxer1.position.x;
		game.key(Key::D, true);
		frames(game, 30);
		game.key(Key::D, false);
		CHECK_THAT(game.boxer1.position.x - at, WithinAbs(120, 0.5));
		game.key(Key::A, true);
		frames(game, 120);
		game.key(Key::A, false);
		CHECK(game.boxer1.position.x == 0);
		game.key(Key::Right, true);
		frames(game, 120);
		CHECK(game.boxer2.position.x == 640 - game.boxer2.size.x);
	}

	SECTION("a jab is thrown only from the guard, and goes back to it")
	{
		Sparring game = playing();
		tap(game, Key::W);
		CHECK(heard(game, Sound::Swish));
		CHECK(game.boxer1.look == BoxerLook::Jab);
		frames(game, 2);
		tap(game, Key::W); // not again mid-jab
		tap(game, Key::S); // nor a guard
		CHECK_FALSE(heard(game, Sound::Swish));
		CHECK(game.boxer1.look == BoxerLook::Jab);
		frames(game, 17);
		CHECK(game.boxer1.look == BoxerLook::Jab);
		frames(game, 1);
		CHECK(game.boxer1.look == BoxerLook::Guard);
		tap(game, Key::Down);
		CHECK(game.boxer2.look == BoxerLook::Guarding);
	}

	SECTION("a jab on the body scores, sets the other reeling and knocks it back; no point while reeling")
	{
		Sparring game = playing();
		inReach(game);
		tap(game, Key::W);
		game.takeSounds();
		frames(game, 3); // the fist not out yet
		CHECK(game.boxer1.points == 0);
		frames(game, 1);
		CHECK(heard(game, Sound::Smack));
		CHECK(game.boxer1.points == 1);
		CHECK(game.boxer2.points == 0);
		CHECK(game.boxer2.look == BoxerLook::Reeling);
		CHECK(game.boxer2.position.x == 430);

		game.boxer2.position.x = 400; // back in reach while the fist is still out
		frames(game, 1);
		CHECK(game.boxer1.points == 1);
		CHECK(game.boxer2.position.x == 430);
	}

	SECTION("the fist is out only in the middle of the jab")
	{
		Sparring game = playing();
		tap(game, Key::W);
		frames(game, 14);
		inReach(game);
		frames(game, 1);
		CHECK(game.boxer1.points == 0);
		CHECK(game.boxer2.position.x == 400);
	}

	SECTION("a jab into a raised guard only knocks it back")
	{
		Sparring game = playing();
		inReach(game);
		tap(game, Key::Down);
		tap(game, Key::W);
		game.takeSounds();
		frames(game, 4);
		CHECK(heard(game, Sound::Thud));
		CHECK(game.boxer1.points == 0);
		CHECK(game.boxer2.look == BoxerLook::Guarding);
		CHECK(game.boxer2.position.x == 430);
	}

	SECTION("player 2 jabs the other way")
	{
		Sparring game = playing();
		inReach(game);
		tap(game, Key::Up);
		frames(game, 4);
		CHECK(game.boxer2.points == 1);
		CHECK(game.boxer1.look == BoxerLook::Reeling);
		CHECK(game.boxer1.position.x == 340);
	}

	SECTION("two bodies that meet push apart")
	{
		Sparring game = playing();
		game.boxer1.position.x = 390;
		game.boxer2.position.x = 400;
		frames(game, 1);
		CHECK(game.boxer1.position.x == 386);
		CHECK(game.boxer2.position.x == 404);
	}

	SECTION("ten points wins")
	{
		Sparring game = playing();
		game.boxer1.points = 10;
		frames(game, 1);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.winner.look == WinnerLook::Player1);
		CHECK(heard(game, Sound::Bell));

		Sparring other = playing();
		other.boxer2.points = 10;
		frames(other, 1);
		CHECK(other.screen() == Screen::Over);
		CHECK(other.winner.look == WinnerLook::Player2);
	}

	SECTION("pause holds the ring; space on the end screen starts again from the title")
	{
		Sparring game = playing();
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		game.key(Key::D, true);
		frames(game, 30);
		game.key(Key::D, false);
		CHECK(game.boxer1.position.x == 180);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);

		game.boxer1.points = 10;
		frames(game, 1);
		REQUIRE(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.boxer1.points == 0);
		CHECK(game.boxer1.position.x == 180);
	}
}
