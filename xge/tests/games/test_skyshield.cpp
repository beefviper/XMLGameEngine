// test_skyshield.cpp
// XML Game Engine
// author: beefviper
// date: Oct 7, 2026
//
// Catch2 tests for games/descriptions/skyshield.xml, played through a real
// xge::Engine with no window and the keys a player would press: the meteors
// making for the hamlets (<chase>), the tower aimed at the sight (<aim>), a
// flare opening at the sight (<spawn>) and the shield taking the
// meteors that fly into it, a hamlet lost, the waves (the scenes of the
// playing state, each with its own share of one pool of meteors), the
// pause drawing the game still, and the end.
//
// Window::init() normally measures each object's size once a backend exists;
// the helper gives every shape the size its sprite implies instead.

#include "played.h"
#include "engine/engine.h"
#include "game/game.h"
#include "picture/bitmap.h"
#include "picture/color.h"
#include "window/null.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <cmath>
#include <memory>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using Catch::Approx;

namespace
{
	Vector2f middleOf(const Object& object)
	{
		return object.position + object.size * 0.5f;
	}

	struct SkyShield
	{
		Game game{ "descriptions/skyshield.xml" };
		Engine engine{ game, std::make_unique<NullWindow>() };

		SkyShield()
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

		void start()
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			REQUIRE(wave() == "playing.wave1");
		}

		std::string state() { return game.getCurrentState().name; }
		std::string wave() { return game.currentScene("playing"); }
		// A meteor of a wave by its number, one to eight's pool: four of the salvo, two more, two most.
		static std::string meteorName(const std::string& scene, int number)
		{
			const std::string part = number <= 4 ? "salvo." + std::to_string(number)
				: number <= 6 ? "more." + std::to_string(number - 4) : "most." + std::to_string(number - 6);
			return "playing." + scene + "." + part;
		}
		Object& meteor(const std::string& scene, int number) { return game.object(meteorName(scene, number)); }
		Object& sight() { return game.object("sight"); }
		float status(const char* name) { return game.object("status").variable.at(name); }

		// Puts every meteor of the wave (a scene: wave1, wave2, wave3) far up
		// out of the way.
		void holdMissiles(const std::string& scene)
		{
			for (auto& object : game.getCurrentObjects())
			{
				if (object.inGroup("playing." + scene + ".meteors"))
				{
					object.position = { 300.0f, -100000.0f };
					object.velocity = { 0.0f, 0.0f };
					if (auto* clocks = game.clocksOf(object)) { clocks->clear(); }
				}
			}
		}

		// Out and not left behind in a wave gone by, of a group by its full
		// name (playing.hamlets).
		int inPlay(const std::string& group)
		{
			int n = 0;
			for (const auto& object : game.getCurrentObjects())
			{
				if (object.inGroup(group) && object.isVisible && !game.isAway(object)) { ++n; }
			}
			return n;
		}
	};
}

TEST_CASE("skyshield.xml loads, and the meteors make for the hamlets", "[skyshield]")
{
	SkyShield play;
	CHECK(play.state() == "title");
	play.start();
	CHECK(play.inPlay("playing.hamlets") == 6);
	CHECK(play.inPlay("playing.wave1.meteors") == 4);

	play.frames(30);
	for (const auto& object : play.game.getCurrentObjects())
	{
		if (!object.inGroup("playing.wave1.meteors") || !play.game.isShown(object)) { continue; }
		INFO(object.name);
		CHECK(object.position.y < 30.0f * 0.8f);
		CHECK(object.velocity.y > 0.0f);
		CHECK(std::hypot(object.velocity.x, object.velocity.y) == Approx(48.0f));
	}
}

TEST_CASE("a flare flies to the sight and shields there", "[skyshield]")
{
	SkyShield play;
	play.start();
	play.holdMissiles("wave1");

	// Up and to the left.
	play.engine.handleKeyPressed(KeyCode::A);
	play.frames(20);
	play.engine.handleKeyReleased(KeyCode::A);
	play.frames(5);
	const Vector2f aimedAt = middleOf(play.sight());
	CHECK(aimedAt.x < 240.0f);

	play.tap(KeyCode::Space);
	play.frames(1);
	REQUIRE(play.inPlay("playing.flare") == 1);
	const Object& flare = play.game.object("flare.1");
	CHECK(flare.velocity.x < 0.0f);
	CHECK(flare.velocity.y < 0.0f);
	CHECK(std::hypot(flare.velocity.x, flare.velocity.y) == Approx(420.0f));

	play.frames(60);
	CHECK(play.inPlay("playing.flare") == 0);
	REQUIRE(play.inPlay("playing.shield") == 1);
	const Vector2f shield = middleOf(play.game.object("shield.1"));
	// It goes off where the flare first touches the sight.
	CHECK(shield.x == Approx(aimedAt.x).margin(12.0f));
	CHECK(shield.y == Approx(aimedAt.y).margin(12.0f));

	// And it is gone again a moment later.
	play.frames(45);
	CHECK(play.inPlay("playing.shield") == 0);
}

