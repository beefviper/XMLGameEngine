// test_scaffold.cpp
// XML Game Engine
// author: beefviper
// date: Nov 29, 2026
//
// Catch2 tests for games/descriptions/scaffold.xml, played through a real xge::Engine
// with no window and the keys a player would press: the builder standing on the
// planks (<land />), which slope (<slope>), jumping (<jump>) and climbing
// (<climb>) ladders of rungs, the tyres the goat kicks rolling down to the brazier
// and now and then down a ladder, the embers the brazier lets out, a
// tyre costing a life and one jumped scoring, the wrench smashing them, the
// bonus counting down, and saving the kitten.
//
// Window::init() normally measures each object's size once a backend exists;
// the helper gives every shape the size its sprite implies instead.

#include "played.h"
#include "engine/engine.h"
#include "game/game.h"
#include "window/null.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <memory>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using Catch::Approx;

namespace
{
	constexpr float kPerch = 85.0f;  // the kitten's, flat


	struct Scaffold
	{
		Game game{ "descriptions/scaffold.xml" };
		Engine engine{ game, std::make_unique<NullWindow>() };

		Scaffold()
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
		}

		void frames(int count)
		{
			for (int i = 0; i < count; ++i) { engine.input(); engine.update(xge::kSixtieth); }
		}

		// Starts a game, with the goat's first tyre a long way off.
		void start()
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			goat().variable.at("wait") = 1000.0f;
			played::clocksOf(game, goat()).at(0).counting = true; played::clocksOf(game, goat()).at(0).secondsLeft = 1000.0;
			frames(5);
		}

		std::string state() { return game.getCurrentState().name; }
		Object& builder() { return game.object("builder"); }
		Object& goat() { return game.object("goat"); }
		float feet() { return builder().position.y + builder().size.y; }
		float variable(const char* name) { return builder().variable.at(name); }

		int tyresInPlay()
		{
			int n = 0;
			for (const auto& object : game.getCurrentObjects())
			{
				if (object.groupName == "playing.tyre" && object.isVisible) { ++n; }
			}
			return n;
		}

		// A tyre, as if the goat had just kicked one, in the game at once.
		Object& tyre()
		{
			const std::string name = game.spawn("tyre")->name;
			game.settleSpawns();
			return game.object(name);
		}

		// The top of a plank (floor, first, ... top, perch) at `x` across:
		// the top of its piece there, since each is a little lower or higher
		// than the one before.
		float top(const std::string& plank, float x)
		{
			for (const auto& object : game.getCurrentObjects())
			{
				if (object.groupName == "playing." + plank && x >= object.position.x && x < object.position.x + object.size.x)
				{
					return object.position.y;
				}
			}
			FAIL_CHECK("no piece of " << plank << " at " << x);
			return 0.0f;
		}

		float middle() { return builder().position.x + builder().size.x / 2.0f; }
		float topUnderBuilder(const std::string& plank) { return top(plank, middle()); }

		// Puts the builder standing on a plank, `x` from the left.
		void standAt(float x, const std::string& plank)
		{
			const float at = top(plank, x + builder().size.x / 2.0f);
			builder().position = { x, at - builder().size.y };
			builder().velocity = { 0.0f, 0.0f };
			frames(2);
		}

		// A tyre on a plank at `x`, rolling at `speed`.
		Object& tyreAt(float x, const std::string& plank, float speed)
		{
			Object& one = tyre();
			one.position = { x, top(plank, x + one.size.x / 2.0f) - one.size.y };
			one.velocity = { speed, 0.0f };
			return one;
		}
	};
}

TEST_CASE("scaffold.xml loads, and the builder stands on the floor", "[scaffold]")
{
	Scaffold play;
	CHECK(play.state() == "title");
	play.start();

	play.frames(60);
	CHECK(play.feet() == Approx(play.topUnderBuilder("floor")).margin(1.0f));
	CHECK(play.builder().footing.grounded);
	CHECK(play.builder().velocity.y == Approx(0.0f));
	CHECK(play.variable("lives") == 3);
}

