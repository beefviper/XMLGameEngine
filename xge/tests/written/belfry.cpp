// belfry.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What belfry.xml written out by windows-cpp must do.

#include "belfry.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <vector>

using belfry::Cue;
using belfry::Game;
using belfry::North;
using belfry::Screen;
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

	// until it is the player's turn
	void listen(Game& game)
	{
		for (int i = 0; i < 6000 && game.status.turn != 1; ++i) { play(game, 1); }
	}

	void ring(Game& game, int bell)
	{
		const Key keys[] = { Key::W, Key::A, Key::D, Key::S };
		tap(game, keys[bell - 1]);
	}
}

TEST_CASE("belfry: a peal a stroke longer each round")
{
	Game game;
	start(game);
	CHECK(game.pool.held() == 128);
	CHECK(game.cue.look == Cue::Look::Listen);
	std::vector<int> first;
	for (int round = 1; round <= 4; ++round)
	{
		listen(game);
		CHECK(game.cue.look == Cue::Look::Ring);
		CHECK(game.pool.held() == 128 - round);
		REQUIRE(game.tune.held() == round);
		// the same as before, and one more after it
		std::vector<int> peal;
		for (auto each = game.tune.has.rbegin(); each != game.tune.has.rend(); ++each) { peal.push_back((*each)->bell); }
		CHECK(std::equal(first.begin(), first.end(), peal.begin()));
		first = peal;
		for (const int bell : peal)
		{
			CHECK(game.tune.top().bell == bell);
			ring(game, bell);
		}
		play(game, 1);
		CHECK(game.status.score == round);
		CHECK(game.cue.look == Cue::Look::Listen);
	}
}

TEST_CASE("belfry: a wrong stroke breaks the peal")
{
	Game game;
	start(game);
	listen(game);
	const int wrong = game.tune.top().bell % 4 + 1;
	ring(game, wrong);
	const North& north = game.north;
	if (wrong == 1) { CHECK(north.look == North::Look::Ringing); }
	play(game, 1);
	CHECK(game.screen() == Screen::Over);
	tap(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
	start(game);
	CHECK(game.pool.held() == 128);
	CHECK(game.tune.held() == 0);
}

TEST_CASE("belfry: a bell rung is lit for a moment, and nothing heard before the turn")
{
	Game game;
	start(game);
	ring(game, 1);
	CHECK(game.north.look == North::Look::Still);
	listen(game);
	ring(game, 1);
	CHECK(game.north.look == North::Look::Ringing);
	CHECK(game.north.picture == &belfry::northRingingPicture1);
}
