// tumblers.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What tumblers.xml written out by windows-cpp must do.

#include "tumblers.h"

#include <catch2/catch_test_macros.hpp>

#include <array>

using tumblers::Answer;
using tumblers::Dial;
using tumblers::Game;
using tumblers::Peg;
using tumblers::Screen;
using tumblers::Setting;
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

	// the lock and the dials as the test wants them, then a try
	void attempt(Game& game, const std::array<int, 4>& lock, const std::array<int, 4>& dialed)
	{
		for (std::size_t i = 0; i < 4; ++i)
		{
			game.setting[i].hue = lock[i];
			game.dials[i].hue = dialed[i];
		}
		tap(game, Key::Space);
		play(game, 1);
	}
}

TEST_CASE("tumblers: a dial turns, and only the one picked")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 1);
	CHECK(game.dials[0].look == Dial::Look::Red);
	for (const auto& each : game.setting) { CHECK((each.hue >= 1 && each.hue <= 6)); }
	tap(game, Key::W);
	CHECK(game.dials[0].look == Dial::Look::Green);
	tap(game, Key::D);
	tap(game, Key::S);
	CHECK(game.dials[1].look == Dial::Look::Orange);
	CHECK(game.dials[0].look == Dial::Look::Green);
	tap(game, Key::W);
	CHECK(game.dials[1].hue == 1);
	for (int i = 0; i < 5; ++i) { tap(game, Key::D); }
	CHECK(game.cursor.position.x == game.dials[3].position.x);
}

TEST_CASE("tumblers: a try is answered")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 1);
	attempt(game, { 1, 2, 3, 3 }, { 1, 3, 4, 3 });
	CHECK(game.status.right == 2);
	CHECK(game.status.near_ == 1);
	REQUIRE(game.pegs.size() == 4);
	CHECK(game.pegs.front().look == Peg::Look::Red);
	CHECK(game.pegs.back().cell == Cell{ 4, 1 });
	REQUIRE(game.answers.size() == 2);
	CHECK(game.answers.front().look == Answer::Look::Right2);
	CHECK(game.answers.back().look == Answer::Look::Near1);

	// a colour twice on the dials and once in the lock counts once
	attempt(game, { 1, 2, 3, 4 }, { 5, 1, 1, 6 });
	CHECK(game.status.right == 0);
	CHECK(game.status.near_ == 1);
	CHECK(game.pegs.back().cell == Cell{ 4, 2 });

	attempt(game, { 1, 2, 3, 4 }, { 1, 2, 3, 4 });
	CHECK(game.screen() == Screen::Opened);
	CHECK(game.setting[3].look == Setting::Look::Yellow);
	tap(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
	tap(game, Key::Num1);
	play(game, 1);
	CHECK(game.pegs.empty());
	CHECK(game.setting[3].look == Setting::Look::Hidden);
}

TEST_CASE("tumblers: ten tries and it stays shut")
{
	Game game;
	tap(game, Key::Num1);
	play(game, 1);
	for (int i = 0; i < 10; ++i)
	{
		CHECK(game.screen() == Screen::Playing);
		attempt(game, { 1, 1, 1, 1 }, { 2, 2, 2, 2 });
	}
	CHECK(game.pegs.size() == 40);
	CHECK(game.screen() == Screen::Over);
}
