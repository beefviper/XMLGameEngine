// screens.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What screens.xml written out by windows-cpp must do: the words of volley,
// arranged another way.

#include "screens.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <sstream>

using screens_::Game;
using screens_::Lamp;
using screens_::Screen;
using screens_::Sound;
using Key = sf::Keyboard::Key;
using Catch::Matchers::WithinAbs;

// Every letter half as wide as it is high: the font is main.cpp's.
sf::Vector2f measured(const std::string& text, unsigned size)
{
	return { static_cast<float>(text.size()) * static_cast<float>(size) / 2, static_cast<float>(size) };
}

namespace
{
	void frames(Game& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(1.0f / 60); }
	}

	void tap(Game& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	}
}

TEST_CASE("words beside numbers, centered by how big they are")
{
	const Game game;
	CHECK(game.best.text == "it's 0 `so far`");
	CHECK(game.best.color == sf::Color(255, 214, 170));
	CHECK(game.best.textSize == 20);
	CHECK(game.ready.size.x == 100);
	CHECK(game.ready.position == sf::Vector2f(100, 100));
}

TEST_CASE("columns and rows, each the same way on from the one before")
{
	const Game game;
	CHECK(game.wall.size() == 6);
	CHECK(game.wall[0].position == sf::Vector2f(182, 200));
	CHECK(game.wall[1].position == sf::Vector2f(222, 200));
	CHECK(game.wall[5].position == sf::Vector2f(262, 220));
}

TEST_CASE("the timers go on to the next screen and count there, and at twelve with the lamp on it starts over")
{
	Game game;
	frames(game, 119);
	CHECK(game.screen() == Screen::Ready);
	frames(game, 1);
	CHECK(game.screen() == Screen::Counting);
	CHECK(game.tally.count == 8);
	frames(game, 60);
	CHECK(game.tally.count == 10);
	CHECK(game.tally.position.x == 400 - game.tally.size.x - 4);

	// the dot lights the lamp and comes off it, its number up by two
	CHECK(game.lamp.look == Lamp::Look::Off);
	frames(game, 45);
	CHECK(game.lamp.look == Lamp::Look::On);
	CHECK(game.lamp.color == sf::Color::White);
	CHECK(game.dot.touched == 2);
	CHECK(game.dot.velocity.x == 100);

	tap(game, Key::Down);
	CHECK(game.dot.velocity.x == 0);
	CHECK(game.dot.touched == 1);

	frames(game, 15);
	CHECK(game.screen() == Screen::Ready);
	CHECK(game.best.count == 12); // kept
	CHECK(game.best.text == "it's 12 `so far`");
	CHECK(game.tally.count == 8);
	CHECK(game.lamp.look == Lamp::Look::Off);
	CHECK(game.dot.touched == 0);
	CHECK(game.dot.position.x == 195);
	CHECK(game.dot.velocity.x == -100);
	CHECK(game.heard == std::vector{ Sound::Done });

	std::stringstream file;
	game.keep(file);
	Game after;
	after.recall(file);
	CHECK(after.best.count == 12);
	CHECK(after.best.text == game.best.text);
}

TEST_CASE("the edges give the dot back only once it has touched something")
{
	Game game;
	tap(game, Key::Left);
	game.dot.position.x = 389;
	game.dot.velocity.x = 100;
	game.frame(0.05f);
	CHECK(game.dot.velocity.x == 100);
	game.dot.touched = 1;
	game.frame(0.05f);
	CHECK(game.dot.velocity.x == -100);
}

TEST_CASE("the dot started again goes on up while its key is held")
{
	Game game;
	game.key(Key::Up, true);
	frames(game, 150);
	CHECK(game.dot.position.y < 130);
	tap(game, Key::R);
	CHECK(game.dot.position == sf::Vector2f(195, 145));
	CHECK(game.dot.touched == 0);
	frames(game, 6);
	CHECK_THAT(game.dot.position.y, WithinAbs(140, 0.001));
}

TEST_CASE("back to the screen under this one; put in its place, there is none under it")
{
	Game game;
	tap(game, Key::Left);
	CHECK(game.screen() == Screen::Counting);
	tap(game, Key::Escape);
	CHECK(game.screen() == Screen::Ready);
	tap(game, Key::Enter);
	CHECK(game.screen() == Screen::Counting);
	tap(game, Key::Escape);
	CHECK(game.screen() == Screen::Counting);
}
