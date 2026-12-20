// coralkeep.h
// XML Game Engine
// author: beefviper
// date: Dec 2, 2026
//
// What coralkeep.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, the keep of six,
// the launch timer letting raiders into the top lane, a raider at the right
// edge coming back a lane lower, the lowest lane going round and firing
// bolts that break the keep, the posts firing at their angles, two harpoons
// each at most, a raider brought down scoring, the waves one after another,
// faster, the third launching into two lanes, the two endings, a pause and
// a new game. It shares no code with the engine, so this checks what
// happens, not every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <utility>

template <typename CoralKeep>
void coralkeep_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Matchers::WithinAbs;
	using Screen = decltype(std::declval<const CoralKeep&>().screen());
	using Sound = typename decltype(std::declval<CoralKeep&>().takeSounds())::value_type;
	using Raider = typename decltype(std::declval<CoralKeep&>().raiders)::value_type;
	using Lane = decltype(std::declval<Raider&>().lane);
	using RaiderLook = decltype(std::declval<Raider&>().look);
	using LabelLook = decltype(std::declval<CoralKeep&>().label.look);
	using MessageLook = decltype(std::declval<CoralKeep&>().message.look);

	constexpr float width = 640;
	constexpr float top = 50;
	constexpr float spacing = 55;
	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](CoralKeep& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](CoralKeep& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto heard = [](CoralKeep& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	const auto playing = [&]()
	{
		CoralKeep game;
		tap(game, Key::Num1);
		game.takeSounds();
		return game;
	};
	// The first raider in, three seconds into a wave.
	const auto launched = [&](CoralKeep& game) -> Raider&
	{
		frames(game, 185);
		REQUIRE(game.raiders.size() == 1);
		return game.raiders.front();
	};

	SECTION("the title waits for 1; the keep stands six strong between three posts")
	{
		CoralKeep game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.keep.size() == 6);
		CHECK(game.raiders.empty());
		CHECK(game.label.look == LabelLook::Wave1);
		CHECK(game.middlepost.position.x + game.middlepost.size.x / 2 == width / 2);
	}

	SECTION("the launch timer lets a raider into the top lane, and at the right edge it comes back a lane lower")
	{
		CoralKeep game = playing();
		frames(game, 175);
		CHECK(game.raiders.empty());
		frames(game, 10);
		REQUIRE(game.raiders.size() == 1);
		Raider& raider = game.raiders.front();
		CHECK(raider.lane == Lane::Lane1);
		CHECK(raider.position.y == top);
		CHECK(raider.position.x < 0);
		CHECK(raider.velocity.x == 120);
		CHECK(raider.look == RaiderLook::Raiders);

		// past the right edge: gone from the top lane, in the one below
		raider.position.x = width - raider.size.x - 1;
		frames(game, 2);
		const auto lower = std::find_if(game.raiders.begin(), game.raiders.end(), [](const Raider& each) { return each.lane == Lane::Lane2; });
		REQUIRE(lower != game.raiders.end());
		CHECK(lower->position.y == top + spacing);
		CHECK(lower->position.x < 0);
		CHECK(std::none_of(game.raiders.begin(), game.raiders.end(), [](const Raider& each) { return each.lane == Lane::Lane1 && each.position.x > 0; }));
	}

	SECTION("the lowest lane goes round, and its bolts break the keep a building at a time")
	{
		CoralKeep game = playing();
		Raider& raider = launched(game);
		raider.lane = Lane::Lane4;
		raider.position = { width + 1, top + spacing * 3 };
		frames(game, 1);
		CHECK(raider.position.x < 0);
		CHECK(raider.position.y == top + spacing * 3);

		// over the first dome, still, about to fire
		const auto dome = game.keep.front();
		raider.position.x = dome.position.x + dome.size.x / 2 - raider.size.x / 2;
		raider.velocity = {};
		raider.untilFire = 0.01f;
		frames(game, 2);
		CHECK(heard(game, Sound::Bolt));
		REQUIRE(game.bolts.size() == 1);
		CHECK(game.bolts[0].velocity.y == 300);
		bool lost = false;
		for (int i = 0; i < 90 && !lost; ++i)
		{
			frames(game, 1);
			lost = heard(game, Sound::Lost);
		}
		CHECK(lost);
		CHECK(game.keep.size() == 5);
		CHECK(game.ruins.size() == 1);
		CHECK(game.bolts.empty());
	}

	SECTION("each post fires along its angle, two harpoons each at most")
	{
		CoralKeep game = playing();
		tap(game, Key::A);
		CHECK(heard(game, Sound::Fire));
		REQUIRE(game.leftharpoons.size() == 1);
		CHECK_THAT(game.leftharpoons[0].velocity.x, WithinAbs(296.98, 0.05));
		CHECK_THAT(game.leftharpoons[0].velocity.y, WithinAbs(-296.98, 0.05));
		tap(game, Key::Left);
		tap(game, Key::A);
		CHECK(game.leftharpoons.size() == 2);

		tap(game, Key::Up);
		REQUIRE(game.middleharpoons.size() == 1);
		CHECK_THAT(game.middleharpoons[0].velocity.x, WithinAbs(0, 0.01));
		CHECK_THAT(game.middleharpoons[0].velocity.y, WithinAbs(-420, 0.01));
		tap(game, Key::D);
		REQUIRE(game.rightharpoons.size() == 1);
		CHECK(game.rightharpoons[0].velocity.x < 0);

		// out of the water, a harpoon is gone
		frames(game, 90);
		CHECK(game.leftharpoons.empty());
		CHECK(game.middleharpoons.empty());
		CHECK(game.rightharpoons.empty());
	}

	SECTION("a raider brought down scores the wave's points and counts toward its quota")
	{
		CoralKeep game = playing();
		Raider& raider = launched(game);
		raider.position.x = width / 2 - raider.size.x / 2;
		raider.velocity = {};
		tap(game, Key::W);
		game.takeSounds();
		bool hit = false;
		for (int i = 0; i < 90 && !hit; ++i)
		{
			frames(game, 1);
			hit = heard(game, Sound::Hit);
		}
		CHECK(hit);
		CHECK(game.status.score == 100);
		CHECK(game.tally.downed == 1);
		CHECK(game.raiders.empty());
		CHECK(game.booms.size() == 1);
		CHECK(game.middleharpoons.empty());
	}

	SECTION("enough down brings the next wave, faster, with its own raiders; the third launches into two lanes")
	{
		CoralKeep game = playing();
		game.tally.downed = 12;
		frames(game, 1);
		CHECK(heard(game, Sound::Wave));
		CHECK(game.tally.downed == 0);
		CHECK(game.label.look == LabelLook::Wave2);
		CHECK(game.wave().points == 200);
		frames(game, 140);
		REQUIRE(game.raiders.size() == 1);
		CHECK(game.raiders[0].look == RaiderLook::Raiders2);
		CHECK(game.raiders[0].velocity.x == 168);

		game.tally.downed = 16;
		frames(game, 1);
		CHECK(game.label.look == LabelLook::Wave3);
		CHECK(game.raiders.empty());
		frames(game, 140);
		CHECK(std::count_if(game.raiders.begin(), game.raiders.end(), [](const Raider& each) { return each.lane == Lane::Lane1; }) == 1);
		CHECK(std::count_if(game.raiders.begin(), game.raiders.end(), [](const Raider& each) { return each.lane == Lane::Lane3; }) == 1);
		CHECK(game.raiders[0].velocity.x == 210);

		// the third's quota holds the keep
		game.takeSounds();
		game.tally.downed = 20;
		frames(game, 1);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == MessageLook::Won);
		CHECK(heard(game, Sound::Wave));
	}

	SECTION("the keep gone, the game is over")
	{
		CoralKeep game = playing();
		game.keep.clear();
		frames(game, 1);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == MessageLook::Lost);
	}

	SECTION("pause stops the water; space on the end screen starts again from the title")
	{
		CoralKeep game = playing();
		Raider& raider = launched(game);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const float at = raider.position.x;
		frames(game, 60);
		CHECK(raider.position.x == at);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);

		game.status.score = 700;
		game.keep.clear();
		frames(game, 1);
		REQUIRE(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.keep.size() == 6);
		CHECK(game.status.score == 0);
		CHECK(game.raiders.empty());
		CHECK(game.label.look == LabelLook::Wave1);
	}
}
