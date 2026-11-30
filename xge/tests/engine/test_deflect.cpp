// test_deflect.cpp
// XML Game Engine
// author: beefviper
// date: Oct 3, 2026
//
// Catch2 tests for <deflect>: a bounce off another object whose angle comes
// from where it hit. How it parses and prints, the angle it gives along a
// Volley paddle (straight from the middle, the full angle at either end, in
// proportion between), that the speed is kept, and Volley's ball doing it in a
// real frame.

#include "game/command.h"
#include "play/executor.h"
#include "game/game.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <cmath>
#include <sstream>
#include <variant>

using namespace xge;
using Catch::Matchers::ContainsSubstring;
using Catch::Matchers::WithinAbs;

namespace
{
	// A rule of `self`'s about touching `other` on that edge of its own.
	bool runTouching(CommandExecutor& executor, const Command& command, Object& self, Object& other, Edge edge)
	{
		const Touch touch = touchAcross(edge);
		return executor.run(command, Doer::meeting(self, other, touch));
	}

	float evaluatePlainNumber(const WrittenValue& value)
	{
		return std::stof(value.text);
	}

	WrittenCommand deflectTag(const std::string& angle)
	{
		WrittenCommand command;
		command.verb = "deflect";
		command.own.emplace<WrittenDeflect>().widest = WrittenValue::expression(angle);
		return command;
	}

	float speedOf(const Object& object)
	{
		return std::hypot(object.velocity.x, object.velocity.y);
	}

	// The angle the object is heading, in degrees away from straight along x:
	// positive is down the screen, negative up.
	float angleOf(const Object& object)
	{
		return std::atan2(object.velocity.y, std::abs(object.velocity.x)) * 180.0f / 3.14159265358979323846f;
	}

	// volley.xml's ball and paddles, made 30 by 150 for these tests, with
	// paddle1's side at x = 130 and its middle at y = 375.
	struct Volley
	{
		Game game{ "descriptions/volley.xml" };
		CommandExecutor executor{ game };
		Object& ball;
		Object& paddle1;
		Object& paddle2;

		Volley() : ball(game.object("ball")), paddle1(game.object("paddle1")), paddle2(game.object("paddle2"))
		{
			game.setCurrentState("playing");
			ball.size = { 20.0f, 20.0f };
			paddle1.size = { 30.0f, 150.0f };
			paddle2.size = { 30.0f, 150.0f };
			paddle1.position = { 100.0f, 300.0f };
			paddle2.position = { 1150.0f, 300.0f };
			paddle1.velocity = {};
			paddle2.velocity = {};
		}

		// Puts the ball's middle `offset` pixels below paddle1's middle, against
		// its right side, heading in at (-6, 2), and deflects it.
		void hitPaddle1(float offset, float maxAngle = 45.0f)
		{
			ball.position = { 130.0f, 375.0f + offset - 10.0f };
			ball.velocity = { -6.0f, 2.0f };
			runTouching(executor, Command{ CmdDeflect{ maxAngle } }, ball, paddle1, Edge::Left);
		}
	};
}

TEST_CASE("<deflect>angle</deflect> makes a CmdDeflect, and prints its angle", "[deflect][command_parsing]")
{
	const auto commands = makeCommands({ deflectTag("45") }, evaluatePlainNumber);

	REQUIRE(commands.size() == 1);
	REQUIRE(std::holds_alternative<CmdDeflect>(commands[0]));
	CHECK(std::get<CmdDeflect>(commands[0]).maxAngle == 45.0f);

	std::ostringstream printed;
	printed << commands[0];
	CHECK(printed.str() == "deflect(45)");
}

TEST_CASE("a <deflect> angle is from 0 up to, not including, 90 degrees", "[deflect][command_parsing][errors]")
{
	CHECK_NOTHROW(makeCommands({ deflectTag("0") }, evaluatePlainNumber));
	CHECK_NOTHROW(makeCommands({ deflectTag("89") }, evaluatePlainNumber));
	REQUIRE_THROWS_WITH(makeCommands({ deflectTag("90") }, evaluatePlainNumber), ContainsSubstring("<deflect> has an angle of 90"));
	REQUIRE_THROWS_WITH(makeCommands({ deflectTag("-10") }, evaluatePlainNumber), ContainsSubstring("<deflect> has an angle of -10"));
}

TEST_CASE("Volley's ball deflects off the paddles at up to 45 degrees", "[deflect][xml]")
{
	Volley volley;

	// The first of its two rules about a paddle; the second makes it faster.
	const auto& rules = volley.ball.kind->collisionData.others;
	REQUIRE(rules.size() == 2);
	CHECK(rules[0].filterClass == "paddle");
	REQUIRE(std::holds_alternative<CmdDeflect>(rules[0].commands.at(0)));
	CHECK(std::get<CmdDeflect>(rules[0].commands.at(0)).maxAngle == 45.0f);
}

