// rearranged.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What rearranged.xml written out by windows-cpp must do. Nothing in it is
// random, so where things are is what xgecli says too:
//
//     xgecli rearranged.xml --frames 1200 --keys keys.xml --dump-every 60 --dump state.xml

#include "rearranged.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <vector>

using rearranged::Game;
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
		float top;
		float spark1;
		float spark2;
		sf::Vector2f puck;
	};
}

TEST_CASE("the same words in another order are played as the engine plays them")
{
	const std::vector<Press> presses{
		{ 30, Key::Left, true }, { 132, Key::Left, false },
		{ 156, Key::D, true }, { 204, Key::D, false },
		{ 210, Key::Space, true }, { 234, Key::Space, false },
		{ 360, Key::Right, true }, { 390, Key::Left, true }, { 420, Key::Right, false }, { 480, Key::Left, false },
	};
	const std::vector<Moment> moments{
		{ 60, 120, 160, 340, { 300, 92 } },
		{ 120, 0, 220, 280, { 300, 184 } },
		{ 240, 192, 150, 350, { 300, 368 } },
		{ 360, 192, 30, 470, { 418, 243 } },
		{ 420, 312, 30, 530, { 559, 507 } },
		{ 480, 72, 90, 590, { 468, 772 } },
		{ 780, 72, 280, 400, { 300, 81 } },
		{ 1200, 72, 140, 360, { 300, 333 } },
	};

	Game game;
	CHECK_FALSE(game.wall.visible); // <hidden />
	CHECK(game.puck.visible);
	CHECK(game.things.size() == 6);
	auto press = presses.begin();
	auto moment = moments.begin();
	for (int frame = 0; moment != moments.end(); ++frame)
	{
		if (frame == moment->frame)
		{
			INFO("frame " << frame);
			CHECK_THAT(game.top.position.x, WithinAbs(moment->top, 1));
			CHECK(game.bottom.position.x == game.top.position.x);
			CHECK_THAT(game.sparks[0].position.x, WithinAbs(moment->spark1, 1));
			CHECK_THAT(game.sparks[1].position.x, WithinAbs(moment->spark2, 1));
			CHECK_THAT(game.puck.position.x, WithinAbs(moment->puck.x, 1));
			CHECK_THAT(game.puck.position.y, WithinAbs(moment->puck.y, 1));
			++moment;
		}
		for (; press != presses.end() && press->frame == frame; ++press) { game.key(press->key, press->down); }
		game.frame(1.0f / 60);
	}
}
