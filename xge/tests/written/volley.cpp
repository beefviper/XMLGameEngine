// volley.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What volley.xml written out by windows-cpp must do. The program shares no
// code with the engine, so this checks what happens, not every number.

#include "volley.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <algorithm>
#include <cmath>
#include <sstream>

using volley::Computer;
using volley::Game;
using volley::Pad;
using volley::Screen;
using volley::Sound;
using Key = sf::Keyboard::Key;
using Catch::Matchers::WithinAbs;

// Every letter half as wide as it is high: the font is main.cpp's.
sf::Vector2f measured(const std::string& text, unsigned size)
{
	return { static_cast<float>(text.size()) * static_cast<float>(size) / 2, static_cast<float>(size) };
}

namespace
{
	constexpr float speed = 540; // pixels a second
	constexpr float sixtieth = 1.0f / 60;

	float speedOf(const Thing& thing) { return std::hypot(thing.velocity.x, thing.velocity.y); }

	void tap(Game& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	}

	void play(Game& game, float seconds)
	{
		for (int i = static_cast<int>(std::lround(seconds * 60)); i > 0; --i) { game.frame(sixtieth); }
	}

	bool draws(const Game& game, const Thing& thing)
	{
		return std::find(game.things().begin(), game.things().end(), &thing) != game.things().end();
	}

	bool heard(const Game& game, Sound sound)
	{
		return std::any_of(game.heard.begin(), game.heard.end(), [sound](const volley::Heard& one) { return one.sound == sound; });
	}

	// Past the right side, so the left player scores.
	void scoreLeft(Game& game)
	{
		game.ball.position = { windowWidth - 17, 40 };
		game.ball.velocity = { speed, 0 };
		game.frame(sixtieth);
	}
}

TEST_CASE("1, 2 and 0 say how many people play, and start it")
{
	for (const auto& [key, people] : { std::pair{ Key::Num1, 1 }, { Key::Numpad2, 2 }, { Key::Num0, 0 } })
	{
		Game game(1);
		CHECK(game.screen() == Screen::Title);
		CHECK(draws(game, game.title));
		CHECK_FALSE(draws(game, game.ball));
		tap(game, key);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.people == people);
		CHECK(draws(game, game.ball));
		CHECK_FALSE(draws(game, game.title));
	}
}

TEST_CASE("the net is a column of dashes down the middle")
{
	const Game game(1);
	CHECK(game.net.size() == 18);
	for (std::size_t i = 0; i < game.net.size(); ++i)
	{
		CHECK(game.net[i].position == sf::Vector2f(637, 10 + 40 * static_cast<float>(i)));
	}
}

TEST_CASE("a ball past a side is the other's point, served again")
{
	Game game(1);
	tap(game, Key::Num2);
	scoreLeft(game);
	CHECK(game.paddle1.score == 1);
	CHECK(game.paddle2.score == 0);
	CHECK(game.score1.text == "1");
	CHECK(game.score1.position.x + game.score1.size.x == 560); // it grows to the left
	CHECK(heard(game, Sound::Outright));
	CHECK_THAT(speedOf(game.ball), WithinAbs(speed, 0.01));
	CHECK_THAT(game.ball.position.x, WithinAbs(632, 10));
	game.ball.position = { 1, 40 };
	game.ball.velocity = { -speed, 0 };
	game.frame(sixtieth);
	CHECK(game.paddle2.score == 1);
	CHECK(heard(game, Sound::Outleft));
}

TEST_CASE("the fourth and the twelfth hit make it faster, until it is served again")
{
	Game game(1);
	tap(game, Key::Num2);
	for (int hit = 1; hit <= 12; ++hit)
	{
		const bool left = hit % 2 == 1;
		const Thing& paddle = left ? static_cast<const Thing&>(game.paddle1) : game.paddle2;
		const float fast = speedOf(game.ball);
		game.ball.position = { left ? paddle.position.x + 21 : paddle.position.x - 17, paddle.position.y + 52 };
		game.ball.velocity = { left ? -fast : fast, 0 };
		game.heard.clear();
		game.frame(sixtieth);
		CHECK(game.ball.hits == hit);
		CHECK((game.ball.velocity.x > 0) == left);
		CHECK(heard(game, Sound::Paddle));
		CHECK_THAT(speedOf(game.ball), WithinAbs(speed * (hit < 4 ? 1.0f : hit < 12 ? 1.3f : 1.69f), 0.1));
	}
	scoreLeft(game);
	CHECK(game.ball.hits == 0);
	CHECK_THAT(speedOf(game.ball), WithinAbs(speed, 0.01));
}

