// test_knock.cpp
// XML Game Engine
// author: beefviper
// date: Oct 16, 2026
//
// Catch2 tests for a touch worked out once (contactOf: where, the way
// apart, where along each side, how deep), two circles meeting as circles,
// and <knock> with <mass>: the arithmetic on its own, then played in
// games/descriptions/cueball.xml (balls knocking balls, a cue tip with no
// mass) and games/descriptions/cellarpests.xml (a knock through a floor turns
// over what walks on it).

#include "played.h"
#include "scratch.h"
#include "engine/engine.h"
#include "game/game.h"
#include "play/collision.h"
#include "play/geometry.h"
#include "window/null.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <algorithm>
#include <cmath>
#include <filesystem>
#include <fstream>
#include <memory>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using Catch::Approx;
using Catch::Matchers::ContainsSubstring;

namespace
{
	// A game played with no window, each shape the size its sprite implies.
	struct Played
	{
		Game game;
		Engine engine;

		explicit Played(const char* file) : game(file), engine(game, std::make_unique<NullWindow>())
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

		std::string state() { return game.getCurrentState().name; }
		Object& get(const std::string& name) { return game.object(name); }
	};

	float length(const Vector2f& v) { return std::hypot(v.x, v.y); }
}

TEST_CASE("two circles touch as circles, not as their boxes", "[knock]")
{
	// Their boxes overlap at the corner; the circles are well apart.
	const Box a{ { 0, 0 }, { 20, 20 } };
	const Box b{ { 17, 17 }, { 20, 20 } };
	CHECK(boxesOverlap(a, b).has_value());
	CHECK_FALSE(shapesOverlap(a, true, b, true).has_value());

	// Middles 15 apart, radii 10 each: touching, the first left of the second.
	CHECK(shapesOverlap(Box{ { 0, 0 }, { 20, 20 } }, true, Box{ { 15, 0 }, { 20, 20 } }, true) == Edge::Left);
	CHECK(shapesOverlap(Box{ { 15, 0 }, { 20, 20 } }, true, Box{ { 0, 0 }, { 20, 20 } }, true) == Edge::Right);
}

TEST_CASE("two circles are swept to the moment their middles are two radii apart", "[knock]")
{
	// Head on: middles 50 apart, 20 to close, a move of 40.
	const auto hit = sweepShapes(Box{ { 0, 0 }, { 20, 20 } }, true, { 40, 0 }, Box{ { 50, 0 }, { 20, 20 } }, true, { 0, 0 });
	REQUIRE(hit.has_value());
	CHECK(hit->time == Approx(30.0f / 40.0f));
	CHECK(hit->edgeOfSecond == Edge::Left);

	// Going by on a slant, the middles never nearer than 21: no touch,
	// though the boxes would clip corners.
	CHECK(sweepShapes(Box{ { 0, 0 }, { 20, 20 } }, false, { 100, 100 }, Box{ { 35, 65 }, { 20, 20 } }, false, { 0, 0 }).has_value());
	CHECK_FALSE(sweepShapes(Box{ { 0, 0 }, { 20, 20 } }, true, { 100, 100 }, Box{ { 35, 65 }, { 20, 20 } }, true, { 0, 0 }).has_value());
	// Moving apart: none either.
	CHECK_FALSE(sweepShapes(Box{ { 0, 0 }, { 20, 20 } }, true, { -10, 0 }, Box{ { 21, 0 }, { 20, 20 } }, true, { 0, 0 }).has_value());
}

