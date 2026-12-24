// cubehop.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What cubehop.xml written out by windows-cpp must do.

#include "cubehop.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <algorithm>

using cubehop::Block;
using cubehop::Game;
using cubehop::Hornet;
using cubehop::Pip;
using cubehop::Balloon;
using cubehop::Screen;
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

	// The pebble and the hornet out of the way, and going nowhere.
	void quiet(Game& game)
	{
		game.pebble.position = { 0, 0 };
		game.pebble.leap.reset();
		game.pebble.timer1 = game.pebble.timer2 = 100;
		game.hornet.position = { 0, 200 };
		game.hornet.leap.reset();
		game.hornet.eggTimer1 = game.hornet.eggTimer2 = game.hornet.hornetTimer = 100;
	}

	void start(Game& game)
	{
		tap(game, Key::Num1);
		quiet(game);
		play(game, 1);
	}

	void stand(Thing& thing, const Thing& block)
	{
		thing.position = { block.position.x + 16 - thing.size.x / 2, block.position.y + 10 - thing.size.y };
		thing.leap.reset();
	}

	auto green(const Game& game)
	{
		const auto mossy = [](const Block& block) { return block.look == Block::Look::Mossy; };
		return std::ranges::count_if(game.upper, mossy) + std::ranges::count_if(game.bottom, mossy);
	}
}

TEST_CASE("a hop is slanting, and rises off the straight way there", "[cubehop]")
{
	Game game{ 1 };
	start(game);
	CHECK(game.pip.position == sf::Vector2f{ 120, 38 });
	tap(game, Key::D);
	play(game, 9);
	CHECK_THAT(game.pip.position.x, WithinAbs(128, 1));
	CHECK_THAT(game.pip.position.y, WithinAbs(50, 1));
	CHECK(game.pip.altitude > 9);

	tap(game, Key::A); // no other is begun in the air
	play(game, 13);
	CHECK_THAT(game.pip.position.x, WithinAbs(136, 0.01));
	CHECK_THAT(game.pip.position.y, WithinAbs(62, 0.01));
	CHECK(game.pip.altitude == 0);
	CHECK(game.pip.look == Pip::Look::Front);
}

TEST_CASE("a block landed on grows moss, once", "[cubehop]")
{
	Game game{ 1 };
	start(game);
	tap(game, Key::D);
	play(game, 22);
	CHECK(green(game) == 2);
	CHECK(game.player.score == 50);
	CHECK(game.player.blocks == 2);

	tap(game, Key::A);
	play(game, 22);
	CHECK(game.pip.look == Pip::Look::Back);
	CHECK(game.pip.toward == Side::Left);
	CHECK(game.player.score == 50);
	CHECK(game.best.score == 50);
}

TEST_CASE("off the stack Pip drops away, and a life with it", "[cubehop]")
{
	Game game{ 1 };
	start(game);
	tap(game, Key::W);
	play(game, 23);
	REQUIRE(game.screen() == Screen::Fell);
	play(game, 74);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.player.lives == 2);
	CHECK(game.pip.position == sf::Vector2f{ 120, 38 });
}

TEST_CASE("a hornet hatches on the bottom row, and hops after Pip", "[cubehop]")
{
	Game game{ 1 };
	start(game);
	stand(game.hornet, game.bottom.back());
	play(game, 2);
	REQUIRE(game.hornet.look == Hornet::Look::Hornet);
	CHECK(game.hornet.hatched == 1);

	const sf::Vector2f from = game.hornet.position;
	game.hornet.hornetTimer = 0;
	play(game, 23);
	CHECK_THAT(game.hornet.position.x, WithinAbs(from.x - 16, 0.01));
	CHECK_THAT(game.hornet.position.y, WithinAbs(from.y - 24, 0.01));
	CHECK(game.hornet.toward == Side::Left);
}

TEST_CASE("a balloon takes Pip to the top, and blows the hornet away", "[cubehop]")
{
	Game game{ 1 };
	start(game);
	stand(game.hornet, game.bottom.back());
	play(game, 2);
	quiet(game);
	const int score = game.player.score;
	Balloon& balloon = game.balloons[0];
	game.pip.position = { balloon.position.x + 14, balloon.position.y + 24 };
	tap(game, Key::A);
	play(game, 23);
	CHECK(balloon.look == Balloon::Look::Used);
	CHECK(game.pip.position == sf::Vector2f{ 120, 38 });
	CHECK(game.hornet.look == Hornet::Look::Egg);
	CHECK(game.hornet.hatched == 0);
	CHECK(game.player.score >= score + 500);
}

TEST_CASE("met by the pebble everything stands still, then a life is lost", "[cubehop]")
{
	Game game{ 1 };
	start(game);
	game.pebble.position = game.pip.position + sf::Vector2f{ 4, 8 };
	play(game, 2);
	REQUIRE(game.screen() == Screen::Caught);
	play(game, 92);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.player.lives == 2);
}

TEST_CASE("the pebble off the stack starts again at the top", "[cubehop]")
{
	Game game{ 1 };
	start(game);
	const sf::Vector2f top = Game{ 1 }.pebble.position;
	stand(game.pebble, game.bottom.front());
	game.pebble.timer1 = 0;
	play(game, 40);
	CHECK(game.pebble.position == top);
}

TEST_CASE("all of them green is won", "[cubehop]")
{
	Game game{ 1 };
	start(game);
	game.player.blocks = 27;
	stand(game.pip, game.bottom[3]);
	play(game, 3);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.message.look == cubehop::Message::Look::Won);
}
