// test_volley.cpp
// XML Game Engine
// author: beefviper
// date: Oct 15, 2026
//
// Catch2 tests for games/descriptions/volley.xml, played through a real
// xge::Engine with no window and the keys a player would press: each state
// has the objects it shows, and paused and game over draw the game still
// underneath (<show state="playing" />), and the ball goes faster at the
// fourth and twelfth hit, and the computer plays the right paddle, easy or
// smart, and can be beaten. Its deflections and sounds are tested in
// test_deflect.cpp and test_sound.cpp.

#include "engine/engine.h"
#include "game/game.h"
#include "play/verbs.h"
#include "window/null.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <cmath>
#include <memory>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using Catch::Approx;

namespace
{
	struct Volley
	{
		Game game{ "descriptions/volley.xml" };
		Engine engine{ game, std::make_unique<NullWindow>() };

		Volley()
		{
			for (auto& object : game.getCurrentObjects())
			{
				object.size = measureShapeSize(object.drawn.picture);
			}
		}

		void tap(KeyCode key)
		{
			engine.handleKeyPressed(key);
			engine.handleKeyReleased(key);
			engine.input(); engine.update(xge::kSixtieth);
		}

		void frames(int count)
		{
			for (int i = 0; i < count; ++i) { engine.input(); engine.update(xge::kSixtieth); }
		}

		Object& object(const std::string& name) { return game.object(name); }
		bool shown(const std::string& name) { return game.isShown(object(name)); }
		bool still(const std::string& name) { return game.isStill(object(name)); }
		std::string state() { return game.getCurrentState().name; }

		// The ball sent from just off the left paddle's face at `from` toward
		// `to` at that speed; then whether the computer sends it back
		// (true) or lets it past for a point (false).
		bool returns(Vector2f from, Vector2f to, float speed)
		{
			Object& ball = object("ball");
			Object& left = object("paddle1");
			const int before = static_cast<int>(left.variable.at("score"));
			ball.position = from;
			const Vector2f way{ to.x - from.x, to.y - from.y };
			const float length = std::hypot(way.x, way.y);
			ball.velocity = { way.x / length * speed, way.y / length * speed };
			for (int i = 0; i < 400; ++i)
			{
				frames(1);
				// A point serves the ball again, maybe to the left: the
				// point first.
				if (static_cast<int>(left.variable.at("score")) != before) { return false; }
				if (ball.velocity.x < 0.0f) { return true; }
			}
			return false;
		}

		// The computer's paddle with its top at y, still.
		void paddleAt(float y)
		{
			Object& right = object("paddle2");
			right.position.y = y;
			right.velocity = {};
		}

		float middle(const std::string& name) { return object(name).position.y + object(name).size.y / 2; }
	};

	// The ball's top left, as it leaves the left paddle's face near the top,
	// and where it goes: the right paddle's face at the bottom.
	const Vector2f fromTop{ 52.0f, 24.0f };
	const Vector2f toBottomCorner{ 1214.0f, 700.0f };
}

TEST_CASE("0 on Volley's title lets the computer play both paddles, to watch; 1 leaves the left one to the person", "[volley][watch]")
{
	{
		Volley play;
		play.tap(KeyCode::Num0);
		REQUIRE(play.state() == "playing");
		// The ball served toward the left paddle, from the middle: the left
		// paddle goes to meet it.
		Object& left = play.object("paddle1");
		left.position.y = 20.0f;
		play.object("ball").position = { 640.0f, 600.0f };
		play.object("ball").velocity = { -300.0f, 0.0f };
		play.frames(60);
		CHECK(left.position.y > 200.0f);
	}
	{
		Volley play;
		play.tap(KeyCode::Num1);
		Object& left = play.object("paddle1");
		left.position.y = 20.0f;
		play.object("ball").position = { 640.0f, 600.0f };
		play.object("ball").velocity = { -300.0f, 0.0f };
		play.frames(60);
		CHECK(left.position.y == 20.0f);
	}
}

TEST_CASE("each state of Volley has the objects it shows", "[volley][scenes]")
{
	Volley volley;
	REQUIRE(volley.state() == "title");
	CHECK(volley.object("title").name == "title.title");
	CHECK(volley.object("ball").name == "playing.ball");
	CHECK(volley.object("paused").name == "paused.paused");
	CHECK(volley.object("paddle2").name == "playing.paddle2"); // a member of the paddles

	CHECK(volley.shown("title"));
	CHECK_FALSE(volley.shown("ball"));
	CHECK_FALSE(volley.still("ball"));

	volley.tap(KeyCode::Num1);
	REQUIRE(volley.state() == "playing");
	for (const char* name : { "ball", "paddle1", "paddle2", "score1", "score2", "net.1.1" })
	{
		INFO(name);
		CHECK(volley.shown(name));
	}
	CHECK_FALSE(volley.shown("title"));
	CHECK_FALSE(volley.shown("paused"));
}