TEST_CASE("the builder walks along a plank without sinking, and falls off its open end", "[scaffold]")
{
	Scaffold play;
	play.start();
	play.standAt(600.0f, "first");

	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(20);
	CHECK(play.builder().position.x == Approx(650.0f).margin(1.0f));
	CHECK(play.feet() == Approx(play.topUnderBuilder("first")).margin(1.0f));

	// The plank ends at 720: past it he drops to the floor, still walking.
	play.frames(60);
	play.engine.handleKeyReleased(KeyCode::D);
	play.frames(60);
	CHECK(play.feet() == Approx(play.topUnderBuilder("floor")).margin(1.0f));
	CHECK(play.builder().footing.grounded);
}

TEST_CASE("a jump rises about its height and lands, and only from the ground", "[scaffold]")
{
	Scaffold play;
	play.start();
	play.standAt(300.0f, "floor");

	const float floor = play.feet();
	play.tap(KeyCode::Space);
	float highest = play.feet();
	int airborne = 0;
	for (int i = 0; i < 60; ++i)
	{
		play.frames(1);
		highest = std::min(highest, play.feet());
		if (play.feet() < floor - 0.5f) { ++airborne; }
		// A second press in the air does nothing.
		if (i == 5) { play.tap(KeyCode::Space); }
	}
	CHECK(floor - highest == Approx(44.0f).margin(4.0f));
	CHECK(airborne > 20);
	CHECK(airborne < 35);
	CHECK(play.feet() == Approx(floor).margin(1.0f));
	CHECK_FALSE(play.builder().footing.jumping);
}

TEST_CASE("the way across a jump is fixed at the take-off", "[scaffold]")
{
	Scaffold play;
	play.start();
	play.standAt(300.0f, "floor");

	// Walking right, he jumps and lets go: he keeps going right in the air...
	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(2);
	play.tap(KeyCode::Space);
	play.frames(2);
	play.engine.handleKeyReleased(KeyCode::D);
	const float letGo = play.builder().position.x;
	play.frames(10);
	CHECK(play.builder().position.x == Approx(letGo + 25.0f).margin(0.5f));

	// ...and turning round does not steer him either, until he lands.
	play.engine.handleKeyPressed(KeyCode::A);
	const float turned = play.builder().position.x;
	play.frames(5);
	CHECK(play.builder().position.x > turned);
	play.frames(40);
	CHECK(play.feet() == Approx(play.topUnderBuilder("floor")).margin(1.0f));
	const float landed = play.builder().position.x;
	play.frames(10);
	CHECK(play.builder().position.x == Approx(landed - 25.0f).margin(0.5f));
	play.engine.handleKeyReleased(KeyCode::A);
}

