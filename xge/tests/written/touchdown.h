// touchdown.h
// XML Game Engine
// author: beefviper
// date: Dec 5, 2026
//
// What touchdown.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title and the pod as it
// starts, falling, turned left and right, its engine pushing the way it
// points and burning fuel while it sounds, a gentle upright landing on a
// pad scoring what the pad is worth before the next pod, a leaning one
// breaking into scrap under a message and costing fuel, the tanks running
// dry ending the game, and a pause. It shares no code with the engine, so
// this checks what happens, not every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <utility>

template <typename Touchdown>
void touchdown_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Matchers::WithinAbs;
	using Screen = decltype(std::declval<const Touchdown&>().screen());
	using Sound = typename decltype(std::declval<Touchdown&>().takeSounds())::value_type;

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](Touchdown& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](Touchdown& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto heard = [](Touchdown& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	const auto playing = [&]()
	{
		Touchdown game;
		tap(game, Key::Num1);
		game.takeSounds();
		return game;
	};
	// the pod held still 20 pixels over the middle of the 2X pad, leaning so far
	const auto overPad = [&](float heading)
	{
		Touchdown game = playing();
		game.pod.position = { 278, 491 };
		game.pod.velocity = { 0, 0 };
		game.pod.heading = heading;
		return game;
	};
	const auto until = [](Touchdown& game, auto done)
	{
		for (int i = 0; i < 600 && !done(); ++i) { game.frame(sixtieth); }
	};

	SECTION("the title waits for 1; the pod starts at the top, full of fuel")
	{
		Touchdown game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(heard(game, Sound::Start));
		CHECK(game.pod.position.y == 40);
		CHECK(game.pod.position.x >= 40);
		CHECK(game.pod.position.x <= 300);
		CHECK(game.pod.velocity.x >= 30);
		CHECK(game.pod.heading == 0);
		CHECK(game.pod.fuel == 1000);
		CHECK(game.status.score == 0);
	}

	SECTION("the pod falls faster and faster, and turns either way")
	{
		Touchdown game = playing();
		frames(game, 60);
		CHECK_THAT(game.pod.velocity.y, WithinAbs(36, 0.5));
		CHECK(game.pod.position.y > 40);

		game.key(Key::Right, true);
		frames(game, 30);
		game.key(Key::Right, false);
		CHECK_THAT(game.pod.heading, WithinAbs(90, 0.5));

		game.key(Key::A, true);
		frames(game, 60);
		game.key(Key::A, false);
		CHECK_THAT(game.pod.heading, WithinAbs(270, 0.5));
	}

	SECTION("the engine pushes the way the pod points, burning fuel and sounding while held; dry, it does nothing")
	{
		Touchdown game = playing();
		game.pod.position.y = 300;
		game.pod.velocity = { 0, 0 };
		game.key(Key::Up, true);
		CHECK(game.thrustSounding());
		frames(game, 30);
		CHECK(game.pod.velocity.y < 0);
		CHECK_THAT(game.pod.fuel, WithinAbs(970, 0.5));
		game.key(Key::Up, false);
		CHECK_FALSE(game.thrustSounding());

		game.pod.fuel = 0;
		game.pod.velocity = { 0, 0 };
		game.key(Key::W, true);
		CHECK_FALSE(game.thrustSounding());
		frames(game, 30);
		game.key(Key::W, false);
		CHECK(game.pod.velocity.y > 0);
		CHECK(game.pod.fuel == 0);
	}

	SECTION("set down upright and slowly on a pad, the pod scores its worth and the next pod comes")
	{
		Touchdown game = overPad(0);
		until(game, [&] { return game.screen() != Screen::Playing; });
		CHECK(game.screen() == Screen::Landed);
		CHECK(heard(game, Sound::Land));
		CHECK(game.status.score == 100);
		CHECK(game.pod.velocity.y == 0);
		const float fuel = game.pod.fuel;

		frames(game, 140);
		CHECK(game.screen() == Screen::Landed);
		frames(game, 20);
		CHECK(game.screen() == Screen::Playing);
		frames(game, 1);
		CHECK(game.pod.position.y < 100);
		CHECK(game.pod.fuel == fuel);
		CHECK(game.status.score == 100);
	}

	SECTION("leaning, the pod is scrap: a message, less fuel, then the next pod")
	{
		Touchdown game = overPad(45);
		until(game, [&] { return !game.pod.inPlay; });
		CHECK_FALSE(game.pod.inPlay);
		CHECK(game.scraps.size() == 4);
		frames(game, 1);
		CHECK(heard(game, Sound::Crash));
		CHECK(game.wrecked.inPlay);
		CHECK(game.pod.fuel == 800);
		CHECK(game.status.score == 0);
		CHECK(game.screen() == Screen::Playing);

		frames(game, 155);
		CHECK_FALSE(game.wrecked.inPlay);
		CHECK(game.pod.inPlay);
		CHECK(game.pod.position.y < 100);
		CHECK(game.pod.fuel == 800);
		CHECK(game.scraps.empty());
	}

	SECTION("the tanks run dry: the game is over, and space starts again from the title")
	{
		Touchdown game = overPad(45);
		game.pod.fuel = 150;
		until(game, [&] { return game.screen() != Screen::Playing; });
		CHECK(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.pod.fuel == 1000);
	}

	SECTION("Pause stops the game and starts it again")
	{
		Touchdown game = playing();
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const float y = game.pod.position.y;
		frames(game, 10);
		CHECK(game.pod.position.y == y);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);
		frames(game, 1);
		CHECK(game.pod.position.y > y);
	}
}
