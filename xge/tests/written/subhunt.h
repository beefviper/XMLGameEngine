// subhunt.h
// XML Game Engine
// author: beefviper
// date: Nov 30, 2026
//
// What subhunt.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, the four lanes of
// submarines and their wrap, the boat by keys and held at the sides, a pair
// of barrels a press and six at most, a barrel sinking a submarine for its
// lane's worth with a plume, the sunk one back where it started, mines laid
// and rising, a mine under the boat, the clock and the boats running out, a
// pause and a new game. It shares no code with the engine, so this checks
// what happens, not every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <cstddef>
#include <utility>

template <typename SubHunt>
void subhunt_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Matchers::WithinAbs;
	using Screen = decltype(std::declval<const SubHunt&>().screen());
	using Sound = typename decltype(std::declval<SubHunt&>().takeSounds())::value_type;

	constexpr float width = 800;
	constexpr float surface = 100;
	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](SubHunt& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](SubHunt& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto heard = [](SubHunt& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	// Hunting, with no submarine in the water unless a check puts one there.
	const auto hunting = [&]()
	{
		SubHunt game;
		tap(game, Key::Num1);
		game.subs.clear();
		game.takeSounds();
		return game;
	};
	// Until the hunt ends: the frames it took.
	const auto toTheEnd = [&](SubHunt& game)
	{
		int count = 0;
		while (game.screen() == Screen::Playing && count < 9000)
		{
			game.frame(sixtieth);
			++count;
		}
		return count;
	};

	SECTION("the title waits for 1")
	{
		SubHunt game;
		CHECK(game.screen() == Screen::Title);
		frames(game, 30);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(heard(game, Sound::Start));
	}

	SECTION("four lanes, deeper ones faster and worth more, three to a shallow lane and two to a deep one")
	{
		SubHunt game;
		REQUIRE(game.subs.size() == 10);
		const float depths[] = { 170, 260, 350, 440 };
		const float speeds[] = { 90, -120, 150, -180 };
		const int worths[] = { 20, 40, 60, 80 };
		const std::size_t counts[] = { 3, 3, 2, 2 };
		for (std::size_t lane = 0; lane < 4; ++lane)
		{
			INFO("lane " << lane + 1);
			std::size_t inLane = 0;
			for (const auto& sub : game.subs)
			{
				if (sub.position.y != depths[lane]) { continue; }
				CHECK(sub.velocity.x == speeds[lane]);
				CHECK(sub.velocity.y == 0);
				CHECK(sub.worth == worths[lane]);
				CHECK(sub.size.x == 60);
				CHECK(sub.size.y == 18);
				++inLane;
			}
			CHECK(inLane == counts[lane]);
		}
	}

	SECTION("a lane's submarines are evenly spaced")
	{
		SubHunt game;
		std::size_t inLane3 = 0;
		for (const auto& sub : game.subs)
		{
			if (sub.position.y != 350) { continue; }
			CHECK_THAT(sub.position.x, WithinAbs(-10 + static_cast<float>(inLane3) * (60 + 340), 0.01));
			++inLane3;
		}
		CHECK(inLane3 == 2);
	}

	SECTION("a submarine gone off one side comes back in at the other")
	{
		SubHunt game;
		tap(game, Key::Num1);
		auto& right = game.subs.front(); // lane 1, 90 across
		right.position.x = width - 0.5f;
		frames(game, 1);
		CHECK_THAT(right.position.x, WithinAbs(width - 0.5f + 1.5f - width - right.size.x, 0.01));

		// and however long the hunt, every submarine stays within one of the window
		frames(game, 600);
		for (const auto& sub : game.subs)
		{
			CHECK(sub.position.x >= -sub.size.x);
			CHECK(sub.position.x <= width);
		}
	}

	SECTION("the boat starts in the middle on the water, and A and D or the arrows move it, 240 a second")
	{
		SubHunt game = hunting();
		CHECK(game.boat.size.x == 90);
		CHECK(game.boat.size.y == 24);
		CHECK_THAT(game.boat.position.x, WithinAbs(width / 2 - 45, 0.01));
		CHECK_THAT(game.boat.position.y, WithinAbs(surface - 20, 0.01));

		game.key(Key::D, true);
		frames(game, 30);
		game.key(Key::D, false);
		CHECK_THAT(game.boat.position.x, WithinAbs(width / 2 - 45 + 120, 0.5));
		game.key(Key::Left, true);
		frames(game, 60);
		game.key(Key::Left, false);
		CHECK_THAT(game.boat.position.x, WithinAbs(width / 2 - 45 - 120, 0.5));
		frames(game, 10);
		CHECK_THAT(game.boat.position.x, WithinAbs(width / 2 - 45 - 120, 0.5)); // nothing keeps it going
	}

	SECTION("the boat stops at the sides")
	{
		SubHunt game = hunting();
		game.key(Key::A, true);
		frames(game, 180);
		game.key(Key::A, false);
		CHECK(game.boat.position.x == 0);
		game.key(Key::Right, true);
		frames(game, 240);
		game.key(Key::Right, false);
		CHECK_THAT(game.boat.position.x, WithinAbs(width - 90, 0.01));
	}

	SECTION("Space rolls a barrel off each side of the boat, and they sink 120 a second")
	{
		SubHunt game = hunting();
		tap(game, Key::Space);
		CHECK(heard(game, Sound::Drop));
		REQUIRE(game.barrels.size() == 2);
		const float boatX = game.boat.position.x;
		const auto [left, right] = std::minmax(game.barrels[0].position.x, game.barrels[1].position.x);
		CHECK_THAT(left, WithinAbs(boatX, 0.01));
		CHECK_THAT(right, WithinAbs(boatX + 90 - 12, 0.01));
		for (const auto& barrel : game.barrels)
		{
			CHECK(barrel.size.x == 12);
			CHECK_THAT(barrel.position.y, WithinAbs(surface - 20 + 12, 0.01));
		}
		frames(game, 60);
		CHECK_THAT(game.barrels[0].position.y, WithinAbs(surface - 8 + 120, 0.5));
	}

	SECTION("six barrels at most are in the water")
	{
		SubHunt game = hunting();
		tap(game, Key::Space);
		tap(game, Key::Space);
		tap(game, Key::Space);
		CHECK(game.barrels.size() == 6);
		game.takeSounds();
		tap(game, Key::Space);
		CHECK(game.barrels.size() == 6);
		CHECK_FALSE(heard(game, Sound::Drop));
	}

	SECTION("a barrel at the bottom is gone")
	{
		SubHunt game = hunting();
		tap(game, Key::Space);
		frames(game, 60 * 5);
		CHECK(game.barrels.empty());
		CHECK(game.status.score == 0);
	}

	SECTION("a barrel on a submarine sinks it for its lane's worth, with a plume where it was")
	{
		SubHunt fresh;
		const auto deep = *std::find_if(fresh.subs.begin(), fresh.subs.end(), [](const auto& sub) { return sub.worth == 60; });
		SubHunt game = hunting();
		game.subs.push_back(deep);
		auto& sub = game.subs.back();
		sub.velocity = {};
		sub.position.x = 300;
		tap(game, Key::Space);
		game.takeSounds();
		REQUIRE(game.barrels.size() == 2);
		game.barrels.erase(game.barrels.begin() + 1);
		game.barrels[0].position = { 310, sub.position.y + 3 };
		frames(game, 1);
		CHECK(game.status.score == 60);
		CHECK(heard(game, Sound::Sink));
		CHECK(game.subs.empty());
		CHECK(game.barrels.empty());
		REQUIRE(game.plumes.size() == 1);
		CHECK_THAT(game.plumes[0].position.x + game.plumes[0].size.x / 2, WithinAbs(330, 0.01));

		// the plume plays through, then is gone
		frames(game, 40);
		CHECK(game.plumes.empty());
	}

	SECTION("a sunk submarine comes back where it started")
	{
		SubHunt game;
		tap(game, Key::Num1);
		frames(game, 1); // the sunk come back on a timer that runs from here
		auto& sub = game.subs.front();
		const float startX = sub.position.x - sub.velocity.x * sixtieth;
		const float startY = sub.position.y;
		tap(game, Key::Space);
		REQUIRE(game.barrels.size() == 2);
		game.barrels.erase(game.barrels.begin() + 1);
		game.barrels[0].position = { sub.position.x + 10, sub.position.y + 3 };
		frames(game, 1);
		CHECK(game.subs.size() == 9);
		frames(game, 2 * 60 - 3);
		CHECK(game.subs.size() == 9);
		frames(game, 3);
		REQUIRE(game.subs.size() == 10);
		const auto& back = game.subs.back();
		CHECK(back.position.y == startY);
		CHECK_THAT(back.position.x, WithinAbs(startX, 5));
	}

	SECTION("submarines lay mines that rise 72 a second and go off at the top of the water")
	{
		SubHunt game;
		tap(game, Key::Num1);
		std::size_t most = 0;
		for (int i = 0; i < 60 * 10; ++i)
		{
			game.frame(sixtieth);
			most = std::max(most, game.mines.size());
			for (const auto& mine : game.mines)
			{
				CHECK(mine.velocity.y == -72);
				// one laid by a submarine off the side rises past the water, and goes at the top
				const bool across = mine.position.x + mine.size.x > 0 && mine.position.x < width;
				CHECK((!across || mine.position.y > surface - mine.size.y));
			}
		}
		CHECK(most >= 1);
		CHECK(most <= 6);
	}

	SECTION("a mine under the boat costs a boat")
	{
		SubHunt game = hunting();
		game.mines.push_back({});
		auto& mine = game.mines.back();
		mine.size = { 10, 10 };
		mine.position = { game.boat.position.x + 40, game.boat.position.y + 20 };
		frames(game, 1);
		CHECK(game.status.boats == 2);
		CHECK(heard(game, Sound::Boom));
		CHECK(game.mines.empty());
	}

	SECTION("the hunt lasts 90 seconds")
	{
		SubHunt game = hunting();
		CHECK(game.status.time == 90);
		frames(game, 61);
		CHECK(game.status.time == 89);
		const int more = toTheEnd(game);
		CHECK(more >= 89 * 60 - 2);
		CHECK(more <= 89 * 60 + 2);
		CHECK(game.screen() == Screen::Over);
		CHECK(heard(game, Sound::Gameover));
	}

	SECTION("the hunt ends with the last boat")
	{
		SubHunt game = hunting();
		game.status.boats = 1;
		game.mines.push_back({});
		game.mines.back().size = { 10, 10 };
		game.mines.back().position = { game.boat.position.x + 40, game.boat.position.y + 20 };
		frames(game, 1);
		CHECK(game.status.boats == 0);
		CHECK(game.screen() == Screen::Over);

		// and nothing moves once it is over
		const float x = game.boat.position.x;
		game.key(Key::D, true);
		frames(game, 60);
		game.key(Key::D, false);
		CHECK(game.boat.position.x == x);
	}

	SECTION("Pause stops the clock and the submarines until Pause again")
	{
		SubHunt game;
		tap(game, Key::Num1);
		frames(game, 10);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const float subX = game.subs.front().position.x;
		const auto time = game.status.time;
		frames(game, 120);
		CHECK(game.subs.front().position.x == subX);
		CHECK(game.status.time == time);
		tap(game, Key::Space);
		CHECK(game.barrels.empty());
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);
		frames(game, 1);
		CHECK(game.subs.front().position.x > subX);
	}

	SECTION("Space after the hunt is a new game, from the title")
	{
		SubHunt game = hunting();
		game.status.score = 140;
		toTheEnd(game);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.status.score == 0);
		CHECK(game.status.time == 90);
		CHECK(game.status.boats == 3);
		CHECK(game.subs.size() == 10);
		CHECK(game.barrels.empty());
		CHECK(game.mines.empty());
	}
}
