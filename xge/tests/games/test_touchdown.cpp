// test_touchdown.cpp
// XML Game Engine
// author: beefviper
// date: Sept 30, 2026
//
// Catch2 tests for games/descriptions/touchdown.xml, played frame by frame by a real
// xge::Game with no window: a pod, terrain and pads drawn from lines, and
// collisions of type pixel between them; the planet's pull, turning and the
// engine and its fuel; a landing told from a wreck by speed and lean, each
// pad worth its own points; pod after pod until the fuel is gone.
//
// Window::init() normally measures each object's size once a backend exists;
// a Game built on its own has {0, 0}, so measure() gives every shape the size
// its sprite implies, which is what the backends would measure too (a sprite of
// lines measures as the picture it was drawn as).

#include "play/executor.h"
#include "game/game.h"
#include "load/xml.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <algorithm>
#include <functional>
#include <string>

using namespace xge;
using Catch::Matchers::WithinAbs;

namespace
{
	void measure(Game& game)
	{
		for (auto& object : game.getCurrentObjects())
		{
			object.size = measureShapeSize(object.drawn.picture);
		}
	}

	// A game in the "playing" state, ready to be stepped a frame at a time.
	struct Site
	{
		Game game{ "descriptions/touchdown.xml" };
		CommandExecutor executor{ game };

		Site()
		{
			measure(game);
			game.setCurrentState("playing");
		}

		Object& pod() { return game.object("pod"); }
		float fuel() { return pod().variable.at("fuel"); }
		float score() { return game.object("status").variable.at("score"); }
		bool wrecked() { return !pod().isVisible; }
		std::string state() { return game.getCurrentState().name; }

		void key(const char* action, bool down)
		{
			executor.executeInput(Command{ CmdTriggerAction{ "pod", action } }, down);
		}

		void frames(int count)
		{
			for (int i = 0; i < count; ++i) { game.updateObjects(xge::kSixtieth); }
		}

		// Over the middle of a pad, upright, coming down at `fall`, with the
		// planet's pull switched off so that nothing but the test moves it.
		void over(const char* pad, float y, float fall)
		{
			const Object& at = game.object(pad);
			pod().position = { at.position.x + at.size.x / 2 - pod().size.x / 2, y };
			pod().velocity = { 0, fall };
			pod().acceleration = {};
		}

		// Frames until it is down, one way or the other, or `count` have gone.
		void untilDown(int count)
		{
			for (int i = 0; i < count && state() == "playing" && !wrecked(); ++i) { game.updateObjects(xge::kSixtieth); }
		}
	};
}

TEST_CASE("touchdown.xml loads with a pod, terrain and three pads, all drawn from lines", "[touchdown]")
{
	Site site;

	for (const char* name : { "terrain", "pad2", "pad3", "pad5", "pod" })
	{
		const Object& object = site.game.object(name);
		CHECK(object.drawn.picture->kind == ShapeKind::Line);
		CHECK(object.kind->collisionData.type == CollisionType::Pixel);
		REQUIRE(object.drawn.bitmap);
	}
	for (const char* name : { "terrain", "pad2", "pad3", "pad5" })
	{
		CHECK(site.game.object(name).objClass == "ground");
	}

	// The narrower the pad, the more it is worth.
	CHECK(site.game.object("pad5").size.x < site.game.object("pad3").size.x);
	CHECK(site.game.object("pad3").size.x < site.game.object("pad2").size.x);

	CHECK(site.pod().turning.hasHeading);
	CHECK(site.pod().heading == 0.0f);
	CHECK(site.pod().acceleration.y > 0.0f);
	CHECK(site.fuel() == 1000.0f);
	CHECK(site.score() == 0.0f);
}

