// swarmdive.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What swarmdive.xml written out by windows-cpp must do.

#include "swarmdive.h"

#include <catch2/catch_test_macros.hpp>

using swarmdive::Game;
using swarmdive::Hornet;
using swarmdive::Screen;
using Key = sf::Keyboard::Key;

// Every letter half as wide as it is high: the font is main.cpp's.
sf::Vector2f measured(const std::string& text, unsigned size, Font)
{
	return { static_cast<float>(text.size()) * static_cast<float>(size) / 2, static_cast<float>(size) };
}
float wide(char, const Style& style) { return static_cast<float>(style.size) / 2; }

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

	std::size_t shown(const std::array<Hornet, 10>& drones)
	{
		return static_cast<std::size_t>(std::count_if(drones.begin(), drones.end(), [](const Hornet& drone) { return drone.visible; }));
	}

	// A round for `players`, past the screen that says whose turn it is.
	void begin(Game& game, Key players)
	{
		tap(game, players);
		if (game.screen() == Screen::Player1) { tap(game, Key::Space); }
		REQUIRE(game.screen() == Screen::Playing);
	}

	// The dragonfly lost, the last way it can be.
	void lose(Game& game)
	{
		game.dragonfly.lives -= 1;
		game.dragonfly.lost += 1;
		play(game, 2); // a new best is counted first
	}
}

TEST_CASE("swarmdive: the hornets fly in and settle in their places", "[swarmdive]")
{
	Game game(3);
	begin(game, Key::Num1);
	play(game, 60);
	CHECK(game.queens[0].position.y != game.queens[0].home.y);
	play(game, 60 * 9);
	for (const Hornet& drone : game.drones2)
	{
		CHECK((!drone.visible || !drone.path || drone.position != sf::Vector2f{}));
	}
	CHECK(shown(game.drones2) == 10);
}

TEST_CASE("swarmdive: two players take turns, each with a game of their own", "[swarmdive]")
{
	Game game(3);
	begin(game, Key::Num2);
	game.dragonfly.score = 120;
	const float lives = game.dragonfly.lives;
	lose(game);
	CHECK(game.screen() == Screen::Player2);
	CHECK(game.dragonfly.score == 0);
	CHECK(game.dragonfly.lives == lives);

	play(game, 121);
	CHECK(game.screen() == Screen::Playing);
	lose(game);
	CHECK(game.screen() == Screen::Player1);
	CHECK(game.dragonfly.score == 120);
	CHECK(game.dragonfly.lives == lives - 1.0f);
}

TEST_CASE("swarmdive: a score among the best five asks for initials, and goes into its place", "[swarmdive]")
{
	Game game(3);
	begin(game, Key::Num1);
	const int second = game.table[1].score;
	game.dragonfly.score = game.table[0].score + 10;
	game.dragonfly.lives = 0;
	play(game, 200);
	if (game.screen() == Screen::Over) { tap(game, Key::Space); }
	REQUIRE(game.screen() == Screen::Naming);
	const int score = game.dragonfly.score;
	tap(game, Key::W);
	tap(game, Key::Space);
	tap(game, Key::Space);
	tap(game, Key::Space);
	CHECK(game.table[0].score == score);
	CHECK(game.table[2].score == second);
}
