// swarmdive.h
// XML Game Engine
// author: beefviper
// date: Dec 6, 2026
//
// What swarmdive.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, the swarm flying
// in to its places and swaying, a shot hornet scoring, a dive (a queen's
// taking two guards along), a sting costing a life once the wreck has
// burst, the next swarm, initials for the table of the best, kept to a
// file, and two players taking turns. It shares no code with the engine,
// so this checks what happens, not every frame.

#pragma once

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <cstddef>
#include <filesystem>
#include <utility>

template <typename SwarmDive>
void swarmdive_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Approx;
	using Screen = decltype(std::declval<const SwarmDive&>().screen());
	using Hornet = typename decltype(std::declval<SwarmDive&>().swarm)::value_type;
	using Row = decltype(std::declval<Hornet&>().row);

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](SwarmDive& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](SwarmDive& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto flying = [](const SwarmDive& game)
	{
		return std::count_if(game.swarm.begin(), game.swarm.end(), [](const Hornet& hornet) { return hornet.path != nullptr; });
	};
	// No hornet dives for a long while.
	const auto calm = [](SwarmDive& game)
	{
		for (Hornet& hornet : game.swarm) { hornet.untilDive = 1000; }
	};
	// One player's game with the swarm home in its places.
	const auto settled = [&]()
	{
		SwarmDive game;
		tap(game, Key::Num1);
		frames(game, 1);
		calm(game);
		frames(game, 600);
		return game;
	};

	SECTION("the title waits for 1; the swarm is sent in at once, a row at a time")
	{
		SwarmDive game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.dragonfly.lives == 3);
		CHECK(game.swarm.size() == 46);
		CHECK(game.dragonfly.position.x == Approx(560 / 2 - 16.5f));
		frames(game, 2);
		CHECK(flying(game) == 46);
		// each waits at its path's start for its turn
		CHECK(std::all_of(game.swarm.begin(), game.swarm.end(), [](const Hornet& hornet) { return hornet.position.y < 0 || hornet.position.x < 0 || hornet.position.x > 540; }));
	}

	SECTION("the swarm flies home to its places, then sways a pixel at a time")
	{
		SwarmDive game = settled();
		CHECK(flying(game) == 0);
		for (const Hornet& hornet : game.swarm)
		{
			CHECK(hornet.position.x == Approx(hornet.home.x));
			CHECK(hornet.position.y == Approx(hornet.home.y));
		}
		const Hornet& queen = game.swarm.front();
		CHECK(queen.row == Row::Queens);
		CHECK(queen.position.y == 70);

		const float x = queen.position.x;
		frames(game, 30);
		CHECK(std::abs(game.swarm.front().position.x - x) == Approx(10).margin(1.5f));
		CHECK(game.swarm.front().position.x == Approx(game.swarm.front().home.x));
	}

	SECTION("a shot hornet is gone, leaves a burst and scores its worth")
	{
		SwarmDive game = settled();
		Hornet& drone = game.swarm.back();
		CHECK(drone.worth == 30);
		drone.position = { game.dragonfly.position.x, game.dragonfly.position.y - 200 };
		drone.home = drone.position;
		tap(game, Key::Space);
		tap(game, Key::Space); // one shot at a time
		CHECK(game.shots.size() == 1);
		frames(game, 30);
		CHECK(game.swarm.size() == 45);
		CHECK(game.shots.empty());
		CHECK(game.booms.size() == 1);
		CHECK(game.dragonfly.score == 30);
		frames(game, 20);
		CHECK(game.booms.empty());
	}

	SECTION("a diver pays more until it wraps; a queen takes the two guards nearest")
	{
		SwarmDive game = settled();
		game.swarm.front().untilDive = sixtieth / 2;
		frames(game, 2);
		CHECK(flying(game) == 3);
		CHECK(game.swarm.front().pays == 150);
		const auto guards = std::count_if(game.swarm.begin(), game.swarm.end(), [](const Hornet& hornet) { return hornet.row == Row::Guards && hornet.path; });
		CHECK(guards == 2);

		// down off the bottom, in again at the top and home, worth as before
		game.dragonfly.inPlay = false; // aimed at, but not there to meet
		frames(game, 60 * 8);
		CHECK(flying(game) == 0);
		CHECK(game.swarm.front().pays == 60);
		CHECK(game.swarm.front().position.x == Approx(game.swarm.front().home.x));
	}

	SECTION("a diver drops stings as it aims at the dragonfly")
	{
		SwarmDive game = settled();
		Hornet& wasp = *std::find_if(game.swarm.begin(), game.swarm.end(), [](const Hornet& hornet) { return hornet.row == Row::Wasps; });
		wasp.untilDive = sixtieth / 2;
		game.dragonfly.inPlay = false;
		frames(game, 60);
		CHECK(game.stings.size() >= 1);
	}

	SECTION("a sting costs a life once the wreck has burst")
	{
		SwarmDive game = settled();
		game.stings.push_back({ game.dragonfly.position + sf::Vector2f{ 15, 10 }, {}, { 3, 9 } });
		frames(game, 1);
		CHECK_FALSE(game.dragonfly.inPlay);
		CHECK(game.wrecks.size() == 1);
		CHECK(game.dragonfly.lives == 3);
		frames(game, 75);
		CHECK(game.dragonfly.inPlay);
		CHECK(game.wrecks.empty());
		CHECK(game.dragonfly.lives == 2);
		CHECK(game.dragonfly.lost == 0); // one player: nobody to pass to
		CHECK(game.screen() == Screen::Playing);
	}

	SECTION("the whole swarm shot down: the next flies in at once")
	{
		SwarmDive game = settled();
		game.swarm.clear();
		frames(game, 1);
		CHECK(game.swarm.size() == 46);
		CHECK(flying(game) == 46);
	}

	SECTION("a game over above the fifth asks for initials, ranked into the table and kept")
	{
		const std::filesystem::path file = std::filesystem::temp_directory_path() / "swarmdive-written-kept.txt";
		std::filesystem::remove(file);
		SwarmDive game = settled();
		game.keepIn(file.string());
		game.dragonfly.score = 500;
		frames(game, 1);
		CHECK(game.best.score == 500);
		game.dragonfly.lives = 0;
		frames(game, 1);
		CHECK(game.screen() == Screen::Over);
		frames(game, 1);
		CHECK(game.screen() == Screen::Initial1);
		CHECK(game.entry.score == 500);
		tap(game, Key::W);
		tap(game, Key::W);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Initial2);
		tap(game, Key::S);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Initial3);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.table[0].first == 2);
		CHECK(game.table[0].second == -1);
		CHECK(game.table[0].score == 500);
		CHECK(game.table[1].score == 0);
		CHECK(game.best.score == 500);
		CHECK(game.dragonfly.score == 0);

		SwarmDive again;
		again.keepIn(file.string());
		CHECK(again.best.score == 500);
		CHECK(again.table[0].first == 2);
		CHECK(again.table[0].score == 500);
		std::filesystem::remove(file);
	}

	SECTION("two players take turns, each with a screen saying whose it is")
	{
		SwarmDive game;
		tap(game, Key::Num2);
		CHECK(game.screen() == Screen::Player1);
		frames(game, 125);
		CHECK(game.screen() == Screen::Playing);
		calm(game);
		game.dragonfly.score = 70;

		game.stings.push_back({ game.dragonfly.position + sf::Vector2f{ 15, 10 }, {}, { 3, 9 } });
		frames(game, 80);
		CHECK(game.screen() == Screen::Player2);
		CHECK(game.dragonfly.score == 0); // player 2's own game
		CHECK(game.dragonfly.lives == 3);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Playing);
		calm(game);

		game.stings.push_back({ game.dragonfly.position + sf::Vector2f{ 15, 10 }, {}, { 3, 9 } });
		frames(game, 80);
		CHECK(game.screen() == Screen::Player1);
		CHECK(game.dragonfly.score == 70);
		CHECK(game.dragonfly.lives == 2);
	}
}
