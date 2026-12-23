// tiers.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What tiers.xml written out by windows-cpp must do: the words of brickbat,
// arranged another way.

#include "tiers.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using tiers::Game;
using tiers::Step;
using Key = sf::Keyboard::Key;
using Catch::Matchers::WithinAbs;

namespace
{
	void play(Game& game, int frames)
	{
		for (int i = 0; i < frames; ++i) { game.frame(1.0f / 60); }
	}

	void serve(Thing& thing, sf::Vector2f position, sf::Vector2f velocity)
	{
		thing.position = position;
		thing.velocity = velocity;
	}

	// Both out of the way, standing still.
	void clear(Game& game)
	{
		serve(game.dart, { 5, 190 }, {});
		serve(game.ball, { 150, 100 }, {});
	}
}

TEST_CASE("a group in a group takes what it does not say from those around it")
{
	const Game game;
	CHECK(game.red[3].position == sf::Vector2f{ 105, 20 });
	CHECK(game.red[3].size == sf::Vector2f{ 20, 8 });
	CHECK(game.red[3].worth == 1);
	CHECK(game.blue[3].position == sf::Vector2f{ 225, 48 });
	CHECK(game.blue[3].size == sf::Vector2f{ 20, 6 });
	CHECK(game.blue[3].worth == 20);
	CHECK(game.plain[1].position == sf::Vector2f{ 225, 80 });
	CHECK(game.plain[1].color == tiers::grey);
	CHECK(game.things.size() == 16);
}

TEST_CASE("rows stand below one another at the right, one of its own color")
{
	const Game game;
	CHECK(game.steps1.position == sf::Vector2f{ 265, 120 });
	CHECK(game.steps2.position == sf::Vector2f{ 265, 135 });
	CHECK(game.steps3.position == sf::Vector2f{ 265, 150 });
	CHECK(game.steps1.color == sf::Color::White);
	CHECK(game.steps2.color == tiers::orange);
	CHECK(game.bat.position.y == 182);
}

TEST_CASE("the rules of the outer group run, then those of each inside it")
{
	Game game;
	clear(game);
	serve(game.ball, game.plain[0].position + sf::Vector2f{ 5, 12 }, { 0, -70 });
	play(game, 6);
	CHECK(game.tally.hits == 1);
	CHECK(game.tally.worth == 1);
	CHECK(remaining(game.plain) == 1);
	serve(game.ball, game.blue[3].position + sf::Vector2f{ 5, 10 }, { 0, -70 });
	play(game, 6);
	CHECK(game.tally.hits == 2);
	CHECK(game.tally.worth == 121);
	CHECK(remaining(game.blue) == 3);

	// the dart goes too and few enough are left: all is back in that frame
	serve(game.ball, { 150, 100 }, {});
	serve(game.dart, game.red[1].position + sf::Vector2f{ 5, 12 }, { 0, -90 });
	play(game, 6);
	CHECK(game.tally.hits == 3);
	CHECK(game.tally.refills == 1);
	CHECK(remaining(game.red) + remaining(game.blue) + remaining(game.plain) == 10);
	CHECK(game.dart.visible);
	CHECK_THAT(game.dart.position.y, WithinAbs(150, 6));
}

TEST_CASE("what is out of the game is neither moved nor touched")
{
	Game game;
	clear(game);
	game.dart.visible = false;
	serve(game.dart, game.red[1].position + sf::Vector2f{ 5, 12 }, { 0, -90 });
	const sf::Vector2f was = game.dart.position;
	play(game, 10);
	CHECK(game.dart.position == was);
	CHECK(game.tally.hits == 0);
}

TEST_CASE("every side turns the ball, and the turns are counted")
{
	Game game;
	clear(game);
	serve(game.ball, { 150, 3 }, { 0, -70 });
	play(game, 5);
	CHECK(game.ball.turns == 1);
	CHECK(game.ball.velocity.y == 70);
}

TEST_CASE("one of a group puts on a smaller look where it stands")
{
	Game game;
	clear(game);
	serve(game.ball, game.steps2.position + sf::Vector2f{ -8, 2 }, { 50, 0 });
	play(game, 5);
	CHECK(game.steps2.look == Step::Look::Down);
	CHECK(game.steps2.position == sf::Vector2f{ 265, 135 });
	CHECK(game.steps2.size == sf::Vector2f{ 12, 4 });
	CHECK(game.steps1.look == Step::Look::Up);
	CHECK(game.ball.velocity.x == -50);
}

TEST_CASE("a group in the middle starts again, and nothing around it")
{
	Game game;
	clear(game);
	for (auto& tier : game.red) { tier.visible = false; }
	for (auto& tier : game.blue) { tier.visible = false; }
	for (auto& tier : game.plain) { tier.visible = false; }
	serve(game.ball, game.steps2.position + sf::Vector2f{ -8, 2 }, { 50, 0 });
	play(game, 5);
	game.key(Key::R, true);
	CHECK(remaining(game.red) == 0);
	CHECK(remaining(game.blue) == 4);
	CHECK(remaining(game.plain) == 2);
	CHECK(game.steps2.size == sf::Vector2f{ 30, 10 });
	CHECK(game.steps2.color == tiers::orange);
}

TEST_CASE("the mouse leads the bat both ways, all of it kept in the window")
{
	Game game;
	game.mouse({ 100, 50 });
	CHECK(game.bat.position == sf::Vector2f{ 80, 47 });
	game.mouse({ -10, 199 });
	CHECK(game.bat.position == sf::Vector2f{ 0, 194 });
}
