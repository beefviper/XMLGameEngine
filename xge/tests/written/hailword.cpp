// hailword.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What hailword.xml written out by windows-cpp must do.

#include "hailword.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>

using hailword::Game;
using hailword::Screen;
using hailword::Stone;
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

	void begin(Game& game)
	{
		tap(game, Key::Num1);
		REQUIRE(game.screen() == Screen::Playing);
	}

	void type(Game& game, const std::string& letters)
	{
		for (const char letter : letters) { tap(game, static_cast<Key>(static_cast<int>(Key::A) + letter - 'A')); }
	}

	// One more hailstone falls, and has this word.
	Stone& falls(Game& game, const std::string& word, float y)
	{
		const std::size_t before = game.stones.size();
		while (game.stones.size() == before) { play(game, 1); }
		Stone& stone = game.stones.back();
		stone.word = word;
		stone.position.y = y;
		stone.size = measured(word, 16);
		return stone;
	}
}

TEST_CASE("a hailstone falls with a word of its own")
{
	Game game;
	begin(game);
	play(game, 158);
	REQUIRE(game.stones.size() == 1);
	const Stone& stone = game.stones.front();
	CHECK(std::count(hailword::stoneWords.begin(), hailword::stoneWords.end(), stone.word) == 1);
	CHECK(stone.velocity.y == 30);
}

TEST_CASE("a letter typed goes from the front of the word, and the others stay where they are")
{
	Game game;
	begin(game);
	Stone& stone = falls(game, "RAIN", 60);
	const float end = stone.position.x + stone.size.x;
	type(game, "R");
	CHECK(stone.word == "AIN");
	CHECK(game.status.score == 10);
	CHECK(stone.position.x + stone.size.x == end);

	// a wrong one does nothing
	type(game, "X");
	CHECK(stone.word == "AIN");
	CHECK(game.status.score == 10);

	// the last melts it, for fifty more
	type(game, "AIN");
	play(game, 6);
	CHECK(game.stones.empty());
	CHECK(game.status.score == 90);
	CHECK(game.status.melted == 1);
}

TEST_CASE("the word begun takes the letters, or else the lowest that starts so")
{
	Game game;
	begin(game);
	Stone& first = falls(game, "RAIN", 60);
	Stone& second = falls(game, "ALE", 200);
	type(game, "RA");
	CHECK(first.word == "IN");
	CHECK(second.word == "ALE");

	type(game, "IN");
	play(game, 6);
	Stone& third = falls(game, "ACE", 300);
	type(game, "A");
	CHECK(second.word == "ALE");
	CHECK(third.word == "CE");
}

TEST_CASE("a hailstone breaks the pane it lands on, and the last pane ends the game")
{
	Game game;
	begin(game);
	falls(game, "RAIN", 400).position.x = 140;
	play(game, 60);
	CHECK(game.stones.empty());
	CHECK(game.status.panes == 4);
	CHECK(game.roof[1].look == hailword::Roof::Look::Broken);
	CHECK(game.roof[2].look == hailword::Roof::Look::Whole);

	game.status.panes = 1;
	falls(game, "RAIN", 400).position.x = 140;
	play(game, 60);
	CHECK(game.screen() == Screen::Over);

	// and a new game waits as long as the first did
	game.status.gap = 1;
	tap(game, Key::Space);
	CHECK(game.status.timer == 2.6f);
}

TEST_CASE("ten melted make a heavier storm")
{
	Game game;
	begin(game);
	game.status.melted = 10;
	play(game, 1);
	CHECK(game.status.melted == 0);
	CHECK(game.status.storm == 2);
	CHECK(game.status.pace == 36);
	CHECK(game.status.gap < 2.45f);
}

TEST_CASE("nothing is typed while it is paused")
{
	Game game;
	begin(game);
	Stone& stone = falls(game, "RAIN", 60);
	tap(game, Key::Pause);
	type(game, "RAIN");
	CHECK(stone.word == "RAIN");
}
