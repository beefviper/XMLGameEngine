// test_tinrow.cpp
// XML Game Engine
// author: beefviper
// date: Dec 15, 2026
//
// Catch2 tests for games/descriptions/tinrow.xml, the shooting gallery: odd
// and even shelves sliding opposite ways, targets cut from a sheet with a
// margin and a gap, a shot paying what it hit (<other>) and more the nearer
// the middle (<absolute>), and the shells of a load (<remainder>).

#include "played.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <string>

using namespace xge;
using played::Played;
using Catch::Approx;

namespace
{
	constexpr float kTarget = 48.0f;

	struct Gallery : Played
	{
		Gallery() : Played("descriptions/tinrow.xml")
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			frames(1);
		}

		float status(const std::string& name) { return get("status").variable.at(name); }

		// The target stood still, and the sight's middle put this far right of
		// its middle; then one shot.
		void shootAt(Object& target, float offset = 0.0f)
		{
			target.velocity = {};
			Object& sight = get("sight");
			sight.position.x = target.position.x + kTarget / 2.0f + offset - sight.size.x / 2.0f;
			sight.position.y = target.position.y + kTarget / 2.0f - sight.size.y / 2.0f;
			tap(KeyCode::Space);
			frames(2);
		}

		// A shot at nothing: the sight in the dark above the shelves.
		void miss()
		{
			get("sight").position = { 380.0f, 100.0f };
			tap(KeyCode::Space);
			frames(8);
		}
	};
}

TEST_CASE("odd shelves slide right and the even one left, each its own tin from the sheet", "[tinrow]")
{
	Gallery play;
	CHECK(play.get("targets.1.1").velocity.x == Approx(90.0f));
	CHECK(play.get("targets.1.2").velocity.x == Approx(-90.0f));
	CHECK(play.get("targets.1.3").velocity.x == Approx(90.0f));
	for (const char* name : { "targets.1.1", "targets.1.2", "targets.1.3", "bell" })
	{
		INFO(name);
		CHECK(play.get(name).size.x == Approx(kTarget));
		CHECK(play.get(name).size.y == Approx(kTarget));
	}
	CHECK(play.get("targets.1.3").variable.at("worth") == Approx(30.0f));
}

TEST_CASE("a shot in the middle of a tin pays its worth and 10 more; it falls", "[tinrow]")
{
	Gallery play;
	Object& star = play.get("targets.3.2");
	play.shootAt(star);
	CHECK(play.status("score") == Approx(30.0f));
	CHECK_FALSE(play.game.isShown(star));
}

TEST_CASE("the further from the middle, the less the bonus, and never below nothing", "[tinrow]")
{
	Gallery play;
	play.shootAt(play.get("targets.2.1"), 15.0f); // 10 less 3
	CHECK(play.status("score") == Approx(17.0f));
	play.shootAt(play.get("targets.4.1"), -22.0f); // 10 less 4.4
	CHECK(play.status("score") == Approx(17.0f + 15.6f).margin(0.01));
}

TEST_CASE("the bell pays its own worth", "[tinrow]")
{
	Gallery play;
	Object& bell = play.get("bell");
	play.game.reveal(bell.name, 1);
	bell.position = { 300.0f, 72.0f };
	play.shootAt(bell);
	CHECK(play.status("score") == Approx(60.0f));
	CHECK_FALSE(play.game.isShown(bell));
}

TEST_CASE("a load is six shells, and the seventh shot starts the next", "[tinrow]")
{
	Gallery play;
	CHECK(play.status("shells") == Approx(6.0f));
	for (int i = 0; i < 5; ++i) { play.miss(); }
	CHECK(play.status("shells") == Approx(1.0f));
	play.miss();
	CHECK(play.status("shells") == Approx(6.0f));
	play.miss();
	CHECK(play.status("shells") == Approx(5.0f));
	CHECK(play.status("score") == Approx(0.0f));
}

TEST_CASE("a rack knocked down is set up again with 100; ten loads end the game", "[tinrow]")
{
	Gallery play;
	for (int column = 1; column <= 6; ++column)
	{
		for (int row = 1; row <= 3; ++row)
		{
			Object& tin = play.get("targets." + std::to_string(column) + "." + std::to_string(row));
			tin.isVisible = false;
			tin.collisionsOn = false;
		}
	}
	play.frames(2);
	CHECK(play.status("racks") == Approx(1.0f));
	CHECK(play.status("score") == Approx(100.0f));
	CHECK(play.game.isShown(play.get("targets.1.1")));

	for (int i = 0; i < 60; ++i) { play.miss(); }
	CHECK(play.state() == "over");
	play.tap(KeyCode::Space);
	play.frames(1);
	CHECK(play.state() == "title");
}