TEST_CASE("a meteor that flies into a shield scores and starts again above the sky", "[skyshield]")
{
	SkyShield play;
	play.start();
	play.holdMissiles("wave1");

	play.tap(KeyCode::Space);
	play.frames(40);
	REQUIRE(play.inPlay("playing.shield") == 1);
	const Object& shield = play.game.object("shield.1");

	Object& meteor = play.meteor("wave1", 1);
	meteor.position = { middleOf(shield).x - 2.0f, shield.position.y - 30.0f };
	meteor.velocity = { 0.0f, 120.0f };
	play.frames(15);
	CHECK(play.status("score") == 25);
	CHECK(play.status("spent") == 1);
	CHECK(meteor.position.y < 0.0f);
}

TEST_CASE("a meteor that reaches a hamlet destroys it, and losing them all is the end", "[skyshield]")
{
	SkyShield play;
	play.start();
	play.holdMissiles("wave1");

	Object& hamlet = play.game.object("hamlets.1.1");
	Object& meteor = play.meteor("wave1", 1);
	meteor.position = { middleOf(hamlet).x, hamlet.position.y - 20.0f };
	meteor.velocity = { 0.0f, 120.0f };
	play.frames(15);
	CHECK_FALSE(hamlet.isVisible);
	CHECK(play.inPlay("playing.hamlets") == 5);
	CHECK(play.status("spent") == 1);
	CHECK(play.status("score") == 0);

	for (auto& object : play.game.getCurrentObjects())
	{
		if (object.groupName == "playing.hamlets") { object.isVisible = false; }
	}
	play.frames(2);
	CHECK(play.state() == "over");
	CHECK(play.game.object("over.message").lookName() == "lost");

	play.tap(KeyCode::Space);
	CHECK(play.state() == "title");
	CHECK(play.inPlay("playing.hamlets") == 6);
}

TEST_CASE("each wave ends when enough meteors are done with, and the third wins", "[skyshield]")
{
	SkyShield play;
	play.start();
	play.holdMissiles("wave1");

	play.game.object("status").variable.at("spent") = 12;
	play.frames(2);
	CHECK(play.state() == "playing");
	CHECK(play.wave() == "playing.wave2");
	CHECK(play.status("spent") == 0);
	CHECK(play.inPlay("playing.wave1.meteors") == 0);
	CHECK(play.inPlay("playing.wave2.meteors") == 6);

	play.holdMissiles("wave2");
	play.game.object("status").variable.at("spent") = 18;
	play.frames(2);
	CHECK(play.wave() == "playing.wave3");
	CHECK(play.inPlay("playing.wave3.meteors") == 8);

	play.holdMissiles("wave3");
	play.game.object("status").variable.at("spent") = 24;
	play.frames(2);
	CHECK(play.state() == "over");
	CHECK(play.game.object("over.message").lookName() == "won");
	CHECK(play.game.isStill(play.game.object("playing.tower")));

	play.tap(KeyCode::Space);
	CHECK(play.state() == "title");
	CHECK(play.wave() == "playing.wave1");
}

TEST_CASE("each wave's meteors fall at its own speed and in its own color, and the label counts the waves", "[skyshield]")
{
	SkyShield play;
	const struct { const char* scene; float speed; const char* color; } waves[] = {
		{ "wave1", 48.0f, "orange" },
		{ "wave2", 66.0f, "yellow" },
		{ "wave3", 84.0f, "white" },
	};
	for (const auto& wave : waves)
	{
		INFO(wave.scene);
		const Object& one = play.meteor(wave.scene, 1);
		CHECK(one.velocity.y == Approx(wave.speed));
		REQUIRE(one.drawn.bitmap);
		const Bitmap& picture = *one.drawn.bitmap;
		const Color expected = colorFromName(wave.color);
		bool found = false;
		for (int y = 0; y < picture.height && !found; ++y)
		{
			for (int x = 0; x < picture.width && !found; ++x)
			{
				if (!picture.solidAt(x, y)) { continue; }
				const std::size_t at = (static_cast<std::size_t>(y) * static_cast<std::size_t>(picture.width) + static_cast<std::size_t>(x)) * 4;
				found = picture.rgba[at] == expected.r && picture.rgba[at + 1] == expected.g && picture.rgba[at + 2] == expected.b;
			}
		}
		CHECK(found);
	}
	CHECK_FALSE(play.meteor("wave1", 5).isVisible); // the salvo only
	CHECK(play.meteor("wave2", 6).isVisible);
	CHECK_FALSE(play.meteor("wave2", 7).isVisible);
	CHECK(play.meteor("wave3", 8).isVisible);

	CHECK(play.status("wave") == 1.0f);
	play.start();
	play.holdMissiles("wave1");
	play.game.object("status").variable.at("spent") = 12;
	play.frames(2);
	CHECK(play.status("wave") == 2.0f);
}

