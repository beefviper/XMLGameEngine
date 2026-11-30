// test_brickbat.cpp
// XML Game Engine
// author: beefviper
// date: Oct 7, 2026
//
// Catch2 tests for Brickbat played frame by frame: each colour's bricks score
// their own worth and sound their own pitch; the ball goes faster at the
// fourth and twelfth hit and at the first brick in the back rows; the paddle
// halves once the ball reaches the top wall; three balls, two walls; and each
// state's own objects, with paused and the endings drawing the game still.

#include "game/game.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <cmath>
#include <string>
#include <vector>

using namespace xge;
using Catch::Approx;

namespace
{
	// Brickbat with the playing screen showing, and the sizes Window::init()
	// would measure.
	void play(Game& game)
	{
		game.setCurrentState("playing");
		for (Object& object : game.getCurrentObjects())
		{
			object.size = measureShapeSize(object.drawn.picture);
		}
	}

	// The ball put inside `brick`, going up, so it meets that brick alone.
	void hit(Game& game, const std::string& brick)
	{
		const Object& target = game.object(brick);
		Object& ball = game.object("ball");
		ball.position = { target.position.x + 14.0f, target.position.y + 2.0f };
		ball.velocity = { 0.0f, -240.0f };
		game.updateObjects(xge::kSixtieth);
	}

	float status(Game& game, const char* name) { return game.object("status").variable.at(name); }

	float speed(Game& game)
	{
		const Object& ball = game.object("ball");
		return std::hypot(ball.velocity.x, ball.velocity.y);
	}

	int bricksIn(Game& game)
	{
		int count = 0;
		for (const Object& object : game.getCurrentObjects())
		{
			if (object.objClass == "brick" && object.isVisible) { ++count; }
		}
		return count;
	}

	void clearWall(Game& game)
	{
		for (Object& object : game.getCurrentObjects())
		{
			if (object.objClass == "brick") { object.isVisible = false; }
		}
	}
}

TEST_CASE("Brickbat's wall is eight rows of fourteen, two of each colour", "[brickbat]")
{
	Game game{ "descriptions/brickbat.xml" };
	play(game);
	CHECK(bricksIn(game) == 112);

	const Object& first = game.object("magenta.1.1");
	CHECK(first.size.x == 38.0f);
	CHECK(first.size.y == 14.0f);
	CHECK(first.position.x == 28.0f); // the wall in the middle of the window
	CHECK(first.position.y == 110.0f);
	CHECK(game.object("magenta.1.2").position.y == 128.0f);
	CHECK(game.object("gold.1.1").position.y == 146.0f);
	CHECK(game.object("peach.14.2").position.y == 236.0f);
	CHECK(game.object("peach.14.2").position.x == 28.0f + 13 * 42.0f);
}

TEST_CASE("a brick scores its colour's worth and sounds its colour's pitch", "[brickbat][sound]")
{
	Game game{ "descriptions/brickbat.xml" };
	play(game);

	hit(game, "peach.5.2");
	CHECK(status(game, "score") == 1.0f);
	CHECK(game.sounds().takeRequests() == std::vector<std::string>{ "peach" });
	CHECK_FALSE(game.isShown(game.object("peach.5.2")));
	CHECK(game.isShown(game.object("peach.4.2"))); // its neighbour was not touched

	hit(game, "cyan.5.2");
	CHECK(status(game, "score") == 4.0f);
	CHECK(game.sounds().takeRequests() == std::vector<std::string>{ "cyan" });

	hit(game, "gold.5.2");
	CHECK(status(game, "score") == 9.0f);
	CHECK(game.sounds().takeRequests() == std::vector<std::string>{ "gold" });

	hit(game, "magenta.5.2");
	CHECK(status(game, "score") == 16.0f);
	CHECK(game.sounds().takeRequests() == std::vector<std::string>{ "magenta" });
	CHECK(bricksIn(game) == 108);
}

TEST_CASE("the first brick in the back four rows makes the ball faster, once", "[brickbat]")
{
	Game game{ "descriptions/brickbat.xml" };
	play(game);

	hit(game, "cyan.3.1");
	CHECK(speed(game) == Approx(240.0f));
	hit(game, "gold.3.2");
	CHECK(speed(game) == Approx(300.0f));
	CHECK(game.object("ball").variable.at("deep") == 1.0f);
	hit(game, "magenta.3.1");
	CHECK(speed(game) == Approx(240.0f)); // hit() serves it at 240 again: no second speed-up
}