TEST_CASE("a ladder takes him up to the next plank and back down, and nothing else does", "[scaffold]")
{
	Scaffold play;
	play.start();

	// Away from any ladder, up does nothing.
	play.standAt(300.0f, "floor");
	const float floor = play.feet();
	play.engine.handleKeyPressed(KeyCode::W);
	play.frames(30);
	CHECK(play.feet() == Approx(floor));
	play.engine.handleKeyReleased(KeyCode::W);

	// At the first ladder (x 510 to 530, eleven rungs), up climbs it, his
	// middle lined up with its middle.
	const float onLadder = 520.0f - play.builder().size.x / 2.0f;
	play.standAt(504.0f, "floor");
	const float foot = play.feet();
	REQUIRE(foot == Approx(652.0f));
	play.engine.handleKeyPressed(KeyCode::W);
	play.frames(10);
	CHECK(play.builder().footing.climbing);
	CHECK(play.builder().position.x == Approx(onLadder));
	CHECK(play.feet() == Approx(foot - 20.0f));

	// Let go partway: he stays there, held by nothing.
	play.engine.handleKeyReleased(KeyCode::W);
	play.frames(30);
	CHECK(play.feet() == Approx(foot - 20.0f));

	// Walking does not take him off it.
	play.engine.handleKeyPressed(KeyCode::A);
	play.frames(10);
	CHECK(play.builder().position.x == Approx(onLadder));
	play.engine.handleKeyReleased(KeyCode::A);

	// At the top he steps off onto the plank and stands on it.
	play.engine.handleKeyPressed(KeyCode::W);
	play.frames(60);
	CHECK_FALSE(play.builder().footing.climbing);
	play.engine.handleKeyReleased(KeyCode::W);
	play.frames(10);
	CHECK(play.feet() == Approx(564.0f).margin(0.5f));
	CHECK(play.builder().footing.grounded);

	// And down again, through the plank he stood on.
	play.engine.handleKeyPressed(KeyCode::S);
	play.frames(80);
	play.engine.handleKeyReleased(KeyCode::S);
	play.frames(10);
	CHECK(play.feet() == Approx(foot).margin(0.5f));
	CHECK(play.builder().footing.grounded);
}

TEST_CASE("the goat's tyre rolls down every plank to the brazier", "[.long][scaffold]")
{
	Scaffold play;
	play.start();
	// the builder out of the way, on the kitten's plank clear of her.
	play.standAt(420.0f, "perch");
	played::clocksOf(play.game, play.goat()).at(0).counting = true; played::clocksOf(play.game, play.goat()).at(0).secondsLeft = 1.0 / 60.0;
	play.frames(2);
	REQUIRE(play.tyresInPlay() >= 1);

	// Followed by its name while it lasts (it is despawned at the end).
	REQUIRE(play.game.find("tyre.1"));
	float lowest = 0.0f;
	float lastX = 0.0f;
	bool wentLeft = false;
	for (int frame = 0; frame < 60 * 60; ++frame)
	{
		play.frames(1);
		const Object* tyre = play.game.find("tyre.1");
		if (!tyre) { break; }
		lowest = std::max(lowest, tyre->position.y + tyre->size.y);
		lastX = tyre->position.x;
		if (tyre->velocity.x < 0.0f) { wentLeft = true; }
	}
	CHECK(play.game.find("tyre.1") == nullptr);
	CHECK(lowest == Approx(660.0f).margin(1.0f));
	CHECK(wentLeft);
	CHECK(lastX < 40.0f); // at the brazier
	CHECK(play.variable("lives") == 3);
}

TEST_CASE("a tyre that reaches the builder costs a life and clears the planks; jumping over it does not", "[scaffold]")
{
	Scaffold play;
	play.start();
	play.standAt(300.0f, "floor");

	// A tyre rolling left along the floor, towards him.
	Object& tyre = play.tyreAt(450.0f, "floor", -150.0f);

	// Jump as it comes close: it passes under him, and that is 100 when he lands.
	while (tyre.position.x > play.builder().position.x + play.builder().size.x + 20.0f) { play.frames(1); }
	play.tap(KeyCode::Space);
	play.frames(60);
	CHECK(play.variable("lives") == 3);
	CHECK(tyre.position.x < 300.0f);
	CHECK(play.variable("score") == 100);

	// The next one he stands still for.
	tyre.position = { 450.0f, play.top("floor", 460.0f) - tyre.size.y };
	tyre.velocity = { -150.0f, 0.0f };
	while (play.game.getCurrentState().name == "playing") { play.frames(1); }
	CHECK(play.game.getCurrentState().name == "fallen");
	CHECK(play.variable("lives") == 3);
	play.frames(155); // he tumbles first, the planks standing still
	CHECK(play.game.getCurrentState().name == "playing");
	CHECK(play.variable("lives") == 2);
	CHECK(play.tyresInPlay() == 0);
	CHECK(play.builder().position.x == Approx(play.game.startOf(play.builder()).position.x));
}

