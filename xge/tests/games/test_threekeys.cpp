// test_threekeys.cpp
// XML Game Engine
// author: beefviper
// date: Nov 29, 2026
//
// Catch2 tests for games/descriptions/threekeys.xml, played through a real
// xge::Engine with no window and the keys a player would press: <carry />
// (picking a thing up by walking into it, taking it along, one at a time,
// from another carrier), <drop /> (and not picking it up again until walked
// off), a key opening its tower's door on its own way there, in through the
// door to the hall and out again, the sword felling a troll, a troll
// catching the hero, the five rooms (scenes) walked between with what is
// carried, and the star key carried home from the moon tower's crypt.
//
// Window::init() normally measures each object's size once a backend exists;
// the helper gives every shape the size its sprite implies instead.

#include "engine/engine.h"
#include "game/game.h"
#include "play/verbs.h"
#include "window/null.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <memory>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using Catch::Approx;

namespace
{
	// Out of play, as <die /> leaves an object.
	void die(Object& object)
	{
		object.collisionsOn = false;
		object.isVisible = false;
	}

	struct ThreeKeys
	{
		Game game{ "descriptions/threekeys.xml" };
		Engine engine{ game, std::make_unique<NullWindow>() };

		ThreeKeys()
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

		void hold(KeyCode key, int count)
		{
			engine.handleKeyPressed(key);
			frames(count);
			engine.handleKeyReleased(key);
		}

		// Into the first room, with the trolls gone unless a test wants
		// them, and the magpie gone unless a test wants it.
		void start(bool withTrolls = false, bool withMagpie = false)
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			if (!withTrolls)
			{
				die(object("lump"));
				die(object("gruff"));
				die(object("moss"));
			}
			if (!withMagpie) { die(object("magpie")); }
		}

		Object& object(const std::string& name) { return game.object(name); }
		Object& hero() { return object("hero"); }
		bool carrying(const std::string& name) { return game.carrying(hero()) == object(name).name; }

		std::string room() { return game.currentScene("playing"); }
		void enter(const std::string& room) { game.enterScene("playing." + room); }

		// Puts the hero (and anything) somewhere, standing still.
		void put(const std::string& name, float x, float y)
		{
			object(name).position = { x, y };
		}

		std::string state() { return game.getCurrentState().name; }
	};
}

TEST_CASE("the hero picks up what the hero walks into and takes it along, held where it was", "[threekeys][carry]")
{
	ThreeKeys play;
	play.start();
	play.put("hero", 80, 380);
	play.put("sword", 100, 380);

	play.hold(KeyCode::D, 10);
	REQUIRE(play.carrying("sword"));
	const Vector2f held = play.object("sword").position - play.hero().position;
	CHECK(held.x > 0.0f);

	// Up and to the right: the sword goes too, the same distance from the hero.
	play.hold(KeyCode::W, 30);
	play.hold(KeyCode::D, 30);
	CHECK(play.hero().position.y == Approx(290.0f));
	CHECK(play.object("sword").position.x == Approx(play.hero().position.x + held.x));
	CHECK(play.object("sword").position.y == Approx(play.hero().position.y + held.y));
}

TEST_CASE("one thing at a time: picking up another puts the first down where it is", "[threekeys][carry]")
{
	ThreeKeys play;
	play.start();
	play.put("hero", 80, 380);
	play.put("sword", 100, 380);
	play.hold(KeyCode::Right, 5);
	REQUIRE(play.carrying("sword"));

	// Into the meadow with it, onto the sun key.
	play.enter("meadow");
	play.put("hero", 300, 300);
	play.put("sunkey", 300, 220);
	play.hold(KeyCode::Up, 40);
	CHECK(play.carrying("sunkey"));
	const Vector2f swordLeft = play.object("sword").position;
	CHECK(play.object("sword").ownerScene == "playing.meadow");

	play.hold(KeyCode::Down, 20);
	CHECK(play.object("sword").position == swordLeft);
	CHECK(play.object("sunkey").position.y > 220.0f);
}

