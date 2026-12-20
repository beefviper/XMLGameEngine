// voiddrift.h
// XML Game Engine
// author: beefviper
// date: Dec 7, 2026
//
// What voiddrift.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, four big shards
// and the ship in the middle, turning, thrust and drag, shots from the nose
// that run out and four at most, a shot cracking a big shard into two
// middling ones and those into splinters, a shard that meets the ship
// wrecking it and the ship back in the middle once it is clear, a cleared
// field starting again, the hunters let in by luck and shot for their
// worth, a ship more every 10000, the best score, the game over and a
// pause. It shares no code with the engine, so this checks what happens,
// not every frame.

#pragma once

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <cmath>
#include <utility>

template <typename VoidDrift>
void voiddrift_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Approx;
	using Screen = decltype(std::declval<const VoidDrift&>().screen());

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](VoidDrift& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](VoidDrift& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto middleOf = [](const auto& thing) { return thing.position + thing.size / 2.0f; };
	// Playing, nothing in the field but one shard standing still at `at`.
	const auto alone = [&](sf::Vector2f at)
	{
		VoidDrift game;
		tap(game, Key::Num1);
		auto shard = game.shards[0];
		shard.position = at - shard.size / 2.0f;
		shard.velocity = {};
		game.shards = { shard };
		return game;
	};

	SECTION("the title waits for 1; four big shards drift, the ship in the middle")
	{
		VoidDrift game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.shards.size() == 4);
		CHECK(game.mediumshards.empty());
		CHECK(game.smallshards.empty());
		CHECK(middleOf(game.ship).x == Approx(400));
		CHECK(middleOf(game.ship).y == Approx(300));
		CHECK(game.ship.lives == 3);
		CHECK_FALSE(game.hunter.inPlay);
		CHECK_FALSE(game.smallhunter.inPlay);
		const auto first = game.shards[0].position;
		frames(game, 30);
		CHECK(game.shards[0].position != first);
	}

	SECTION("the ship turns, thrusts the way it faces and drifts to a stop")
	{
		VoidDrift game = alone({ 60, 60 });
		game.key(Key::D, true);
		frames(game, 30);
		game.key(Key::D, false);
		CHECK(std::fmod(game.ship.heading + 360, 360.0f) == Approx(120).margin(0.5));
		game.key(Key::A, true);
		frames(game, 30);
		game.key(Key::A, false);
		CHECK(std::fmod(game.ship.heading + 360, 360.0f) == Approx(0).margin(0.5));

		game.key(Key::W, true);
		frames(game, 30);
		game.key(Key::W, false);
		CHECK(game.ship.velocity.y < -80);
		CHECK(game.ship.velocity.x == Approx(0).margin(0.01));
		const float speed = -game.ship.velocity.y;
		frames(game, 34);
		CHECK(-game.ship.velocity.y == Approx(speed / 2).epsilon(0.05));
	}

	SECTION("shots leave the nose, four at most, and run out after a second")
	{
		VoidDrift game = alone({ 60, 540 });
		tap(game, Key::Space);
		REQUIRE(game.shots.size() == 1);
		CHECK(middleOf(game.shots[0]).x == Approx(400).margin(1));
		CHECK(middleOf(game.shots[0]).y < 300);
		CHECK(game.shots[0].velocity.y == Approx(-480));
		for (int i = 0; i < 5; ++i) { tap(game, Key::Space); }
		CHECK(game.shots.size() == 4);
		frames(game, 62);
		CHECK(game.shots.empty());
	}

	SECTION("a shot cracks a big shard into two middling ones, those into splinters")
	{
		VoidDrift game = alone({ 400, 150 });
		tap(game, Key::Space);
		frames(game, 30);
		CHECK(game.shards.empty());
		CHECK(game.mediumshards.size() == 2);
		CHECK(game.ship.score == 20);
		CHECK(game.shots.empty());

		auto medium = game.mediumshards[0];
		medium.position = sf::Vector2f{ 400, 150 } - medium.size / 2.0f;
		medium.velocity = {};
		auto far = medium;
		far.position = { 20, 520 };
		game.mediumshards = { medium, far };
		tap(game, Key::Space);
		frames(game, 30);
		CHECK(game.mediumshards.size() == 1);
		CHECK(game.smallshards.size() == 2);
		CHECK(game.ship.score == 70);

		auto small = game.smallshards[0];
		small.position = sf::Vector2f{ 400, 150 } - small.size / 2.0f;
		small.velocity = {};
		game.smallshards = { small };
		tap(game, Key::Space);
		frames(game, 30);
		CHECK(game.smallshards.empty());
		CHECK(game.ship.score == 170);
	}

	SECTION("a shard that meets the ship wrecks it; it comes back in the middle once that is clear")
	{
		VoidDrift game = alone({ 60, 60 });
		auto shard = game.shards[0];
		shard.position = middleOf(game.ship) - shard.size / 2.0f;
		game.shards.push_back(shard);
		frames(game, 1);
		CHECK_FALSE(game.ship.inPlay);
		CHECK(game.ship.lives == 2);
		CHECK(game.wrecks.size() == 1);
		CHECK(game.mediumshards.size() == 2);
		CHECK(game.ship.score == 20);

		// the field moved off: two seconds on, the ship comes back
		game.mediumshards.clear();
		frames(game, 100);
		CHECK_FALSE(game.ship.inPlay);
		frames(game, 30);
		CHECK(game.ship.inPlay);
		CHECK(middleOf(game.ship).x == Approx(400));
		CHECK(middleOf(game.ship).y == Approx(300));
	}

	SECTION("a cleared field drifts in again")
	{
		VoidDrift game = alone({ 60, 60 });
		game.shards.clear();
		frames(game, 1);
		CHECK(game.shards.size() == 4);
	}

	SECTION("a hunter falls due: the big one by bad luck, the small one as the score climbs")
	{
		VoidDrift game = alone({ 60, 60 });
		game.hunting.luck = 0.5f;
		game.hunting.due = 1;
		frames(game, 1);
		CHECK(game.hunter.inPlay);
		CHECK_FALSE(game.smallhunter.inPlay);
		CHECK(game.hunting.due == 0);
		CHECK(game.hunter.velocity.x == Approx(120));

		// not another while one is out
		game.hunting.due = 1;
		frames(game, 1);
		CHECK_FALSE(game.smallhunter.inPlay);
		game.hunting.due = 0;

		// off the right edge it is gone, and the next by luck is the small one
		game.hunter.position.x = 790;
		frames(game, 1);
		CHECK_FALSE(game.hunter.inPlay);
		game.ship.score = 30000;
		game.best.score = 30000;
		game.hunting.due = 1;
		frames(game, 2);
		CHECK(game.smallhunter.inPlay);
		CHECK_FALSE(game.hunter.inPlay);
	}

	SECTION("a hunter shot is worth 200, the small one 1000")
	{
		VoidDrift game = alone({ 60, 60 });
		game.hunting.luck = 0.5f;
		game.hunting.due = 1;
		frames(game, 1);
		REQUIRE(game.hunter.inPlay);
		game.hunter.position = sf::Vector2f{ 400, 150 } - game.hunter.size / 2.0f;
		game.hunter.velocity = {};
		tap(game, Key::Space);
		frames(game, 25);
		CHECK_FALSE(game.hunter.inPlay);
		CHECK(game.ship.score == 200);
	}

	SECTION("a hunter that meets a shard is broken, and cracks it, for no points")
	{
		VoidDrift game = alone({ 200, 150 });
		game.hunting.luck = 0.5f;
		game.hunting.due = 1;
		frames(game, 1);
		REQUIRE(game.hunter.inPlay);
		// its middle on the shard's right tip
		game.hunter.position = game.shards[0].position + sf::Vector2f{ 61, 34 } - game.hunter.size / 2.0f;
		game.hunter.velocity = {};
		frames(game, 1);
		CHECK_FALSE(game.hunter.inPlay);
		CHECK(game.shards.empty());
		CHECK(game.mediumshards.size() == 2);
		CHECK(game.ship.score == 0);
	}

	SECTION("every 10000 is a ship more, and the best score follows")
	{
		VoidDrift game = alone({ 60, 60 });
		game.ship.score = 10000;
		frames(game, 1);
		CHECK(game.ship.lives == 4);
		frames(game, 1);
		CHECK(game.best.score == 10000);
	}

	SECTION("the last ship lost is the game over; space starts again from the title")
	{
		VoidDrift game = alone({ 60, 60 });
		game.ship.lives = 1;
		auto shard = game.shards[0];
		shard.position = middleOf(game.ship) - shard.size / 2.0f;
		game.shards.push_back(shard);
		frames(game, 2);
		CHECK(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.ship.lives == 3);
	}

	SECTION("Pause stops the game and starts it again")
	{
		VoidDrift game;
		tap(game, Key::Num1);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const auto at = game.shards[0].position;
		frames(game, 10);
		CHECK(game.shards[0].position == at);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);
	}
}
