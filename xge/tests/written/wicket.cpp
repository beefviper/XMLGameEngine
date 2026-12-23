// wicket.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What wicket.xml written out by windows-cpp must do.

#include "wicket.h"

#include <catch2/catch_test_macros.hpp>

using wicket::Game;
using wicket::Screen;
using wicket::Fox;
using wicket::Arm;
using wicket::garden;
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

	void pass(Game& game, float seconds) { play(game, static_cast<int>(seconds * 60)); }

	// In the middle of a tile, told nothing.
	void put(Thing& thing, sf::Vector2f middle)
	{
		thing.position = middle - thing.size / 2.0f;
		thing.velocity = {};
		thing.walk = {};
	}
	sf::Vector2f firstOf(char letter) { return placesOn(garden, letter, {}).front(); }

	int left(const Game& game)
	{
		return static_cast<int>(std::count_if(game.clover.begin(), game.clover.end(), [](const Thing& leaf) { return leaf.visible; }));
	}

	// Playing, with foxes that stay at home.
	void begin(Game& game)
	{
		tap(game, Key::Num1);
		for (Fox* fox : game.foxesThings) { fox->timer = 1000; }
	}
}

TEST_CASE("the rabbit goes on along a lane, eating, and turns at the first tile where it can", "[wicket]")
{
	Game game(1);
	begin(game);
	const int all = left(game);
	put(game.rabbit, firstOf('.'));
	tap(game, Key::D);
	pass(game, 1);
	CHECK(game.rabbit.velocity.x > 0);
	CHECK(left(game) < all - 1);
	CHECK(game.status.score == static_cast<float>(10 * (all - left(game))));
	const float lane = game.rabbit.position.y;
	tap(game, Key::D);
	pass(game, 8);
	CHECK(game.rabbit.position.y == lane);
	CHECK(game.rabbit.velocity == sf::Vector2f{});

	tap(game, Key::A);
	pass(game, 0.1f);
	tap(game, Key::S);
	CHECK(game.rabbit.velocity.x < 0);
	pass(game, 8);
	CHECK(game.rabbit.position.y > lane);
}

TEST_CASE("a gate pushed through swings round, and shuts the other way", "[wicket]")
{
	Game game(1);
	begin(game);
	const Arm& upright = game.northwestupright[0];
	const Arm& across = game.northwestacross[0];
	CHECK((upright.touchable && !upright.blank && !across.touchable && across.blank));
	put(game.rabbit, upright.position + sf::Vector2f{ 16, -16 });
	tap(game, Key::S);
	pass(game, 0.4f);
	CHECK((!upright.touchable && upright.blank && across.touchable && !across.blank));
}

TEST_CASE("a fox hunts the rabbit down, and it costs a life but no clover", "[wicket]")
{
	Game game(1);
	begin(game);
	game.carrots[0].visible = false;
	put(game.rabbit, firstOf('v'));
	Fox& fox = game.tod[0];
	put(fox, firstOf('@'));
	hunt(fox, 96, { .quarry = &game.rabbit, .search = true });
	pass(game, 2);
	CHECK(fox.position != firstOf('@') - fox.size / 2.0f);
	for (int i = 0; i < 1200 && game.screen() == Screen::Playing; ++i) { play(game, 1); }
	CHECK(game.screen() == Screen::Caught);
	pass(game, 3);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.status.lives == 2);
	CHECK_FALSE(game.carrots[0].visible);
	CHECK(game.rabbit.position == firstOf('@') - game.rabbit.size / 2.0f);
}

TEST_CASE("the foxes leave their earth, and none walks through what is shut", "[wicket]")
{
	Game game(1);
	tap(game, Key::Num1);
	put(game.rabbit, { -400, -400 });
	bool through = false;
	for (int i = 0; i < 40 * 60; ++i)
	{
		play(game, 1);
		for (const Fox* fox : game.foxesThings)
		{
			for (const Thing& hedge : game.hedges) { through = through || tileUnder(garden, hedge) == tileUnder(garden, *fox); }
		}
	}
	CHECK_FALSE(through);
	CHECK(game.cub[0].velocity != sf::Vector2f{});
	CHECK(game.vixen[0].velocity != sf::Vector2f{});
}

TEST_CASE("with all the clover gone it is another garden, and it can be lost", "[wicket]")
{
	Game game(1);
	begin(game);
	const int all = left(game);
	for (Thing& leaf : game.clover) { leaf.visible = false; }
	play(game, 6);
	CHECK(game.screen() == Screen::Cleared);
	pass(game, 4);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.status.garden == 2);
	CHECK(left(game) == all);

	game.status.lives = 0;
	play(game, 1);
	CHECK(game.screen() == Screen::Over);
	tap(game, Key::Space);
	CHECK(game.status.lives == 3);
	CHECK(game.screen() == Screen::Title);
}