TEST_CASE("a contact says where two things meet, the way apart, where along each side and how deep", "[knock]")
{
	SECTION("two boxes: the middle of the stretch they share")
	{
		// a's bottom on b's top, a over the left part of b.
		const Contact contact = contactOf(Box{ { 0, 0 }, { 20, 10 } }, false, Box{ { 10, 10 }, { 40, 10 } }, false, Edge::Top, 0.5f);
		CHECK(contact.point.x == Approx(15.0f));
		CHECK(contact.point.y == Approx(10.0f));
		CHECK(contact.normal.x == Approx(0.0f));
		CHECK(contact.normal.y == Approx(-1.0f));
		CHECK(contact.alongSecond == Approx(5.0f / 40.0f));
		CHECK(contact.alongFirst == Approx(15.0f / 20.0f));
		CHECK(contact.depth == Approx(0.0f));
		CHECK(contact.time == Approx(0.5f));

		const Touch first = touchOfFirst(contact);
		const Touch second = touchOfSecond(contact);
		CHECK(first.edge == Edge::Bottom);
		CHECK(second.edge == Edge::Top);
		CHECK(first.normal.y == Approx(-1.0f));
		CHECK(second.normal.y == Approx(1.0f));
	}
	SECTION("two circles: along the line through their middles")
	{
		// Middles (10, 10) and (26, 22): 20 apart, radii 10 and 10, no depth.
		const Contact contact = contactOf(Box{ { 16, 12 }, { 20, 20 } }, true, Box{ { 0, 0 }, { 20, 20 } }, true, Edge::Right, 0.0f);
		CHECK(contact.normal.x == Approx(0.8f));
		CHECK(contact.normal.y == Approx(0.6f));
		CHECK(contact.point.x == Approx(18.0f));
		CHECK(contact.point.y == Approx(16.0f));
		CHECK(contact.depth == Approx(0.0f).margin(0.0001f));
	}
	SECTION("a circle at a box's corner: out of the corner")
	{
		const Contact contact = contactOf(Box{ { 23, -17 }, { 20, 20 } }, true, Box{ { 0, 0 }, { 30, 30 } }, false, Edge::Top, 0.0f);
		// Middle (33, -7), the corner (30, 0): 3 across, 7 up.
		CHECK(contact.point.x == Approx(30.0f));
		CHECK(contact.point.y == Approx(0.0f));
		CHECK(contact.normal.x == Approx(3.0f / std::sqrt(58.0f)));
		CHECK(contact.normal.y == Approx(-7.0f / std::sqrt(58.0f)));
		CHECK(contact.depth == Approx(10.0f - std::sqrt(58.0f)));
	}
}

TEST_CASE("a knock shares out what two things carry along the line they meet on", "[knock]")
{
	const Vector2f right{ 1, 0 };

	SECTION("equal masses, straight on: the first stops, the second goes on")
	{
		const auto after = knockedApart({ 6, 0 }, 1, { 0, 0 }, 1, right, 1);
		REQUIRE(after.has_value());
		CHECK(after->first.x == Approx(0.0f));
		CHECK(after->second.x == Approx(6.0f));
	}
	SECTION("across the line nothing changes")
	{
		const auto after = knockedApart({ 6, 3 }, 1, { 0, -2 }, 1, right, 1);
		REQUIRE(after.has_value());
		CHECK(after->first.y == Approx(3.0f));
		CHECK(after->second.y == Approx(-2.0f));
	}
	SECTION("heavier, and less bouncy")
	{
		const auto after = knockedApart({ 6, 0 }, 3, { 0, 0 }, 1, right, 0);
		REQUIRE(after.has_value());
		// No bounce: they go on together.
		CHECK(after->first.x == Approx(4.5f));
		CHECK(after->second.x == Approx(4.5f));
	}
	SECTION("one with no mass is as heavy as can be")
	{
		const auto pushed = knockedApart({ 4, 0 }, 0, { 0, 0 }, 1, right, 1);
		REQUIRE(pushed.has_value());
		CHECK(pushed->first.x == Approx(4.0f));
		CHECK(pushed->second.x == Approx(8.0f));

		const auto off = knockedApart({ 4, 0 }, 1, { 0, 0 }, 0, right, 0.5f);
		REQUIRE(off.has_value());
		CHECK(off->first.x == Approx(-2.0f));
		CHECK(off->second.x == Approx(0.0f));
	}
	SECTION("coming apart, or level: nothing")
	{
		CHECK_FALSE(knockedApart({ -1, 0 }, 1, { 0, 0 }, 1, right, 1).has_value());
		CHECK_FALSE(knockedApart({ 2, 0 }, 1, { 2, 0 }, 1, right, 1).has_value());
	}
}