TEST_CASE("the fourth and the twelfth hit of the paddle make Brickbat's ball faster", "[brickbat]")
{
	Game game{ "descriptions/brickbat.xml" };
	play(game);
	Object& ball = game.object("ball");
	const Object& player = game.object("player");

	std::vector<float> speeds;
	for (int bounce = 1; bounce <= 12; ++bounce)
	{
		ball.position = { player.position.x + player.size.x / 2 - 5.0f, player.position.y - 12.0f };
		ball.velocity = { 0.0f, speeds.empty() ? 240.0f : speeds.back() };
		game.updateObjects(xge::kSixtieth);
		speeds.push_back(speed(game));
	}
	CHECK(game.sounds().takeRequests().front() == "bat");
	CHECK(speeds[2] == Approx(240.0f));
	CHECK(speeds[3] == Approx(300.0f));
	CHECK(speeds[10] == Approx(300.0f));
	CHECK(speeds[11] == Approx(375.0f));
	CHECK(ball.variable.at("hits") == 12.0f);
}

TEST_CASE("once the ball reaches the top wall, the paddle is half as wide", "[brickbat][looks]")
{
	Game game{ "descriptions/brickbat.xml" };
	play(game);
	REQUIRE(game.object("player").lookName() == "full");

	Object& ball = game.object("ball");
	ball.position = { 300.0f, 4.0f };
	ball.velocity = { 0.0f, -180.0f };
	for (int frame = 0; frame < 3; ++frame) { game.updateObjects(xge::kSixtieth); }
	CHECK(ball.velocity.y > 0.0f);
	CHECK(game.sounds().takeRequests() == std::vector<std::string>{ "wall" });
	CHECK(game.object("player").lookName() == "half");

	game.resetAll();
	CHECK(game.object("player").lookName() == "full");
}

TEST_CASE("three balls lost is the end of Brickbat", "[brickbat]")
{
	Game game{ "descriptions/brickbat.xml" };
	play(game);
	Object& ball = game.object("ball");

	for (int lost = 1; lost <= 3; ++lost)
	{
		INFO(lost);
		ball.position = { 300.0f, 715.0f };
		ball.velocity = { 0.0f, 240.0f };
		game.updateObjects(xge::kSixtieth);
		CHECK(status(game, "balls") == 3.0f - static_cast<float>(lost));
		CHECK(game.sounds().takeRequests() == std::vector<std::string>{ "lost" });
		CHECK(ball.position.y < 400.0f); // served again from the middle
		if (lost < 3) { CHECK(game.getCurrentState().name == "playing"); }
	}
	game.updateObjects(xge::kSixtieth);
	CHECK(game.getCurrentState().name == "over");
	CHECK(game.object("over.message").lookName() == "lost");
}

TEST_CASE("clearing the first wall builds a second, and clearing that wins", "[brickbat]")
{
	Game game{ "descriptions/brickbat.xml" };
	play(game);
	game.object("status").variable.at("score") = 448.0f;

	clearWall(game);
	game.updateObjects(xge::kSixtieth);
	game.updateObjects(xge::kSixtieth);
	CHECK(status(game, "walls") == 1.0f);
	CHECK(bricksIn(game) == 112);
	CHECK(status(game, "score") == 448.0f); // the score carries on
	CHECK(game.getCurrentState().name == "playing");

	clearWall(game);
	game.updateObjects(xge::kSixtieth);
	CHECK(game.getCurrentState().name == "over");
	CHECK(game.object("over.message").lookName() == "won");
}

TEST_CASE("each state of Brickbat has its own objects, and paused and the endings draw the game still", "[brickbat][scenes][shows]")
{
	Game game{ "descriptions/brickbat.xml" };
	game.setCurrentState("title");
	CHECK(game.object("ball").name == "playing.ball");
	CHECK(game.object("title").name == "title.title");
	CHECK(game.object("again").name == "again"); // the game's own: both endings show it
	CHECK(game.isShown(game.object("title")));
	CHECK_FALSE(game.isShown(game.object("ball")));

	play(game);
	CHECK_FALSE(game.isShown(game.object("title")));
	CHECK(game.isShown(game.object("ball")));
	CHECK(game.isShown(game.object("magenta.5.1")));
	game.updateObjects(xge::kSixtieth);

	// Paused: the ball does not move, and the wall and the paddle are drawn under PAUSED.
	game.pushState("paused");
	const Vector2f at = game.object("ball").position;
	for (int frame = 0; frame < 10; ++frame) { game.updateObjects(xge::kSixtieth); }
	CHECK(game.object("ball").position.x == at.x);
	CHECK(game.object("ball").position.y == at.y);
	CHECK(game.isStill(game.object("ball")));
	CHECK(game.isStill(game.object("player")));
	CHECK(game.isStill(game.object("peach.1.1")));
	CHECK(game.isShown(game.object("paused")));
	game.popState();
	CHECK_FALSE(game.isStill(game.object("ball")));

	// Each ending is written over the game still, with the shared line under it.
	for (const char* ending : { "won", "lost" })
	{
		INFO(ending);
		game.become("over.message", ending);
		game.pushState("over");
		CHECK(game.isShown(game.object("over.message")));
		CHECK(game.object("over.message").lookName() == ending);
		CHECK(game.isShown(game.object("again")));
		CHECK(game.isStill(game.object("magenta.1.1")));
		CHECK_FALSE(game.isShown(game.object("paused")));
		game.popState();
	}
}