TEST_CASE("saving the kitten scores the bonus, starts the climb again with the goat quicker, and three saves win", "[scaffold]")
{
	Scaffold play;
	play.start();

	for (int save = 1; save <= 3; ++save)
	{
		play.goat().variable.at("wait") = 1000.0f + static_cast<float>(save);
		play.standAt(340.0f, "perch");
		play.engine.handleKeyPressed(KeyCode::A);
		for (int i = 0; i < 30 && play.variable("rescues") < static_cast<float>(save); ++i) { play.frames(1); }
		play.engine.handleKeyReleased(KeyCode::A);
		CHECK(play.variable("rescues") == static_cast<float>(save));
		CHECK(play.variable("score") == 5000.0f * static_cast<float>(save));
		CHECK(play.variable("bonus") == 5000.0f);
		CHECK(play.goat().variable.at("wait") == Approx(1000.0f + static_cast<float>(save) - 0.6f));
		if (save < 3)
		{
			CHECK(play.builder().position.x == Approx(play.game.startOf(play.builder()).position.x));
		}
	}
	play.frames(1);
	CHECK(play.state() == "over");
	CHECK(play.game.object("over.message").lookName() == "won");

	// Space plays again from the start.
	play.tap(KeyCode::Space);
	CHECK(play.state() == "title");
	CHECK(play.variable("rescues") == 0);
	CHECK(play.goat().variable.at("wait") == Approx(2.8f));
}

TEST_CASE("paused, the planks are drawn still and a rolling tyre stops where it is", "[scaffold]")
{
	Scaffold play;
	play.start();
	play.standAt(420.0f, "perch");
	played::clocksOf(play.game, play.goat()).at(0).counting = true; played::clocksOf(play.game, play.goat()).at(0).secondsLeft = 1.0 / 60.0;
	play.frames(10);
	REQUIRE(play.tyresInPlay() >= 1);
	Object& tyre = play.game.object("tyre.1");
	const Vector2f stoppedAt = tyre.position;

	play.tap(KeyCode::Pause);
	REQUIRE(play.state() == "paused");
	play.frames(60);
	CHECK(tyre.position == stoppedAt);
	CHECK(play.game.isStill(tyre));
	CHECK(play.game.isStill(play.builder()));
	CHECK(play.game.isStill(play.goat()));
	CHECK(play.game.isStill(play.game.object("floor.1.1")));
	CHECK_FALSE(play.game.isShown(tyre));
	CHECK(play.game.isShown(play.game.object("paused")));
	CHECK_FALSE(play.game.isStill(play.game.object("tyre"))); // the one written, never kicked itself

	play.tap(KeyCode::Pause);
	REQUIRE(play.state() == "playing");
	play.frames(1);
	CHECK(tyre.position != stoppedAt);
}

TEST_CASE("each state owns what it draws, and game over draws the planks still under its message", "[scaffold]")
{
	Scaffold play;
	CHECK(play.builder().ownerState == "playing");
	CHECK(play.game.object("title").ownerState == "title");
	CHECK(play.game.object("again").ownerState.empty());
	CHECK(play.game.isShown(play.game.object("title")));
	CHECK_FALSE(play.game.isShown(play.builder()));

	play.start();
	play.builder().variable.at("lives") = 0;
	play.frames(1);
	REQUIRE(play.state() == "over");
	CHECK(play.game.object("over.message").lookName() == "lost");
	CHECK(play.game.isStill(play.builder()));
	CHECK(play.game.isStill(play.game.object("score")));
	CHECK(play.game.isShown(play.game.object("over.message")));
	CHECK(play.game.isShown(play.game.object("again")));
}