TEST_CASE("a mass is more than 0, and a knock's bounce 0 up to 1", "[knock]")
{
	const auto load = [](const std::string& object)
	{
		const std::filesystem::path path = scratchName("descriptions/knock_scratch.xml");
		{
			std::ofstream out(path);
			out << "<game xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\" xsi:noNamespaceSchemaLocation=\"../xgedef.xsd\">"
				"<window name=\"knock\"><width>800</width><height>600</height><background>black</background>"
				"<framerate>60</framerate></window>"
				"<variables><variable name=\"unused\">0</variable></variables><states><objects>" << object << "<object name=\"wall\"><sprite><rectangle><width>10</width><height>10</height></rectangle></sprite>"
				"<position><x>0</x><y>0</y></position></object></objects>"
				"<state name=\"playing\"><inputs><input button=\"space\"><pop /></input></inputs></state></states></game>";
		}
		try
		{
			Game game(path.string());
			std::filesystem::remove(path);
		}
		catch (...)
		{
			std::filesystem::remove(path);
			throw;
		}
	};

	CHECK_THROWS_WITH(load("<object name=\"ball\"><sprite><circle><radius>5</radius></circle></sprite><position><x>0</x><y>0</y></position>"
		"<mass>0</mass></object>"), ContainsSubstring("<mass> is 0; expected more than 0"));
	CHECK_THROWS_WITH(load("<object name=\"ball\"><sprite><circle><radius>5</radius></circle></sprite><position><x>0</x><y>0</y></position>"
		"<collisions><collision object=\"wall\"><knock>2</knock></collision></collisions></object>"),
		ContainsSubstring("<knock> has a bounce of 2"));
	CHECK_NOTHROW(load("<object name=\"ball\"><sprite><circle><radius>5</radius></circle></sprite><position><x>0</x><y>0</y></position>"
		"<mass>2</mass><collisions><collision object=\"wall\"><knock>0.5</knock></collision></collisions></object>"));
}

TEST_CASE("cueball.xml: the white ball straight into the rack stops, and the rack takes it on", "[knock][cueball]")
{
	Played play("descriptions/cueball.xml");
	play.tap(KeyCode::Num1);
	REQUIRE(play.state() == "playing");

	Object& white = play.get("cueball");
	white.velocity = { 480, 0 };

	// From 200 to the apex at 500 less a diameter, slowed by the cloth: about
	// fifty frames. What it carries when it gets there is all the rack gets.
	float carried = 0.0f;
	for (int i = 0; i < 70 && play.get("rack.1").velocity.x == 0.0f; ++i)
	{
		carried = white.velocity.x;
		play.frames(1);
	}
	play.frames(5);
	CHECK(length(white.velocity) < 60.0f);

	// Every ball of the rack was knocked on in that moment, each by the one
	// touching it; nothing was lost but to the cloth.
	const float starts[] = { 500, 521, 521, 542, 542, 542 };
	for (int i = 0; i < 6; ++i)
	{
		CHECK(play.get("rack." + std::to_string(i + 1)).position.x != Approx(starts[i]));
	}
	float total = 0.0f;
	for (const Object& object : play.game.getCurrentObjects())
	{
		if (object.objClass == "ball") { total += object.velocity.x; }
	}
	CHECK(total < carried);
	CHECK(total > carried * 0.8f);
}

TEST_CASE("cueball.xml: the cue tip has no mass, so it sends the white ball off at twice its speed", "[knock][cueball]")
{
	Played play("descriptions/cueball.xml");
	play.tap(KeyCode::Num1);

	play.engine.handleKeyPressed(KeyCode::D);
	float fastest = 0.0f;
	for (int i = 0; i < 20; ++i)
	{
		play.frames(1);
		fastest = std::max(fastest, play.get("cueball").velocity.x);
	}
	play.engine.handleKeyReleased(KeyCode::D);
	CHECK(fastest == Approx(480.0f).margin(12.0f));
	CHECK(play.get("cue").velocity.x == Approx(0.0f));
}

TEST_CASE("cueball.xml: a ball in a pocket scores, and the white one there comes back", "[knock][cueball]")
{
	Played play("descriptions/cueball.xml");
	play.tap(KeyCode::Num1);

	Object& ball = play.get("rack.4");
	ball.position = { 100, 100 };
	ball.velocity = { -300, -300 };
	play.frames(30);
	CHECK_FALSE(ball.isVisible);
	CHECK(play.get("player").variable.at("score") == Approx(1.0f));

	Object& white = play.get("cueball");
	white.position = { 700, 500 };
	white.velocity = { 300, 300 };
	play.frames(30);
	CHECK(white.isVisible);
	CHECK(white.position.x == Approx(200.0f));
	CHECK(play.get("player").variable.at("score") == Approx(0.0f));
}

namespace
{
	struct Cellar : Played
	{
		Cellar() : Played("descriptions/cellarpests.xml")
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			// One let out early, onto the low left floor; the others are still
			// in their pipe when the tests are done.
			game.reveal(beetle().name, 1);
			beetle().position = { 40.0f, 160.0f - beetle().size.y };
			beetle().velocity.x = 0.0f;
			frames(5);
		}

