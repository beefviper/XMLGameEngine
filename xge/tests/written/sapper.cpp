// sapper.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What sapper.xml written out by windows-cpp must do.

#include "sapper.h"

#include <catch2/catch_test_macros.hpp>

using sapper::Game;
using sapper::Screen;
using sapper::Guard;
using sapper::Earth;
using sapper::Door;
using sapper::floors;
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

	void put(Thing& thing, int column, int row)
	{
		thing.position = middleOfTile(floors, { column, row }) - thing.size / 2.0f;
		thing.velocity = {};
		thing.walk = {};
	}
	bool isAt(const Thing& thing, int column, int row) { return tileUnder(floors, thing) == Cell{ column, row }; }

	Earth& earthAt(Game& game, int column, int row)
	{
		return *std::find_if(game.earth.begin(), game.earth.end(), [&](const Earth& lump) { return isAt(lump, column, row); });
	}

	// Playing, with no guards about.
	void begin(Game& game)
	{
		tap(game, Key::Num1);
		for (Guard& guard : game.guards) { guard.visible = false; }
		play(game, 1);
	}
}

TEST_CASE("the sapper walks while a key is down, climbs ladders only, and falls where nothing holds it", "[sapper]")
{
	Game game;
	begin(game);
	CHECK(isAt(game.sapper, 7, 12));
	game.key(Key::D, true);
	play(game, 30);
	CHECK(game.sapper.velocity.x == 96);
	game.key(Key::D, false);
	play(game, 6);
	CHECK(game.sapper.velocity == sf::Vector2f{});
	CHECK(game.sapper.position.x > 7 * 32);

	const int row = tileUnder(floors, game.sapper).row;
	game.key(Key::W, true);
	play(game, 30);
	CHECK(tileUnder(floors, game.sapper).row == row);
	put(game.sapper, 3, 12);
	play(game, 75);
	CHECK(game.sapper.velocity == sf::Vector2f{ 0, 0 });
	CHECK(isAt(game.sapper, 3, 9));
	game.key(Key::W, false);

	earthAt(game, 5, 1).touchable = false;
	earthAt(game, 5, 2).touchable = false;
	put(game.sapper, 5, 0);
	play(game, 12);
	CHECK(game.sapper.velocity == sf::Vector2f{ 0, 160 });
	play(game, 60);
	CHECK(isAt(game.sapper, 5, 3));
	CHECK(game.sapper.velocity == sf::Vector2f{});
}

TEST_CASE("a guard falls into a hole, is walked over, and is buried as it fills", "[sapper]")
{
	Game game;
	begin(game);
	put(game.sapper, 6, 12);
	tap(game, Key::E);
	play(game, 12);
	Earth& lump = earthAt(game, 7, 13);
	CHECK((lump.look == Earth::Look::Dug && !lump.touchable));
	CHECK(game.spades.empty());

	Guard& guard = game.guards[0];
	guard.visible = true;
	guard.timer = 1000;
	put(guard, 7, 12);
	play(game, 60);
	CHECK(isAt(guard, 7, 13));
	game.key(Key::D, true);
	play(game, 25);
	game.key(Key::D, false);
	CHECK(isAt(game.sapper, 7, 12));
	CHECK(game.sapper.velocity.y == 0);
	put(game.sapper, 5, 12);

	const int score = game.status.score;
	play(game, 5 * 60);
	CHECK((lump.look == Earth::Look::Whole && lump.touchable));
	CHECK(game.status.score == score + 300);
	CHECK_FALSE(isAt(guard, 7, 13));
}

TEST_CASE("the guards find the sapper by the ladders, and that costs a life", "[sapper]")
{
	Game game;
	tap(game, Key::Num1);
	put(game.sapper, 0, 0);
	for (int i = 0; i < 40 * 60 && game.screen() == Screen::Playing; ++i) { play(game, 1); }
	CHECK(game.screen() == Screen::Caught);
	play(game, 100);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.status.lives == 2);
	CHECK(isAt(game.sapper, 7, 12));
}

TEST_CASE("the last keg opens the door, and that is the way to the next fort", "[sapper]")
{
	Game game;
	begin(game);
	for (Thing& keg : game.kegs) { keg.visible = false; }
	play(game, 1);
	CHECK(game.door.look == Door::Look::Open);
	put(game.sapper, 1, 0);
	game.key(Key::A, true);
	play(game, 30);
	CHECK(game.screen() == Screen::Cleared);
	play(game, 125);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.status.fort == 2);
	CHECK(game.door.look == Door::Look::Shut);
	CHECK(game.kegs[0].visible);
}