TEST_CASE("with the wrench a tyre is smashed for points, and the wrench wears off", "[scaffold]")
{
	Scaffold play;
	play.start();
	Object& wrench = play.game.object("wrench");
	// It hangs above the plank: he jumps to take it.
	play.standAt(wrench.position.x, "third");
	play.tap(KeyCode::Space);
	play.frames(40);
	REQUIRE(play.variable("wrench") == 1);
	CHECK_FALSE(wrench.isVisible);
	CHECK(play.builder().lookName() == "wrench");

	Object& tyre = play.tyreAt(play.builder().position.x + 60.0f, "third", -150.0f);
	play.frames(40);
	CHECK_FALSE(tyre.isVisible);
	CHECK(play.variable("score") == 300);
	CHECK(play.variable("lives") == 3);

	play.frames(60 * 9);
	CHECK(play.variable("wrench") == 0);
	CHECK(play.builder().lookName() == "plain");
}

TEST_CASE("the bonus counts down, and running out costs a life", "[scaffold]")
{
	Scaffold play;
	play.start();
	play.frames(2 * 60 + 5);
	CHECK(play.variable("bonus") == 4900);

	play.builder().variable.at("bonus") = 100.0f;
	play.frames(2 * 60 + 5);
	play.frames(155); // he tumbles first, the planks standing still
	CHECK(play.variable("lives") == 2);
	CHECK(play.variable("bonus") == Approx(5000.0f).margin(100.0f));
}

TEST_CASE("the planks slope half a pixel a piece, down to their open ends", "[scaffold]")
{
	Scaffold play;
	play.start();
	CHECK(play.game.object("first.1.1").position.y == Approx(548.0f));
	CHECK(play.game.object("first.2.1").position.y == Approx(548.5f));
	CHECK(play.game.object("first.45.1").position.y == Approx(570.0f));
	CHECK(play.game.object("second.1.1").position.y == Approx(470.0f));
	CHECK(play.game.object("second.44.1").position.y == Approx(448.5f));
	CHECK(play.game.object("perch.13.1").position.y == Approx(85.0f));

	// Walking up the second plank he climbs with it, a step at a time.
	play.standAt(200.0f, "second");
	const float low = play.feet();
	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(64);
	play.engine.handleKeyReleased(KeyCode::D);
	play.frames(2);
	CHECK(play.builder().footing.grounded);
	CHECK(play.feet() == Approx(play.topUnderBuilder("second")).margin(1.0f));
	CHECK(play.feet() < low - 4.0f);
}

TEST_CASE("a broken ladder takes him partway and holds him at its top, and back down to the plank", "[scaffold]")
{
	Scaffold play;
	play.start();
	play.standAt(254.0f, "floor");
	const float foot = play.feet();
	play.engine.handleKeyPressed(KeyCode::W);
	play.frames(5);
	play.engine.handleKeyReleased(KeyCode::W);
	CHECK(play.builder().footing.climbing);
	CHECK(play.feet() == Approx(foot - 10.0f));

	// Its two rungs end well short of the plank above, with nothing to
	// stand on: held up, he stays at the top of it.
	play.engine.handleKeyPressed(KeyCode::W);
	play.frames(30);
	play.engine.handleKeyReleased(KeyCode::W);
	CHECK(play.builder().footing.climbing);
	const float held = play.feet();
	CHECK(held == Approx(foot - 16.0f).margin(0.5f));
	play.frames(30);
	CHECK(play.builder().footing.climbing);
	CHECK(play.feet() == Approx(held));

	// Down takes him back to the plank, and off.
	play.engine.handleKeyPressed(KeyCode::S);
	play.frames(30);
	play.engine.handleKeyReleased(KeyCode::S);
	play.frames(5);
	CHECK_FALSE(play.builder().footing.climbing);
	CHECK(play.feet() == Approx(foot).margin(0.5f));
	CHECK(play.builder().footing.grounded);
}

