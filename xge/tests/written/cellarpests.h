// cellarpests.h
// XML Game Engine
// author: beefviper
// date: Dec 11, 2026
//
// What cellarpests.xml written out must do, whoever wrote it, run on the
// one windows-cpp-shape writes (test_written_games.cpp): the title, the phases
// one after another and the coin rush with its clock, a beetle bumped over
// from below and kicked off for a coin, a rat's two bumps, a pest that
// gets up by itself coloured, the BANG block, a pest costing a life, and
// Bess as a second player. It shares no code with the engine, so this
// checks what happens, not every frame.

#pragma once

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <utility>

template <typename CellarPests>
void cellarpests_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Approx;
	using Screen = decltype(std::declval<const CellarPests&>().screen());
	using Pest = typename decltype(std::declval<CellarPests&>().beetles)::value_type;
	using PestLook = decltype(std::declval<Pest&>().look);
	using PestColors = decltype(std::declval<Pest&>().colors);
	using KeeperColors = decltype(std::declval<CellarPests&>().bess.colors);
	using BangLook = decltype(std::declval<CellarPests&>().bang.look);
	using MessageLook = decltype(std::declval<CellarPests&>().message.look);

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second
	constexpr float low = 160;            // the top of the low floors
	constexpr float ground = 208;

	const auto tap = [](CellarPests& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](CellarPests& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto playing = [&](Key start = Key::Num1)
	{
		CellarPests game;
		tap(game, start);
		frames(game, 2);
		return game;
	};
	// One of a kind let out at once, standing still on the low left floor.
	const auto pestAt = [&](CellarPests& game, std::vector<Pest>& kind, std::size_t which) -> Pest&
	{
		Pest& pest = kind[which];
		pest.inPlay = true;
		pest.look = PestLook::Walking;
		pest.position = { 40, low - pest.size.y };
		pest.velocity = {};
		frames(game, 5);
		return pest;
	};
	// Tam under it on the ground, and up into the floor it stands on.
	const auto bump = [&](CellarPests& game, const Pest& pest)
	{
		game.tam.position = { pest.position.x, ground - game.tam.size.y };
		game.tam.velocity = {};
		frames(game, 2);
		tap(game, Key::Space);
		frames(game, 40);
	};

	SECTION("the title waits for 1; PHASE 1 shows for a moment; Bess sits out")
	{
		CellarPests game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		frames(game, 2);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.phase().phase == 1);
		CHECK(game.tam.lives == 3);
		CHECK_FALSE(game.bess.inPlay);
		CHECK(game.label.inPlay);
		frames(game, 160);
		CHECK_FALSE(game.label.inPlay);
	}

	SECTION("each phase cleared leads to the next, the coin rush after two, and the sixth wins")
	{
		CellarPests game = playing();
		game.tally.kicked = 4;
		frames(game, 2);
		CHECK(game.phase().phase == 2);
		game.tally.kicked = 10;
		frames(game, 2);
		CHECK(game.phase3Coins.size() == 10);
		CHECK(game.clock.inPlay);

		// The coin rush ends when its twenty seconds run out.
		frames(game, 19 * 60);
		CHECK(game.phase3Coins.size() == 10);
		CHECK(game.clock.left == Approx(1).margin(0.05));
		frames(game, 70);
		CHECK(game.phase().phase == 4);
		CHECK_FALSE(game.clock.inPlay);

		game.tally.kicked = 14;
		frames(game, 2);
		CHECK(game.phase().phase == 5);
		game.tally.kicked = 20;
		frames(game, 2);
		CHECK(game.phase().phase == 6);
		game.tally.kicked = 24;
		frames(game, 2);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == MessageLook::Won);
	}

	SECTION("catching all ten coins of the rush ends it at once")
	{
		CellarPests game = playing();
		game.tally.kicked = 4;
		frames(game, 2);
		game.tally.kicked = 10;
		frames(game, 2);
		REQUIRE(game.phase3Coins.size() == 10);
		while (!game.phase3Coins.empty())
		{
			game.tam.position = game.phase3Coins.front().position;
			game.tam.velocity = {};
			frames(game, 1);
		}
		frames(game, 2);
		CHECK(game.tam.score == 8000);
		CHECK(game.phase().phase == 4);
	}

	SECTION("a beetle bumped from below goes over; kicked off, a coin comes out of a top pipe")
	{
		CellarPests game = playing();
		Pest& beetle = pestAt(game, game.beetles, 2);
		bump(game, beetle);
		REQUIRE(beetle.look == PestLook::Flipped);
		CHECK(game.tam.lives == 3);

		// Tam walks into it on the low floor: kicked, and gone once its kicking is over.
		game.tam.position = { beetle.position.x - 30, low - game.tam.size.y };
		game.tam.velocity = {};
		frames(game, 2);
		game.key(Key::D, true);
		frames(game, 50);
		game.key(Key::D, false);
		frames(game, 30);
		CHECK_FALSE(beetle.inPlay);
		CHECK(game.tally.kicked == 1);
		CHECK(game.tam.score == 800);

		REQUIRE(game.coins.size() == 1);
		CHECK(game.coins[0].position.x < 60);
		CHECK(game.coins[0].position.y < 64);
		CHECK(game.coins[0].velocity.x > 0);
		game.tam.position = game.coins[0].position;
		game.tam.velocity = {};
		frames(game, 2);
		CHECK(game.tam.score == 1600);
		CHECK(game.coins.empty());
	}

	SECTION("a coin no one catches walks the floors into a bottom pipe and is gone")
	{
		CellarPests game = playing();
		Pest& beetle = pestAt(game, game.beetles, 2);
		bump(game, beetle);
		game.tam.position = { beetle.position.x - 30, low - game.tam.size.y };
		game.tam.velocity = {};
		game.key(Key::D, true);
		frames(game, 50);
		game.key(Key::D, false);
		game.tam.position = { 20, ground - game.tam.size.y };
		REQUIRE(game.coins.size() == 1);

		// Put on the ground going right, it reaches the right drain.
		game.coins[0].position = { 200, ground - game.coins[0].size.y };
		game.coins[0].velocity = { 30, 0 };
		frames(game, 60);
		REQUIRE(game.coins.size() == 1);
		frames(game, 2 * 60);
		CHECK(game.coins.empty());
		CHECK(game.tam.score == 800);
	}

	SECTION("a rat takes two bumps: the first makes it mad and quicker")
	{
		CellarPests game = playing();
		game.tally.kicked = 4;
		frames(game, 2);
		game.tally.kicked = 10;
		frames(game, 2);
		frames(game, 21 * 60);
		REQUIRE(game.phase().phase == 4);
		Pest& rat = pestAt(game, game.rats, 2);
		rat.velocity.x = 30;
		frames(game, 1);

		bump(game, rat);
		CHECK(rat.look == PestLook::Mad);
		CHECK(rat.velocity.x == Approx(60));
		CHECK(game.tam.lives == 3);

		rat.position.x = 40;
		rat.velocity.x = 0;
		frames(game, 30);
		REQUIRE(rat.look == PestLook::Mad);
		bump(game, rat);
		CHECK(rat.look == PestLook::Flipped);
	}

	SECTION("a pest left on its back gets up by itself, red, and blue the second time")
	{
		CellarPests game = playing();
		Pest& beetle = pestAt(game, game.beetles, 2);
		game.tam.position.x = 200;
		for (PestColors colors : { PestColors::Angry, PestColors::Furious })
		{
			bump(game, beetle);
			REQUIRE(beetle.look == PestLook::Flipped);
			game.tam.position.x = 200;
			frames(game, 8 * 60 + 10);
			CHECK(beetle.look == PestLook::Walking);
			CHECK(beetle.colors == colors);
			beetle.position = { 40, low - beetle.size.y };
			beetle.velocity = {};
			frames(game, 2);
		}
	}

	SECTION("a bump under the BANG turns every pest on the floors over, the block a look smaller")
	{
		CellarPests game = playing();
		Pest& beetle = pestAt(game, game.beetles, 2);
		game.tam.position = { game.bang.position.x, ground - game.tam.size.y };
		game.tam.velocity = {};
		frames(game, 2);
		tap(game, Key::Space);
		frames(game, 40);
		CHECK(game.bang.look == BangLook::Two);
		CHECK(beetle.look == PestLook::Flipped);
	}

	SECTION("a pest that meets a keeper's body costs a life; back blinking a while")
	{
		CellarPests game = playing();
		Pest& beetle = pestAt(game, game.beetles, 2);
		game.tam.position = { beetle.position.x + beetle.size.x - 6, low - game.tam.size.y - 2 };
		game.tam.velocity = {};
		frames(game, 2);
		REQUIRE(game.screen() == Screen::Down);
		frames(game, 3 * 60);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.tam.lives == 2);
		CHECK(game.tam.inPlay);
		CHECK(game.tam.blink > 0);
		frames(game, 5 * 60);
		CHECK(game.tam.blink == Approx(0));
	}

	SECTION("2 on the title brings Bess in, in her colours, on the arrows; both out is the end")
	{
		CellarPests one = playing();
		one.tam.lives = 0;
		frames(one, 2);
		CHECK(one.screen() == Screen::Over);
		CHECK(one.message.look == MessageLook::Lost);

		CellarPests two = playing(Key::Num2);
		REQUIRE(two.bess.inPlay);
		CHECK(two.score2.inPlay);
		CHECK(two.bess.lives == 3);
		CHECK(two.bess.colors == KeeperColors::Bess);

		const float tamWas = two.tam.position.x;
		const float bessWas = two.bess.position.x;
		two.key(Key::Right, true);
		frames(two, 30);
		two.key(Key::Right, false);
		CHECK(two.bess.position.x > bessWas + 10);
		CHECK(two.tam.position.x == Approx(tamWas));

		two.tam.lives = 0;
		frames(two, 2);
		CHECK(two.screen() == Screen::Playing);
		CHECK_FALSE(two.tam.inPlay);
		two.bess.lives = 0;
		frames(two, 2);
		CHECK(two.screen() == Screen::Over);
	}
}