		Object& tam() { return get("tam"); }
		Object& beetle() { return get("phase1.beetles.3"); }
	};
}

TEST_CASE("cellarpests.xml: a bump under the floor turns over what stands on it, and kicking it scores", "[knock][cellarpests]")
{
	Cellar play;
	REQUIRE(play.beetle().lookName() == "walking");
	const float standing = play.beetle().position.y;

	// Under the beetle, on the ground, and up.
	play.tam().position.x = play.beetle().position.x;
	play.frames(2);
	play.tap(KeyCode::Space);

	float highest = standing;
	for (int i = 0; i < 40; ++i)
	{
		play.frames(1);
		highest = std::min(highest, play.beetle().position.y);
	}
	CHECK(play.beetle().lookName() == "flipped");
	CHECK(highest < standing - 6.0f);     // knocked up off the floor
	CHECK(play.tam().variable.at("lives") == Approx(3.0f));

	// It comes down where it was and lies there.
	play.frames(60);
	CHECK(play.beetle().position.y == Approx(standing));
	CHECK(play.beetle().velocity.x == Approx(0.0f));
	CHECK(play.beetle().velocity.y == Approx(0.0f));

	// Up on its floor and into it: kicked off.
	play.tam().position = { play.beetle().position.x - 30.0f, 160.0f - play.tam().size.y };
	play.tam().velocity = {};
	play.frames(2);
	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(50);
	play.engine.handleKeyReleased(KeyCode::D);
	play.frames(30); // its kicking over
	CHECK_FALSE(play.beetle().isVisible);
	CHECK(play.tam().variable.at("score") == Approx(800.0f));
	CHECK(play.tam().variable.at("lives") == Approx(3.0f));
}

TEST_CASE("cellarpests.xml: a beetle on its feet costs a life, and a bump reaches only its own tile", "[knock][cellarpests]")
{
	Cellar play;

	// A bump two tiles along does not reach it.
	play.tam().position.x = play.beetle().position.x + 40.0f;
	play.frames(2);
	play.tap(KeyCode::Space);
	play.frames(80);
	CHECK(play.beetle().lookName() == "walking");

	// Walked into on its feet.
	play.tam().position = { play.beetle().position.x - 30.0f, 160.0f - play.tam().size.y };
	play.tam().velocity = {};
	play.frames(2);
	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(50);
	play.engine.handleKeyReleased(KeyCode::D);
	CHECK(play.beetle().isVisible);
	CHECK(play.state() == "down"); // Tam flips over and drops, everything standing still
	play.frames(115);
	CHECK(play.state() == "playing");
	CHECK(play.tam().variable.at("lives") == Approx(2.0f));

	// Back at the start, blinking and safe for a moment: walked into again, nothing.
	CHECK(play.tam().blink > 0.0f);
	play.tam().position = { play.beetle().position.x - 14.0f, 160.0f - play.tam().size.y };
	play.tam().velocity = {};
	play.frames(30);
	CHECK(play.tam().variable.at("lives") == Approx(2.0f));
	play.frames(120);
	CHECK(play.tam().blink == 0.0f);
}

TEST_CASE("cellarpests.xml: the BANG block turns over every beetle on its feet, three times", "[knock][cellarpests]")
{
	Cellar play;
	Object& bang = play.get("bang");
	REQUIRE(bang.lookName() == "three");

	for (const char* left : { "two", "one" })
	{
		play.tam().position.x = bang.position.x + 2.0f;
		play.frames(2);
		play.tap(KeyCode::Space);
		play.frames(80);
		CHECK(bang.lookName() == left);
		CHECK(play.beetle().lookName() == "flipped");
		// It gets up again before the next bump.
		played::clocksOf(play.game, play.beetle()).at(2).counting = true; played::clocksOf(play.game, play.beetle()).at(2).secondsLeft = 1.0 / 60.0;
		play.frames(2);
		play.beetle().velocity.x = 0.0f;
		play.frames(60);
		REQUIRE(play.beetle().lookName() == "walking");
	}
	play.tam().position.x = bang.position.x + 2.0f;
	play.frames(2);
	play.tap(KeyCode::Space);
	play.frames(80);
	CHECK_FALSE(bang.isVisible);
	CHECK(play.beetle().lookName() == "flipped");
	CHECK(play.tam().variable.at("lives") == Approx(3.0f));
}

