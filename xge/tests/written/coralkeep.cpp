// coralkeep.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What coralkeep.xml written out by windows-cpp must do.

#include "coralkeep.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using coralkeep::Game;
using coralkeep::Raider;
using coralkeep::raiders2Picture;
using coralkeep::Screen;
using Key = sf::Keyboard::Key;
using Catch::Matchers::WithinAbs;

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

TEST_CASE("a raider starts in the top lane and goes down one at each right edge", "[coralkeep]")
{
	Game game(3);
	tap(game, Key::Num1);
	play(game, 179);
	CHECK_FALSE(game.lane1[0].visible);
	play(game, 2);
	Raider& raider = game.lane1[0];
	REQUIRE(raider.visible);
	CHECK(raider.velocity.x == 120);
	raider.position.x = 603;
	play(game, 1);
	CHECK_FALSE(raider.visible);
	REQUIRE(game.lane2[0].visible);
	CHECK(game.lane2[0].position.y == 105);
	CHECK(game.lane2[0].position.x <= -48);
}

TEST_CASE("a post fires the way it is turned, two in the water at most", "[coralkeep]")
{
	Game game(3);
	tap(game, Key::Num1);
	play(game, 1);
	for (int i = 0; i < 3; ++i) { tap(game, Key::A); }
	tap(game, Key::W);
	play(game, 1);
	REQUIRE(game.leftharpoons.size() == 2);
	CHECK_THAT(game.leftharpoons.front().velocity.x, WithinAbs(296.985, 0.01));
	CHECK_THAT(game.leftharpoons.front().velocity.y, WithinAbs(-296.985, 0.01));
	REQUIRE(game.middleharpoons.size() == 1);
	CHECK_THAT(game.middleharpoons.front().velocity.y, WithinAbs(-420, 0.01));
	play(game, 120);
	CHECK(game.leftharpoons.empty());
}

TEST_CASE("a raider hit scores and leaves bubbles that go", "[coralkeep]")
{
	Game game(3);
	tap(game, Key::Num1);
	play(game, 181);
	tap(game, Key::W);
	play(game, 1);
	REQUIRE(game.middleharpoons.size() == 1);
	game.lane1[0].position.x = 300;
	game.middleharpoons.front().position = game.lane1[0].position + sf::Vector2f{ 10, 21 };
	play(game, 2);
	CHECK(game.status.score == 100);
	CHECK(game.tally.downed == 1);
	CHECK(game.middleharpoons.empty());
	CHECK_FALSE(game.lane1[0].visible);
	REQUIRE(game.booms.size() == 1);
	play(game, 20);
	CHECK(game.booms.empty());
}

TEST_CASE("each wave has its own raiders, and the third is the last", "[coralkeep]")
{
	Game game(3);
	tap(game, Key::Num1);
	CHECK(game.label.text == "EELS");
	game.tally.downed = 12;
	play(game, 1);
	CHECK(game.tally.downed == 0);
	CHECK(game.label.text == "SHARKS");
	CHECK(game.lane4[2].picture == &raiders2Picture);
	game.tally.downed = 16;
	play(game, 1);
	CHECK(game.label.text == "SQUID");
	// two lanes at once
	play(game, 134);
	CHECK(game.lane1[0].visible);
	CHECK(game.lane3[0].visible);
	CHECK(game.lane3[0].velocity.x == 210);
	game.tally.downed = 20;
	play(game, 1);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.message.text == "KEEP HELD");
	tap(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
	CHECK(game.label.text == "EELS");
}

TEST_CASE("the last building gone is the end", "[coralkeep]")
{
	Game game(3);
	tap(game, Key::Num1);
	for (Thing& tower : game.towers) { tower.visible = false; }
	for (Thing& dome : game.domes) { dome.visible = false; }
	game.domes[1].visible = true;
	play(game, 1);
	CHECK(game.screen() == Screen::Playing);
	game.domes[1].visible = false;
	play(game, 1);
	CHECK(game.message.text == "GAME OVER");
}