TEST_CASE("Space puts it down, and it is not picked up again until the hero has walked off it", "[threekeys][carry]")
{
	ThreeKeys play;
	play.start();
	play.put("hero", 120, 380);
	play.put("sword", 105, 382);

	play.hold(KeyCode::Left, 2);
	REQUIRE(play.carrying("sword"));

	play.tap(KeyCode::Space);
	play.frames(1);
	CHECK(play.game.carrying(play.hero()).empty());
	const Vector2f swordAt = play.object("sword").position;

	// Still on it: walking does not pick it up.
	play.hold(KeyCode::Left, 3);
	CHECK(play.game.carrying(play.hero()).empty());
	CHECK(play.object("sword").position == swordAt);

	// Off it, and back onto it: picked up.
	play.hold(KeyCode::Left, 20);
	play.hold(KeyCode::Right, 25);
	CHECK(play.carrying("sword"));
}

TEST_CASE("what is carried is still carried after a pause", "[threekeys][carry]")
{
	ThreeKeys play;
	play.start();
	play.put("hero", 80, 380);
	play.put("sword", 100, 380);
	play.hold(KeyCode::D, 10);
	REQUIRE(play.carrying("sword"));

	play.tap(KeyCode::Pause);
	play.frames(5);
	REQUIRE(play.state() == "paused");
	play.tap(KeyCode::Pause);
	play.frames(1);
	REQUIRE(play.state() == "playing");
	CHECK(play.carrying("sword"));
}

TEST_CASE("the door stops the hero, and opens for its own key the hero carries", "[threekeys][carry]")
{
	ThreeKeys play;
	play.start();
	Object& door = play.object("sundoor");
	const float doorBottom = door.position.y + door.size.y;

	// No key: stopped at the door.
	play.put("hero", 315, 300);
	play.hold(KeyCode::Up, 60);
	CHECK(play.hero().position.y == Approx(doorBottom).margin(0.01));
	CHECK(play.game.isShown(door));

	// The moon key does nothing to it.
	play.put("moonkey", 312, 270);
	play.object("moonkey").ownerScene = xge::Name::of("playing.suntower");
	play.put("hero", 315, 290);
	play.hold(KeyCode::Up, 30);
	CHECK(play.game.isShown(door));
	play.tap(KeyCode::Space);
	play.object("moonkey").ownerScene = xge::Name::of("playing.marsh");
	play.put("moonkey", 140, 330);

	// The sun key held ahead of the hero reaches the door first, which opens.
	play.enter("meadow");
	play.put("hero", 300, 300);
	play.put("sunkey", 297, 280);
	play.hold(KeyCode::Up, 5);
	REQUIRE(play.carrying("sunkey"));
	play.enter("suntower");
	play.put("hero", 315, 300);
	play.hold(KeyCode::Up, 40);
	CHECK_FALSE(play.game.isShown(door));
	CHECK(play.hero().position.y < doorBottom);
}

TEST_CASE("through the tower's arch into its hall, and out at the bottom of the hall", "[threekeys][scenes]")
{
	ThreeKeys play;
	play.start();
	die(play.object("sundoor"));

	play.put("hero", 315, 260);
	play.hold(KeyCode::Up, 45);
	REQUIRE(play.room() == "playing.hall");
	CHECK(play.hero().position.y > 380.0f);
	CHECK(play.game.isAway(play.object("moonkey"))); // out in the marsh

	play.hold(KeyCode::Down, 40);
	REQUIRE(play.room() == "playing.suntower");
	CHECK(play.hero().position.y > 200.0f);
	CHECK(play.hero().position.y < 300.0f);
}

TEST_CASE("a troll chases the hero and catches the hero; the sword fells it", "[threekeys][carry]")
{
	{
		ThreeKeys play;
		play.start(true);
		play.enter("meadow");
		play.put("hero", 300, 200);
		play.put("lump", 350, 200);
		play.frames(120);
		CHECK(play.state() == "over");
		CHECK(play.game.object("over.message").lookName() == "lost");
	}
	{
		// The sword lying between them: the troll runs into it.
		ThreeKeys play;
		play.start(true);
		play.enter("meadow");
		play.object("sword").ownerScene = xge::Name::of("playing.meadow");
		play.put("hero", 300, 200);
		play.put("sword", 330, 215);
		play.put("lump", 380, 200);
		play.frames(120);
		CHECK_FALSE(play.object("lump").isVisible);
		CHECK(play.state() == "playing");
	}
}