TEST_CASE("eleven points end it, and the spacebar starts it all again")
{
	Game game(1);
	tap(game, Key::Num2);
	for (int point = 0; point < 11; ++point)
	{
		CHECK(game.screen() == Screen::Playing);
		scoreLeft(game);
	}
	CHECK(game.screen() == Screen::Over);
	CHECK(draws(game, game.ball)); // the game still under it
	CHECK(draws(game, game.gameover));
	tap(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
	CHECK(game.paddle1.score == 0);
	CHECK(game.score1.text == "0");
}

TEST_CASE("Pause holds everything still, and a key held through it goes on after")
{
	Game game(1);
	tap(game, Key::Num2);
	game.key(Key::W, true);
	play(game, 0.1f);
	const sf::Vector2f ball = game.ball.position;
	const sf::Vector2f paddle = game.paddle1.position;
	tap(game, Key::Pause);
	CHECK(game.screen() == Screen::Paused);
	CHECK(draws(game, game.paused));
	play(game, 0.5f);
	CHECK(game.ball.position == ball);
	CHECK(game.paddle1.position == paddle);
	tap(game, Key::Pause);
	play(game, 0.1f);
	CHECK(game.ball.position != ball);
	CHECK_THAT(game.paddle1.position.y, WithinAbs(paddle.y - 30, 0.01));
}

TEST_CASE("the keys of a seat the computer plays do nothing from the keyboard")
{
	Game alone(3);
	Game pressed(3);
	for (Game* game : { &alone, &pressed }) { tap(*game, Key::Num1); }
	for (int i = 0; i < 300; ++i)
	{
		if (i % 7 == 0) { pressed.key(i % 2 == 0 ? Key::Up : Key::Down, i % 3 != 0); }
		alone.frame(sixtieth);
		pressed.frame(sixtieth);
		REQUIRE(alone.paddle2.position == pressed.paddle2.position);
	}
}

TEST_CASE("easy follows the ball, smart waits in the middle until it is over the net")
{
	for (const auto look : { Computer::Look::Easy, Computer::Look::Smart })
	{
		Game game(1);
		tap(game, look == Computer::Look::Easy ? Key::A : Key::D);
		CHECK(game.computer.look == look);
		tap(game, Key::Num1);
		game.ball.position = { 600, 80 };
		game.ball.velocity = { -1, 0 };
		play(game, 0.5f);
		CHECK((game.paddle2.position.y < 200) == (look == Computer::Look::Easy));
		game.ball.position = { 700, 80 };
		game.ball.velocity = { 1, 0 };
		play(game, 1);
		CHECK_THAT(game.paddle2.position.y, WithinAbs(80 + 8 - 60, 13));
	}
}

TEST_CASE("the computer plays both to watch")
{
	Game game(2);
	tap(game, Key::D);
	tap(game, Key::Num0);
	int returns = 0;
	for (int i = 0; i < 1800; ++i)
	{
		const int before = game.ball.hits;
		game.frame(sixtieth);
		if (game.ball.hits > before) { ++returns; }
	}
	CHECK(returns > 10);
}

TEST_CASE("a pad moves its own seat's paddle, and Start on the first pauses")
{
	Game game(1);
	tap(game, Key::Num2);
	const float middle = game.paddle1.position.y;
	game.pad(2, Pad::Up, true);
	game.frame(sixtieth);
	CHECK(game.paddle1.position.y == middle);
	CHECK(game.paddle2.position.y < middle);
	game.pad(2, Pad::Start, true);
	CHECK(game.screen() == Screen::Playing);
	game.pad(1, Pad::Start, true);
	CHECK(game.screen() == Screen::Paused);
}

TEST_CASE("a title left ten seconds plays the demo, the same each time, until a key")
{
	Game one(1);
	Game other(2);
	for (Game* game : { &one, &other })
	{
		tap(*game, Key::D);
		play(*game, 9.9f);
		CHECK(game->screen() == Screen::Title);
		play(*game, 5);
		CHECK(game->screen() == Screen::Playing);
	}
	CHECK(one.ball.position == other.ball.position);
	tap(one, Key::Num2); // ends it, and is not played
	CHECK(one.screen() == Screen::Title);
	CHECK(one.computer.look == Computer::Look::Smart);
	play(other, 30);
	CHECK(other.screen() == Screen::Title);
	CHECK(other.paddle1.score + other.paddle2.score == 0);
}

TEST_CASE("the computer chosen is kept from one run to the next")
{
	Game before(1);
	tap(before, Key::D);
	std::stringstream file;
	before.keep(file);
	Game after(1);
	after.recall(file);
	CHECK(after.computer.look == Computer::Look::Smart);
	CHECK(after.computer.text == "a d: the computer plays smart");
	std::stringstream nonsense("9");
	after.recall(nonsense);
	CHECK(after.computer.look == Computer::Look::Smart);
}
