// test_volley.cpp
// XML Game Engine
// author: beefviper
// date: Oct 15, 2026
//
// What games/tests/volley.xml cannot say: two whole plays compared frame by
// frame. Volley's deflections and sounds are tested in test_deflect.cpp and
// test_sound.cpp.

#include "played.h"

#include <catch2/catch_test_macros.hpp>

#include <vector>

using namespace xge;
using played::Played;

TEST_CASE("a person tapping the computer's keys does not stop its paddle", "[volley][computer]")
{
	// Played twice alike, the second time with Up and Down tapped while the
	// computer holds one of them on its way to the ball.
	const auto chase = [](bool tapping)
	{
		Played volley("descriptions/volley.xml");
		volley.tap(KeyCode::Num1);
		volley.frames(1);
		REQUIRE(volley.state() == "playing");
		Object& ball = volley.get("ball");
		ball.position = { 300.0f, 20.0f };
		ball.velocity = { 200.0f, 0.0f };
		volley.get("paddle2").position.y = 400.0f;
		std::vector<float> went;
		for (int frame = 0; frame < 40; ++frame)
		{
			if (tapping && frame % 5 == 0)
			{
				for (const KeyCode key : { KeyCode::Up, KeyCode::Down })
				{
					volley.engine.handleKeyPressed(key);
					volley.engine.handleKeyReleased(key);
				}
			}
			volley.frames(1);
			went.push_back(volley.get("paddle2").position.y);
		}
		return went;
	};
	const std::vector<float> alone = chase(false);
	CHECK(alone.back() < 350.0f);
	CHECK(chase(true) == alone);
}