TEST_CASE("cellarpests.xml: the beetles come out of the top pipes, fall floor by floor and go back in at the bottom", "[cellarpests]")
{
	Played play("descriptions/cellarpests.xml");
	play.tap(KeyCode::Num1);
	play.get("tam").isVisible = false;     // out of their way
	play.get("tam").collisionsOn = false;
	Object& first = play.get("phase1.beetles.1");
	Object& second = play.get("phase1.beetles.2");

	play.frames(30);
	CHECK_FALSE(first.isVisible);
	play.frames(45);
	REQUIRE(first.isVisible);                // out of the left pipe, going right
	CHECK(first.position.x < 30.0f);
	CHECK(first.position.y == Approx(64.0f - first.size.y));
	CHECK(first.velocity.x > 0.0f);
	CHECK_FALSE(second.isVisible);
	play.frames(120);
	REQUIRE(second.isVisible);               // out of the right pipe, going left
	CHECK(second.position.x > 220.0f);
	CHECK(second.velocity.x < 0.0f);

	// Off the end of each floor onto the next, down to the ground, into a
	// pipe there and out of its pipe at the top again.
	std::vector<float> floorsStoodOn;
	bool backAtTop = false;
	for (int i = 0; i < 60 * 60 && !backAtTop; ++i)
	{
		const float wasY = first.position.y;
		play.frames(1);
		if (first.velocity.y == Approx(0.0f) && first.position.y == Approx(wasY)
			&& (floorsStoodOn.empty() || floorsStoodOn.back() != Approx(first.position.y)))
		{
			floorsStoodOn.push_back(first.position.y);
		}
		backAtTop = floorsStoodOn.size() > 1 && first.position.y == Approx(64.0f - first.size.y) && first.position.x < 30.0f;
	}
	CHECK(backAtTop);
	REQUIRE(floorsStoodOn.size() >= 4);
	CHECK(floorsStoodOn.front() == Approx(64.0f - first.size.y));
	CHECK(std::find_if(floorsStoodOn.begin(), floorsStoodOn.end(), [&](float y) { return y == Approx(208.0f - first.size.y); }) != floorsStoodOn.end());
	CHECK(first.lookName() == "walking");
	CHECK(first.velocity.x > 0.0f);
}

TEST_CASE("cellarpests.xml: a beetle bumped over lies still on its own floor, and a second bump gets it up going its way", "[knock][cellarpests]")
{
	Cellar play;
	play.beetle().velocity.x = 30.0f;
	play.frames(2);
	const float standing = play.beetle().position.y;

	play.tam().position.x = play.beetle().position.x;
	play.frames(2);
	const float bumpedAt = play.beetle().position.x;
	play.tap(KeyCode::Space);
	float highest = standing;
	for (int i = 0; i < 40; ++i)
	{
		play.frames(1);
		highest = std::min(highest, play.beetle().position.y);
	}
	REQUIRE(play.beetle().lookName() == "flipped");
	CHECK(highest < standing - 6.0f);
	CHECK(highest > 112.0f + 8.0f);          // a hop, nowhere near the floor above
	play.frames(20);
	const float lying = play.beetle().position.x;
	CHECK(lying > bumpedAt + 4.0f);          // carried on along through the hop
	play.frames(60);
	CHECK(play.beetle().position.y == Approx(standing));
	CHECK(play.beetle().position.x == Approx(lying));
	CHECK(play.beetle().velocity.x == Approx(0.0f));

	// Bumped again from below: up on its feet, going right as before.
	play.tam().position.x = play.beetle().position.x;
	play.frames(2);
	play.tap(KeyCode::Space);
	play.frames(40);
	CHECK(play.beetle().lookName() == "walking");
	CHECK(play.beetle().velocity.x == Approx(30.0f));
	CHECK(play.beetle().position.x > lying);
	play.frames(40);
	CHECK(play.beetle().position.y == Approx(standing));
}

