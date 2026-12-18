// test_wicket.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026
//
// Catch2 tests for games/descriptions/wicket.xml, the maze game of swinging
// gates: a gate's bar is a wall to a fox, the rabbit walks through it, and
// its touch swings the gate round.

#include "played.h"
#include "play/verbs.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <cmath>
#include <string>

using namespace xge;
using played::Played;
using Catch::Approx;

namespace
{
	constexpr float kTile = 32.0f;

	struct Wicket : Played
	{
		Wicket() : Played("descriptions/wicket.xml")
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			frames(1);
		}

		float status(const std::string& name) { return get("status").variable.at(name); }
		Object& rabbit() { return get("playing.rabbit"); }
		Object& fox(const std::string& name) { return get("playing.garden." + name + ".1"); }

		// The tile an object's middle is in.
		static int column(const Object& object) { return static_cast<int>(std::floor(middleOf(object).x / kTile)); }
		static int row(const Object& object) { return static_cast<int>(std::floor((middleOf(object).y - kTile) / kTile)); }

		// The gate's arm on that tile.
		Object& armAt(int c, int r)
		{
			Object* found = nullptr;
			for (Object& object : game.getCurrentObjects())
			{
				if (object.objClass == Name::of("arm") && column(object) == c && row(object) == r) { found = &object; break; }
			}
			INFO("no arm at " << c << ", " << r);
			REQUIRE(found != nullptr);
			return *found;
		}

		// Whether the arm there is part of the bar: showing it and touching.
		bool bar(int c, int r)
		{
			Object& arm = armAt(c, r);
			return arm.lookName() == "bar" && arm.collisionsOn;
		}

		void put(Object& object, int c, int r)
		{
			object.position = Vector2f{ static_cast<float>(c) * kTile + kTile / 2.0f, kTile + static_cast<float>(r) * kTile + kTile / 2.0f } - sizeOf(object) * 0.5f;
			object.velocity = {};
		}

		void foxesAway(const std::string& keep = "")
		{
			for (const char* name : { "tod", "vixen", "russet", "cub" })
			{
				if (name != keep) { fox(name).isVisible = false; }
			}
		}
	};
}

TEST_CASE("wicket: the rabbit at the bottom, four foxes in their earth, four gates each with its bar", "[wicket]")
{
	Wicket play;
	CHECK(Wicket::column(play.rabbit()) == 7);
	CHECK(Wicket::row(play.rabbit()) == 13);
	CHECK(play.count("foxes") == 4);
	CHECK(play.count("gates") == 16);
	// North-west upright, north-east across, south-west across, south-east upright.
	CHECK(play.bar(4, 3));
	CHECK(play.bar(4, 5));
	CHECK_FALSE(play.bar(3, 4));
	CHECK(play.bar(9, 4));
	CHECK_FALSE(play.bar(10, 3));
	CHECK(play.bar(3, 10));
	CHECK(play.bar(5, 10));
	CHECK_FALSE(play.bar(4, 9));
	CHECK(play.bar(10, 9));
	CHECK_FALSE(play.bar(9, 10));
}

TEST_CASE("wicket: the rabbit walks through a bar, and the gate swings round behind it", "[wicket]")
{
	Wicket play;
	play.foxesAway();
	play.put(play.rabbit(), 7, 10);
	play.tap(KeyCode::A);
	play.frames(70);
	CHECK(Wicket::column(play.rabbit()) <= 3);
	CHECK(Wicket::row(play.rabbit()) == 10);

	// The across pair is open, the upright pair the bar.
	CHECK_FALSE(play.bar(3, 10));
	CHECK_FALSE(play.bar(5, 10));
	CHECK(play.armAt(5, 10).lookName() == "open");
	CHECK(play.bar(4, 9));
	CHECK(play.bar(4, 11));
	// The other gates as they were.
	CHECK(play.bar(4, 3));
	CHECK(play.bar(9, 4));
	CHECK(play.bar(10, 9));
}

TEST_CASE("wicket: through a gate and round the corner, it swings twice and shuts the way behind", "[wicket]")
{
	Wicket play;
	play.foxesAway();
	// In from the east through the bar, then up out of the north arm.
	play.put(play.rabbit(), 7, 10);
	play.tap(KeyCode::A);
	play.frames(30);
	play.tap(KeyCode::W);
	play.frames(60);
	CHECK(Wicket::column(play.rabbit()) == 4);
	CHECK(Wicket::row(play.rabbit()) <= 8);
	CHECK(play.bar(3, 10));
	CHECK(play.bar(5, 10));
	CHECK_FALSE(play.bar(4, 9));
}

TEST_CASE("wicket: walking along open arms swings nothing", "[wicket]")
{
	Wicket play;
	play.foxesAway();
	// Along the top path through the north-west gate, whose across arms are open.
	play.put(play.rabbit(), 1, 4);
	play.tap(KeyCode::D);
	play.frames(110);
	CHECK(Wicket::column(play.rabbit()) >= 6);
	CHECK(play.bar(4, 3));
	CHECK(play.bar(4, 5));
	CHECK_FALSE(play.bar(3, 4));
}

TEST_CASE("wicket: a fox goes round a bar, never through it", "[wicket]")
{
	Wicket play;
	play.foxesAway("tod");
	Object& tod = play.fox("tod");
	// The rabbit west of the south-west gate, whose bar is across.
	play.put(play.rabbit(), 1, 10);
	bool caught = false;
	for (int i = 0; i < 15 * 60; ++i)
	{
		play.frames(1);
		if (play.state() != "playing") { caught = true; break; }
		REQUIRE_FALSE((Wicket::row(tod) == 10 && Wicket::column(tod) >= 3 && Wicket::column(tod) <= 5));
	}
	CHECK(caught);
	CHECK(play.state() == "caught");
}

TEST_CASE("wicket: clover and carrots score, and clearing the clover starts the next garden", "[wicket]")
{
	Wicket play;
	play.foxesAway();
	play.put(play.rabbit(), 1, 13);
	play.frames(2);
	CHECK(play.status("score") == Approx(100.0f));

	// Every clover but one gone; the rabbit takes the last.
	Object* last = nullptr;
	for (Object& object : play.game.getCurrentObjects())
	{
		if (object.objClass != Name::of("clover") || !object.isVisible) { continue; }
		if (!last) { last = &object; continue; }
		object.isVisible = false;
	}
	REQUIRE(last);
	play.put(play.rabbit(), Wicket::column(*last), Wicket::row(*last));
	play.frames(2);
	CHECK(play.state() == "cleared");
	play.frames(2 * 60 + 5);
	CHECK(play.state() == "playing");
	CHECK(play.status("garden") == Approx(2.0f));
	CHECK(play.count("clover") > 50);
}
