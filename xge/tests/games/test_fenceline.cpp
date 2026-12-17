// test_fenceline.cpp
// XML Game Engine
// author: beefviper
// date: Dec 16, 2026
//
// Catch2 tests for games/descriptions/fenceline.xml, the area-claiming game
// on true lines: the marker rides the field's fence (<rides>) and, off it,
// draws a new one; closing it claims the side without the wisp (<field>).
// The sparks ride the fence too, steered as maze walkers are.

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
	struct Fence : Played
	{
		Fence() : Played("descriptions/fenceline.xml")
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			frames(1);
		}

		float status(const std::string& name) { return get("status").variable.at(name); }
		Object& marker() { return get("playing.marker"); }
		Object& field() { return get("playing.field"); }
		Object& wisp() { return get("playing.wisp"); }
		Object::Field& fieldPart() { return *game.parts().fields.find(field().id); }
		Object::Rider& riderOf(const std::string& name) { return *game.parts().riders.find(get(name).id); }

		// Where something's middle is in the field's own pixels.
		Vector2f at(const Object& object) { return middleOf(object) - field().position - Vector2f{ 0.5f, 0.5f }; }

		// The sparks stand still and the wisp is put where a test wants it.
		void holdSparks()
		{
			for (const char* name : { "playing.hunter", "playing.rover" })
			{
				Object::Rider& rider = riderOf(name);
				rider.walk = {};
				rider.moving = false;
			}
		}
		void putWisp(float x, float y, Vector2f velocity = {})
		{
			wisp().position = field().position + Vector2f{ x, y };
			wisp().velocity = velocity;
		}

		void hold(KeyCode key, int count)
		{
			engine.handleKeyPressed(key);
			frames(count);
			engine.handleKeyReleased(key);
			frames(1);
		}
	};
}

TEST_CASE("fenceline: the marker starts on the fence, nothing claimed", "[fenceline]")
{
	Fence play;
	CHECK(play.at(play.marker()).x == Approx(240.0f));
	CHECK(play.at(play.marker()).y == Approx(383.0f));
	CHECK(play.fieldPart().open.size() == 4);
	CHECK(play.fieldPart().claimed == Approx(0.0f));
	CHECK(play.field().drawn.picture->kind == ShapeKind::Line);
}

TEST_CASE("fenceline: along the fence the way held, stopping at a corner", "[fenceline]")
{
	Fence play;
	play.holdSparks();
	play.putWisp(300.0f, 100.0f);
	play.hold(KeyCode::Left, 30);
	CHECK(play.at(play.marker()).x == Approx(180.0f).margin(2.0f));
	CHECK(play.at(play.marker()).y == Approx(383.0f));

	// Held on, it stops in the corner; up goes up the left fence.
	play.hold(KeyCode::Left, 120);
	CHECK(play.at(play.marker()).x == Approx(0.0f));
	CHECK(play.at(play.marker()).y == Approx(383.0f));
	play.hold(KeyCode::Up, 30);
	CHECK(play.at(play.marker()).x == Approx(0.0f));
	CHECK(play.at(play.marker()).y == Approx(323.0f).margin(2.0f));
	CHECK(play.riderOf("playing.marker").drawing.empty());
}

TEST_CASE("fenceline: off the fence it draws, and closing claims the side without the wisp", "[fenceline]")
{
	Fence play;
	play.holdSparks();
	play.putWisp(380.0f, 100.0f);

	// Up 120 pixels into the open: a red line from the fence.
	play.hold(KeyCode::Up, 60);
	const Object::Rider& rider = play.riderOf("playing.marker");
	REQUIRE(rider.drawing.size() == 1);
	CHECK(play.at(play.marker()).y == Approx(263.0f));

	// Down is straight back: refused.
	play.hold(KeyCode::Down, 10);
	CHECK(play.at(play.marker()).y == Approx(263.0f));

	// Left to the fence: the bottom left, away from the wisp, is claimed.
	play.hold(KeyCode::Left, 130);
	CHECK(rider.drawing.empty());
	CHECK(play.at(play.marker()).x == Approx(0.0f));
	CHECK(play.at(play.marker()).y == Approx(263.0f));
	CHECK(play.fieldPart().parts.size() == 1);
	CHECK(play.fieldPart().open.size() == 6);
	// 240 by 120 of 479 by 383.
	CHECK(play.fieldPart().claimed == Approx(15.0f));
	CHECK(play.status("score") == Approx(1500.0f));

	// The new fence is fence: down it goes along it, back to the bottom.
	play.hold(KeyCode::Right, 200);
	CHECK(play.at(play.marker()).x == Approx(240.0f));
	CHECK(play.at(play.marker()).y == Approx(263.0f));
	play.hold(KeyCode::Down, 80);
	CHECK(play.at(play.marker()).y == Approx(383.0f));
	CHECK(play.fieldPart().claimed == Approx(15.0f));
}