TEST_CASE("a troll sleeps until the hero comes near, then wakes once, with a grunt, and chases the hero", "[threekeys][conditions]")
{
	ThreeKeys play;
	play.start(true);
	play.enter("meadow");
	Object& troll = play.object("lump");
	play.put("hero", 100, 300);
	play.put("lump", 400, 300); // 300 apart
	play.frames(60);
	CHECK(troll.lookName() == "asleep");
	CHECK(troll.position.x == Approx(400.0f));

	// Within 160: awake (with a grunt), and after the hero.
	play.put("hero", 260, 300);
	play.frames(1);
	CHECK(troll.lookName() == "awake");
	CHECK(troll.variable.at("awake") == 1.0f);
	play.frames(30);
	CHECK(troll.position.x < 400.0f);
	CHECK(troll.variable.at("awake") == 1.0f); // woken once

	// Gruff is still asleep in its crypt.
	CHECK(play.object("gruff").lookName() == "asleep");

	// A new game: asleep again.
	play.game.resetAll();
	CHECK(troll.lookName() == "asleep");
	CHECK(troll.variable.at("awake") == 0.0f);
}

TEST_CASE("walking through a side enters the next room, and the one left waits", "[threekeys][scenes]")
{
	ThreeKeys play;
	play.start(true);
	REQUIRE(play.room() == "playing.suntower");
	CHECK(play.game.isAway(play.object("lump")));
	CHECK_FALSE(play.game.isShown(play.object("lump")));
	CHECK(play.game.isShown(play.object("sword")));
	const Vector2f trollAt = play.object("lump").position;

	// East, through the sun tower room's unseen side: in at the west of the meadow.
	play.put("hero", 560, 300);
	play.hold(KeyCode::Right, 40);
	CHECK(play.room() == "playing.meadow");
	CHECK(play.hero().position.x < 100.0f);
	CHECK(play.game.isShown(play.object("lump")));
	CHECK(play.game.isAway(play.object("sword")));
	CHECK(play.object("lump").position == trollAt); // asleep, the troll is far off

	// It wakes when the hero is near.
	play.put("lump", play.hero().position.x + 120, play.hero().position.y);
	play.frames(1);
	const Vector2f trollWoke = play.object("lump").position;

	// And straight back, before the troll gets far.
	play.hold(KeyCode::Left, 30);
	CHECK(play.room() == "playing.suntower");
	CHECK(play.hero().position.x > 500.0f);
	const Vector2f trollLeft = play.object("lump").position;
	CHECK(trollLeft != trollWoke);
	play.frames(60);
	CHECK(play.object("lump").position == trollLeft);

	// On east twice: the moon tower, whose east side is a wall.
	play.enter("meadow");
	play.put("hero", 560, 400);
	play.hold(KeyCode::Right, 40);
	CHECK(play.room() == "playing.moontower");
	play.hold(KeyCode::Right, 250);
	CHECK(play.room() == "playing.moontower");
}

TEST_CASE("south of the meadow the marsh holds the moon key; east of it the ford, Moss's, and north of that the moon tower", "[threekeys][scenes]")
{
	ThreeKeys play;
	play.start(true);
	play.enter("meadow");
	die(play.object("lump"));
	// Down through the gap in the meadow's bottom wall.
	play.put("hero", 315, 420);
	play.hold(KeyCode::Down, 40);
	REQUIRE(play.room() == "playing.marsh");
	CHECK(play.hero().position.y < 200.0f);
	CHECK(play.game.isShown(play.object("moonkey")));
	// And back up through the marsh's top.
	play.hold(KeyCode::Up, 60);
	REQUIRE(play.room() == "playing.meadow");
	CHECK(play.hero().position.y > 300.0f);

	// East out of the marsh: the ford, Moss asleep until the hero comes near.
	play.enter("marsh");
	play.put("hero", 560, 300);
	play.hold(KeyCode::Right, 40);
	REQUIRE(play.room() == "playing.ford");
	CHECK(play.object("moss").lookName() == "asleep");
	// Near him, in the reeds, the hero is not heard; out of them, he is.
	play.put("hero", 300, 330);
	play.frames(10);
	CHECK(play.object("moss").lookName() == "asleep");
	play.put("hero", 150, 240);
	play.frames(2);
	CHECK(play.object("moss").lookName() == "awake");
	die(play.object("moss"));
	// North out of the ford: below the moon tower.
	play.put("hero", 315, 60);
	play.hold(KeyCode::Up, 30);
	REQUIRE(play.room() == "playing.moontower");
	CHECK(play.hero().position.y > 360.0f);
	play.hold(KeyCode::Down, 40);
	CHECK(play.room() == "playing.ford");
}