TEST_CASE("touchdown.xml loads under every XML backend, checked against the schema", "[touchdown]")
{
	for (const XmlBackend backend : { XmlBackend::Xerces, XmlBackend::TinyXml2, XmlBackend::PugiXml, XmlBackend::RapidXml })
	{
		Game game{ readGame("descriptions/touchdown.xml", backend) };
		const Object& pod = game.object("pod");

		CHECK(pod.kind->collisionData.type == CollisionType::Pixel);
		CHECK(pod.turning.hasHeading);

		// Two rules are landings, kept for slow touches: soft and hard, each a condition on its speed.
		const std::function<bool(const Condition&)> onSpeed = [&](const Condition& condition)
		{
			return condition.variableName == "speed" || std::any_of(condition.parts.begin(), condition.parts.end(), onSpeed);
		};
		int slow = 0;
		for (const auto& rule : pod.kind->collisionData.others)
		{
			if (rule.check && onSpeed(*rule.check)) { ++slow; }
		}
		CHECK(slow == 2);
	}
}

TEST_CASE("left alone, the pod speeds up as it falls", "[touchdown]")
{
	Site site;
	const float startY = site.pod().position.y;
	const float drift = site.pod().velocity.x;

	site.frames(60);

	CHECK_THAT(site.pod().velocity.y, WithinAbs(36.0f, 0.06f)); // 36 a second each second
	CHECK(site.pod().position.y > startY + 15.0f);
	CHECK(site.pod().velocity.x == drift); // nothing pulls it sideways
	CHECK(drift >= 30.0f);
	CHECK(drift <= 72.0f);
}

TEST_CASE("the engine pushes the way the pod points and burns 60 units of fuel a second; turning is free", "[touchdown]")
{
	Site site;
	site.pod().velocity = {};
	site.pod().acceleration = {};

	site.key("thrust", true);
	site.frames(10);
	site.key("thrust", false);
	CHECK(site.fuel() == Catch::Approx(990.0f));
	CHECK_THAT(site.pod().velocity.y, WithinAbs(-18.0f, 6e-3f)); // upright: straight up
	CHECK_THAT(site.pod().velocity.x, WithinAbs(0.0f, 1e-4f));

	site.key("right", true);
	site.frames(30);
	site.key("right", false);
	CHECK(site.pod().heading == Catch::Approx(90.0f));
	CHECK(site.fuel() == Catch::Approx(990.0f));

	site.key("thrust", true);
	site.frames(10);
	site.key("thrust", false);
	CHECK_THAT(site.pod().velocity.x, WithinAbs(18.0f, 6e-3f)); // on its side: sideways
	CHECK(site.fuel() == Catch::Approx(980.0f));
}

TEST_CASE("with no fuel the engine does nothing and the planet keeps pulling", "[touchdown]")
{
	Site site;
	site.pod().variable.at("fuel") = 0.0f;
	site.pod().velocity = {};

	site.key("thrust", true);
	site.frames(20);

	CHECK_THAT(site.pod().velocity.y, WithinAbs(12.0f, 6e-3f));
	CHECK(site.fuel() == 0.0f);
}

TEST_CASE("the fuel and score shown follow the pod's", "[touchdown]")
{
	Site site;

	site.key("thrust", true);
	site.frames(25);

	CHECK(site.game.object("fuel").drawn.picture->text == "FUEL 975");
	CHECK(site.game.object("score").drawn.picture->text == "SCORE 0");
}

TEST_CASE("it cannot leave the sides or top of the screen", "[touchdown]")
{
	Site site;

	site.pod().position = { 2, 100 };
	site.pod().velocity = { -300, 0 };
	site.frames(3);
	CHECK(site.pod().position.x >= 0.0f);

	site.pod().position = { 800 - site.pod().size.x - 2, 100 };
	site.pod().velocity = { 300, 0 };
	site.frames(3);
	CHECK(site.pod().position.x + site.pod().size.x <= 800.0f);

	site.pod().position = { 300, 2 };
	site.pod().velocity = { 0, -300 };
	site.frames(3);
	CHECK(site.pod().position.y >= 0.0f);
}

