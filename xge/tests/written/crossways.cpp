// crossways.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What crossways.xml written out by windows-cpp must do. Nothing in it is
// random, so where things are is what xgecli says too (--keys, --dump-every).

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
		CHECK_THAT(thing.position.x, WithinAbs(place.x, 0.2));
		CHECK_THAT(thing.position.y, WithinAbs(place.y, 0.2));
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
		{ 300, { 30, 480 }, { 280, 300 }, { 125.6f, 185 } },
		{ 420, { 230, 480 }, { 173.9f, 385.2f }, { 134.2f, 35 } },
		{ 480, { 340, 480 }, { 210.6f, 239.7f }, { 264.1f, 40 } },
		{ 660, { 340, 480 }, { 320.9f, 567.4f }, { 373.9f, 122 } },
		{ 840, { 340, 480 }, { 182.3f, 350.8f }, { 16.4f, 103 } },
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