TEST_CASE("off the middle of a paddle the ball goes straight back, at the speed it came in", "[deflect]")
{
	Volley volley;
	volley.hitPaddle1(0.0f);

	CHECK_THAT(volley.ball.velocity.x, WithinAbs(std::hypot(6.0f, 2.0f), 1e-4f));
	CHECK_THAT(volley.ball.velocity.y, WithinAbs(0.0f, 1e-4f));
}

TEST_CASE("off the top end the ball leaves 45 degrees up, off the bottom end 45 degrees down", "[deflect]")
{
	Volley volley;
	const float speed = std::hypot(6.0f, 2.0f);

	volley.hitPaddle1(-75.0f);
	CHECK(volley.ball.velocity.x > 0.0f);
	CHECK_THAT(angleOf(volley.ball), WithinAbs(-45.0f, 1e-3f));
	CHECK_THAT(speedOf(volley.ball), WithinAbs(speed, 1e-4f));

	volley.hitPaddle1(75.0f);
	CHECK(volley.ball.velocity.x > 0.0f);
	CHECK_THAT(angleOf(volley.ball), WithinAbs(45.0f, 1e-3f));
	CHECK_THAT(speedOf(volley.ball), WithinAbs(speed, 1e-4f));
}

TEST_CASE("between the middle and an end the angle is in proportion, and past an end it is the full angle", "[deflect]")
{
	Volley volley;

	volley.hitPaddle1(-37.5f); // half way up
	CHECK_THAT(angleOf(volley.ball), WithinAbs(-22.5f, 1e-3f));

	volley.hitPaddle1(15.0f); // a fifth of the way down
	CHECK_THAT(angleOf(volley.ball), WithinAbs(9.0f, 1e-3f));

	volley.hitPaddle1(-84.0f); // clipping the corner, the ball's middle above the paddle
	CHECK_THAT(angleOf(volley.ball), WithinAbs(-45.0f, 1e-3f));

	volley.hitPaddle1(-37.5f, 60.0f); // a wider angle is the game's to choose
	CHECK_THAT(angleOf(volley.ball), WithinAbs(-30.0f, 1e-3f));
}

TEST_CASE("which way the ball goes depends on the side it hit, not on how it came in", "[deflect]")
{
	Volley volley;

	// Coming in steeply downwards onto the top half of paddle1: back up.
	volley.ball.position = { 130.0f, 330.0f };
	volley.ball.velocity = { -1.0f, 7.0f };
	runTouching(volley.executor, Command{ CmdDeflect{ 45.0f } }, volley.ball, volley.paddle1, Edge::Left);
	CHECK(volley.ball.velocity.x > 0.0f);
	CHECK(volley.ball.velocity.y < 0.0f);

	// Off paddle2's left side the ball goes left.
	volley.ball.position = { 1130.0f, 410.0f };
	volley.ball.velocity = { 6.0f, 0.0f };
	runTouching(volley.executor, Command{ CmdDeflect{ 45.0f } }, volley.ball, volley.paddle2, Edge::Right);
	CHECK(volley.ball.velocity.x < 0.0f);
	CHECK(volley.ball.velocity.y > 0.0f);
	CHECK_THAT(speedOf(volley.ball), WithinAbs(6.0f, 1e-4f));
}

TEST_CASE("a <deflect> in a screen-edge rule does nothing", "[deflect]")
{
	Volley volley;
	volley.ball.velocity = { -6.0f, 2.0f };
	volley.executor.run(Command{ CmdDeflect{ 45.0f } }, Doer::atEdgeOf(volley.ball, Edge::Left));
	CHECK(volley.ball.velocity.x == -6.0f);
	CHECK(volley.ball.velocity.y == 2.0f);
}

TEST_CASE("in a real frame, Volley's ball comes off the top of a paddle heading up", "[deflect][swept_collision]")
{
	Volley volley;

	// Heading straight left at paddle1, its middle 60 above the paddle's middle.
	volley.ball.position = { 134.0f, 375.0f - 60.0f - 10.0f };
	volley.ball.velocity = { -360.0f, 0.0f };

	volley.game.updateObjects(xge::kSixtieth);

	CHECK(volley.ball.velocity.x > 0.0f);
	CHECK(volley.ball.velocity.y < 0.0f);
	CHECK_THAT(angleOf(volley.ball), WithinAbs(-36.0f, 0.5f));
	CHECK_THAT(speedOf(volley.ball), WithinAbs(360.0f, 1e-2f));
}
