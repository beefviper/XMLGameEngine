// robothalls.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What robothalls.xml written out by windows-cpp must do.

#include "robothalls.h"

#include <catch2/catch_test_macros.hpp>

using robothalls::Game;
using robothalls::Robot;
using robothalls::Screen;
using Key = sf::Keyboard::Key;

// Every letter half as wide as it is high: the font is main.cpp's.
sf::Vector2f measured(const std::string& text, unsigned size)
{
	return { static_cast<float>(text.size()) * static_cast<float>(size) / 2, static_cast<float>(size) };
}

namespace
{
	void tap(Game& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	}

	void play(Game& game, int frames)
	{
		for (int i = 0; i < frames; ++i) { game.frame(1.0f / 60); }
	}

	// The scout stands in the middle of a cell, counted from 0 across and down.
	void standIn(Game& game, float column, float row)
	{
		game.player.position = { column * 112 + 53, 48 + row * 128 + 57 };
	}

	void quieten(Game& game)
	{
		for (Robot* robot : game.robotsThings) { robot->velocity = {}; robot->timer1 = 1000; robot->timer2 = 1000; }
	}

	void begin(Game& game)
	{
		tap(game, Key::Num1);
		REQUIRE(game.screen() == Screen::Playing);
		quieten(game);
	}

	void hold(Game& game, Key key, int frames)
	{
		game.key(key, true);
		play(game, frames);
		game.key(key, false);
	}

	int standing(const Game& game)
	{
		int count = 0;
		for (const Robot* robot : game.robotsThings) { count += robot->visible; }
		return count;
	}

	void leaveByTheWest(Game& game)
	{
		game.player.position = { 24, 233 };
		hold(game, Key::A, 60);
		quieten(game);
	}
}

TEST_CASE("a hall is left by any of its four ways, and the door behind the scout shuts")
{
	Game game;
	begin(game);
	CHECK(standing(game) == 3);
	const bool open = game.eastdoor.visible;
	const sf::Vector2f wall = game.across.at(4).position;
	CHECK_FALSE(open);

	leaveByTheWest(game);
	CHECK(game.eastdoor.visible);
	CHECK_FALSE(game.westdoor.visible);
	CHECK(game.player.position.x > 400);
	CHECK(game.player.depth == 1);
	CHECK(standing(game) == 4);
	CHECK(game.across.at(4).position != wall);

	leaveByTheWest(game);
	CHECK(standing(game) == 3);
	CHECK(game.across.at(4).position == wall);
}

TEST_CASE("the scout has one shot out at a time, the way it faces, and a robot shot scores fifty")
{
	Game game;
	begin(game);
	Robot& robot = game.room1Robots.front();
	game.player.position = { robot.position.x - 80, robot.position.y };
	hold(game, Key::D, 1);
	tap(game, Key::Space);
	tap(game, Key::Space);
	play(game, 1);
	REQUIRE(game.bullets.size() == 1);
	CHECK(game.bullets.front().velocity.x > 0);
	play(game, 20);
	CHECK_FALSE(robot.visible);
	CHECK(game.bullets.empty());
	CHECK(game.player.score == 50);
	CHECK(game.player.kills == 1);
}

TEST_CASE("a robot comes for the scout, and is wrecked by a wall")
{
	Game game;
	begin(game);
	Robot& robot = game.room1Robots.front();
	robot.timer1 = 0.01f;
	play(game, 1);
	CHECK(robot.velocity.x < 0);

	robot.timer1 = 1000;
	robot.velocity = { 0, -60 };
	play(game, 90);
	CHECK_FALSE(robot.visible);
	CHECK(game.player.score == 50);
}

TEST_CASE("a robot fires at a scout it is lined up with and sees past the walls")
{
	Game game;
	begin(game);
	leaveByTheWest(game);
	Robot* robot = nullptr;
	for (Robot* any : game.robotsThings) { if (any->visible && any->position.x < 200 && any->position.y < 176) { robot = any; } }
	REQUIRE(robot != nullptr);

	const auto fires = [&]
	{
		robot->timer2 = 0.01f;
		play(game, 1);
		return !game.robotshots.empty();
	};
	game.player.position = { 277, 105 };
	CHECK_FALSE(fires());
	game.player.position = { robot->position.x - 60, robot->position.y + 30 };
	CHECK_FALSE(fires());
	game.player.position = { robot->position.x - 60, robot->position.y };
	REQUIRE(fires());
	CHECK(game.robotshots.front().velocity.x < 0);

	play(game, 120);
	CHECK(game.player.lives == 2);
}

TEST_CASE("the walls are live, and the scout comes back where it began")
{
	Game game;
	begin(game);
	const sf::Vector2f start = game.player.position;
	standIn(game, 1, 0);
	hold(game, Key::W, 60);
	CHECK(game.screen() == Screen::Zapped);
	CHECK(game.shock.visible);
	play(game, 90);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.player.visible);
	CHECK(game.player.lives == 2);
	CHECK(game.player.position == start);

	game.player.lives = 1;
	quieten(game);
	standIn(game, 1, 0);
	hold(game, Key::W, 60);
	play(game, 90);
	CHECK(game.screen() == Screen::Over);
}

TEST_CASE("the warden comes for one who waits, faster when no robot is left, and no shot stops it")
{
	Game game;
	begin(game);
	CHECK_FALSE(game.warden.visible);
	play(game, 15 * 60);
	REQUIRE(game.warden.visible);
	CHECK(game.warden.speed < 120);

	Game cleared;
	begin(cleared);
	cleared.player.kills = 3;
	for (Robot* robot : cleared.robotsThings) { robot->visible = false; }
	play(cleared, 3);
	CHECK(cleared.player.score == 30);
	CHECK(cleared.warden.visible);
	CHECK(cleared.warden.speed == 120);
}

TEST_CASE("two thousand points earn another scout")
{
	Game game;
	begin(game);
	game.player.lifepoints = 2010;
	play(game, 1);
	CHECK(game.player.lives == 4);
	CHECK(game.player.lifepoints == 10);
}
