// crates.h
// XML Game Engine
// author: beefviper
// date: Nov 29, 2026
//
// What crates.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, room 1 as its rows
// draw it, a step and a push (a move each, the crate gold on its spot), a
// wall or another crate refusing a push and counting nothing, undo and R, a
// done room leading to the next and forgetting its moves, the last one to
// the end, and a new game that cannot take back the last one's moves. It
// shares no code with the engine, so this checks what happens, not every
// frame.

#pragma once

#include <catch2/catch_test_macros.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <initializer_list>
#include <string>
#include <type_traits>
#include <utility>

template <typename Crates>
void crates_plays()
{
	using Key = sf::Keyboard::Key;
	using Screen = decltype(std::declval<const Crates&>().screen());
	using Sound = typename decltype(std::declval<Crates&>().takeSounds())::value_type;
	using Spot = std::remove_cvref_t<decltype(std::declval<Crates&>().worker)>;
	using Crate = typename std::remove_cvref_t<decltype(std::declval<Crates&>().crates)>::value_type;
	using Look = typename Crate::Look;

	constexpr float sixtieth = 1.0f / 60;

	const auto tap = [](Crates& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
		game.frame(sixtieth);
	};
	const auto taps = [&](Crates& game, std::initializer_list<Key> keys)
	{
		for (const Key key : keys) { tap(game, key); }
	};
	const auto heard = [](Crates& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	const auto has = [](const auto& spots, Spot spot) { return std::find(spots.begin(), spots.end(), spot) != spots.end(); };
	const auto crateAt = [](const Crates& game, Spot spot)
	{
		return std::find_if(game.crates.begin(), game.crates.end(), [&](const Crate& crate) { return crate.spot == spot; }) != game.crates.end();
	};
	const auto playing = [&]()
	{
		Crates game;
		tap(game, Key::Num1);
		game.takeSounds();
		return game;
	};
	// Room 1 then room 2 pushed home, the shortest way.
	const auto toRoom3 = [&](Crates& game)
	{
		taps(game, { Key::D, Key::D, Key::D });
		taps(game, { Key::A, Key::W, Key::W, Key::A, Key::S, Key::S, Key::W, Key::W, Key::D, Key::D, Key::D, Key::D, Key::S, Key::S });
		game.takeSounds();
	};

	SECTION("the title waits for 1")
	{
		Crates game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Space);
		tap(game, Key::D);
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
	}

	SECTION("room 1 as its rows draw it: a wall round it, the worker, one crate, one spot")
	{
		Crates game = playing();
		CHECK(game.status.room == 1);
		CHECK(game.status.moves == 0);
		CHECK(game.walls.size() == 8 * 2 + 3 * 2);
		CHECK(has(game.walls, Spot{ 0, 0 }));
		CHECK(has(game.walls, Spot{ 7, 4 }));
		CHECK(game.worker == Spot{ 2, 2 });
		REQUIRE(game.crates.size() == 1);
		CHECK(game.crates[0].spot == Spot{ 3, 2 });
		CHECK(game.crates[0].look == Look::Crate);
		CHECK(game.spots.size() == 1);
		CHECK(has(game.spots, Spot{ 6, 2 }));
	}

	SECTION("a step is a move; a push takes the crate along, and on its spot it turns gold")
	{
		Crates game = playing();
		tap(game, Key::S);
		CHECK(game.worker == Spot{ 2, 3 });
		CHECK(game.status.moves == 1);
		CHECK_FALSE(heard(game, Sound::Push));
		tap(game, Key::W);
		tap(game, Key::Right);
		CHECK(game.worker == Spot{ 3, 2 });
		CHECK(game.crates[0].spot == Spot{ 4, 2 });
		CHECK(game.status.moves == 3);
		CHECK(heard(game, Sound::Push));
		tap(game, Key::D);
		CHECK(game.crates[0].look == Look::Crate);
		game.key(Key::D, true);
		CHECK(game.crates[0].spot == Spot{ 6, 2 });
		CHECK(game.crates[0].look == Look::Home);
		game.key(Key::D, false);
	}

	SECTION("a wall refuses a step or a push, and counts no move")
	{
		Crates game = playing();
		taps(game, { Key::W, Key::W });
		CHECK(game.worker == Spot{ 2, 1 });
		CHECK(game.status.moves == 1);
		taps(game, { Key::S, Key::D, Key::D, Key::D });
		REQUIRE(game.status.room == 2);
		taps(game, { Key::A, Key::A, Key::W });
		CHECK(crateAt(game, Spot{ 2, 1 }));
		CHECK(game.status.moves == 3);
		game.takeSounds();
		tap(game, Key::W);
		CHECK(game.worker == Spot{ 2, 2 });
		CHECK(crateAt(game, Spot{ 2, 1 }));
		CHECK(game.status.moves == 3);
		CHECK_FALSE(heard(game, Sound::Push));
	}

	SECTION("another crate refuses a push, and counts no move")
	{
		Crates game = playing();
		toRoom3(game);
		REQUIRE(game.status.room == 3);
		CHECK(game.worker == Spot{ 2, 4 });
		taps(game, { Key::A, Key::W, Key::W, Key::D });
		CHECK(heard(game, Sound::Push));
		CHECK(crateAt(game, Spot{ 3, 2 }));
		CHECK(game.status.moves == 4);
		tap(game, Key::D);
		CHECK(game.worker == Spot{ 2, 2 });
		CHECK(crateAt(game, Spot{ 3, 2 }));
		CHECK(crateAt(game, Spot{ 4, 2 }));
		CHECK(game.status.moves == 4);
		CHECK_FALSE(heard(game, Sound::Push));
	}

	SECTION("undo takes moves back one at a time, crates, worker and count")
	{
		Crates game = playing();
		taps(game, { Key::D, Key::W, Key::D });
		CHECK(game.status.moves == 3);
		tap(game, Key::W);
		CHECK(game.status.moves == 3);
		tap(game, Key::U);
		CHECK(game.worker == Spot{ 3, 1 });
		CHECK(game.status.moves == 2);
		tap(game, Key::Backspace);
		tap(game, Key::U);
		CHECK(game.worker == Spot{ 2, 2 });
		CHECK(game.crates[0].spot == Spot{ 3, 2 });
		CHECK(game.status.moves == 0);
		tap(game, Key::U);
		CHECK(game.worker == Spot{ 2, 2 });
		CHECK(game.status.moves == 0);
	}

	SECTION("R starts the room again, and undo takes that back too")
	{
		Crates game = playing();
		taps(game, { Key::D, Key::D });
		tap(game, Key::R);
		CHECK(game.worker == Spot{ 2, 2 });
		CHECK(game.crates[0].spot == Spot{ 3, 2 });
		CHECK(game.status.moves == 0);
		tap(game, Key::U);
		CHECK(game.worker == Spot{ 4, 2 });
		CHECK(game.crates[0].spot == Spot{ 5, 2 });
		CHECK(game.status.moves == 2);
	}

	SECTION("every crate home: the next room, its moves from 0, the last room's not to be taken back")
	{
		Crates game = playing();
		taps(game, { Key::D, Key::D, Key::D });
		CHECK(heard(game, Sound::Done));
		CHECK(game.status.room == 2);
		CHECK(game.status.moves == 0);
		CHECK(game.crates.size() == 2);
		CHECK(game.worker == Spot{ 4, 3 });
		CHECK(has(game.spots, Spot{ 2, 4 }));
		tap(game, Key::U);
		CHECK(game.status.room == 2);
		CHECK(game.worker == Spot{ 4, 3 });
	}

	SECTION("every room can be finished; the last is the end, and Space then a new game with nothing to take back")
	{
		Crates game = playing();
		// Each room's shortest answer, as the engine's own test plays them.
		const std::string answers[] = { "rrr", "luuldduurrrrdd", "uuruldrrrurrdulldrrdru", "luulrddlluulurdrrrrrurd" };
		for (int room = 1; room <= 4; ++room)
		{
			INFO("room " << room);
			REQUIRE(game.status.room == room);
			REQUIRE(game.screen() == Screen::Playing);
			for (const char way : answers[room - 1])
			{
				tap(game, way == 'u' ? Key::W : way == 'd' ? Key::S : way == 'l' ? Key::A : Key::D);
			}
		}
		CHECK(game.screen() == Screen::Over);
		CHECK(heard(game, Sound::Done));
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.status.room == 1);
		CHECK(game.status.moves == 0);
		tap(game, Key::U);
		CHECK(game.status.room == 1);
		CHECK(game.worker == Spot{ 2, 2 });
		CHECK(game.crates.size() == 1);
	}

	SECTION("Pause stops it, and again goes on")
	{
		Crates game = playing();
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		tap(game, Key::D);
		CHECK(game.worker == Spot{ 2, 2 });
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);
	}
}
