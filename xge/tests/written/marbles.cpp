// marbles.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What marbles.xml written out by windows-cpp must do: the words of cueball,
// arranged another way.

#include "marbles.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

using marbles::Game;
using Key = sf::Keyboard::Key;
using Catch::Matchers::WithinAbs;

namespace
{
	void play(Game& game, int frames)
	{
		for (int i = 0; i < frames; ++i) { game.frame(1.0f / 60); }
	}

	void roll(Thing& thing, sf::Vector2f position, sf::Vector2f velocity)
	{
		thing.position = position;
		thing.velocity = velocity;
	}

	// All that moves out of the way, standing still.
	void clear(Game& game)
	{
		float across = 5;
		for (Thing* thing : { static_cast<Thing*>(&game.light), static_cast<Thing*>(&game.still), static_cast<Thing*>(&game.boulder), static_cast<Thing*>(&game.crate1), static_cast<Thing*>(&game.crate2) })
		{
			roll(*thing, { across, 250 }, {});
			across += 50;
		}
	}
}

TEST_CASE("a group's drag and mass are its inner groups' too, unless they say their own")
{
	const Game game;
	CHECK((game.light.drag == 4 && game.light.mass == 1));
	CHECK((game.boulder.drag == 1 && game.boulder.mass == 3));
	CHECK((game.crate1.drag == 4 && game.crate1.mass == 2));
}

TEST_CASE("they share what they carry by their masses")
{
	Game game;
	clear(game);
	roll(game.light, { 100, 100 }, { 200, 0 });
	roll(game.boulder, { 125, 90 }, {});
	play(game, 3);
	CHECK_THAT(game.light.velocity.x, WithinAbs(-100, 2));
	CHECK_THAT(game.boulder.velocity.x, WithinAbs(100, 5));
	CHECK(game.light.knocks == 1);

	// square things, keeping half the bounce
	clear(game);
	roll(game.crate1, { 40, 150 }, { 120, 0 });
	roll(game.crate2, { 70, 156 }, {});
	play(game, 5);
	const float kept = std::pow(0.5f, 5.0f / 60 / 4);
	CHECK_THAT(game.crate1.velocity.x, WithinAbs(30 * kept, 0.01));
	CHECK_THAT(game.crate2.velocity.x, WithinAbs(90 * kept, 0.01));
}

TEST_CASE("a round thing goes straight back off a side, and aside off a corner")
{
	Game game;
	clear(game);
	roll(game.light, { 150, 145 }, { 120, 0 });
	play(game, 8);
	CHECK_THAT(game.light.velocity.y, WithinAbs(0, 0.01));
	CHECK(game.light.velocity.x < -110);

	clear(game);
	roll(game.light, game.post.position - sf::Vector2f{ 40, 17 }, { 200, 0 });
	play(game, 12);
	CHECK(game.light.velocity.y < -50);

	// past the corner nothing touches, though their boxes meet
	clear(game);
	roll(game.light, game.post.position - sf::Vector2f{ 18, 18 }, { 10, -10 });
	play(game, 2);
	CHECK_THAT(game.light.velocity.x, WithinAbs(10, 0.1));
}

TEST_CASE("two that lie one in the other are put apart, the light one further")
{
	Game game;
	clear(game);
	roll(game.light, { 100, 100 }, { 10, 0 });
	roll(game.boulder, { 110, 90 }, {});
	play(game, 1);
	CHECK_THAT(game.boulder.position.x + 20 - (game.light.position.x + 10), WithinAbs(30, 0.2));
	CHECK(100 - game.light.position.x > 2 * (game.boulder.position.x - 110));
}

TEST_CASE("one of a group starts again by its name, its numbers too")
{
	Game game;
	play(game, 60);
	game.light.knocks = 3;
	game.key(Key::R, true);
	CHECK(game.light.position == sf::Vector2f{ 40, 40 });
	CHECK(game.light.velocity == sf::Vector2f{ 200, 12 });
	CHECK(game.light.knocks == 0);
}
