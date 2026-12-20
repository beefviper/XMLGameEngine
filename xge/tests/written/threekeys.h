// threekeys.h
// XML Game Engine
// author: beefviper
// date: Dec 6, 2026
//
// What threekeys.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title and the hero in
// front of the sun tower, the ways east and west between rooms with what is
// left behind waiting, the walls and the door stopping the hero, a thing
// carried, put down and not taken up again until walked off, the sun key
// opening the door and the arch into the hall and out, a troll woken by the
// hero coming near and chasing it, caught ending the game, the sword
// felling a troll, the star key brought home winning, and a pause. It
// shares no code with the engine, so this checks what happens, not every
// frame.

#pragma once

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <utility>

template <typename ThreeKeys>
void threekeys_plays()
{
	using Key = sf::Keyboard::Key;
	using Screen = decltype(std::declval<const ThreeKeys&>().screen());
	using Sound = typename decltype(std::declval<ThreeKeys&>().takeSounds())::value_type;
	using Room = decltype(std::declval<ThreeKeys&>().room);
	using TrollLook = decltype(std::declval<ThreeKeys&>().lump.look);
	using MessageLook = decltype(std::declval<ThreeKeys&>().message.look);

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](ThreeKeys& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](ThreeKeys& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto heard = [](ThreeKeys& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	const auto until = [](ThreeKeys& game, auto done)
	{
		for (int i = 0; i < 600 && !done(); ++i) { game.frame(sixtieth); }
	};
	const auto playing = [&]()
	{
		ThreeKeys game;
		tap(game, Key::Num1);
		game.takeSounds();
		return game;
	};
	// held down a key until the hero is in another room
	const auto walkTo = [&](ThreeKeys& game, Key key, Room room)
	{
		game.key(key, true);
		until(game, [&] { return game.room == room; });
		game.key(key, false);
	};
	// a thing brought into the room the hero is in, at a place
	const auto bring = [](auto& thing, Room room, float x, float y)
	{
		thing.room = room;
		thing.inPlay = true;
		thing.away = false;
		thing.position = { x, y };
	};

	SECTION("the title waits for 1; the hero starts before the sun tower, the rest of the valley waiting")
	{
		ThreeKeys game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(heard(game, Sound::Start));
		CHECK(game.room == Room::Suntower);
		CHECK(game.hero.position.y == 400);
		CHECK(game.sword.inPlay);
		CHECK(game.sundoor.inPlay);
		CHECK_FALSE(game.sunkey.inPlay);
		CHECK_FALSE(game.lump.inPlay);
	}

	SECTION("east to the meadow and back west; what is left waits as it was")
	{
		ThreeKeys game = playing();
		walkTo(game, Key::D, Room::Meadow);
		REQUIRE(game.room == Room::Meadow);
		CHECK(game.hero.position.x < 100);
		CHECK(game.lump.inPlay);
		CHECK(game.sunkey.inPlay);
		CHECK_FALSE(game.sword.inPlay);
		CHECK_FALSE(game.sun.inPlay);

		walkTo(game, Key::Left, Room::Suntower);
		REQUIRE(game.room == Room::Suntower);
		CHECK(game.hero.position.x > 500);
		CHECK(game.sword.inPlay);
		CHECK_FALSE(game.lump.inPlay);
		CHECK(game.lump.look == TrollLook::Asleep);
	}

	SECTION("the door and the tower stop the hero where they are drawn")
	{
		ThreeKeys game = playing();
		game.hero.position = { 315, 300 };
		game.key(Key::Up, true);
		frames(game, 60);
		CHECK(game.hero.position.y > 195);
		CHECK(game.hero.position.y < 205);
		CHECK(game.sundoor.inPlay);

		// beside the arch, under the tower's wall
		game.hero.position = { 200, 300 };
		frames(game, 60);
		CHECK(game.hero.position.y > 195);
		CHECK(game.hero.position.y < 205);
		game.key(Key::Up, false);
	}

	SECTION("walked into, a thing is carried; put down, it is let be until walked off")
	{
		ThreeKeys game = playing();
		game.hero.position = { 95, 380 };
		frames(game, 1);
		REQUIRE(game.hero.carried == &game.sword);
		CHECK(heard(game, Sound::Pickup));

		game.key(Key::Up, true);
		frames(game, 30);
		game.key(Key::Up, false);
		frames(game, 1);
		CHECK(game.hero.position.y < 300);
		CHECK(game.sword.position.y == game.hero.position.y);
		CHECK(game.sword.position.x == game.hero.position.x + 5);

		tap(game, Key::Space);
		CHECK(game.hero.carried == nullptr);
		CHECK(heard(game, Sound::Drop));
		frames(game, 10);
		CHECK(game.hero.carried == nullptr);
		const auto left = game.sword.position;

		game.key(Key::Down, true);
		frames(game, 30);
		game.key(Key::Down, false);
		CHECK(game.sword.position == left);
		game.key(Key::Up, true);
		frames(game, 30);
		game.key(Key::Up, false);
		CHECK(game.hero.carried == &game.sword);
	}

	SECTION("the sun key opens the door; through the arch into the hall, and out at its bottom")
	{
		ThreeKeys game = playing();
		bring(game.sunkey, Room::Suntower, 312, 280);
		game.hero.position = { 315, 285 };
		frames(game, 1);
		REQUIRE(game.hero.carried == &game.sunkey);

		game.key(Key::Up, true);
		until(game, [&] { return !game.sundoor.inPlay; });
		CHECK_FALSE(game.sundoor.inPlay);
		CHECK(heard(game, Sound::Open));
		until(game, [&] { return game.room == Room::Hall; });
		game.key(Key::Up, false);
		REQUIRE(game.room == Room::Hall);
		CHECK(game.hero.position.y > 380);
		CHECK(game.moonkey.inPlay);
		CHECK(game.sunkey.room == Room::Hall);
		CHECK(game.sunkey.inPlay);

		walkTo(game, Key::S, Room::Suntower);
		REQUIRE(game.room == Room::Suntower);
		CHECK(game.hero.position.y > 200);
		CHECK(game.hero.position.y < 300);
		CHECK(game.sunkey.room == Room::Suntower);
	}

	SECTION("a troll wakes as the hero comes near, gives chase, and catching the hero ends the game")
	{
		ThreeKeys game = playing();
		walkTo(game, Key::D, Room::Meadow);
		game.hero.position = { 300, 300 };
		frames(game, 1);
		CHECK(game.lump.look == TrollLook::Asleep);
		game.key(Key::D, true);
		until(game, [&] { return game.lump.awake == 1; });
		game.key(Key::D, false);
		CHECK(game.lump.look == TrollLook::Awake);
		CHECK(heard(game, Sound::Grunt));

		frames(game, 60);
		CHECK(game.lump.position.x < 420);
		CHECK(game.lump.awake == 1);
		until(game, [&] { return game.screen() != Screen::Playing; });
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == MessageLook::Lost);
		CHECK(heard(game, Sound::Gameover));
	}

	SECTION("a troll that runs into the sword falls")
	{
		ThreeKeys game = playing();
		game.hero.position = { 95, 380 };
		frames(game, 1);
		REQUIRE(game.hero.carried == &game.sword);
		walkTo(game, Key::Right, Room::Meadow);
		REQUIRE(game.sword.inPlay);
		frames(game, 1);
		game.takeSounds();
		game.lump.position = game.sword.position;
		frames(game, 1);
		CHECK_FALSE(game.lump.inPlay);
		CHECK(heard(game, Sound::Slay));
		CHECK(game.screen() == Screen::Playing);
	}

	SECTION("the star key brought into the hall wins; space plays again from the title")
	{
		ThreeKeys game = playing();
		game.sundoor.inPlay = false;
		bring(game.starkey, Room::Suntower, 312, 280);
		game.hero.position = { 315, 285 };
		frames(game, 1);
		REQUIRE(game.hero.carried == &game.starkey);
		game.key(Key::Up, true);
		until(game, [&] { return game.screen() != Screen::Playing; });
		game.key(Key::Up, false);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == MessageLook::Won);
		CHECK(heard(game, Sound::Win));

		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.hero.carried == nullptr);
		CHECK(game.room == Room::Suntower);
		CHECK(game.starkey.room == Room::Crypt);
		CHECK(game.sundoor.inPlay);
	}

	SECTION("Pause stops the game and starts it again")
	{
		ThreeKeys game = playing();
		game.key(Key::Up, true);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const float y = game.hero.position.y;
		frames(game, 10);
		CHECK(game.hero.position.y == y);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);
		frames(game, 1);
		CHECK(game.hero.position.y < y);
	}
}
