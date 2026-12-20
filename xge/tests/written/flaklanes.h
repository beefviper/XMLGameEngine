// flaklanes.h
// XML Game Engine
// author: beefviper
// date: Dec 1, 2026
//
// What flaklanes.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, the fliers crossing
// their lanes and going round, the guns pointing left, up and right and
// firing along the way they point, two shells each at most, a flier brought
// down scoring for whoever shot it and coming back into its lane, the clock,
// the scores compared at time up, a pause and a new game. It shares no code
// with the engine, so this checks what happens, not every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <utility>

template <typename FlakLanes>
void flaklanes_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Matchers::WithinAbs;
	using Screen = decltype(std::declval<const FlakLanes&>().screen());
	using Sound = typename decltype(std::declval<FlakLanes&>().takeSounds())::value_type;
	using Flier = typename decltype(std::declval<FlakLanes&>().fliers)::value_type;
	using FlierLook = decltype(std::declval<Flier&>().look);
	using OutcomeLook = decltype(std::declval<FlakLanes&>().outcome.look);

	constexpr float width = 640;
	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](FlakLanes& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](FlakLanes& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto heard = [](FlakLanes& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	const auto playing = [&]()
	{
		FlakLanes game;
		tap(game, Key::Num1);
		game.takeSounds();
		return game;
	};
	// The first flier of a look, as the lane was laid out.
	const auto first = [](FlakLanes& game, FlierLook look) -> Flier&
	{
		return *std::find_if(game.fliers.begin(), game.fliers.end(), [&](const Flier& each) { return each.look == look; });
	};

	SECTION("the title waits for 1, two players to a round")
	{
		FlakLanes game;
		CHECK(game.screen() == Screen::Title);
		frames(game, 60);
		CHECK(game.status.time == 120);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.people == 2);
	}

	SECTION("four lanes of fliers, each at its height and speed, going round")
	{
		FlakLanes game = playing();
		CHECK(game.fliers.size() == 11);
		const Flier& biplane = first(game, FlierLook::Biplanes);
		CHECK(biplane.position.y == 60);
		CHECK(biplane.velocity.x == 150);
		CHECK(first(game, FlierLook::Gliders).velocity.x == -90);
		CHECK(first(game, FlierLook::Balloons).position.y == 200);
		CHECK(first(game, FlierLook::Gyros).position.x == width + 40);

		// The lead biplane flies in from the left, off the right and back in
		// from the left, in its own lane.
		Flier& lead = game.fliers[2];
		REQUIRE(lead.look == FlierLook::Biplanes);
		const float from = lead.position.x;
		CHECK(from < 0);
		frames(game, 120);
		CHECK_THAT(lead.position.x, WithinAbs(from + 300, 0.5));
		frames(game, 240);
		CHECK(lead.position.x < 400);
		CHECK(lead.position.y == 60);
	}

	SECTION("a gun points left, up or right, and fires along the way it points")
	{
		FlakLanes game = playing();
		CHECK(game.gun1.heading == 0);
		tap(game, Key::W);
		CHECK(heard(game, Sound::Fire));
		REQUIRE(game.shell1s.size() == 1);
		CHECK_THAT(game.shell1s[0].velocity.x, WithinAbs(0, 0.01));
		CHECK_THAT(game.shell1s[0].velocity.y, WithinAbs(-360, 0.01));
		// from the gun's nose, the middle of its top
		CHECK_THAT(game.shell1s[0].position.x + 2, WithinAbs(game.gun1.position.x + game.gun1.size.x / 2, 0.01));
		CHECK_THAT(game.shell1s[0].position.y + 2, WithinAbs(game.gun1.position.y, 0.01));

		tap(game, Key::D);
		CHECK(game.gun1.heading == 45);
		tap(game, Key::W);
		REQUIRE(game.shell1s.size() == 2);
		CHECK_THAT(game.shell1s[1].velocity.x, WithinAbs(254.56, 0.05));
		CHECK_THAT(game.shell1s[1].velocity.y, WithinAbs(-254.56, 0.05));

		// Two in the air is all there is.
		tap(game, Key::W);
		CHECK(game.shell1s.size() == 2);

		tap(game, Key::A);
		CHECK(game.gun1.heading == 315);
		tap(game, Key::S);
		CHECK(game.gun1.heading == 0);
		// Player two's gun is its own, and fires its own shells.
		tap(game, Key::Right);
		CHECK(game.gun2.heading == 45);
		CHECK(game.gun1.heading == 0);
		tap(game, Key::Up);
		CHECK(game.shell2s.size() == 1);
		CHECK(game.shell1s.size() == 2);

		// Out of the window, a shell is gone.
		frames(game, 120);
		CHECK(game.shell1s.empty());
		CHECK(game.shell2s.empty());
	}

	SECTION("a flier shot down scores for whoever shot it, and comes back where it started")
	{
		FlakLanes game = playing();
		Flier& balloon = first(game, FlierLook::Balloons);
		const sf::Vector2f start = balloon.position;
		balloon.position.x = game.gun2.position.x + game.gun2.size.x / 2 - balloon.size.x / 2;
		balloon.velocity = {};
		tap(game, Key::Up);
		game.takeSounds();
		frames(game, 60);
		CHECK(game.gun2.score == 1);
		CHECK(game.gun1.score == 0);
		CHECK(game.shell2s.empty());
		CHECK(game.fliers.size() == 10);
		CHECK(game.fliersOut.size() == 1);

		// Brought back by the next of the timer's turns, every second and a half.
		frames(game, 40);
		CHECK(game.fliers.size() == 11);
		CHECK(game.fliersOut.empty());
		const Flier& back = game.fliers.back();
		CHECK(back.look == FlierLook::Balloons);
		CHECK(back.position.x < start.x + 60);
		CHECK(back.position.y == 200);
	}

	SECTION("a hit is heard")
	{
		FlakLanes game = playing();
		Flier& glider = first(game, FlierLook::Gliders);
		glider.position.x = game.gun1.position.x + game.gun1.size.x / 2 - glider.size.x / 2;
		glider.velocity = {};
		tap(game, Key::W);
		game.takeSounds();
		bool hit = false;
		for (int i = 0; i < 60 && !hit; ++i)
		{
			frames(game, 1);
			hit = heard(game, Sound::Hit);
		}
		CHECK(hit);
		CHECK(game.gun1.score == 1);
	}

	SECTION("the round lasts two minutes, the clock stopped while paused")
	{
		FlakLanes game = playing();
		frames(game, 125);
		CHECK(game.status.time == 118);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const float at = game.fliers[0].position.x;
		frames(game, 120);
		CHECK(game.fliers[0].position.x == at);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.status.time == 118);
	}

	SECTION("at time up the scores are compared, and the end screen says who won")
	{
		const auto endWith = [&](int orange, int white)
		{
			FlakLanes game = playing();
			game.gun1.score = orange;
			game.gun2.score = white;
			game.status.time = 1;
			frames(game, 61);
			REQUIRE(game.screen() == Screen::Over);
			CHECK(heard(game, Sound::End));
			return game.outcome.look;
		};
		CHECK(endWith(7, 3) == OutcomeLook::Orange);
		CHECK(endWith(3, 7) == OutcomeLook::White);
		CHECK(endWith(5, 5) == OutcomeLook::Draw);
	}

	SECTION("space on the end screen starts again from the title")
	{
		FlakLanes game = playing();
		tap(game, Key::W);
		game.gun1.score = 4;
		game.status.time = 1;
		frames(game, 61);
		REQUIRE(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.gun1.score == 0);
		CHECK(game.gun1.heading == 0);
		CHECK(game.shell1s.empty());
		CHECK(game.status.time == 120);
		CHECK(game.fliers.size() == 11);
	}
}