TEST_CASE("fenceline: a line never crosses itself", "[fenceline]")
{
	Fence play;
	play.holdSparks();
	play.putWisp(380.0f, 100.0f);
	play.hold(KeyCode::Up, 40);
	play.hold(KeyCode::Left, 20);
	play.hold(KeyCode::Down, 20);
	play.hold(KeyCode::Right, 40);
	// It stops beside its own line, still drawing.
	CHECK(play.at(play.marker()).x == Approx(239.0f));
	CHECK(play.riderOf("playing.marker").drawing.size() == 4);
}

TEST_CASE("fenceline: the wisp touching the line catches the marker", "[fenceline]")
{
	Fence play;
	play.holdSparks();
	play.putWisp(300.0f, 100.0f);
	play.hold(KeyCode::Up, 60);
	REQUIRE_FALSE(play.riderOf("playing.marker").drawing.empty());

	// The wisp drifts left onto the line.
	play.putWisp(300.0f, 300.0f, { -120.0f, 0.0f });
	play.frames(60);
	CHECK(play.state() == "caught");
	play.frames(100);
	CHECK(play.state() == "playing");
	CHECK(play.status("lives") == Approx(2.0f));
	CHECK(play.riderOf("playing.marker").drawing.empty());
	CHECK(play.at(play.marker()).x == Approx(240.0f));
	CHECK(play.at(play.marker()).y == Approx(383.0f));
}

TEST_CASE("fenceline: on a line the marker is safe from the wisp, out drawing it is not", "[fenceline]")
{
	Fence play;
	play.holdSparks();
	// Over the marker on the fence: nothing happens.
	const Vector2f on = play.at(play.marker());
	play.putWisp(on.x - 10.0f, on.y - 12.0f);
	play.frames(5);
	CHECK(play.state() == "playing");
	CHECK(play.status("lives") == Approx(3.0f));

	// Out drawing, the same touch catches it.
	play.putWisp(100.0f, 100.0f);
	play.hold(KeyCode::Up, 30);
	REQUIRE_FALSE(play.riderOf("playing.marker").drawing.empty());
	const Vector2f out = play.at(play.marker());
	play.putWisp(out.x - 10.0f, out.y - 10.0f);
	play.frames(5);
	CHECK(play.state() == "caught");
}

TEST_CASE("fenceline: standing still out drawing, the fuse burns to the marker", "[fenceline]")
{
	Fence play;
	play.holdSparks();
	play.putWisp(100.0f, 100.0f);
	play.hold(KeyCode::Up, 30);
	Object::Rider& marker = play.riderOf("playing.marker");
	REQUIRE_FALSE(marker.drawing.empty());

	// Half a second still: the fuse has burnt part of the way.
	play.frames(30);
	CHECK(marker.burnt > 20.0f);
	CHECK_FALSE(marker.fused);
	CHECK(play.state() == "playing");

	// Moving puts it out.
	play.hold(KeyCode::Up, 5);
	CHECK(marker.burnt == Approx(0.0f).margin(1.5f));

	// Still long enough, it reaches the marker.
	play.frames(150);
	CHECK(play.state() == "caught");
	play.frames(100);
	CHECK(play.state() == "playing");
	CHECK(play.status("lives") == Approx(2.0f));
	CHECK_FALSE(marker.fused);
	CHECK(marker.drawing.empty());
}