TEST_CASE("coming down slowly and upright onto a pad is a landing worth that pad's points", "[touchdown]")
{
	struct Pad { const char* name; float worth; };
	for (const Pad pad : { Pad{ "pad2", 100 }, Pad{ "pad3", 150 }, Pad{ "pad5", 250 } })
	{
		DYNAMIC_SECTION(pad.name)
		{
			Site site;
			site.over(pad.name, site.game.object(pad.name).position.y - 80, 48.0f);

			site.untilDown(400);

			REQUIRE(site.state() == "landed");
			CHECK_FALSE(site.wrecked());
			CHECK(site.score() == pad.worth);
			CHECK(site.pod().velocity.y == 0.0f);
			CHECK(site.game.isShown(site.game.object("landed.message")));
			CHECK(site.game.object("points").drawn.picture->text == std::to_string(static_cast<int>(pad.worth)) + " POINTS");

			// It stays where it touched down, drawn still under the message.
			const Vector2f where = site.pod().position;
			site.frames(60);
			CHECK(site.pod().position == where);
			CHECK(site.game.isStill(site.pod()));
		}
	}
}

TEST_CASE("after a landing the next pod comes down from the top, with the fuel and score kept", "[touchdown]")
{
	Site site;
	site.over("pad2", 470, 48.0f);
	site.key("thrust", true);
	site.frames(5);
	site.key("thrust", false);
	site.untilDown(400);
	REQUIRE(site.state() == "landed");
	const float fuel = site.fuel();

	site.frames(160); // the message is shown for 2.5 seconds

	CHECK(site.state() == "playing");
	CHECK(site.pod().position.y < 45.0f);
	CHECK(site.pod().heading == 0.0f);
	CHECK(site.pod().acceleration.y > 0.0f);
	CHECK(site.score() == 100.0f);
	CHECK(site.fuel() == fuel);
	CHECK(fuel < 1000.0f);

	// Down again, it scores again.
	site.over("pad3", 420, 48.0f);
	site.untilDown(400);
	CHECK(site.state() == "landed");
	CHECK(site.score() == 250.0f);
}

TEST_CASE("a pod leaning too far is wrecked on the pad, however slowly", "[touchdown]")
{
	Site site;
	site.over("pad2", 470, 48.0f);
	site.pod().heading = 30.0f;
	site.pod().showHeading();

	site.untilDown(400);

	CHECK(site.wrecked());
	CHECK(site.state() == "playing");
	CHECK(site.score() == 0.0f);
}

TEST_CASE("a little lean is still a landing", "[touchdown]")
{
	Site site;
	site.over("pad2", 470, 48.0f);
	site.pod().heading = 354.0f;
	site.pod().showHeading();

	site.untilDown(400);

	CHECK(site.state() == "landed");
}

TEST_CASE("a little too fast but upright is a hard landing: half the points, some fuel", "[touchdown]")
{
	Site site;
	const float fuel = site.pod().variable.at("fuel");
	site.over("pad2", site.game.object("pad2").position.y - 40, 90.0f);

	site.untilDown(400);

	REQUIRE(site.state() == "landed");
	CHECK_FALSE(site.wrecked());
	CHECK(site.score() == 50.0f);
	CHECK(site.pod().variable.at("fuel") == fuel - 100.0f);
	CHECK(site.game.object("landed.message").lookName() == "hard");

	// The next soft landing shows the soft message again.
	Site soft;
	soft.over("pad2", soft.game.object("pad2").position.y - 80, 48.0f);
	soft.untilDown(400);
	REQUIRE(soft.state() == "landed");
	CHECK(soft.game.object("landed.message").lookName() == "soft");
}

TEST_CASE("falling onto the pad too fast is a wreck", "[touchdown]")
{
	Site site;
	site.over("pad2", 470, 120.0f);

	site.untilDown(400);

	CHECK(site.wrecked());
	CHECK(site.score() == 0.0f);
}

