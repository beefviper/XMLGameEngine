// junkstorm.h
// XML Game Engine
// author: beefviper
// date: Dec 1, 2026
//
// What junkstorm.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, the tug sliding,
// its one steered zap, the junk sweeping across and wrapping round, each
// piece dripping on its own timer, a hit, a tug lost to a drip, to the junk
// or to the fuel running out, the gauge, the waves one after another with
// their fuel bonus, winning, losing, a pause and a new game. It shares no
// code with the engine, so this checks what happens, not every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <cmath>
#include <utility>

template <typename JunkStorm>
void junkstorm_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Matchers::WithinAbs;
	using Screen = decltype(std::declval<const JunkStorm&>().screen());
	using Sound = typename decltype(std::declval<JunkStorm&>().takeSounds())::value_type;
	using Junk = typename decltype(std::declval<JunkStorm&>().junk)::value_type;
	using Drip = typename decltype(std::declval<JunkStorm&>().drips)::value_type;
	using Look = decltype(std::declval<Junk&>().look);
	using MessageLook = decltype(std::declval<JunkStorm&>().message.look);

	constexpr float width = 640;
	constexpr float height = 480;
	constexpr float slide = 240;
	constexpr float full = 45;
	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](JunkStorm& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](JunkStorm& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto heard = [](JunkStorm& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	// Playing, with no piece of junk dripping for a long while.
	const auto calm = [](JunkStorm& game)
	{
		for (auto& piece : game.junk) { piece.untilFire = 100; }
	};
	const auto playing = [&]()
	{
		JunkStorm game;
		tap(game, Key::Num1);
		calm(game);
		game.takeSounds();
		return game;
	};
	// The junk far from the tug, still: nothing in its way.
	const auto parked = [](JunkStorm& game)
	{
		for (auto& piece : game.junk)
		{
			piece.position.y = 60;
			piece.velocity = {};
		}
	};
	const auto dripAt = [](float x, float y)
	{
		Drip drip;
		drip.position = { x, y };
		drip.velocity = { 0, 240 };
		drip.size = { 4, 8 };
		return drip;
	};

	SECTION("the title waits for 1, and the first wave starts with its sound")
	{
		JunkStorm game;
		CHECK(game.screen() == Screen::Title);
		frames(game, 30);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(heard(game, Sound::Wave));
	}

	SECTION("eight bolts in two rows, crossing to the right, the tug at the bottom with a full tank")
	{
		JunkStorm game;
		REQUIRE(game.junk.size() == 8);
		const float xs[] = { 40, 200, 360, 520, 120, 280, 440, 600 };
		for (std::size_t i = 0; i < 8; ++i)
		{
			const Junk& piece = game.junk[i];
			CHECK(piece.position.x == xs[i]);
			CHECK(piece.position.y == (i < 4 ? 80 : 150));
			CHECK(piece.velocity.x == 120);
			CHECK(piece.velocity.y == 0);
			CHECK(piece.size.x == 30);
			CHECK(piece.size.y == 18);
			CHECK(piece.look == Look::Wave1);
		}
		CHECK(game.player.size.x == 36);
		CHECK(game.player.size.y == 21);
		CHECK_THAT(game.player.position.x, WithinAbs(width / 2 - 18, 0.01));
		CHECK_THAT(game.player.position.y, WithinAbs(height - 21 - 40, 0.01));
		CHECK(game.player.lives == 3);
		CHECK(game.player.score == 0);
		CHECK(game.fuel.level == full);
		CHECK(game.zaps.empty());
		CHECK(game.drips.empty());
	}

	SECTION("A and D or the arrows slide the tug, and the sides hold it")
	{
		JunkStorm game = playing();
		parked(game);
		game.key(Key::A, true);
		frames(game, 30);
		CHECK_THAT(game.player.position.x, WithinAbs(width / 2 - 18 - slide / 2, 0.5));
		frames(game, 90);
		CHECK_THAT(game.player.position.x, WithinAbs(0, 0.01));
		game.key(Key::A, false);
		game.key(Key::Right, true);
		frames(game, 180);
		CHECK_THAT(game.player.position.x, WithinAbs(width - 36, 0.01));
	}

	SECTION("Space zaps one at a time, up from the tug's middle, steered with it")
	{
		JunkStorm game = playing();
		parked(game);
		tap(game, Key::Space);
		REQUIRE(game.zaps.size() == 1);
		CHECK(heard(game, Sound::Fire));
		CHECK(game.zaps[0].size.x == 3);
		CHECK(game.zaps[0].size.y == 14);
		CHECK(game.zaps[0].velocity.y == -540);
		CHECK_THAT(game.zaps[0].position.x, WithinAbs(game.player.position.x + 16.5f, 0.01));
		CHECK_THAT(game.zaps[0].position.y, WithinAbs(game.player.position.y, 0.01));
		tap(game, Key::Space);
		CHECK(game.zaps.size() == 1);

		game.key(Key::D, true);
		frames(game, 20);
		REQUIRE(game.zaps.size() == 1);
		CHECK_THAT(game.zaps[0].position.x, WithinAbs(game.player.position.x + 16.5f, 0.01));
		CHECK_THAT(game.zaps[0].position.y, WithinAbs(height - 61 - 540 * 20 * sixtieth, 0.5));
		game.key(Key::D, false);
		// off the top it is gone, and another may go
		frames(game, 40);
		CHECK(game.zaps.empty());
		tap(game, Key::Space);
		CHECK(game.zaps.size() == 1);
	}

	SECTION("a zap meeting a piece of junk scores the wave's points and leaves a burst")
	{
		JunkStorm game = playing();
		parked(game);
		game.junk[0].position = { game.player.position.x, game.player.position.y - 60 };
		tap(game, Key::Space);
		game.takeSounds();
		frames(game, 8);
		CHECK(game.junk.size() == 7);
		CHECK(game.zaps.empty());
		CHECK(game.player.score == 20);
		CHECK(heard(game, Sound::Hit));
		CHECK(game.booms.size() == 1);
		// the burst plays once through, then is gone
		frames(game, 30);
		CHECK(game.booms.empty());
	}

	SECTION("each piece drips from under it, in 2 to 5 seconds, six drips at most")
	{
		JunkStorm game;
		tap(game, Key::Num1);
		parked(game);
		for (const Junk& piece : game.junk)
		{
			CHECK(piece.untilFire >= 2);
			CHECK(piece.untilFire <= 5);
		}
		Junk& first = game.junk[0];
		first.untilFire = 0.5f;
		for (std::size_t i = 1; i < game.junk.size(); ++i) { game.junk[i].untilFire = 100; }
		frames(game, 31);
		REQUIRE(game.drips.size() == 1);
		const Drip& drip = game.drips[0];
		CHECK(drip.size.x == 4);
		CHECK(drip.size.y == 8);
		CHECK(drip.velocity.x == 0);
		CHECK(drip.velocity.y == 240);
		CHECK_THAT(drip.position.x, WithinAbs(first.position.x + 15 - 2, 0.01));
		CHECK(std::abs(drip.position.y - (first.position.y + 18)) <= 10);
		CHECK(first.untilFire >= 1.5f);
		CHECK(first.untilFire <= 5);

		// held up high, they pile to six and no more
		for (Junk& each : game.junk) { each.untilFire = 0.1f; }
		for (int i = 0; i < 1200; ++i)
		{
			game.frame(sixtieth);
			for (auto& each : game.drips) { each.position.y = 200; }
		}
		CHECK(game.drips.size() == 6);
	}

	SECTION("the junk goes off one side and comes back on the other")
	{
		JunkStorm game = playing();
		game.junk.resize(1);
		Junk& piece = game.junk[0];
		piece.position = { width - 1, 60 };
		frames(game, 1);
		CHECK_THAT(piece.position.x, WithinAbs(width + 1 - width - 30, 0.01));
		piece.velocity.x = -120;
		piece.position.x = -29;
		frames(game, 1);
		CHECK_THAT(piece.position.x, WithinAbs(-31 + width + 30, 0.01));
	}

	SECTION("junk coming down at a slant bounces off the bottom and the top")
	{
		JunkStorm game = playing();
		game.junk.resize(1);
		Junk& piece = game.junk[0];
		piece.position = { 20, height - 18 };
		piece.velocity = { 120, 60 };
		frames(game, 1);
		CHECK(piece.velocity.y == -60);
		piece.position.y = -1;
		frames(game, 1);
		CHECK(piece.velocity.y == 60);
	}

	SECTION("a drip on the tug bursts it, and only then is a tug gone")
	{
		JunkStorm game = playing();
		parked(game);
		game.fuel.level = 20;
		game.drips.push_back(dripAt(game.player.position.x + 16, game.player.position.y));
		game.drips.push_back(dripAt(100, 100));
		frames(game, 1);
		CHECK_FALSE(game.player.inPlay);
		CHECK(heard(game, Sound::Lost));
		CHECK(game.wrecks.size() == 1);
		CHECK(game.player.lives == 3);
		// the keys do nothing while it bursts
		const float x = game.player.position.x;
		game.key(Key::A, true);
		tap(game, Key::Space);
		frames(game, 30);
		CHECK(game.zaps.empty());
		CHECK(game.player.position.x == x);
		game.key(Key::A, false);
		frames(game, 50);
		CHECK(game.wrecks.empty());
		CHECK(game.player.inPlay);
		CHECK(game.player.lives == 2);
		CHECK(game.drips.empty());
		CHECK(game.fuel.level > full - 0.5f);
		CHECK_THAT(game.player.position.x, WithinAbs(width / 2 - 18, 0.01));
	}

	SECTION("flying into the junk loses a tug too")
	{
		JunkStorm game = playing();
		parked(game);
		game.junk[0].position = { game.player.position.x, game.player.position.y + 4 };
		frames(game, 1);
		CHECK_FALSE(game.player.inPlay);
		CHECK(game.wrecks.size() == 1);
	}

	SECTION("the fuel runs down, the gauge's cover slides with it, and an empty tank loses a tug")
	{
		JunkStorm game = playing();
		parked(game);
		frames(game, 630);
		CHECK_THAT(game.fuel.level, WithinAbs(full - 10.5f, 0.05));
		// the cover over what is spent: barleft (140) plus the bar (360) by
		// the whole seconds of fuel left
		CHECK_THAT(game.cover.position.x, WithinAbs(140 + 360 * 35 / full, 0.5));
		CHECK_THAT(game.cover.position.y, WithinAbs(height - 24, 0.01));
		CHECK(game.player.inPlay);
		frames(game, 60 * 35);
		CHECK_FALSE(game.player.inPlay);
		CHECK(game.wrecks.size() == 1);
		frames(game, 80);
		CHECK(game.player.lives == 2);
		CHECK(game.fuel.level > full - 1);
	}

	SECTION("the wave cleared: the fuel left a bonus, and the next wave of soup cans coming down")
	{
		JunkStorm game = playing();
		game.fuel.level = 12.4f;
		game.drips.push_back(dripAt(100, 100));
		game.junk.clear();
		frames(game, 1);
		CHECK(game.player.score == 130);
		CHECK(heard(game, Sound::Wave));
		CHECK(game.wave().points == 30);
		CHECK(game.fuel.level == full);
		CHECK(game.drips.empty());
		REQUIRE(game.junk.size() == 8);
		for (const Junk& piece : game.junk)
		{
			CHECK(piece.look == Look::Wave2);
			CHECK(piece.velocity.x == 120);
			CHECK(piece.velocity.y == 60);
			CHECK(piece.size.x == 24);
			CHECK(piece.size.y == 21);
		}
		CHECK(game.junk[0].position.y == 60);
		CHECK(game.junk[4].position.y == 140);
	}

	SECTION("clearing the eighth wave wins")
	{
		JunkStorm game = playing();
		const float speeds[][2] = { { 120, 0 }, { 120, 60 }, { -180, 0 }, { 180, 120 }, { -180, 90 }, { 240, 0 }, { -180, 150 }, { 240, 120 } };
		for (int wave = 0; wave < 7; ++wave)
		{
			CHECK(game.wave().points == 20 + 10 * wave);
			REQUIRE(game.junk.size() == 8);
			CHECK(game.junk[0].velocity.x == speeds[wave][0]);
			CHECK(game.junk[0].velocity.y == speeds[wave][1]);
			game.junk.clear();
			frames(game, 1);
			CHECK(game.screen() == Screen::Playing);
		}
		CHECK(game.wave().points == 90);
		CHECK(game.junk[0].look == Look::Wave8);
		game.takeSounds();
		game.junk.clear();
		frames(game, 1);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == MessageLook::Won);
		CHECK(heard(game, Sound::Wave));
	}

	SECTION("out of tugs, the game is over")
	{
		JunkStorm game = playing();
		game.player.lives = 1;
		game.drips.push_back(dripAt(game.player.position.x + 16, game.player.position.y));
		frames(game, 100);
		CHECK(game.player.lives == 0);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == MessageLook::Lost);
		const float x = game.junk[1].position.x;
		frames(game, 30);
		CHECK(game.junk[1].position.x == x);
	}

	SECTION("Pause stops the game until Pause again")
	{
		JunkStorm game = playing();
		frames(game, 5);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const float x = game.junk[0].position.x;
		const float fuel = game.fuel.level;
		frames(game, 30);
		CHECK(game.junk[0].position.x == x);
		CHECK(game.fuel.level == fuel);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);
		frames(game, 1);
		CHECK(game.junk[0].position.x > x);
	}

	SECTION("Space after the end is a new game, from the title")
	{
		JunkStorm game = playing();
		game.player.score = 300;
		game.junk.clear();
		frames(game, 1);
		game.player.lives = 0;
		frames(game, 1);
		REQUIRE(game.screen() == Screen::Over);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.player.score == 0);
		CHECK(game.player.lives == 3);
		CHECK(game.fuel.level == full);
		CHECK(game.wave().points == 20);
		REQUIRE(game.junk.size() == 8);
		CHECK(game.junk[0].look == Look::Wave1);
	}
}