TEST_CASE("paused, Volley draws the game still underneath, and Pause plays on", "[volley][scenes][shows]")
{
	Volley volley;
	volley.tap(KeyCode::Num1);
	volley.frames(10);

	volley.tap(KeyCode::Pause);
	REQUIRE(volley.state() == "paused");
	const Vector2f at = volley.object("ball").position;
	volley.frames(30);
	CHECK(volley.object("ball").position.x == at.x);
	CHECK(volley.object("ball").position.y == at.y);
	CHECK(volley.shown("paused"));
	for (const char* name : { "ball", "paddle1", "paddle2", "score1", "score2" })
	{
		INFO(name);
		CHECK_FALSE(volley.shown(name));
		CHECK(volley.still(name));
	}

	volley.tap(KeyCode::Pause);
	REQUIRE(volley.state() == "playing");
	CHECK_FALSE(volley.still("ball"));
	CHECK(volley.object("ball").position.x != at.x);
}

TEST_CASE("at eleven, game over is written over the game still, and Space starts again", "[volley][scenes][shows]")
{
	Volley volley;
	volley.tap(KeyCode::Num1);
	volley.object("paddle2").variable.at("score") = 11;
	volley.frames(1);
	REQUIRE(volley.state() == "over");
	CHECK(volley.shown("gameover"));
	CHECK(volley.shown("continue"));
	CHECK(volley.still("ball"));
	CHECK(volley.still("score2"));

	volley.tap(KeyCode::Space);
	CHECK(volley.state() == "title");
	CHECK(volley.object("paddle2").variable.at("score") == 0);
	CHECK_FALSE(volley.still("ball"));
}
TEST_CASE("the ball is drawn as big as its own variable says", "[volley]")
{
	// Its <rectangle> reads ball.size, the ball's own <variable>; a size was
	// once worked out before the variable had its value, and drawn as 0.
	Volley volley;
	const Object& ball = volley.object("ball");
	CHECK(measureShapeSize(ball.drawn.picture).x == 16.0f);
	CHECK(measureShapeSize(ball.drawn.picture).y == 16.0f);
}

TEST_CASE("the fourth and the twelfth hit make Volley's ball faster, and a point serves it at its first speed", "[volley]")
{
	Volley volley;
	volley.tap(KeyCode::Num1);
	Object& ball = volley.object("ball");
	const Object& paddle1 = volley.object("paddle1");
	const auto speed = [&] { return std::hypot(ball.velocity.x, ball.velocity.y); };

	std::vector<float> speeds;
	for (int hit = 1; hit <= 12; ++hit)
	{
		ball.position = { paddle1.position.x + paddle1.size.x + 4.0f, paddle1.position.y + paddle1.size.y / 2 - 8.0f };
		ball.velocity = { speeds.empty() ? -540.0f : -speeds.back(), 0.0f };
		volley.frames(2);
		speeds.push_back(speed());
	}
	CHECK(speeds[2] == Approx(540.0f));
	CHECK(speeds[3] == Approx(540.0f * 1.3f));
	CHECK(speeds[10] == Approx(540.0f * 1.3f));
	CHECK(speeds[11] == Approx(540.0f * 1.3f * 1.3f));
	CHECK(ball.variable.at("hits") == 12);

	ball.position = { 4.0f, 300.0f };
	ball.velocity = { -360.0f, 0.0f };
	volley.frames(3);
	CHECK(volley.object("paddle2").variable.at("score") == 1);
	CHECK(speed() == Approx(540.0f));
	CHECK(ball.variable.at("hits") == 0);
}

TEST_CASE("1 plays the computer, which keeps the right paddle under the ball; 2 is two players", "[volley][computer]")
{
	{
		Volley volley;
		volley.tap(KeyCode::Num1);
		REQUIRE(volley.state() == "playing");
		CHECK_FALSE(volley.game.personSeat(2));
		Object& ball = volley.object("ball");
		ball.position = { 600.0f, 600.0f };
		ball.velocity = { 180.0f, 0.0f };
		volley.frames(80);
		CHECK(std::abs(volley.middle("paddle2") - volley.middle("ball")) <= 9.0f);
	}
	{
		Volley volley;
		volley.tap(KeyCode::Num2);
		REQUIRE(volley.state() == "playing");
		CHECK(volley.game.personSeat(2));
		const float y = volley.object("paddle2").position.y;
		Object& ball = volley.object("ball");
		ball.position = { 600.0f, 600.0f };
		ball.velocity = { 180.0f, 0.0f };
		volley.frames(80);
		CHECK(volley.object("paddle2").position.y == y);
	}
}