TEST_CASE("a wreck breaks the pod up, costs fuel, and the next one comes after the message", "[touchdown]")
{
	Site site;
	// Onto the peak to the left of the 5X pad.
	site.pod().position = { 85, 300 };
	site.pod().velocity = { 0, 18 };
	site.pod().acceleration = {};

	site.untilDown(800);
	REQUIRE(site.wrecked());
	site.frames(1);

	CHECK(site.fuel() == 800.0f);
	CHECK(site.game.isShown(site.game.object("wrecked")));
	for (int piece = 1; piece <= 4; ++piece)
	{
		CHECK(site.game.isShown(site.game.object("scrap." + std::to_string(piece) + ".1")));
	}
	const float pieceY = site.game.object("scrap.1.1").position.y;
	site.frames(20);
	CHECK(site.game.object("scrap.1.1").position.y != pieceY);

	site.frames(150);

	CHECK_FALSE(site.wrecked());
	CHECK(site.pod().position.y < 45.0f);
	CHECK_FALSE(site.game.isShown(site.game.object("wrecked")));
	CHECK(site.game.find("scrap.1.1") == nullptr); // taken away for the next pod
	CHECK(site.fuel() == 800.0f);
}

TEST_CASE("the boxes overlap long before the pixels do, and nothing is hit until they do", "[touchdown]")
{
	Site site;

	// Low over the 2X pad's valley, inside the box of the whole terrain, but
	// well above any line of it: flying along, not touching anything.
	site.pod().position = { 262, 450 };
	site.pod().velocity = { 60, 0 };
	site.pod().acceleration = {};
	REQUIRE(site.pod().position.y + site.pod().size.y > site.game.object("terrain").position.y);

	site.frames(20);

	CHECK_FALSE(site.wrecked());
	CHECK(site.pod().position.x == 282.0f);
	CHECK(site.state() == "playing");
}

TEST_CASE("a pilot who brakes with the engine brings it down from a drop, and has fuel left", "[touchdown]")
{
	Site site;
	site.over("pad2", 100, 0);
	site.pod().acceleration.y = 36.0f;

	bool thrusting = false;
	for (int frame = 0; frame < 1500 && site.state() == "playing" && !site.wrecked(); ++frame)
	{
		const bool want = site.pod().velocity.y > 48.0f;
		if (want != thrusting)
		{
			site.key("thrust", want);
			thrusting = want;
		}
		site.frames(1);
	}

	CHECK(site.state() == "landed");
	CHECK(site.fuel() > 0.0f);
	CHECK(site.fuel() < 1000.0f);
}

TEST_CASE("the last pod down with no fuel ends the game, and Space starts it over", "[touchdown]")
{
	Site site;
	site.game.addTo({ "pod", "fuel" }, -850.0f);
	site.pod().position = { 85, 300 };
	site.pod().velocity = { 0, 18 };

	site.untilDown(800);
	REQUIRE(site.wrecked());
	site.frames(170);

	REQUIRE(site.state() == "over");
	CHECK(site.fuel() == 0.0f);
	CHECK(site.game.isShown(site.game.object("over.message")));

	site.game.resetAll();
	CHECK(site.state() == "title");
	CHECK(site.fuel() == 1000.0f);
	CHECK(site.score() == 0.0f);
	CHECK(site.pod().isVisible);
	CHECK(site.pod().heading == 0.0f);
}

TEST_CASE("the pause screen holds the pod where it is", "[touchdown]")
{
	Site site;
	site.frames(10);
	const Vector2f where = site.pod().position;

	site.game.pushState("paused");
	site.frames(50);

	CHECK(site.pod().position == where);
	CHECK(site.game.isStill(site.pod()));
	CHECK(site.game.isStill(site.game.object("terrain")));
	CHECK(site.game.isShown(site.game.object("paused")));
	CHECK_FALSE(site.game.isStill(site.game.object("title")));

	site.game.popState();
	site.frames(10);
	CHECK(site.pod().position.y > where.y);
}
