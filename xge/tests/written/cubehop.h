// cubehop.h
// XML Game Engine
// author: beefviper
// date: Dec 6, 2026
//
// What cubehop.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, a hop that arcs
// up and lands on the next block and turns it green, the mirror that turns
// Pip going left, a hop off the stack costing a life, the hornet hatching
// and hunting Pip, a balloon lifting Pip back to the top once, and a
// pause. It shares no code with the engine, so this checks what happens,
// not every frame.

#pragma once

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <utility>

template <typename CubeHop>
void cubehop_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Approx;
	using Screen = decltype(std::declval<const CubeHop&>().screen());
	using PipLook = decltype(std::declval<CubeHop&>().pip.look);
	using HornetLook = decltype(std::declval<CubeHop&>().hornet.look);
	using BlockLook = decltype(std::declval<CubeHop&>().blocks.front().look);
	using BalloonLook = decltype(std::declval<CubeHop&>().balloons.front().look);

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](CubeHop& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](CubeHop& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	// The game started, the pebble and the hornet out of the way, where
	// their hops go nowhere.
	const auto playing = [&]()
	{
		CubeHop game;
		tap(game, Key::Num1);
		game.pebble.position = { 232, 210 };
		game.pebble.metAt = game.pebble.position;
		game.hornet.position = { 232, 210 };
		game.hornet.metAt = game.hornet.position;
		frames(game, 2);
		return game;
	};
	// One hop, there and landed.
	const auto hop = [&](CubeHop& game, Key key)
	{
		tap(game, key);
		frames(game, 20);
	};

	SECTION("the title waits for 1; Pip starts on the top block, every block grey")
	{
		CubeHop game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.pip.position.x == 120);
		CHECK(game.pip.position.y == 38);
		CHECK(game.player.lives == 3);
		CHECK(game.blocks.size() == 28);
		CHECK(game.balloons.size() == 2);
		frames(game, 2);
		CHECK(game.player.score == 0);
	}

	SECTION("a hop arcs up off its way and lands on the next block, which grows moss")
	{
		CubeHop game = playing();
		const sf::Vector2f start = game.pip.position;
		tap(game, Key::D);
		frames(game, 9);
		CHECK(game.pip.airTime > 0);
		CHECK(game.pip.altitude == Approx(10.0f).margin(0.5f));
		CHECK(game.blocks[2].look == BlockLook::Bare); // not until Pip lands
		frames(game, 11);
		CHECK(game.pip.airTime <= 0);
		CHECK(game.pip.position.x == Approx(start.x + 16));
		CHECK(game.pip.position.y == Approx(start.y + 24));
		CHECK(game.pip.look == PipLook::Front);
		CHECK(game.blocks[2].look == BlockLook::Mossy);
		CHECK(game.blocks[1].look == BlockLook::Bare);
		CHECK(game.blocks[0].look == BlockLook::Bare);
		CHECK(game.player.score == 25);

		// Back up turns the top green; down again onto a mossy block scores nothing.
		hop(game, Key::A);
		CHECK(game.pip.position.x == Approx(start.x));
		CHECK(game.pip.position.y == Approx(start.y));
		CHECK(game.blocks[0].look == BlockLook::Mossy);
		CHECK(game.player.score == 50);
		hop(game, Key::D);
		CHECK(game.player.score == 50);
		CHECK(game.player.lives == 3);
	}

	SECTION("going left Pip is drawn the other way round")
	{
		CubeHop game = playing();
		CHECK_FALSE(game.pip.mirrored);
		hop(game, Key::S);
		CHECK(game.pip.mirrored);
		CHECK(game.pip.look == PipLook::Front);
		hop(game, Key::W);
		CHECK_FALSE(game.pip.mirrored);
		CHECK(game.pip.look == PipLook::Back);
		hop(game, Key::A);
		CHECK(game.pip.mirrored);
		CHECK(game.pip.look == PipLook::Back);
	}

	SECTION("a hop off the stack drops Pip away and costs a life")
	{
		CubeHop game = playing();
		hop(game, Key::A);
		CHECK(game.screen() == Screen::Fell);
		CHECK_FALSE(game.pip.inPlay);
		CHECK(game.player.lives == 3);
		frames(game, 75);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.player.lives == 2);
		CHECK(game.pip.inPlay);
		CHECK(game.pip.position.x == 120);
		CHECK(game.pip.position.y == 38);
	}

	SECTION("the egg hatches on the bottom row and the hornet hunts Pip a hop at a time")
	{
		CubeHop game;
		tap(game, Key::Num1);
		game.pebble.position = { 232, 210 };
		game.pebble.metAt = game.pebble.position;
		game.hornet.position = { 24, 174 }; // on the bottom row's left block
		CHECK(game.hornet.look == HornetLook::Egg);
		frames(game, 2);
		CHECK(game.hornet.look == HornetLook::Hornet);
		CHECK(game.hornet.hatched == 1);

		frames(game, 70);
		CHECK(game.hornet.position.y < 174);
		CHECK(game.hornet.position.x > 24);
		CHECK(game.hornet.mirrored); // its pictures face left, and it goes right

		for (int i = 0; i < 600 && game.screen() == Screen::Playing; ++i) { frames(game, 1); }
		CHECK(game.screen() == Screen::Caught);
		CHECK(game.player.lives == 3);
		frames(game, 95);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.player.lives == 2);
		CHECK(game.hornet.look == HornetLook::Egg);
	}

	SECTION("a balloon lifts Pip back to the top once, and the hornet chasing is blown away")
	{
		CubeHop game = playing();
		game.hornet.hatched = 1;
		game.pip.position = { 40, 158 };
		frames(game, 2);
		const int before = game.player.score;
		hop(game, Key::A);
		CHECK(game.pip.position.x == Approx(120));
		CHECK(game.pip.position.y == Approx(38));
		CHECK(game.player.lives == 3);
		CHECK(game.balloons[0].look == BalloonLook::Used);
		CHECK(game.balloons[1].look == BalloonLook::Ready);
		CHECK(game.player.score - before == 525); // the hornet, and the top block landed on
		CHECK(game.hornet.hatched == 0);

		// The balloon is gone: the same hop again falls.
		game.hornet.position = { 232, 210 };
		game.hornet.metAt = game.hornet.position;
		game.pip.position = { 40, 158 };
		frames(game, 2);
		tap(game, Key::A);
		frames(game, 20 + 75);
		CHECK(game.player.lives == 2);
	}

	SECTION("every block green wins; Space plays again")
	{
		CubeHop game = playing();
		for (auto& block : game.blocks) { block.look = BlockLook::Mossy; }
		game.blocks[2].look = BlockLook::Bare;
		game.player.blocks = 27;
		hop(game, Key::D);
		CHECK(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
	}

	SECTION("Pause stops everything until it is pressed again")
	{
		CubeHop game = playing();
		tap(game, Key::D);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const sf::Vector2f at = game.pip.position;
		frames(game, 30);
		CHECK(game.pip.position == at);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);
	}
}