TEST_CASE("an unlucky tyre goes down a ladder and rolls on the other way; a lucky one rolls past", "[scaffold]")
{
	Scaffold play;
	play.start();
	play.standAt(420.0f, "perch");

	// On the goat's plank, rolling right towards the ladder at 568.
	Object& unlucky = play.tyreAt(500.0f, "top", 150.0f);
	unlucky.variable.at("luck") = 0.0f;
	bool climbed = false;
	for (int i = 0; i < 120 && !climbed; ++i)
	{
		play.frames(1);
		climbed = unlucky.footing.climbing;
	}
	REQUIRE(climbed);
	CHECK(unlucky.lookName() == "down");
	CHECK(unlucky.position.x + unlucky.size.x / 2.0f == Approx(568.0f));
	for (int i = 0; i < 120 && unlucky.footing.climbing; ++i) { play.frames(1); }
	play.frames(5);
	CHECK(unlucky.lookName() == "rolling");
	CHECK(unlucky.velocity.x == Approx(-150.0f));
	CHECK(unlucky.position.y + unlucky.size.y == Approx(play.top("fourth", unlucky.position.x + unlucky.size.x / 2.0f)).margin(1.0f));
	CHECK(play.game.parts().climbs.get(unlucky.id).activeClimb[1] == 0.0f);

	// One with luck stays on its plank past the same ladder.
	Object& lucky = play.tyreAt(500.0f, "top", 150.0f);
	lucky.variable.at("luck") = 0.9f;
	bool anyClimb = false;
	for (int i = 0; i < 50; ++i)
	{
		play.frames(1);
		anyClimb = anyClimb || lucky.footing.climbing;
	}
	CHECK_FALSE(anyClimb);
	CHECK(lucky.position.x > 580.0f);
	CHECK(lucky.lookName() == "rolling");
}

TEST_CASE("a tyre is likelier to go down a ladder with the builder lower down and near it", "[scaffold]")
{
	const auto goesDown = [](float builderX, const char* plank, float luck)
	{
		Scaffold play;
		play.start();
		play.standAt(builderX, plank);
		Object& tyre = play.tyreAt(500.0f, "top", 150.0f);
		tyre.variable.at("luck") = luck;
		for (int i = 0; i < 120; ++i)
		{
			play.frames(1);
			if (tyre.footing.climbing) { return true; }
		}
		return false;
	};
	// Luck of 0.5: past the ladder with the builder up on the perch, far off;
	// down it with the builder below it.
	CHECK_FALSE(goesDown(420.0f, "perch", 0.5f));
	CHECK(goesDown(560.0f, "fourth", 0.5f));
	// Luck of 0.9: past it either way.
	CHECK_FALSE(goesDown(560.0f, "fourth", 0.9f));
}

TEST_CASE("a tyre in the brazier lets out an ember, which costs a life and climbs ladders", "[scaffold]")
{
	Scaffold play;
	play.start();
	play.standAt(420.0f, "perch");
	Object& tyre = play.tyreAt(60.0f, "floor", -150.0f);
	tyre.variable.at("luck") = 0.9f;
	const std::string tyreName = tyre.name;
	play.frames(30);
	CHECK_FALSE(play.game.find(tyreName));
	REQUIRE(play.game.find("ember.1"));
	Object& fire = play.game.object("ember.1");
	CHECK(fire.position.x < 60.0f);

	// One sent at the builder on the floor.
	play.standAt(300.0f, "floor");
	fire.variable.at("luck") = 0.9f;
	fire.position = { 276.0f, play.feet() - fire.size.y };
	fire.velocity = { 60.0f, 0.0f };
	play.frames(30);
	play.frames(155); // he tumbles first, the planks standing still
	CHECK(play.variable("lives") == 2);
	CHECK_FALSE(play.game.find("ember.1"));

	// One at the foot of a ladder, with no luck, climbs it to the plank above.
	play.standAt(420.0f, "perch");
	const std::string climberName = play.game.spawn("ember")->name;
	play.game.settleSpawns();
	Object& climber = play.game.object(climberName);
	climber.variable.at("luck") = 0.0f;
	climber.position = { 480.0f, play.top("floor", 490.0f) - climber.size.y };
	climber.velocity = { 60.0f, 0.0f };
	bool climbed = false;
	for (int i = 0; i < 300 && !(climbed && !climber.footing.climbing); ++i)
	{
		play.frames(1);
		climbed = climbed || climber.footing.climbing;
	}
	CHECK(climbed);
	play.frames(10);
	CHECK(climber.position.y + climber.size.y == Approx(play.top("first", climber.position.x + climber.size.x / 2.0f)).margin(1.0f));
	CHECK(climber.lookName() == "burning");
	CHECK(climber.velocity.x == Approx(60.0f));
}

