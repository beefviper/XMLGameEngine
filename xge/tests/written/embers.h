// embers.h
// XML Game Engine
// author: beefviper
// date: Nov 25, 2026
//
// What embers.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, the pail by keys
// and mouse, the imp pacing and turning, its embers every so often from
// under it, a catch, an ember on the ground taking a pail and every ember,
// the waves one after another, losing, winning, a pause and a new game. It
// shares no code with the engine, so this checks what happens, not every
// frame.

#pragma once

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <cmath>
#include <utility>

template <typename Embers>
void embers_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Matchers::WithinAbs;
	using Screen = decltype(std::declval<const Embers&>().screen());
	using Sound = typename decltype(std::declval<Embers&>().takeSounds())::value_type;
	using Ember = typename decltype(std::declval<Embers&>().embers)::value_type;
	using PailLook = decltype(std::declval<Embers&>().pail.look);
	using MessageLook = decltype(std::declval<Embers&>().message.look);

	constexpr float width = 800;
	constexpr float height = 600;
	constexpr float step = 540;
	constexpr float eaves = 104;
	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](Embers& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](Embers& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto heard = [](Embers& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	// Playing, with no ember falling and none due for a long while.
	const auto playing = [&]()
	{
		Embers game;
		tap(game, Key::Num1);
		game.embers.clear();
		game.imp.untilFire = 100;
		game.takeSounds();
		return game;
	};
	const auto emberAt = [](float x, float y)
	{
		Ember ember;
		ember.position = { x, y };
		ember.velocity = { 0, 150 };
		ember.size = { 24, 24 };
		return ember;
	};

	SECTION("the title waits for 1, and the first wave starts with its sound")
	{
		Embers game;
		CHECK(game.screen() == Screen::Title);
		frames(game, 30);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.wave().wave == 1);
		CHECK(heard(game, Sound::Wave));
	}

	SECTION("a stack of three pails at the bottom, the imp on the ridge")
	{
		Embers game;
		CHECK(game.pail.size.x == 110);
		CHECK(game.pail.size.y == 55);
		CHECK_THAT(game.pail.position.x, WithinAbs(width / 2 - 55, 0.01));
		CHECK_THAT(game.pail.position.y, WithinAbs(420, 0.01));
		CHECK(game.pail.look == PailLook::Three);
		CHECK(game.pail.pails == 3);
		CHECK(game.pail.score == 0);
		CHECK(game.imp.size.x == 48);
		CHECK(game.imp.size.y == 56);
		CHECK_THAT(game.imp.position.x, WithinAbs(width / 2 - 24, 0.01));
		CHECK_THAT(game.imp.position.y, WithinAbs(eaves - 56, 0.01));
		CHECK(std::abs(game.imp.velocity.x) == 150);
		CHECK(game.embers.empty());
	}

	SECTION("A and D or the arrows move the pails, and the sides hold them")
	{
		Embers game = playing();
		game.key(Key::A, true);
		frames(game, 30);
		CHECK_THAT(game.pail.position.x, WithinAbs(width / 2 - 55 - step / 2, 0.5));
		frames(game, 60);
		CHECK_THAT(game.pail.position.x, WithinAbs(0, 0.01));
		game.key(Key::A, false);
		game.key(Key::Right, true);
		frames(game, 120);
		CHECK_THAT(game.pail.position.x, WithinAbs(width - 110, 0.01));
	}

	SECTION("the mouse puts the pails' middle under it, inside the window")
	{
		Embers game = playing();
		game.mouse(300);
		CHECK_THAT(game.pail.position.x, WithinAbs(300 - 55, 0.01));
		game.mouse(10);
		CHECK_THAT(game.pail.position.x, WithinAbs(0, 0.01));
		game.mouse(width);
		CHECK_THAT(game.pail.position.x, WithinAbs(width - 110, 0.01));
	}

	SECTION("the imp paces the ridge, turning when it likes and at the walls")
	{
		Embers game = playing();
		int turns = 0;
		float way = game.imp.velocity.x;
		for (int i = 0; i < 600; ++i)
		{
			game.frame(sixtieth);
			CHECK(std::abs(game.imp.velocity.x) == 150);
			// a step or two past a wall at most, as it turns there
			CHECK(game.imp.position.x >= -6);
			CHECK(game.imp.position.x <= width - 48 + 6);
			CHECK_THAT(game.imp.position.y, WithinAbs(eaves - 56, 0.01));
			if (game.imp.velocity.x != way) { ++turns; }
			way = game.imp.velocity.x;
		}
		// ten seconds of a turn at most every 1.4
		CHECK(turns >= 7);
	}

	SECTION("an ember every drop seconds from under it, falling, ten at most")
	{
		Embers game;
		tap(game, Key::Num1);
		int count = 0;
		while (game.embers.empty() && count < 100)
		{
			game.frame(sixtieth);
			++count;
		}
		CHECK(std::abs(count - 42) <= 1);
		REQUIRE(game.embers.size() == 1);
		const auto& ember = game.embers.front();
		CHECK(ember.size.x == 24);
		CHECK(ember.size.y == 24);
		CHECK(ember.velocity.x == 0);
		CHECK(ember.velocity.y == 150);
		// from its middle, below it, moved on by the step
		CHECK(std::abs(ember.position.x + 12 - (game.imp.position.x + 24)) <= 3);
		CHECK_THAT(ember.position.y, WithinAbs(eaves + 150 * sixtieth, 0.5));

		// held up high, they pile to ten and no more
		for (int i = 0; i < 1200; ++i)
		{
			game.frame(sixtieth);
			for (auto& each : game.embers) { each.position.y = 200; }
		}
		CHECK(game.embers.size() == 10);
	}

	SECTION("an ember in the pails is the wave's points, and gone")
	{
		Embers game = playing();
		game.embers.push_back(emberAt(game.pail.position.x + 40, game.pail.position.y - 20));
		frames(game, 1);
		CHECK(game.pail.score == 1);
		CHECK(game.embers.empty());
		CHECK(heard(game, Sound::Hiss));
	}

	SECTION("an ember on the ground sets them all off, and takes a pail")
	{
		Embers game = playing();
		game.pail.position.x = 0;
		game.embers.push_back(emberAt(400, 300));
		game.embers.push_back(emberAt(600, height - 25));
		game.embers.push_back(emberAt(500, 200));
		frames(game, 1);
		CHECK(game.embers.empty());
		CHECK(heard(game, Sound::Blaze));
		CHECK(game.pail.pails == 2);
		CHECK(game.pail.look == PailLook::Two);
		CHECK(game.pail.size.y == 35);
		CHECK_THAT(game.pail.position.y, WithinAbs(420, 0.01));

		game.embers.push_back(emberAt(600, height - 25));
		frames(game, 1);
		CHECK(game.pail.look == PailLook::One);
		CHECK(game.pail.size.y == 15);
		CHECK(game.screen() == Screen::Playing);

		// the last one gone: game over
		game.embers.push_back(emberAt(600, height - 25));
		frames(game, 1);
		CHECK(game.pail.pails == 0);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == MessageLook::Lost);
		CHECK(heard(game, Sound::Gameover));
		// and nothing moves once it is over
		const float x = game.imp.position.x;
		frames(game, 30);
		CHECK(game.imp.position.x == x);
	}

	SECTION("the wave's score is the next wave: a quicker imp, worth more")
	{
		Embers game = playing();
		game.pail.score = 9;
		game.embers.push_back(emberAt(600, 300));
		game.embers.push_back(emberAt(game.pail.position.x + 40, game.pail.position.y - 20));
		frames(game, 1);
		CHECK(game.pail.score == 10);
		CHECK(game.wave().wave == 2);
		CHECK(game.embers.empty());
		CHECK(heard(game, Sound::Wave));
		CHECK(std::abs(game.imp.velocity.x) == 180);
		CHECK_THAT(game.imp.position.x, WithinAbs(width / 2 - 24, 0.01));
		game.imp.untilFire = 100;
		game.embers.push_back(emberAt(game.pail.position.x + 40, game.pail.position.y - 20));
		frames(game, 1);
		CHECK(game.pail.score == 12);
	}

	SECTION("through the eighth wave is a win")
	{
		Embers game = playing();
		const int paces[] = { 150, 180, 210, 240, 270, 300, 330, 360 };
		for (int wave = 1; wave < 8; ++wave)
		{
			CHECK(game.wave().wave == wave);
			CHECK(std::abs(game.imp.velocity.x) == static_cast<float>(paces[wave - 1]));
			game.pail.score = game.wave().upto;
			frames(game, 1);
		}
		CHECK(game.wave().wave == 8);
		CHECK(game.wave().upto == 2900);
		CHECK(game.screen() == Screen::Playing);
		game.takeSounds();
		game.pail.score = 2900;
		frames(game, 1);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == MessageLook::Won);
		CHECK(heard(game, Sound::Wave));
	}

	SECTION("Pause stops the game until Pause again")
	{
		Embers game = playing();
		game.key(Key::D, true);
		frames(game, 5);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const float pailX = game.pail.position.x;
		const float impX = game.imp.position.x;
		frames(game, 30);
		game.mouse(10);
		CHECK(game.pail.position.x == pailX);
		CHECK(game.imp.position.x == impX);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);
		frames(game, 1);
		CHECK(game.pail.position.x > pailX);
	}

	SECTION("Space after the end is a new game, from the title")
	{
		Embers game = playing();
		game.pail.score = 30;
		game.pail.pails = 1;
		game.pail.look = PailLook::One;
		game.embers.push_back(emberAt(600, height - 25));
		frames(game, 1);
		REQUIRE(game.screen() == Screen::Over);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.pail.score == 0);
		CHECK(game.pail.pails == 3);
		CHECK(game.pail.look == PailLook::Three);
		CHECK(game.pail.size.y == 55);
		CHECK(game.wave().wave == 1);
		CHECK(game.embers.empty());
	}
}
