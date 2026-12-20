// vinerun.h
// XML Game Engine
// author: beefviper
// date: Dec 6, 2026
//
// What vinerun.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): Ivy standing on the path,
// jumping once from the ground, running east into the next screen with the
// last left as it was, a relic taken, the mud catching Ivy and a life lost,
// a hippo stood on until it opens, the water drowning, the ladder climbed
// down to the crypt and up again, the fourth relic winning, and a pause. It
// shares no code with the engine, so this checks what happens, not every
// frame.

#pragma once

#include <catch2/catch_test_macros.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <utility>

template <typename VineRun>
void vinerun_plays()
{
	using Key = sf::Keyboard::Key;
	using Screen = decltype(std::declval<const VineRun&>().screen());
	using Sound = typename decltype(std::declval<VineRun&>().takeSounds())::value_type;
	using Room = decltype(std::declval<VineRun&>().room);
	using MessageLook = decltype(std::declval<VineRun&>().message.look);

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second
	constexpr float ground = 300 - 32; // Ivy's top, standing on the path

	const auto tap = [](VineRun& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](VineRun& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto heard = [](VineRun& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	const auto until = [](VineRun& game, auto done)
	{
		for (int i = 0; i < 600 && !done(); ++i) { game.frame(sixtieth); }
	};
	const auto playing = [&]()
	{
		VineRun game;
		tap(game, Key::Num1);
		game.wheels1.inPlay = false; // out of the way
		game.wheels2.inPlay = false;
		frames(game, 1);
		game.takeSounds();
		return game;
	};
	// the screen Ivy is on changed by walking off its east side
	const auto eastTo = [&](VineRun& game, Room room)
	{
		game.ivy.position = { 600, ground };
		game.key(Key::D, true);
		until(game, [&] { return game.room == room; });
		game.key(Key::D, false);
		frames(game, 1);
	};

	SECTION("the title waits for 1; Ivy stands on the path of the first screen")
	{
		VineRun game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.room == Room::Screen1);
		frames(game, 60);
		CHECK(game.ivy.position.y == ground);
		CHECK(game.ivy.grounded);
		CHECK(game.wheels1.inPlay);
		CHECK_FALSE(game.mud.inPlay);
	}

	SECTION("space jumps from the ground, not again in the air, and Ivy comes down on the path")
	{
		VineRun game = playing();
		tap(game, Key::Space);
		CHECK(heard(game, Sound::Jump));
		frames(game, 10);
		CHECK(game.ivy.position.y < ground - 20);
		tap(game, Key::Space);
		CHECK_FALSE(heard(game, Sound::Jump));
		frames(game, 60);
		CHECK(game.ivy.position.y == ground);
		CHECK(game.ivy.grounded);
	}

	SECTION("running east into the next screen; the last one waits")
	{
		VineRun game = playing();
		eastTo(game, Room::Screen2);
		REQUIRE(game.room == Room::Screen2);
		CHECK(game.ivy.position.x < 100);
		CHECK(game.mud.inPlay);
		CHECK(game.spiderScreen2.inPlay);
		CHECK(game.treasureScreen2.inPlay);
		CHECK_FALSE(game.treasureScreen1.inPlay);
		CHECK_FALSE(game.path.away);
	}

	SECTION("a relic taken scores the screen's worth and counts")
	{
		VineRun game = playing();
		game.ivy.position = { game.treasureScreen1.position.x, ground };
		frames(game, 1);
		CHECK_FALSE(game.treasureScreen1.inPlay);
		CHECK(game.status.found == 1);
		CHECK(game.status.score == 4000);
		CHECK(heard(game, Sound::Treasure));
	}

	SECTION("the mud catches Ivy: a flicker, a life gone, back at the start")
	{
		VineRun game = playing();
		eastTo(game, Room::Screen2);
		game.ivy.position = { game.mud.position.x + 10, ground };
		frames(game, 1);
		CHECK(game.screen() == Screen::Caught);
		CHECK(heard(game, Sound::Die));
		until(game, [&] { return game.screen() != Screen::Caught; });
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.status.lives == 2);
		CHECK(game.ivy.inPlay);
		CHECK(game.ivy.position.x == 24);
	}

	SECTION("a hippo holds Ivy up until it opens, and the pool drowns")
	{
		VineRun game = playing();
		eastTo(game, Room::Screen2);
		eastTo(game, Room::Screen3);
		REQUIRE(game.room == Room::Screen3);
		game.ivy.position = { game.hippos2.position.x + 7, game.hippos2.position.y - 40 };
		frames(game, 30);
		CHECK(game.ivy.grounded);
		CHECK(game.ivy.position.y == game.hippos2.position.y - 32);
		until(game, [&] { return game.screen() != Screen::Playing; });
		CHECK(game.screen() == Screen::Caught);
		CHECK(game.hippos2.look == decltype(game.hippos2.look)::Open);

		VineRun again = playing();
		eastTo(again, Room::Screen2);
		eastTo(again, Room::Screen3);
		again.ivy.position = { 236, 250 };
		until(again, [&] { return again.screen() != Screen::Playing; });
		CHECK(again.screen() == Screen::Caught);
	}

	SECTION("the ladder goes down to the crypt and up again while held")
	{
		VineRun game = playing();
		game.status.time = 999;
		eastTo(game, Room::Screen2);
		eastTo(game, Room::Screen3);
		eastTo(game, Room::Screen4);
		REQUIRE(game.room == Room::Screen4);
		game.spiderScreen4.inPlay = false;
		game.thorns.inPlay = false;
		game.ivy.position = { 311, ground };
		frames(game, 2);
		game.key(Key::S, true);
		frames(game, 5);
		CHECK(game.ivy.climbing);
		until(game, [&] { return !game.ivy.climbing; });
		game.key(Key::S, false);
		frames(game, 10);
		CHECK(game.ivy.position.y + game.ivy.size.y == 440);
		CHECK(game.ivy.grounded);

		game.key(Key::W, true);
		frames(game, 5);
		CHECK(game.ivy.climbing);
		until(game, [&] { return !game.ivy.climbing; });
		game.key(Key::W, false);
		frames(game, 10);
		CHECK(game.ivy.position.y == ground);
	}

	SECTION("the fourth relic wins; space plays again from the title")
	{
		VineRun game = playing();
		game.status.found = 3;
		game.ivy.position = { game.treasureScreen1.position.x, ground };
		frames(game, 2);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == MessageLook::Won);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.room == Room::Screen1);
		CHECK(game.treasureScreen1.inPlay);
	}

	SECTION("Pause stops the game and starts it again")
	{
		VineRun game = playing();
		game.key(Key::D, true);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const float x = game.ivy.position.x;
		frames(game, 10);
		CHECK(game.ivy.position.x == x);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);
		frames(game, 1);
		CHECK(game.ivy.position.x > x);
	}
}