TEST_CASE("with the wrench an ember is smashed for 500", "[scaffold]")
{
	Scaffold play;
	play.start();
	play.standAt(300.0f, "floor");
	play.game.setVariable("builder", "wrench", 1.0f);
	const std::string fireName = play.game.spawn("ember")->name;
	play.game.settleSpawns();
	Object& fire = play.game.object(fireName);
	fire.variable.at("luck") = 0.9f;
	fire.position = { 276.0f, play.feet() - fire.size.y };
	fire.velocity = { 60.0f, 0.0f };
	play.frames(30);
	CHECK_FALSE(fire.isVisible);
	CHECK(play.variable("score") == 500);
	CHECK(play.variable("lives") == 3);
}

TEST_CASE("a tyre that meets the builder on a ladder costs a life, coming down it or rolling past its foot", "[scaffold]")
{
	// A climb moves him by his velocity, so a touch is found as for any
	// move: before, climbing set his place with no velocity, and a tyre
	// on the same ladder, also climbing, was never even looked at.
	{
		Scaffold play;
		play.start();

		// Halfway up the first ladder (x 510 to 530).
		play.standAt(504.0f, "floor");
		play.engine.handleKeyPressed(KeyCode::W);
		play.frames(15);
		play.engine.handleKeyReleased(KeyCode::W);
		REQUIRE(play.builder().footing.climbing);

		// A tyre at the top of it, unlucky, so it comes down.
		Object& tyre = play.tyreAt(520.0f - 12.0f, "first", 60.0f);
		play.game.setVariable(tyre.name, "luck", 0.0f);
		play.frames(60);
		play.frames(155); // he tumbles first, the planks standing still
		CHECK(play.variable("lives") == 2);
	}
	{
		Scaffold play;
		play.start();

		// Just up the ladder, a tyre rolling along the floor under him.
		play.standAt(504.0f, "floor");
		play.engine.handleKeyPressed(KeyCode::W);
		play.frames(3);
		play.engine.handleKeyReleased(KeyCode::W);
		REQUIRE(play.builder().footing.climbing);
		play.tyreAt(600.0f, "floor", -150.0f);
		play.frames(60);
		play.frames(155); // he tumbles first, the planks standing still
		CHECK(play.variable("lives") == 2);
	}
}

TEST_CASE("a tyre going down a ladder passes the planks on the way and rolls on only at the foot", "[scaffold]")
{
	Scaffold play;
	play.start();
	play.standAt(100.0f, "floor");

	Object& tyre = play.tyreAt(520.0f - 12.0f, "first", 60.0f);
	play.game.setVariable(tyre.name, "luck", 0.0f);
	play.frames(20);
	CHECK(tyre.footing.climbing);
	CHECK(tyre.lookName() == "down");
	CHECK(tyre.velocity.x == 0.0f);

	for (int frame = 0; frame < 120 && tyre.velocity.x == 0.0f; ++frame) { play.frames(1); }
	CHECK_FALSE(tyre.footing.climbing);
	CHECK(tyre.velocity.x < 0.0f);
	CHECK(tyre.position.y + tyre.size.y == Approx(play.top("floor", tyre.position.x + tyre.size.x / 2.0f)).margin(1.0f));
}
