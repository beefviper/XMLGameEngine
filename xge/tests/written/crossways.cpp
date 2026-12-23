// crossways.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What crossways.xml written out by windows-cpp must do. Nothing in it is
// random, so where things are is what xgecli says too (--keys, --dump-every),
// but for a pixel or two: the engine meets the right edge up to a pixel early.

#include "crossways.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <vector>

using crossways::Game;
using Key = sf::Keyboard::Key;
using Catch::Matchers::WithinAbs;

namespace
{
	struct Press
	{
		int frame;
		Key key;
		bool down;
	};

	struct Moment
	{
		int frame;
		sf::Vector2f bat;
		sf::Vector2f puck1;
		sf::Vector2f puck2;
	};

	void checkAt(const Thing& thing, sf::Vector2f place)
	{
		CHECK_THAT(thing.position.x, WithinAbs(place.x, 2.5));
		CHECK_THAT(thing.position.y, WithinAbs(place.y, 2.5));
	}
}

TEST_CASE("two pucks, a bat that goes both ways and a wall are played as the engine plays them")
{
	const std::vector<Press> presses{
		{ 30, Key::Left, true }, { 72, Key::Left, false },
		{ 156, Key::Space, true }, { 204, Key::Space, false },
		{ 360, Key::Right, true }, { 540, Key::Right, false },
	};
	const std::vector<Moment> moments{
		{ 60, { 70, 560 }, { 140, 180 }, { 210, 520 } },
		{ 180, { 30, 520 }, { 320, 60 }, { 30, 420 } },
		{ 300, { 30, 480 }, { 280, 300 }, { 126, 185 } },
		{ 420, { 230, 480 }, { 174, 385 }, { 134, 35 } },
		{ 480, { 340, 480 }, { 211, 240 }, { 264, 40 } },
		{ 660, { 340, 480 }, { 321, 567 }, { 374, 121 } },
		{ 840, { 340, 480 }, { 182, 351 }, { 15, 104 } },
	};

	Game game;
	auto press = presses.begin();
	auto moment = moments.begin();
	for (int frame = 0; moment != moments.end(); ++frame)
	{
		if (frame == moment->frame)
		{
			INFO("frame " << frame);
			checkAt(game.bat, moment->bat);
			checkAt(game.puck1, moment->puck1);
			checkAt(game.puck2, moment->puck2);
			CHECK(game.wall.position == sf::Vector2f{ 150, 200 });
			++moment;
		}
		for (; press != presses.end() && press->frame == frame; ++press) { game.key(press->key, press->down); }
		game.frame(1.0f / 60);
	}
}
