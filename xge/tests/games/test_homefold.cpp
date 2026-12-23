// test_homefold.cpp
// XML Game Engine
// author: beefviper
// date: Dec 15, 2026
//
// Catch2 tests for games/descriptions/homefold.xml, the herding game: a
// lamb near the shepherd follows and stops a step short (<chase> with
// <near>), wolves take lambs, and a taken lamb sends the rest of the flock
// away from it (who="others", <others>x</others>).

#include "played.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <cmath>
#include <string>

using namespace xge;
using played::Played;
using Catch::Approx;

namespace
{
	struct Field : Played
	{
		Field() : Played("descriptions/homefold.xml")
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			frames(1);
			// The wolves far off and still, unless a test wants them.
			for (const char* wolf : { "wolf1", "wolf2" }) { park(wolf); }
		}

		float status(const std::string& name) { return get("status").variable.at(name); }

		void park(const std::string& name)
		{
			get(name).position = { -400.0f, -400.0f };
			get(name).velocity = {};
		}

		// Every lamb but `keep` out of the way, still, in the top left.
		void onlyLamb(const std::string& keep)
		{
			for (int lamb = 1; lamb <= 8; ++lamb)
			{
				const std::string name = "lamb" + std::to_string(lamb);
				if (name == keep) { continue; }
				get(name).position = { 20.0f + 12.0f * static_cast<float>(lamb), 20.0f };
				get(name).velocity = {};
			}
		}

		float apart(const std::string& a, const std::string& b)
		{
			const Object& one = get(a);
			const Object& two = get(b);
			const float dx = (one.position.x + one.size.x / 2.0f) - (two.position.x + two.size.x / 2.0f);
			const float dy = (one.position.y + one.size.y / 2.0f) - (two.position.y + two.size.y / 2.0f);
			return std::sqrt(dx * dx + dy * dy);
		}
	};
}

TEST_CASE("a lamb near the shepherd trots after them and stops a step short; one far off stays", "[homefold]")
{
	Field play;
	play.onlyLamb("lamb1");
	play.get("shepherd").position = { 400.0f, 300.0f };
	play.get("lamb1").position = { 300.0f, 300.0f };
	play.get("lamb2").position = { 100.0f, 500.0f };
	play.frames(90);
	const float near = play.apart("lamb1", "shepherd");
	CHECK(near < 50.0f);
	CHECK(near > 36.0f);
	CHECK(play.get("lamb1").velocity.x == Approx(0.0f).margin(1.0f));
	CHECK(play.get("lamb2").position.x == Approx(100.0f).margin(1.0f));
}

TEST_CASE("a lamb led into the fold is safe, 100 points, and gone from the field", "[homefold]")
{
	Field play;
	play.onlyLamb("lamb1");
	const Object& fold = play.get("fold");
	play.get("lamb1").position = { fold.position.x + 30.0f, fold.position.y + 50.0f };
	play.frames(2);
	CHECK(play.status("saved") == Approx(1.0f));
	CHECK(play.status("score") == Approx(100.0f));
	CHECK_FALSE(play.game.isShown(play.get("lamb1")));
}

TEST_CASE("a wolf takes a lamb, and the rest of the flock bolts away from where it was", "[homefold]")
{
	Field play;
	play.onlyLamb("lamb1");
	Object& taken = play.get("lamb1");
	taken.position = { 400.0f, 300.0f };
	// One on each side of it.
	play.get("lamb2").position = { 340.0f, 300.0f };
	play.get("lamb3").position = { 460.0f, 300.0f };
	play.get("shepherd").position = { 700.0f, 550.0f };
	play.get("wolf1").position = { 390.0f, 296.0f };
	play.frames(2);
	CHECK(play.status("lost") == Approx(1.0f));
	CHECK(taken.lookName() == "taken");
	CHECK_FALSE(taken.collisionsOn);
	CHECK(play.get("lamb2").velocity.x < -50.0f);
	CHECK(play.get("lamb3").velocity.x > 50.0f);
	// The wolf runs off with it, and it is gone.
	CHECK(play.get("wolf1").position.x < 0.0f);
	play.park("wolf1");
	play.frames(20);
	CHECK_FALSE(play.game.isShown(taken));
	// It is over: the rest slow down again, and what comes of five lost is seen.
	play.frames(120);
	CHECK(std::abs(play.get("lamb2").velocity.x) < 5.0f);
	play.get("status").variable["lost"] = 5.0f;
	play.frames(2);
	CHECK(play.state() == "over");
}

TEST_CASE("a wolf that meets the shepherd is driven off, for 20", "[homefold]")
{
	Field play;
	play.get("shepherd").position = { 400.0f, 300.0f };
	play.get("wolf2").position = { 396.0f, 300.0f };
	play.frames(2);
	CHECK(play.status("score") == Approx(20.0f));
	CHECK(play.get("wolf2").position.x < 0.0f);
}

TEST_CASE("a cleared field brings a new flock and faster wolves; five lambs lost is nightfall", "[homefold]")
{
	Field play;
	const float pace = play.status("pace");
	for (int lamb = 1; lamb <= 8; ++lamb) { play.get("lamb" + std::to_string(lamb)).isVisible = false; }
	play.frames(2);
	CHECK(play.status("pace") == Approx(pace + 15.0f));
	CHECK(play.game.isShown(play.get("lamb1")));

	play.get("status").variable["lost"] = 5.0f;
	play.frames(2);
	CHECK(play.state() == "over");
}