TEST_CASE("seat 2's Up and Down do nothing from the keyboard while the computer has the seat", "[volley][computer]")
{
	for (const KeyCode start : { KeyCode::Num1, KeyCode::Num2 })
	{
		Volley volley;
		volley.tap(start);
		REQUIRE(volley.state() == "playing");
		// The ball level with the right paddle's middle and going away: the
		// computer has nothing to do.
		Object& ball = volley.object("ball");
		ball.position = { 600.0f, volley.middle("paddle2") - ball.size.y / 2 };
		ball.velocity = { -60.0f, 0.0f };
		const float y = volley.object("paddle2").position.y;

		volley.engine.handleKeyPressed(KeyCode::Up);
		volley.frames(10);
		volley.engine.handleKeyReleased(KeyCode::Up);
		volley.frames(1);
		if (start == KeyCode::Num1) { CHECK(volley.object("paddle2").position.y == y); }
		else { CHECK(volley.object("paddle2").position.y < y - 20.0f); }
	}
}

TEST_CASE("a person tapping the computer's keys does not stop its paddle", "[volley][computer]")
{
	// Played twice alike, the second time with Up and Down tapped while the
	// computer holds one of them on its way to the ball.
	const auto chase = [](bool tapping)
	{
		Volley volley;
		volley.tap(KeyCode::Num1);
		REQUIRE(volley.state() == "playing");
		Object& ball = volley.object("ball");
		ball.position = { 300.0f, 20.0f };
		ball.velocity = { 200.0f, 0.0f };
		volley.object("paddle2").position.y = 400.0f;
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
			went.push_back(volley.object("paddle2").position.y);
		}
		return went;
	};
	const std::vector<float> alone = chase(false);
	CHECK(alone.back() < 350.0f);
	CHECK(chase(true) == alone);
}

TEST_CASE("for two players, the right paddle stops when Up or Down is let go", "[volley]")
{
	Volley volley;
	volley.tap(KeyCode::Num2);
	REQUIRE(volley.state() == "playing");
	const float y = volley.object("paddle2").position.y;

	volley.engine.handleKeyPressed(KeyCode::Down);
	volley.frames(5);
	volley.engine.handleKeyReleased(KeyCode::Down);
	volley.frames(5);
	CHECK(volley.object("paddle2").velocity.y == 0.0f);
	CHECK(volley.object("paddle2").position.y == Approx(y + 25.0f));
}

TEST_CASE("Volley's easy computer is beaten by a ball from the top corner to the bottom one, once it is fast", "[volley][computer]")
{
	Volley volley;
	volley.tap(KeyCode::Num1);
	// At the first speed it gets there; at the fourth hit's it does not.
	volley.paddleAt(0.0f);
	CHECK(volley.returns(fromTop, toBottomCorner, 540.0f));
	volley.paddleAt(0.0f);
	CHECK_FALSE(volley.returns(fromTop, toBottomCorner, 540.0f * 1.3f));
}

TEST_CASE("Volley's smart computer goes back to the middle, and is beaten only by the fastest corner to corner", "[volley][computer]")
{
	Volley volley;
	volley.tap(KeyCode::A);
	volley.tap(KeyCode::D);
	CHECK(volley.object("computer").lookName() == "smart");
	volley.tap(KeyCode::Num1);
	REQUIRE(volley.object("computer").lookName() == "smart");

	// The ball going away: back to the middle.
	volley.paddleAt(0.0f);
	Object& ball = volley.object("ball");
	ball.position = { 1000.0f, 100.0f };
	ball.velocity = { -180.0f, 0.0f };
	volley.frames(80);
	CHECK(std::abs(volley.middle("paddle2") - 360.0f) <= 9.0f);

	// From the middle it meets the corner to corner shot at the fourth hit's
	// speed, but not at the twelfth's.
	CHECK(volley.returns(fromTop, toBottomCorner, 540.0f * 1.3f));
	volley.paddleAt(300.0f);
	CHECK_FALSE(volley.returns(fromTop, toBottomCorner, 540.0f * 1.3f * 1.3f));
}

TEST_CASE("Volley's computer choice is kept from one game to the next", "[volley][computer]")
{
	Volley volley;
	volley.tap(KeyCode::D);
	volley.tap(KeyCode::Num1);
	volley.game.setVariable("paddle1", "score", 11.0f);
	volley.frames(2);
	REQUIRE(volley.state() == "over");
	volley.tap(KeyCode::Space);
	CHECK(volley.state() == "title");
	CHECK(volley.object("computer").lookName() == "smart");
}

TEST_CASE("Space does not start Volley from the title: 1 and 2 say how many play", "[volley]")
{
	Volley volley;
	volley.tap(KeyCode::Space);
	CHECK(volley.state() == "title");
	volley.tap(KeyCode::Numpad2);
	CHECK(volley.state() == "playing");
	CHECK(volley.game.personSeat(2));
}
