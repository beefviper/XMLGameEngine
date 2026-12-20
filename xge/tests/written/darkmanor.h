// darkmanor.h
// XML Game Engine
// author: beefviper
// date: Dec 6, 2026
//
// What darkmanor.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title and the candle at
// the door of the ground floor, the walls stopping it, a match lighting far
// and burning down, the light finding the key only past no wall, the key
// carried up the stairs and opening a locked door, a part of the locket
// found, a rat hunting the candle and one that catches it costing a life,
// a moth wandering, the draught upstairs, the locket brought back winning,
// the last life losing, and a pause. It shares no code with the engine, so
// this checks what happens, not every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <cmath>
#include <utility>

template <typename DarkManor>
void darkmanor_plays()
{
	using Key = sf::Keyboard::Key;
	using Screen = decltype(std::declval<const DarkManor&>().screen());
	using Sound = typename decltype(std::declval<DarkManor&>().takeSounds())::value_type;
	using Room = decltype(std::declval<DarkManor&>().room);
	using Look = decltype(std::declval<DarkManor&>().player.look);
	using MessageLook = decltype(std::declval<DarkManor&>().message.look);

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](DarkManor& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](DarkManor& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto heard = [](DarkManor& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	const auto playing = [&]()
	{
		DarkManor game;
		tap(game, Key::Num1);
		game.takeSounds();
		return game;
	};
	// the candle takes up the key, then climbs the ground floor's stairs
	const auto upWithKey = [&](DarkManor& game)
	{
		game.player.position = game.theKey.position;
		frames(game, 1);
		game.player.position = { 730, 95 };
		frames(game, 1);
	};

	SECTION("the title waits for 1; the candle starts at the door, the walls and the key unseen")
	{
		DarkManor game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.room == Room::Floor1);
		CHECK(game.player.position.x == 51);
		CHECK(game.player.position.y == 495);
		CHECK(game.player.lives == 9);
		CHECK(game.player.light == 40);
		CHECK(game.walls.size() > 50);
		frames(game, 1);
		CHECK_FALSE(game.theKey.seen);
		CHECK(std::any_of(game.walls.begin(), game.walls.end(), [&](const auto& wall) { return game.lit(wall); }));
		CHECK_FALSE(std::all_of(game.walls.begin(), game.walls.end(), [&](const auto& wall) { return game.lit(wall); }));
	}

	SECTION("a wall stops the candle")
	{
		DarkManor game = playing();
		game.player.position = { 45, 495 };
		game.key(Key::A, true);
		frames(game, 20);
		game.key(Key::A, false);
		CHECK(game.player.position.x >= 40);
	}

	SECTION("Space strikes a match: the light reaches far, then burns down to the candle's")
	{
		DarkManor game = playing();
		tap(game, Key::Space);
		CHECK(game.player.light == 260);
		CHECK(game.player.matches == 1);
		CHECK(heard(game, Sound::Strike));
		frames(game, 60);
		CHECK(game.player.light > 200);
		CHECK(game.player.light < 220);
		frames(game, 300);
		CHECK(game.player.light == 40);
	}

	SECTION("the light finds the key only past no wall, and it stays found")
	{
		DarkManor game = playing();
		game.player.position = { 211, 125 }; // over the key, a wall between
		tap(game, Key::Space);
		frames(game, 1);
		CHECK_FALSE(game.theKey.seen);
		game.player.position = { 211, 215 }; // just above it, nothing between
		frames(game, 1);
		CHECK(game.theKey.seen);
		game.player.position = { 51, 495 };
		frames(game, 300);
		CHECK(game.theKey.seen);
	}

	SECTION("the key goes with the candle up the stairs, and opens a locked door")
	{
		DarkManor game = playing();
		upWithKey(game);
		REQUIRE(game.room == Room::Floor2);
		CHECK(heard(game, Sound::Stairs));
		CHECK(game.theKey.inPlay);
		CHECK(std::abs(game.theKey.position.y - game.player.position.y) < 20);

		game.player.position = { 470, 250 }; // in the locked room, the door just right
		game.key(Key::D, true);
		frames(game, 20);
		game.key(Key::D, false);
		CHECK_FALSE(game.doorFloor2.inPlay);
		CHECK(heard(game, Sound::Unlock));

		// without it, the door holds
		game = playing();
		game.player.position = { 730, 95 };
		frames(game, 1);
		REQUIRE(game.room == Room::Floor2);
		game.player.position = { 470, 250 };
		game.key(Key::D, true);
		frames(game, 20);
		game.key(Key::D, false);
		CHECK(game.doorFloor2.inPlay);
		CHECK(game.player.position.x + game.player.size.x <= 497);
	}

	SECTION("a part of the locket is found")
	{
		DarkManor game = playing();
		game.player.position = { 730, 95 };
		frames(game, 1);
		REQUIRE(game.room == Room::Floor2);
		game.takeSounds();
		game.player.position = game.piece1.position;
		frames(game, 1);
		CHECK(game.player.parts == 1);
		CHECK_FALSE(game.piece1.inPlay);
		CHECK(heard(game, Sound::Found));
	}

	SECTION("the rat sets off the shortest way round the walls; one that catches the candle costs a life")
	{
		DarkManor game = playing();
		frames(game, 20);
		CHECK(game.ratFloor1.velocity.x < 0); // left, the way round the walls toward the candle
		CHECK(game.ratFloor1.velocity.y == 0);
		CHECK(game.ratFloor1.position.y == 452.5f); // down the middle of its lane

		tap(game, Key::Space);
		game.takeSounds();
		game.player.position = game.ratFloor1.position;
		frames(game, 1);
		CHECK(game.player.lives == 8);
		CHECK(game.player.light == 40);
		CHECK(game.player.look == Look::Scared);
		CHECK(heard(game, Sound::Caught));
		CHECK(game.ratFloor1.position.x == 608); // back where it started
		CHECK(game.ratFloor1.position.y == 452);
		game.player.position = { 51, 495 };
		frames(game, 60);
		CHECK(game.player.look != Look::Scared);
	}

	SECTION("a moth wanders the halls")
	{
		DarkManor game = playing();
		game.player.position = { 730, 95 };
		frames(game, 1);
		REQUIRE(game.room == Room::Floor2);
		const auto start = game.mothFloor2.position;
		frames(game, 60);
		CHECK(std::abs(game.mothFloor2.position.x - start.x) + std::abs(game.mothFloor2.position.y - start.y) > 50);
	}

	SECTION("upstairs the draught blows out the match now and then, and the shade comes through the walls")
	{
		DarkManor game = playing();
		game.player.position = { 730, 95 };
		frames(game, 1);
		game.player.position = { 50, 95 };
		frames(game, 1);
		REQUIRE(game.room == Room::Floor3);
		frames(game, 10);
		CHECK(game.shadeFloor3.velocity.x < 0);
		CHECK(game.shadeFloor3.velocity.y < 0);
		bool blown = false;
		for (int i = 0; i < 11 * 60 && !blown; ++i)
		{
			game.frame(sixtieth);
			blown = heard(game, Sound::Draught);
		}
		CHECK(blown);
	}

	SECTION("the whole locket brought back to the door wins; the last life lost loses; Space plays again")
	{
		DarkManor game = playing();
		game.player.parts = 3;
		game.player.position = { 45, 500 };
		frames(game, 1);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == MessageLook::Won);

		game = playing();
		game.player.lives = 1;
		game.player.position = game.ratFloor1.position;
		frames(game, 1);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == MessageLook::Lost);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.player.lives == 9);
	}

	SECTION("Pause stops the game and starts it again")
	{
		DarkManor game = playing();
		game.key(Key::D, true);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const float x = game.player.position.x;
		frames(game, 10);
		CHECK(game.player.position.x == x);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);
		frames(game, 1);
		CHECK(game.player.position.x > x);
		game.key(Key::D, false);
	}
}