TEST_CASE("a meteor is a streak that points the way it flies", "[skyshield]")
{
	SkyShield play;
	play.start();
	Object& meteor = play.meteor("wave1", 1);
	CHECK(meteor.heading == Approx(180.0f));

	// Above and to the left of the first hamlet, it turns toward it.
	const Object& first = play.game.object("hamlets.1.1");
	meteor.position = { middleOf(first).x - 200.0f, 100.0f };
	play.frames(20);
	CHECK(meteor.velocity.x > 0.0f);
	CHECK(meteor.heading < 180.0f);
	CHECK(meteor.heading > 90.0f);
}

TEST_CASE("a flare trails a line back to the tower while it flies", "[skyshield]")
{
	SkyShield play;
	play.start();
	play.holdMissiles("wave1");
	play.frames(1);
	CHECK_FALSE(play.game.object("trail1").isVisible);

	play.tap(KeyCode::Space);
	play.frames(5);
	const Object& flare = play.game.object("flare.1");
	REQUIRE(flare.isVisible);
	const Object& trail = play.game.object("trail1");
	CHECK(trail.isVisible);
	CHECK(trail.position.y <= middleOf(flare).y + 1.0f);
	CHECK(trail.position.y + trail.size.y >= middleOf(play.game.object("tower")).y - 1.0f);

	// Burst at the sight, the shot and its trail are gone.
	play.frames(60);
	CHECK(play.game.find("flare.1") == nullptr);
	CHECK_FALSE(play.game.object("trail1").isVisible);
}

TEST_CASE("a shield swells and shrinks, and goes after three quarters of a second", "[skyshield]")
{
	SkyShield play;
	play.start();
	play.holdMissiles("wave1");
	play.tap(KeyCode::Space);
	int frame = 0;
	for (; frame < 120 && !play.game.find("shield.1"); ++frame) { play.frames(1); }
	REQUIRE(play.game.find("shield.1"));
	CHECK(play.game.object("shield.1").animation.index == 0);
	play.frames(18);
	CHECK(play.game.object("shield.1").animation.index == 2); // full
	play.frames(30);
	CHECK(play.game.find("shield.1") == nullptr);
}

TEST_CASE("paused, the game is drawn still underneath and nothing falls", "[skyshield]")
{
	SkyShield play;
	play.start();
	play.frames(10);

	Object& meteor = play.meteor("wave1", 1);
	const float y = meteor.position.y;
	play.tap(KeyCode::Pause);
	REQUIRE(play.state() == "paused");
	play.frames(60);
	CHECK(meteor.position.y == Approx(y));
	CHECK(play.game.isStill(meteor));
	CHECK(play.game.isStill(play.sight()));
	CHECK_FALSE(play.game.isStill(play.meteor("wave2", 1)));

	play.tap(KeyCode::Pause);
	play.frames(1);
	CHECK(play.state() == "playing");
	CHECK(meteor.position.y > y);
}

TEST_CASE("when its hamlet is gone a meteor turns for another", "[skyshield]")
{
	SkyShield play;
	play.start();
	const auto chasing = played::clocksOf(play.game, play.meteor("wave1", 2));
	play.holdMissiles("wave1");

	// One meteor above the first hamlet, heading for it.
	Object& meteor = play.meteor("wave1", 2);
	const Object& first = play.game.object("hamlets.1.1");
	played::clocksOf(play.game, meteor) = chasing;
	meteor.position = { middleOf(first).x - 2.0f, 100.0f };
	meteor.velocity = { 0.0f, 48.0f };
	play.frames(20);
	CHECK(meteor.velocity.x == Approx(0.0f).margin(3.0f));

	play.game.object("hamlets.1.1").isVisible = false;
	play.frames(20);
	CHECK(meteor.velocity.x > 0.1f);
}
