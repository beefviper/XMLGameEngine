// robothalls.h
// XML Game Engine
// author: beefviper
// date: Dec 6, 2026
//
// What robothalls.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title and the scout in
// the first room among its grey robots and its walls, a wall touched
// costing a life, a shot wrecking a robot, a robot wrecked by a wall or by
// another robot and turned back by a gap, an exit into the next room with
// the doorway shut behind, armed robots firing only at a scout they see
// lined up and the grey ones never, a cleared room paying its bonus and
// bringing the warden, the warden coming if the scout lingers, and a pause.
// It shares no code with the engine, so this checks what happens, not
// every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <utility>

template <typename RobotHalls>
void robothalls_plays()
{
	using Key = sf::Keyboard::Key;
	using Screen = decltype(std::declval<const RobotHalls&>().screen());
	using Sound = typename decltype(std::declval<RobotHalls&>().takeSounds())::value_type;
	using Room = decltype(std::declval<RobotHalls&>().room);

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](RobotHalls& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](RobotHalls& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto heard = [](RobotHalls& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	const auto playing = [&]()
	{
		RobotHalls game;
		tap(game, Key::Num1);
		game.takeSounds();
		return game;
	};
	// the robots stand still, and fire (those that do) as soon as they can
	const auto still = [](RobotHalls& game)
	{
		for (auto& robot : game.robots)
		{
			robot.untilChase = 100;
			robot.untilShoot = 0.05f;
		}
	};
	// a post of the first room's wall, its second row's seventh: 8 square at 336, 176
	constexpr float postX = 336;
	constexpr float postY = 176;

	SECTION("the title waits for 1; the scout starts in the first room among three robots and the walls")
	{
		RobotHalls game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.room == Room::Room1);
		CHECK(game.robots.size() == 3);
		CHECK(game.walls.size() > 30);
		CHECK(game.player.position.x == 21);
		CHECK(game.player.position.y == 233);
		CHECK(game.player.lives == 3);
		CHECK_FALSE(game.warden.inPlay);
		CHECK_FALSE(game.westdoor.inPlay);
	}

	SECTION("a wall touched costs a life: the room stands still, then the scout is back at the start")
	{
		RobotHalls game = playing();
		game.player.position = { 0, 100 };
		frames(game, 1);
		CHECK(game.screen() == Screen::Zapped);
		CHECK(heard(game, Sound::Zap));
		CHECK_FALSE(game.player.inPlay);
		frames(game, 120);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.player.lives == 2);
		CHECK(game.player.inPlay);
		CHECK(game.player.position.x == 21);
		CHECK(game.player.position.y == 233);
	}

	SECTION("Space fires the way the scout faces; a shot wrecks a robot for 50")
	{
		RobotHalls game = playing();
		still(game);
		game.player.position = { 300, 107 };
		tap(game, Key::Space);
		REQUIRE(game.bullets.size() == 1);
		CHECK(game.bullets[0].velocity.x > 0);
		CHECK(game.bullets[0].velocity.y == 0);
		CHECK(heard(game, Sound::Shoot));
		tap(game, Key::Space);
		CHECK(game.bullets.size() == 1);

		frames(game, 20);
		CHECK(game.robots.size() == 2);
		CHECK(game.bullets.empty());
		CHECK(game.player.score == 50);
		CHECK(game.player.kills == 1);
		CHECK(heard(game, Sound::Boom));
	}

	SECTION("walked up, a shot goes up; walked on a diagonal, on the diagonal")
	{
		RobotHalls game = playing();
		still(game);
		game.player.position = { 150, 233 };
		game.key(Key::W, true);
		frames(game, 2);
		game.key(Key::W, false);
		tap(game, Key::Space);
		REQUIRE(game.bullets.size() == 1);
		CHECK(game.bullets[0].velocity.x == 0);
		CHECK(game.bullets[0].velocity.y < 0);
		game.bullets.clear();

		game.key(Key::D, true);
		game.key(Key::S, true);
		frames(game, 2);
		game.key(Key::D, false);
		game.key(Key::S, false);
		tap(game, Key::Space);
		REQUIRE(game.bullets.size() == 1);
		CHECK(game.bullets[0].velocity.x > 0);
		CHECK(game.bullets[0].velocity.y > 0);
	}

	SECTION("a robot is wrecked by a wall and by another robot, and turned back by a gap")
	{
		RobotHalls game = playing();
		still(game);
		game.robots[0].position = { postX - 7, postY - 6 };
		frames(game, 1);
		CHECK(game.robots.size() == 2);
		CHECK(game.player.score == 50);

		game.robots[1].position = game.robots[0].position = { 450, 240 };
		game.robots[1].position.x += 5;
		frames(game, 1);
		CHECK(game.robots.empty());
		CHECK(game.player.score == 180); // and 10 for each, the room cleared

		game = playing();
		still(game);
		game.robots[0].position = { 250, 50 };
		game.robots[0].velocity = { 0, -15 };
		frames(game, 1);
		REQUIRE(game.robots.size() == 3);
		CHECK(game.robots[0].velocity.y > 0);
	}

	SECTION("through the east gap into the next room, one deeper, the doorway shut behind")
	{
		RobotHalls game = playing();
		still(game);
		game.player.position = { 540, 233 };
		game.key(Key::D, true);
		for (int i = 0; i < 60 && game.room == Room::Room1; ++i) { game.frame(sixtieth); }
		game.key(Key::D, false);
		REQUIRE(game.room == Room::Room2);
		CHECK(game.player.depth == 1);
		CHECK(game.westdoor.inPlay);
		CHECK_FALSE(game.eastdoor.inPlay);
		CHECK(game.robots.size() == 4);
		CHECK(game.player.position.x == 21);
		CHECK(game.screen() == Screen::Playing);
		CHECK(heard(game, Sound::Door));
	}

	SECTION("an armed robot fires at a scout it sees lined up, not past a wall; a grey one never")
	{
		// the first room's grey robots: level with one, nothing between, and nothing
		RobotHalls game = playing();
		still(game);
		game.player.position = { 300, 107 };
		frames(game, 30);
		CHECK(game.robotshots.empty());

		game = playing();
		game.player.position = { 540, 233 };
		game.key(Key::D, true);
		for (int i = 0; i < 60 && game.room == Room::Room1; ++i) { game.frame(sixtieth); }
		game.key(Key::D, false);
		REQUIRE(game.room == Room::Room2);
		still(game);
		game.takeSounds();

		// past the wall down the middle of the room: nothing
		game.player.position = { 150, 233 };
		frames(game, 10);
		CHECK(game.robotshots.empty());

		// level with one, nothing between
		still(game);
		game.player.position = { 300, 233 };
		frames(game, 10);
		CHECK(std::any_of(game.robotshots.begin(), game.robotshots.end(), [](const auto& shot) { return shot.velocity.x < 0 && shot.velocity.y == 0; }));
		CHECK(heard(game, Sound::Robotshoot));
	}

	SECTION("a room cleared pays 10 for each wrecked, and the warden comes at once, faster")
	{
		RobotHalls game = playing();
		still(game);
		for (auto& robot : game.robots) { robot.position = { postX - 7, postY - 6 }; }
		frames(game, 3);
		REQUIRE(game.robots.empty());
		CHECK(game.player.score == 180);
		CHECK(game.player.kills == 0);
		CHECK(game.warden.inPlay);
		CHECK(game.warden.speed == 120);
	}

	SECTION("the warden rolls in if the scout lingers")
	{
		RobotHalls game = playing();
		still(game);
		frames(game, 13 * 60);
		CHECK_FALSE(game.warden.inPlay);
		frames(game, 70);
		CHECK(game.warden.inPlay);
		CHECK(heard(game, Sound::Warden));
	}

	SECTION("Pause stops the game and starts it again")
	{
		RobotHalls game = playing();
		game.key(Key::D, true);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const float x = game.player.position.x;
		frames(game, 10);
		CHECK(game.player.position.x == x);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);
		frames(game, 1);
		CHECK(game.player.position.x > x);
		game.key(Key::D, false);
	}
}
