// mossworm.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What mossworm.xml written out by windows-cpp must do.

#include "mossworm.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>

using mossworm::Game;
using mossworm::Screen;
using mossworm::Stone;
using mossworm::Worm;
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

	void start(Game& game)
	{
		tap(game, Key::Num1);
		play(game, 1);
	}

	Worm& segment(Game& game, int column, int row)
	{
		return *std::ranges::find_if(game.worm, [&](const Worm& each) { return each.cell == Cell{ column, row }; });
	}

	auto leading(const Game& game)
	{
		return std::ranges::count_if(game.worm, [](const Worm& each) { return each.going; });
	}

	// a seed just under a thing, that comes up to it in the next frame
	void shoot(Game& game, const Thing& thing)
	{
		game.gardener.position = { thing.position.x + thing.size.x / 2 - game.gardener.size.x / 2, thing.position.y + thing.size.y };
		tap(game, Key::Space);
		play(game, 2);
	}
}

TEST_CASE("The worm winds along its row, and down one the other way at the side")
{
	Game game(1);
	start(game);
	REQUIRE(game.worm.size() == 12);
	Worm& head = segment(game, 13, 1);
	CHECK(leading(game) == 1);
	CHECK(head.links.size() == 11);
	play(game, 5);
	CHECK(head.cell == Cell{ 14, 1 });
	CHECK(head.links.front()->cell == Cell{ 13, 1 });
	CHECK(head.links.back()->cell == Cell{ 3, 1 });

	head.cell = { 30, 1 };
	play(game, 5);
	CHECK(head.cell == Cell{ 30, 2 });
	CHECK(head.way == Side::Left);
}

TEST_CASE("A stone turns the worm")
{
	Game game(1);
	start(game);
	Worm& head = segment(game, 13, 1);
	game.stones.front().cell = { 14, 1 };
	play(game, 5);
	CHECK(head.cell == Cell{ 13, 2 });
	CHECK(head.way == Side::Left);
}

TEST_CASE("At the bottom the worm rises, and at the patch's line falls again")
{
	Game game(1);
	start(game);
	Worm& head = segment(game, 13, 1);
	head.links.clear();
	head.cell = { 30, 32 };
	play(game, 5);
	CHECK(head.look == Worm::Look::Rising);
	CHECK(head.cell == Cell{ 30, 31 });

	head.cell = { 30, 27 };
	head.way = Side::Right;
	play(game, 5);
	CHECK(head.look == Worm::Look::Falling);
	CHECK(head.cell == Cell{ 30, 28 });
	CHECK(head.way == Side::Left);
}

TEST_CASE("A segment shot leaves a stone, and two worms")
{
	Game game(1);
	start(game);
	const auto stones = game.stones.size();
	Worm& middle = segment(game, 7, 1);
	Worm& next = segment(game, 6, 1);
	shoot(game, middle);
	CHECK(game.worm.size() == 11);
	CHECK(game.stones.size() == stones + 1);
	CHECK(game.status.score == 10);
	CHECK(leading(game) == 2);
	CHECK(next.look == Worm::Look::Falling);
	CHECK(next.links.size() == 4);

	shoot(game, *std::ranges::find_if(game.worm, [](const Worm& each) { return each.going; }));
	CHECK(game.status.score == 110);
}

TEST_CASE("A stone takes four seeds")
{
	Game game(1);
	start(game);
	Stone& stone = game.stones.front();
	const auto stones = game.stones.size();
	shoot(game, stone);
	CHECK(stone.look == Stone::Look::Worn);
	shoot(game, stone);
	CHECK(stone.look == Stone::Look::Half);
	shoot(game, stone);
	CHECK(stone.look == Stone::Look::Stub);
	shoot(game, stone);
	CHECK(game.stones.size() == stones - 1);
	CHECK(game.status.score == 1);
}

TEST_CASE("Caught, a life is gone and the worm starts again; all shot, another comes")
{
	Game game(1);
	start(game);
	game.gardener.position = segment(game, 13, 1).position;
	play(game, 1);
	CHECK(game.screen() == Screen::Caught);
	CHECK_FALSE(game.gardener.visible);
	play(game, 90);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.gardener.visible);
	CHECK(game.status.lives == 2);
	CHECK(game.worm.size() == 12);

	for (Worm& each : game.worm) { each.visible = false; }
	play(game, 1);
	CHECK(std::ranges::count_if(game.worm, [](const Worm& each) { return each.visible; }) == 12);
	CHECK(leading(game) == 1);
}

TEST_CASE("The beetle eats stones it runs over, and bounces off the line")
{
	Game game(1);
	start(game);
	play(game, 60 * 9 + 2);
	REQUIRE(game.beetles.size() == 1);
	Thing& beetle = game.beetles.front();
	const auto stones = game.stones.size();
	beetle.position = game.stones.back().position - sf::Vector2f{ 20, 0 };
	beetle.velocity = { 96, 0 };
	play(game, 10);
	CHECK(game.stones.size() == stones - 1);

	beetle.position = { 200, game.line.front().position.y + 17 };
	beetle.velocity = { 0, -120 };
	play(game, 2);
	CHECK(beetle.velocity.y == 120);
}
