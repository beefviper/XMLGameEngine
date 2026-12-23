// embers.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What embers.xml written out by windows-cpp must do.

#include "embers.h"

#include <catch2/catch_test_macros.hpp>

using embers::Game;
using embers::Message;
using embers::Pail;
using embers::Pad;
using embers::Screen;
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
}

TEST_CASE("the imp flicks embers from under it, ten in the air at most", "[embers]")
{
	Game game(3);
	tap(game, Key::Num1);
	play(game, 44);
	REQUIRE(game.embers.size() == 1);
	CHECK(game.embers.front().velocity.y == 150);
	CHECK(game.embers.front().position.y >= game.imp.position.y + game.imp.size.y);
	CHECK(game.imp.position.y == 48);
	// drops of water that stay up there: no more are made
	for (int i = 0; i < 20 * 60; ++i)
	{
		for (Thing& ember : game.embers) { ember.velocity = {}; }
		play(game, 1);
	}
	CHECK(game.embers.size() == 10);
}

TEST_CASE("a caught ember scores, and one on the ground takes them all and a pail", "[embers]")
{
	Game game(3);
	tap(game, Key::Num1);
	play(game, 130);
	REQUIRE(game.embers.size() == 3);
	Thing& caught = game.embers.front();
	caught.position = { game.pail.position.x + 20, game.pail.position.y - caught.size.y - 1 };
	play(game, 2);
	CHECK(game.pail.score == 1);
	CHECK(game.embers.size() == 2);

	game.pail.position.x = 0;
	game.embers.front().position = { 700, 575 };
	play(game, 1);
	CHECK(game.pail.pails == 2);
	CHECK(game.pail.look == Pail::Look::Two);
	CHECK(game.pail.size.y == 35);
	CHECK(game.embers.empty());
}

TEST_CASE("each wave is quicker, and the eighth is the last", "[embers]")
{
	Game game(3);
	tap(game, Key::Num1);
	play(game, 60);
	game.pail.score = 10;
	play(game, 1);
	CHECK(game.wavelabel.text == "WAVE 2");
	CHECK(game.embers.empty());
	CHECK(game.imp.velocity.x == 180);
	CHECK(game.imp.position.x == (windowWidth - game.imp.size.x) / 2);
	play(game, 38);
	REQUIRE(game.embers.size() == 1);
	CHECK(game.embers.front().velocity.y == 180);

	game.pail.score = 1700;
	play(game, 6);
	CHECK(game.wavelabel.text == "WAVE 8");
	CHECK(game.screen() == Screen::Playing);
	game.pail.score = 2900;
	play(game, 1);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.message.look == Message::Look::Won);
	tap(game, Key::Space);
	CHECK(game.wavelabel.text == "WAVE 1");
	CHECK(game.pail.score == 0);
}

TEST_CASE("the pails follow the stick that moves, and are left where one rests", "[embers]")
{
	Game game(3);
	game.pad(1, Pad::Start, true);
	game.pad(1, Pad::Start, false);
	game.padStick(1, { 200, 300 });
	CHECK(game.pail.position.x == 200 - game.pail.size.x / 2);
	game.mouse({ 500, 100 });
	game.padStick(1, { 200, 300 });
	CHECK(game.pail.position.x == 500 - game.pail.size.x / 2);
	game.padStick(2, { 700, 300 });
	CHECK(game.pail.position.x == 500 - game.pail.size.x / 2);
}

TEST_CASE("an ember flares, and stands still in a pause", "[embers]")
{
	Game game(3);
	tap(game, Key::Num1);
	play(game, 44);
	const auto* first = game.embers.front().picture;
	play(game, 6);
	const auto* second = game.embers.front().picture;
	CHECK(second != first);
	tap(game, Key::Pause);
	play(game, 6);
	CHECK(game.embers.front().picture == second);
	tap(game, Key::Pause);
	play(game, 6);
	CHECK(game.embers.front().picture == first);
}