TEST_CASE("fenceline: the hunter runs round the fence the shorter way to the marker", "[fenceline]")
{
	Fence play;
	play.putWisp(200.0f, 150.0f);
	Object& hunter = play.get("playing.hunter");
	// From the top left corner the bottom middle is shorter down the left side.
	play.frames(30);
	CHECK(play.at(hunter).x == Approx(0.0f));
	CHECK(play.at(hunter).y > 20.0f);

	// It keeps to the fence until it meets the marker.
	for (int i = 0; i < 600 && play.state() == "playing"; ++i)
	{
		play.frames(1);
		const Vector2f here = play.at(hunter);
		const bool onFence = here.x == Approx(0.0f).margin(0.01f) || here.x == Approx(479.0f).margin(0.01f) || here.y == Approx(0.0f).margin(0.01f) || here.y == Approx(383.0f).margin(0.01f);
		REQUIRE(onFence);
	}
	CHECK(play.state() == "caught");
}

TEST_CASE("fenceline: the wisp stays inside the fence", "[fenceline]")
{
	Fence play;
	play.holdSparks();
	for (int i = 0; i < 900; ++i)
	{
		play.frames(1);
		const Vector2f low = play.wisp().position - play.field().position;
		const Vector2f high = low + sizeOf(play.wisp());
		REQUIRE(low.x >= 0.0f);
		REQUIRE(low.y >= 0.0f);
		REQUIRE(high.x <= 480.0f);
		REQUIRE(high.y <= 384.0f);
	}
	CHECK(play.state() == "playing");
}

TEST_CASE("fenceline: three quarters claimed clears the field, and the next is fresh", "[fenceline]")
{
	Fence play;
	play.holdSparks();
	play.putWisp(420.0f, 20.0f);

	// Up the middle to near the top, then left: the left half less a strip
	// the hunter stands in.
	play.hold(KeyCode::Up, 180);
	play.hold(KeyCode::Left, 125);
	// 240 by 360.
	CHECK(play.fieldPart().claimed == Approx(47.0f));
	// Along the top of that fence to its corner, then right across the open
	// and down to the bottom: 160 by 360 more.
	play.hold(KeyCode::Right, 130);
	CHECK(play.at(play.marker()).y == Approx(23.0f));
	CHECK(play.at(play.marker()).x == Approx(240.0f));
	play.engine.handleKeyPressed(KeyCode::Right);
	play.frames(80);
	play.engine.handleKeyReleased(KeyCode::Right);
	play.hold(KeyCode::Down, 200);
	CHECK(play.fieldPart().claimed == Approx(78.0f));
	play.frames(1);
	CHECK(play.state() == "cleared");
	play.frames(130);
	CHECK(play.state() == "playing");
	CHECK(play.status("level") == Approx(2.0f));
	CHECK(play.fieldPart().claimed == Approx(0.0f));
	CHECK(play.fieldPart().open.size() == 4);
}


TEST_CASE("fenceline: buried lines are still ridden, and a claimed part's edge starts new lines", "[fenceline]")
{
	Fence play;
	play.holdSparks();
	play.putWisp(380.0f, 100.0f);

	// Claim the bottom left, 240 by 120: its left and bottom lines are buried.
	play.hold(KeyCode::Up, 60);
	play.hold(KeyCode::Left, 130);
	REQUIRE(play.fieldPart().claimed == Approx(15.0f));

	// Down the buried left line, along the buried bottom, through where the
	// new fence meets it and on along the bottom of the open part.
	play.hold(KeyCode::Down, 70);
	CHECK(play.at(play.marker()).x == Approx(0.0f));
	CHECK(play.at(play.marker()).y == Approx(383.0f));
	play.hold(KeyCode::Right, 150);
	CHECK(play.at(play.marker()).x == Approx(300.0f).margin(2.0f));
	CHECK(play.at(play.marker()).y == Approx(383.0f));
	CHECK(play.riderOf("playing.marker").drawing.empty());

	// Back, and up the new fence to the claimed part's top edge, then left
	// along it, and up off it into the open: a line drawn from it.
	play.hold(KeyCode::Left, 30);
	play.hold(KeyCode::Up, 70);
	CHECK(play.at(play.marker()).x == Approx(240.0f));
	CHECK(play.at(play.marker()).y == Approx(263.0f));
	play.hold(KeyCode::Left, 60);
	CHECK(play.at(play.marker()).x == Approx(120.0f).margin(2.0f));
	play.hold(KeyCode::Up, 20);
	CHECK(play.riderOf("playing.marker").drawing.size() == 1);
	CHECK(play.at(play.marker()).y == Approx(223.0f));
}
