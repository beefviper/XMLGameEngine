// cueball.h
// XML Game Engine
// author: beefviper
// date: Dec 4, 2026
//
// What cueball.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title and the table as
// racked, the cue tip steered and held in the window, the tip knocking the
// white ball off at twice its speed, a straight hit stopping the white ball
// dead, a thin cut sending both off at an angle, the cloth halving a speed
// in its half-life, a cushion turning a ball back, a ball in a pocket
// scoring and gone, the white ball in one costing a point and back on its
// spot, a cleared table won, the time running out, a pause and a new game.
// It shares no code with the engine, so this checks what happens, not every
// frame.

#pragma once

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <utility>

template <typename CueBall>
void cueball_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Matchers::WithinAbs;
	using Screen = decltype(std::declval<const CueBall&>().screen());
	using Sound = typename decltype(std::declval<CueBall&>().takeSounds())::value_type;
	using MessageLook = decltype(std::declval<CueBall&>().message.look);

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](CueBall& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](CueBall& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto heard = [](CueBall& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	const auto playing = [&]()
	{
		CueBall game;
		tap(game, Key::Num1);
		game.takeSounds();
		return game;
	};
	// only the first of the rack left, at 500, 288, and the cue tip out of the way
	const auto oneBall = [](CueBall& game)
	{
		game.rack.resize(1);
		game.cue.position = { 100, 100 };
	};

	SECTION("the title waits for 1; the table as racked")
	{
		CueBall game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.rack.size() == 6);
		CHECK(game.cueball.position.x == 200);
		CHECK(game.cueball.position.y == 288);
		CHECK(game.cueball.size.x == 24);
		CHECK(game.cue.size.x == 14);
		CHECK(game.pockets.size() == 6);
		CHECK(game.cushions.size() == 4);
		CHECK(game.player.score == 0);
		CHECK(game.player.time == 120);
	}

	SECTION("W A S D steer the cue tip, the window's edges hold it")
	{
		CueBall game = playing();
		game.key(Key::W, true);
		frames(game, 30);
		game.key(Key::W, false);
		CHECK_THAT(game.cue.position.y, WithinAbs(293 - 120, 0.5));
		game.key(Key::A, true);
		frames(game, 120);
		game.key(Key::A, false);
		CHECK(game.cue.position.x == 0);
	}

	SECTION("the tip knocks the white ball off at twice its speed and goes on")
	{
		CueBall game = playing();
		game.key(Key::D, true);
		frames(game, 12);
		CHECK(heard(game, Sound::Click));
		CHECK(game.cueball.velocity.x > 400);
		CHECK_THAT(game.cueball.velocity.y, WithinAbs(0, 0.01));
		CHECK(game.cue.velocity.x == 240);
	}

	SECTION("a straight hit stops the white ball dead and sends the other on")
	{
		CueBall game = playing();
		oneBall(game);
		game.cueball.position = { 475, 288 };
		game.cueball.velocity = { 300, 0 };
		frames(game, 1);
		CHECK(heard(game, Sound::Click));
		CHECK_THAT(game.cueball.velocity.x, WithinAbs(0, 0.5));
		CHECK(game.rack[0].velocity.x > 290);
		CHECK_THAT(game.rack[0].velocity.y, WithinAbs(0, 0.01));
	}

	SECTION("a thin cut sends both off at an angle")
	{
		CueBall game = playing();
		oneBall(game);
		game.cueball.position = { 478, 274 };
		game.cueball.velocity = { 300, 0 };
		frames(game, 1);
		CHECK(game.rack[0].velocity.x > 0);
		CHECK(game.rack[0].velocity.y > 0);
		CHECK(game.cueball.velocity.x > 0);
		CHECK(game.cueball.velocity.y < 0);
	}

	SECTION("the cloth halves a speed in its half-life")
	{
		CueBall game = playing();
		game.cue.position = { 100, 100 };
		game.cueball.velocity = { 300, 0 };
		frames(game, 58);
		CHECK_THAT(game.cueball.velocity.x, WithinAbs(150, 3));
	}

	SECTION("a cushion turns a ball back")
	{
		CueBall game = playing();
		game.cueball.position = { 300, 22 };
		game.cueball.velocity = { 0, -200 };
		frames(game, 1);
		CHECK(heard(game, Sound::Cushion));
		CHECK(game.cueball.velocity.y > 0);
	}

	SECTION("a ball in a pocket scores and is gone; the white ball in one costs a point and goes back to its spot")
	{
		CueBall game = playing();
		game.rack[0].position = { 18, 18 };
		frames(game, 1);
		CHECK(heard(game, Sound::Drop));
		CHECK(game.rack.size() == 5);
		CHECK(game.player.score == 1);

		game.cueball.position = { 18, 18 };
		game.cueball.velocity = { -100, -100 };
		frames(game, 1);
		CHECK(heard(game, Sound::Scratch));
		CHECK(game.player.score == 0);
		CHECK(game.cueball.position.x == 200);
		CHECK(game.cueball.position.y == 288);
		CHECK(game.cueball.velocity.x == 0);
	}

	SECTION("the table cleared wins; the time running out loses")
	{
		CueBall game = playing();
		game.rack.clear();
		frames(game, 1);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == MessageLook::Won);

		CueBall other = playing();
		other.player.time = 1;
		frames(other, 59);
		CHECK(other.screen() == Screen::Playing);
		frames(other, 2);
		CHECK(other.screen() == Screen::Over);
		CHECK(other.message.look == MessageLook::Lost);
	}

	SECTION("pause holds the table; space on the end screen starts again from the title")
	{
		CueBall game = playing();
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		game.key(Key::D, true);
		frames(game, 30);
		game.key(Key::D, false);
		CHECK(game.cue.position.x == 150);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);

		game.rack.clear();
		frames(game, 1);
		REQUIRE(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.rack.size() == 6);
		CHECK(game.player.time == 120);
	}
}
