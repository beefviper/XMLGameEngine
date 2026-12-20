// dockside.h
// XML Game Engine
// author: beefviper
// date: Dec 7, 2026
//
// What dockside.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, a hook moved at
// the reel's speed, a fish taking a free hook and riding up on it, a fish
// landed at the surface for its worth with the hook and the fish put back
// and the shark a little faster, the shark eating a hooked fish, the fish
// turning at the sides, the computer's hook going down for the second
// grouper and reeling in, and 75 pounds winning. It shares no code with
// the engine, so this checks what happens, not every frame.

#pragma once

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <utility>

template <typename Dockside>
void dockside_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Approx;
	using Screen = decltype(std::declval<const Dockside&>().screen());

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](Dockside& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](Dockside& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	// Two players at the docks, the shark held still out of the way.
	const auto docked = [&]()
	{
		Dockside game;
		tap(game, Key::Num2);
		game.shark.position = { 0, 195 };
		game.shark.velocity = { 0, 0 };
		return game;
	};

	SECTION("the title waits for 1 or 2")
	{
		Dockside game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.people == 1);

		Dockside two;
		tap(two, Key::Num2);
		CHECK(two.screen() == Screen::Playing);
		CHECK(two.people == 2);
	}

	SECTION("w a s d move the left hook at the reel's speed")
	{
		Dockside game = docked();
		CHECK(game.hook1.position.x == Approx(204));
		CHECK(game.hook1.position.y == Approx(210));
		game.key(Key::D, true);
		frames(game, 60);
		game.key(Key::D, false);
		CHECK(game.hook1.position.x == Approx(354).margin(0.5));
		game.key(Key::W, true);
		frames(game, 60);
		game.key(Key::W, false);
		CHECK(game.hook1.position.y == Approx(60).margin(0.5));
		game.key(Key::W, true);
		frames(game, 60);
		game.key(Key::W, false);
		CHECK(game.hook1.position.y == Approx(0)); // stuck at the top
	}

	SECTION("a fish takes a free hook, stops and rides up on it; landed it scores its worth")
	{
		Dockside game = docked();
		game.hook1.position = { 300, 548 };
		game.fish[0].position = { 300, 548 };
		frames(game, 1);
		CHECK(game.hook1.line == 2);
		CHECK(game.fish[0].by == 1);
		CHECK(game.fish[0].velocity.x == Approx(0));
		const float x = game.fish[0].position.x;
		game.key(Key::D, true);
		frames(game, 30);
		game.key(Key::D, false);
		CHECK(game.fish[0].position.x == Approx(x + 75).margin(0.5));
		CHECK(game.fish[0].position.y == Approx(548));

		// another fish the hook passes takes nothing
		game.fish[1].position = game.hook1.position;
		game.fish[1].velocity = { 0, 0 };
		frames(game, 1);
		CHECK(game.fish[1].by == 0);

		// up at the surface: the herring's 2 pounds, the hook and the fish put back, the shark faster
		game.shark.velocity = { 100, 0 };
		game.hook1.position = { 300, 160 };
		frames(game, 1);
		CHECK(game.left.score == 2);
		CHECK(game.hook1.line == 0);
		CHECK(game.hook1.position.x == Approx(204));
		CHECK(game.hook1.position.y == Approx(210));
		CHECK(game.fish[0].by == 0);
		CHECK(game.fish[0].position.x == Approx(420));
		CHECK(game.fish[0].position.y == Approx(270));
		CHECK(game.fish[0].velocity.x == Approx(60));
		CHECK(game.shark.velocity.x == Approx(110));
	}

	SECTION("a grouper is worth 6, to the right angler on the right hook")
	{
		Dockside game = docked();
		game.hook2.position = { 300, 548 };
		game.fish[5].position = { 300, 548 };
		frames(game, 1);
		CHECK(game.hook2.line == 2);
		CHECK(game.fish[5].by == 2);
		game.hook2.position = { 300, 160 };
		frames(game, 1);
		CHECK(game.right.score == 6);
		CHECK(game.left.score == 0);
		CHECK(game.hook2.line == 0);
		CHECK(game.fish[5].position.x == Approx(500));
	}

	SECTION("the shark eats a fish on a line, and leaves the rest")
	{
		Dockside game = docked();
		game.shark.position = { 300, 195 };
		game.fish[3].position = { 310, 200 }; // a bream on no line
		game.fish[3].velocity = { 0, 0 };
		frames(game, 1);
		CHECK(game.fish[3].position.x == Approx(310));

		game.hook2.position = { 600, 548 };
		game.fish[2].position = { 600, 548 };
		frames(game, 1);
		REQUIRE(game.fish[2].by == 2);
		game.hook2.position = { 310, 200 };
		frames(game, 1);
		CHECK(game.right.score == 0);
		CHECK(game.hook2.line == 0);
		CHECK(game.fish[2].by == 0);
		CHECK(game.fish[2].position.x == Approx(600));
		CHECK(game.fish[2].position.y == Approx(370));
	}

	SECTION("fish turn about at the sides")
	{
		Dockside game = docked();
		game.fish[0].position.x = 765;
		frames(game, 1);
		CHECK(game.fish[0].velocity.x == Approx(-60));
		game.fish[0].position.x = -1;
		frames(game, 1);
		CHECK(game.fish[0].velocity.x == Approx(60));
	}

	SECTION("the computer takes its hook down toward the second grouper, and reels in a bite")
	{
		Dockside game;
		tap(game, Key::Num1);
		frames(game, 1);
		CHECK(game.hook2.position.y == Approx(212.5f));
		CHECK(game.hook2.position.x == Approx(584.5f));

		game.hook2.line = 2;
		game.shark.position = { 0, 195 };
		game.shark.velocity = { 0, 0 };
		game.hook2.position = { 587, 400 };
		frames(game, 1);
		CHECK(game.hook2.position.y == Approx(397.5f));
		CHECK(game.hook2.position.x == Approx(587));
	}

	SECTION("75 pounds wins; space plays again")
	{
		Dockside game = docked();
		game.right.score = 75;
		frames(game, 1);
		CHECK(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.right.score == 0);
	}
}
