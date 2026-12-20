// scaffold.h
// XML Game Engine
// author: beefviper
// date: Dec 7, 2026
//
// What scaffold.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, the ladders and
// sloping planks, the goat kicking tyres that roll, fall and land, an
// unlucky tyre going down a ladder and rolling back the other way, a tyre
// in the brazier giving an ember, an ember climbing a ladder, the builder
// walking, jumping and climbing (and holding at the top of a broken
// ladder), a tyre costing a life, the wrench smashing tyres for a while,
// a tyre jumped, and the kitten fetched, three times to win. It shares no
// code with the engine, so this checks what happens, not every frame.

#pragma once

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <utility>

template <typename Scaffold>
void scaffold_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Approx;
	using Screen = decltype(std::declval<const Scaffold&>().screen());
	using Tyre = typename decltype(std::declval<Scaffold&>().tyres)::value_type;
	using Ember = typename decltype(std::declval<Scaffold&>().embers)::value_type;
	using TyreLook = decltype(std::declval<Tyre&>().look);
	using EmberLook = decltype(std::declval<Ember&>().look);
	using BuilderLook = decltype(std::declval<Scaffold&>().builder.look);

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](Scaffold& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](Scaffold& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto feetOf = [](const auto& thing) { return thing.position.y + thing.size.y; };
	const auto playing = [&]()
	{
		Scaffold game;
		tap(game, Key::Num1);
		return game;
	};
	// The builder put with its feet at `feet`, its left at `x`, still.
	const auto builderAt = [&](Scaffold& game, float x, float feet)
	{
		game.builder.position = { x, feet - game.builder.size.y };
		game.builder.velocity = {};
	};
	// A tyre with its left at `x` and its feet at `feet`, rolling `speed`.
	const auto tyreAt = [&](Scaffold& game, float x, float feet, float speed, float luck)
	{
		Tyre tyre;
		tyre.size = { 22, 22 };
		tyre.position = { x, feet - 22 };
		tyre.velocity = { speed, 0 };
		tyre.luck = luck;
		game.tyres.push_back(tyre);
	};

	SECTION("the title waits for 1; the ladders whole, the planks sloping")
	{
		Scaffold game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.builder.lives == 3);
		CHECK(game.ladders.size() == 17);
		CHECK(game.ladders[0].size.y == Approx(88));
		CHECK(game.planks.size() == 286);
		CHECK(game.planks[0].position.y == Approx(660));
		CHECK(game.planks[1].position.y == Approx(659.75));
		CHECK(game.planks[50].position.y == Approx(548));
		CHECK(game.planks[51].position.y == Approx(548.5));
		CHECK(game.laddertops.size() == 12);
	}

	SECTION("the goat kicks a tyre, which rolls off the top and lands on a plank")
	{
		Scaffold game = playing();
		frames(game, 165);
		CHECK(game.tyres.empty());
		frames(game, 10);
		REQUIRE(game.tyres.size() == 1);
		CHECK(game.tyres[0].velocity.x == Approx(150));
		frames(game, 30);
		REQUIRE(game.tyres.size() == 1);
		CHECK(game.tyres[0].velocity.y == Approx(0));
		CHECK(feetOf(game.tyres[0]) > 160);
		CHECK(feetOf(game.tyres[0]) < 168);
	}

	SECTION("an unlucky tyre goes down a ladder, then rolls on the other way")
	{
		Scaffold game = playing();
		tyreAt(game, 530, 177, 150, 0.1f);
		frames(game, 30);
		REQUIRE(game.tyres.size() == 1);
		CHECK(game.tyres[0].look == TyreLook::Down);
		CHECK(game.tyres[0].velocity.x == Approx(0));
		CHECK(game.tyres[0].velocity.y == Approx(90).margin(1));
		CHECK(game.tyres[0].position.x + 11 == Approx(568));
		frames(game, 60);
		REQUIRE(game.tyres.size() == 1);
		CHECK(game.tyres[0].look == TyreLook::Rolling);
		CHECK(game.tyres[0].velocity.x == Approx(-150));
		CHECK(feetOf(game.tyres[0]) == Approx(259).margin(3));
	}

	SECTION("a lucky tyre rolls past the top of the ladder")
	{
		Scaffold game = playing();
		tyreAt(game, 530, 177, 150, 0.9f);
		frames(game, 30);
		REQUIRE(game.tyres.size() == 1);
		CHECK(game.tyres[0].look == TyreLook::Rolling);
		CHECK(game.tyres[0].velocity.x == Approx(150));
	}

	SECTION("a tyre in the brazier is gone, and an ember comes out")
	{
		Scaffold game = playing();
		tyreAt(game, 8, 600, 0, 0.9f);
		frames(game, 20);
		CHECK(game.tyres.empty());
		REQUIRE(game.embers.size() == 1);
		CHECK(game.embers[0].velocity.x == Approx(60));
		CHECK(game.embers[0].look == EmberLook::Burning);
	}

	SECTION("an ember walking into the foot of a ladder may climb it, then burns on")
	{
		Scaffold game = playing();
		Ember ember;
		ember.size = { 20, 20 };
		ember.position = { 470, 652.5f - 20 };
		ember.velocity = { 60, 0 };
		ember.luck = 0.2f;
		ember.untilTurn = 100;
		game.embers.push_back(ember);
		frames(game, 60);
		REQUIRE(game.embers.size() == 1);
		CHECK(game.embers[0].look == EmberLook::Climbing);
		CHECK(game.embers[0].velocity.y == Approx(-60).margin(1));
		frames(game, 90);
		REQUIRE(game.embers.size() == 1);
		CHECK(game.embers[0].look == EmberLook::Burning);
		CHECK(feetOf(game.embers[0]) == Approx(564).margin(1));
	}

	SECTION("the builder walks, jumps, and climbs a ladder")
	{
		Scaffold game = playing();
		frames(game, 20);
		const float startX = game.builder.position.x;
		game.key(Key::D, true);
		frames(game, 30);
		game.key(Key::D, false);
		CHECK(game.builder.position.x == Approx(startX + 75).margin(3));
		tap(game, Key::Space);
		frames(game, 2);
		CHECK(game.builder.velocity.y < 0);
		frames(game, 60);
		CHECK(game.builder.velocity.y == Approx(0));

		builderAt(game, 508, 652);
		frames(game, 10);
		game.key(Key::W, true);
		frames(game, 30);
		CHECK(game.builder.climbing);
		CHECK(feetOf(game.builder) < 640);
		frames(game, 60);
		game.key(Key::W, false);
		frames(game, 10);
		CHECK_FALSE(game.builder.climbing);
		CHECK(feetOf(game.builder) == Approx(564).margin(1.5));
	}

	SECTION("at the top of a broken ladder the builder holds on")
	{
		Scaffold game = playing();
		builderAt(game, 252, 656);
		frames(game, 10);
		game.key(Key::W, true);
		frames(game, 60);
		CHECK(game.builder.climbing);
		CHECK(feetOf(game.builder) == Approx(640).margin(1));
		game.key(Key::W, false);
		frames(game, 30);
		CHECK(feetOf(game.builder) == Approx(640).margin(1));
	}

	SECTION("a tyre that meets the builder costs a life; it comes back at the bottom")
	{
		Scaffold game = playing();
		frames(game, 10);
		tyreAt(game, game.builder.position.x, feetOf(game.builder), 0, 0.9f);
		frames(game, 2);
		CHECK_FALSE(game.builder.inPlay);
		CHECK(game.screen() == Screen::Fallen);
		frames(game, 160);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.builder.inPlay);
		CHECK(game.builder.lives == 2);
		CHECK(game.tyres.empty());
		CHECK(game.builder.position.x == Approx(100));
	}

	SECTION("the wrench smashes tyres for nine seconds, with its clatter")
	{
		Scaffold game = playing();
		builderAt(game, 96, 313);
		frames(game, 2);
		CHECK(game.builder.wrench == 1);
		CHECK(game.builder.look == BuilderLook::Wrench);
		CHECK(game.clatterOn);
		CHECK_FALSE(game.wrench.inPlay);
		tyreAt(game, game.builder.position.x, feetOf(game.builder), 0, 0.9f);
		frames(game, 2);
		CHECK(game.builder.inPlay);
		CHECK(game.tyres.empty());
		CHECK(game.builder.score == 300);
		frames(game, 9 * 60);
		CHECK(game.builder.wrench == 0);
		CHECK(game.builder.look == BuilderLook::Plain);
		CHECK_FALSE(game.clatterOn);
	}

	SECTION("a tyre jumped scores 100 on landing")
	{
		Scaffold game = playing();
		frames(game, 20);
		tap(game, Key::Space);
		frames(game, 1);
		tyreAt(game, game.builder.position.x + 40, 700, 0, 0.9f);
		game.tyres[0].position.y = game.builder.position.y + 10;
		frames(game, 1);
		CHECK(game.builder.over == 1);
		game.tyres.clear();
		frames(game, 60);
		CHECK(game.builder.score == 100);
	}

	SECTION("fetching the kitten scores the bonus; three times wins")
	{
		Scaffold game = playing();
		frames(game, 130);
		const int bonus = game.builder.bonus;
		builderAt(game, 296, 85);
		frames(game, 1);
		CHECK(game.builder.score == bonus);
		CHECK(game.builder.rescues == 1);
		CHECK(game.builder.bonus == 5000);
		CHECK(game.goat.wait == Approx(2.2));
		CHECK(game.builder.position.x == Approx(100));
		game.builder.rescues = 2;
		builderAt(game, 296, 85);
		frames(game, 1);
		CHECK(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.best.score > 0);
	}

	SECTION("the last life lost ends the game; Pause pauses")
	{
		Scaffold game = playing();
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		frames(game, 10);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);
		game.builder.lives = 1;
		frames(game, 10);
		tyreAt(game, game.builder.position.x, feetOf(game.builder), 0, 0.9f);
		frames(game, 2);
		frames(game, 160);
		CHECK(game.screen() == Screen::Over);
	}
}
