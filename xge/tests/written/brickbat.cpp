// brickbat.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What brickbat.xml written out by windows-cpp must do. The program shares no
// code with the engine, so this checks what happens, not every number.

#include "brickbat.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <algorithm>
#include <cmath>

using brickbat::Brick;
using brickbat::Game;
using brickbat::Message;
using brickbat::Player;
using brickbat::Screen;
using brickbat::Sound;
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

	void serve(Game& game, sf::Vector2f position, sf::Vector2f velocity)
	{
		game.ball.position = position;
		game.ball.velocity = velocity;
	}

	float speedOf(const Thing& thing) { return std::hypot(thing.velocity.x, thing.velocity.y); }

	int left(const Game& game)
	{
		return remaining(game.magenta) + remaining(game.gold) + remaining(game.cyan) + remaining(game.peach);
	}

	bool heard(const Game& game, Sound sound)
	{
		return std::find(game.heard.begin(), game.heard.end(), sound) != game.heard.end();
	}

	// The ball sent up at the last brick of the wall.
	void clearWall(Game& game)
	{
		for (auto* bricks : { &game.magenta, &game.gold, &game.cyan, &game.peach })
		{
			for (Brick& brick : *bricks) { brick.visible = false; }
		}
		game.magenta[5].visible = true;
		serve(game, game.magenta[5].position + sf::Vector2f{ 10, 20 }, { 0, -240 });
		play(game, 3);
	}
}

TEST_CASE("the wall is eight rows of fourteen, two of each color and worth")
{
	const Game game;
	CHECK(left(game) == 112);
	CHECK(game.magenta[0].position == sf::Vector2f{ 28, 110 });
	CHECK(game.peach[27].position == sf::Vector2f{ 574, 236 });
	CHECK(game.magenta[0].worth == 7);
	CHECK(game.gold[0].worth == 5);
	CHECK(game.cyan[0].worth == 3);
	CHECK(game.peach[0].worth == 1);
	CHECK(game.help1.position.y + 40 == game.help2.position.y);
	CHECK(game.balls.position.x + game.balls.size.x + 40 == windowWidth);
}

TEST_CASE("a brick is worth its color, sounds like it, goes and sends the ball back")
{
	Game game;
	tap(game, Key::Num1);
	serve(game, game.peach[20].position + sf::Vector2f{ 10, 16 }, { 0, -240 });
	play(game, 2);
	CHECK(game.status.score == 1);
	CHECK_FALSE(game.peach[20].visible);
	CHECK(left(game) == 111);
	CHECK(game.ball.velocity.y == 240);
	CHECK(heard(game, Sound::Peach));
	CHECK_FALSE(heard(game, Sound::Gold));

	// the first in the back four rows makes the ball faster, once
	serve(game, game.magenta[0].position + sf::Vector2f{ 10, -14 }, { 0, 240 });
	play(game, 2);
	CHECK(game.status.score == 8);
	CHECK_THAT(game.ball.velocity.y, WithinAbs(-300, 0.01));
	serve(game, game.gold[27].position + sf::Vector2f{ 45, 0 }, { -240, 0 });
	play(game, 4);
	CHECK(game.status.score == 13);
	CHECK_THAT(game.ball.velocity.x, WithinAbs(240, 0.01));
}

TEST_CASE("the fourth hit of the bat makes the ball faster")
{
	Game game;
	tap(game, Key::Num1);
	game.ball.hits = 2;
	serve(game, { game.player.position.x + 27, 640 }, { 0, 240 });
	play(game, 3);
	CHECK(game.ball.hits == 3);
	CHECK_THAT(speedOf(game.ball), WithinAbs(240, 0.01));
	serve(game, { game.player.position.x + 27, 640 }, { 0, 240 });
	play(game, 3);
	CHECK_THAT(speedOf(game.ball), WithinAbs(300, 0.01));
}

TEST_CASE("the bat is half as wide once the ball is through to the top")
{
	Game game;
	tap(game, Key::Num1);
	CHECK(game.player.size.x == 64);
	const sf::Vector2f was = game.player.position;
	serve(game, { 300, 5 }, { 0, -240 });
	play(game, 3);
	CHECK(game.player.look == Player::Look::Half);
	CHECK(game.player.size.x == 32);
	CHECK(game.player.position == was);
}

TEST_CASE("the mouse leads the bat, but not on the title or paused")
{
	Game game;
	const float start = game.player.position.x;
	game.mouse({ 100, 300 });
	CHECK(game.player.position.x == start);
	tap(game, Key::Num1);
	game.mouse({ 200, 300 });
	CHECK(game.player.position.x == 168);
	game.mouse({ 639, 300 });
	CHECK(game.player.position.x == 576);

	// up or down is not across: the keys go on from where they were
	game.key(Key::A, true);
	play(game, 1);
	game.key(Key::A, false);
	CHECK_THAT(game.player.position.x, WithinAbs(568, 0.01));
	game.mouse({ 639, 100 });
	CHECK_THAT(game.player.position.x, WithinAbs(568, 0.01));

	tap(game, Key::Pause);
	game.mouse({ 100, 300 });
	CHECK(game.screen() == Screen::Paused);
	CHECK_THAT(game.player.position.x, WithinAbs(568, 0.01));
}

TEST_CASE("a second wall follows the first, and clearing it wins")
{
	Game game;
	tap(game, Key::Num1);
	clearWall(game);
	CHECK(game.status.walls == 1);
	CHECK(left(game) == 112);
	CHECK(game.screen() == Screen::Playing);
	clearWall(game);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.message.look == Message::Look::Won);

	tap(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
	CHECK(game.status.score == 0);
	CHECK(game.status.walls == 0);
	CHECK(left(game) == 112);
}

TEST_CASE("three balls are all there are")
{
	Game game;
	tap(game, Key::Num1);
	for (int balls = 3; balls > 0; --balls)
	{
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.status.balls == balls);
		serve(game, { 300, 705 }, { 0, 240 });
		play(game, 4);
	}
	CHECK(game.screen() == Screen::Over);
	CHECK(game.message.look == Message::Look::Lost);
}

TEST_CASE("left alone, the title plays a game, which the mouse does not touch")
{
	Game game;
	play(game, 10 * 60 + 60);
	CHECK(game.screen() == Screen::Playing);
	const float was = game.player.position.x;
	game.mouse({ 10, 10 });
	CHECK(game.player.position.x == was);
	tap(game, Key::A);
	CHECK(game.screen() == Screen::Title);
}
