// cannonhill.h
// XML Game Engine
// author: beefviper
// date: Dec 6, 2026
//
// What cannonhill.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, the cannons set
// on the field, the ready barrel aimed and charged, a shell let go, a
// crater blown in the hill, the turn handed on once the blast is gone, a
// point for a shell by the other cannon and the next field, three points
// winning, and a shell off the side. It shares no code with the engine, so
// this checks what happens, not every frame.

#pragma once

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <cstddef>
#include <utility>

template <typename CannonHill>
void cannonhill_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Approx;
	using Screen = decltype(std::declval<const CannonHill&>().screen());
	using Barrel = decltype(std::declval<CannonHill&>().barrel1);
	using Table = decltype(std::declval<CannonHill&>().table);

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](CannonHill& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](CannonHill& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	// A game on the field with the cannons set and no wind.
	const auto placed = [&]()
	{
		CannonHill game;
		tap(game, Key::Num1);
		frames(game, 1);
		game.table.wind = 0;
		return game;
	};
	// The ready barrel's shell let go, then put still at `x`, `y`.
	const auto dropAt = [&](CannonHill& game, float x, float y)
	{
		game.key(Key::Space, true);
		frames(game, 10);
		game.key(Key::Space, false);
		REQUIRE(game.shells.size() == 1);
		game.shells.front().position = { x, y };
		game.shells.front().velocity = { 0, 0 };
		game.shells.front().acceleration = { 0, 432 };
	};
	const auto lit = [](const CannonHill& game, float x, float y)
	{
		return game.ground.picture[static_cast<std::size_t>(y)][static_cast<std::size_t>(x)] != '.';
	};

	SECTION("the title waits for 1 or 2; the cannons are set on the first field")
	{
		CannonHill game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num2);
		CHECK(game.screen() == Screen::Playing);
		frames(game, 1);
		CHECK(game.cannon1.position.x == Approx(90));
		CHECK(game.cannon1.position.y == Approx(432));
		CHECK(game.cannon2.position.x == Approx(690));
		CHECK(game.cannon2.position.y == Approx(422));
		CHECK(game.barrel1.look == Barrel::Look::Ready);
		CHECK(game.barrel2.look == Barrel::Look::Idle);
		CHECK(game.table.look == Table::Look::Aiming);
		// the hill under its corners, the sky above
		CHECK(lit(game, 400, 300));
		CHECK_FALSE(lit(game, 400, 250));
		CHECK(lit(game, 10, 590));
	}

	SECTION("the ready barrel is raised and lowered between level and straight up")
	{
		CannonHill game = placed();
		game.key(Key::W, true);
		frames(game, 30);
		CHECK(game.barrel1.elevation == Approx(75).margin(0.1f));
		CHECK(game.barrel2.elevation == Approx(45)); // not its turn
		frames(game, 60);
		CHECK(game.barrel1.elevation == Approx(90));
		game.key(Key::W, false);
		game.key(Key::Down, true);
		frames(game, 120);
		CHECK(game.barrel1.elevation == Approx(0));
	}

	SECTION("space held charges; let go, it fires a shell the way the barrel points")
	{
		CannonHill game = placed();
		game.key(Key::Space, true);
		frames(game, 60);
		CHECK(game.barrel1.power == Approx(45).margin(0.1f));
		frames(game, 120);
		CHECK(game.barrel1.power == Approx(100));
		game.takeSounds();
		game.key(Key::Space, false);
		REQUIRE(game.shells.size() == 1);
		CHECK(game.shells.front().velocity.x > 0);
		CHECK(game.shells.front().velocity.y < 0);
		CHECK(game.barrel1.last == Approx(100));
		CHECK(game.barrel1.power == 0);
		CHECK(game.barrel1.look == Barrel::Look::Idle);
		CHECK(game.table.look == Table::Look::Flying);
		CHECK_FALSE(game.takeSounds().empty());

		// the next barrel aims the other way
		CHECK(game.barrel1.heading() == Approx(45));
		CHECK(game.barrel2.heading() == Approx(315));
	}

	SECTION("a shell on the hill blows a crater; once the blast is gone the turn passes")
	{
		CannonHill game = placed();
		dropAt(game, 397, 240);
		frames(game, 25);
		CHECK(game.shells.empty());
		REQUIRE(game.blasts.size() == 1);
		CHECK(game.blasts.front().size.x == Approx(36));
		CHECK(game.table.look == Table::Look::Done);
		const float x = game.blasts.front().position.x + 18;
		const float y = game.blasts.front().position.y + 18;
		CHECK_FALSE(lit(game, x, y + 4));
		CHECK(game.barrel2.look == Barrel::Look::Idle);

		frames(game, 20);
		CHECK(game.blasts.empty());
		CHECK(game.table.look == Table::Look::Aiming);
		CHECK(game.turn == 1);
		CHECK(game.barrel1.look == Barrel::Look::Idle);
		CHECK(game.barrel2.look == Barrel::Look::Ready);
	}

	SECTION("a shell by the other cannon scores; the next field follows the point")
	{
		CannonHill game = placed();
		dropAt(game, 697, 400);
		frames(game, 30);
		CHECK(game.table.score1 == 1);
		CHECK(game.screen() == Screen::Point);

		frames(game, 95);
		CHECK(game.screen() == Screen::Playing);
		frames(game, 2);
		CHECK(game.cannon1.position.x == Approx(110));
		CHECK(game.cannon1.position.y == Approx(462));
		CHECK(game.cannon2.position.y == Approx(382));
		frames(game, 20);
		CHECK(game.table.look == Table::Look::Aiming);
		CHECK(game.barrel2.look == Barrel::Look::Ready);
	}

	SECTION("three points win; space starts again at the title")
	{
		CannonHill game = placed();
		game.table.score1 = 2;
		dropAt(game, 697, 400);
		frames(game, 30);
		frames(game, 95);
		CHECK(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.table.score1 == 0);
	}

	SECTION("a shell off the side is a miss, and the turn passes")
	{
		CannonHill game = placed();
		dropAt(game, 4, 100);
		game.shells.front().velocity = { -300, 0 };
		frames(game, 3);
		CHECK(game.shells.empty());
		CHECK(game.blasts.empty());
		CHECK(game.table.look == Table::Look::Aiming);
		CHECK(game.barrel2.look == Barrel::Look::Ready);
	}
}