TEST_CASE("cellarpests.xml: the BANG leaves a beetle in the air alone, and two that meet turn round", "[knock][cellarpests]")
{
	Cellar play;
	Object& bang = play.get("bang");

	// In the air (falling off a floor) when the BANG is bumped: still on its feet.
	const float standing = play.beetle().position.y;
	play.tam().position.x = bang.position.x + 2.0f;
	play.frames(2);
	play.tap(KeyCode::Space);
	for (int i = 0; i < 80 && bang.lookName() == "three"; ++i)
	{
		play.beetle().position.y = standing - 30.0f;
		play.beetle().velocity = { 0.0f, -60.0f };
		play.frames(1);
	}
	CHECK(bang.lookName() == "two");
	CHECK(play.beetle().lookName() == "walking");

	// Two on their feet walking at each other on one floor turn round.
	Played meet("descriptions/cellarpests.xml");
	meet.tap(KeyCode::Num1);
	meet.get("tam").position.x = 200.0f;
	Object& one = meet.get("phase1.beetles.3");
	Object& two = meet.get("phase1.beetles.4");
	meet.game.reveal(one.name, 1);
	meet.game.reveal(two.name, 1);
	one.position = { 40.0f, 160.0f - one.size.y };
	two.position = { 70.0f, 160.0f - two.size.y };
	one.velocity.x = 30.0f;
	two.velocity.x = -30.0f;
	meet.frames(60);
	CHECK(one.velocity.x < 0.0f);
	CHECK(two.velocity.x > 0.0f);
	CHECK(two.position.x - one.position.x > 10.0f);
}

TEST_CASE("cellarpests.xml: left on its back, a beetle gets up where it lies and goes on faster, red", "[knock][cellarpests]")
{
	Cellar play;
	play.beetle().velocity.x = -30.0f;
	play.tam().position.x = play.beetle().position.x;
	play.frames(2);
	play.tap(KeyCode::Space);
	play.frames(60);
	REQUIRE(play.beetle().lookName() == "flipped");
	const float lying = play.beetle().position.x;

	play.tam().position.x = 200.0f;        // out from under it
	play.frames(8 * 60 - 40);                // eight seconds after it went over
	CHECK(play.beetle().lookName() == "walking");
	CHECK(play.beetle().velocity.x == Approx(-45.0f));
	REQUIRE_FALSE(play.beetle().looks.set->palettes.empty());
	CHECK(play.beetle().looks.set->palettes.at(play.beetle().looks.worn).name == "angry");   // and red
	CHECK(play.beetle().position.x < lying);
	CHECK(play.beetle().position.x > lying - 30.0f);
}

TEST_CASE("cellarpests.xml: only a bump through a floor turns a beetle over; Tam running into it does not", "[knock][cellarpests]")
{
	Cellar play;
	const float lives = play.tam().variable.at("lives");

	// Walking off the end of the low left floor, half over the edge, and
	// Tam jumping straight up into it from beside the floor.
	play.beetle().position.x = 96.0f - 8.0f;
	play.tam().position.x = 98.0f;
	play.frames(3);
	play.tap(KeyCode::Space);
	int turns = 0;
	std::string last = play.beetle().lookName();
	for (int i = 0; i < 30; ++i)
	{
		play.frames(1);
		if (play.beetle().lookName() != last) { ++turns; last = play.beetle().lookName(); }
	}
	CHECK(turns == 0);
	play.frames(115); // Tam flips over and drops first
	CHECK(play.tam().variable.at("lives") == Approx(lives - 1.0f));

	// On its back over the edge, the same jump kicks it off.
	Cellar again;
	again.beetle().position.x = 96.0f - 8.0f;
	again.game.become(again.beetle().name, "flipped");
	again.tam().position.x = 98.0f;
	again.frames(3);
	again.tap(KeyCode::Space);
	again.frames(30);
	CHECK(again.beetle().lookName() == "kicked");
	// Gone once its kicking has played out.
	again.frames(30);
	CHECK_FALSE(again.beetle().isVisible);
	CHECK(again.get("tally").variable.at("kicked") == Approx(1.0f));
}

TEST_CASE("each side of the window is passed only by what is over it, the same on every side", "[geometry]")
{
	const Vector2f window{ 100, 80 };
	const auto past = [&](float x, float y, Edge edge) { return pastWindowEdge(Box{ { x, y }, { 10, 10 } }, window, edge); };
	CHECK_FALSE(past(0, 35, Edge::Left));
	CHECK_FALSE(past(90, 35, Edge::Right));
	CHECK_FALSE(past(89.5f, 35, Edge::Right));
	CHECK_FALSE(past(45, 0, Edge::Top));
	CHECK_FALSE(past(45, 70, Edge::Bottom));
	CHECK(past(-0.5f, 35, Edge::Left));
	CHECK(past(90.5f, 35, Edge::Right));
	CHECK(past(45, -0.5f, Edge::Top));
	CHECK(past(45, 70.5f, Edge::Bottom));

	// It gets there when its side does, not a pixel before.
	CHECK(timeToWindowEdge(Box{ { 80, 35 }, { 10, 10 } }, { 20, 0 }, window, Edge::Right) == 0.5f);
}