TEST_CASE("the magpie makes off with what the hero carries, flies away from the hero, and lets it fall", "[threekeys][carry][thief]")
{
	ThreeKeys play;
	play.start(false, true);
	play.enter("meadow");
	Object& magpie = play.object("magpie");
	play.put("hero", 300, 300);
	play.put("sunkey", 297, 280);
	play.hold(KeyCode::Up, 5);
	REQUIRE(play.carrying("sunkey"));

	// The magpie flies into the key: it takes it, meets the hero, and
	// turns back the way it came with the key.
	magpie.position = play.object("sunkey").position + Vector2f{ -30.0f, 0.0f };
	magpie.velocity = { 110.0f, 0.0f };
	play.frames(10);
	CHECK(play.game.carrying(play.hero()).empty());
	CHECK(play.game.carrying(magpie) == play.object("sunkey").name);
	CHECK(magpie.velocity.x < 0.0f);
	const Vector2f keyAt = play.object("sunkey").position;
	play.frames(20);
	CHECK(play.object("sunkey").position.x < keyAt.x - 20.0f);

	// Within five seconds it lets go, wherever it is.
	for (int i = 0; i < 300 && !play.game.carrying(magpie).empty(); ++i) { play.frames(1); }
	CHECK(play.game.carrying(magpie).empty());
}

TEST_CASE("the star key carried from the crypt into the sun tower's hall wins, and a new game starts with nothing carried", "[threekeys][carry][scenes]")
{
	ThreeKeys play;
	play.start();
	die(play.object("sundoor"));
	die(play.object("moondoor"));

	// Picked up in the crypt and carried out through the bottom.
	play.enter("crypt");
	play.put("hero", 315, 400);
	play.put("starkey", 292, 400);
	play.hold(KeyCode::Left, 3);
	REQUIRE(play.carrying("starkey"));
	play.hold(KeyCode::Down, 40);
	REQUIRE(play.room() == "playing.moontower");
	CHECK(play.carrying("starkey"));
	CHECK(play.object("starkey").ownerScene == "playing.moontower");

	// West, west, and up through the sun tower's arch.
	play.hold(KeyCode::Left, 120);
	REQUIRE(play.room() == "playing.meadow");
	play.hold(KeyCode::Left, 220);
	REQUIRE(play.room() == "playing.suntower");
	REQUIRE(play.carrying("starkey"));
	play.put("hero", 318, 230);
	play.hold(KeyCode::Up, 60);
	CHECK(play.state() == "over");
	CHECK(play.game.object("over.message").lookName() == "won");
	CHECK(play.game.isStill(play.hero()));

	play.tap(KeyCode::Space);
	CHECK(play.state() == "title");
	CHECK(play.game.carrying(play.hero()).empty());
	CHECK(play.room() == "playing.suntower");
	CHECK(play.object("starkey").position == play.game.startOf(play.object("starkey")).position);
	CHECK(play.object("starkey").ownerScene == "playing.crypt");
}

TEST_CASE("paused, the room is drawn still underneath and nothing in it moves", "[threekeys][scenes]")
{
	ThreeKeys play;
	play.start();
	play.enter("crypt");
	play.tap(KeyCode::Pause);
	REQUIRE(play.state() == "paused");
	CHECK(play.game.isStill(play.hero()));
	CHECK(play.game.isStill(play.object("starkey")));
	CHECK_FALSE(play.game.isStill(play.object("sword")));
	CHECK_FALSE(play.game.isShown(play.hero()));
}

TEST_CASE("a carrier out of play puts down what it carried", "[threekeys][carry]")
{
	ThreeKeys play;
	play.start();
	play.put("hero", 80, 380);
	play.put("sword", 100, 380);
	play.hold(KeyCode::D, 10);
	REQUIRE(play.carrying("sword"));

	die(play.hero());
	play.frames(1);
	CHECK(play.game.carrying(play.hero()).empty());
}
