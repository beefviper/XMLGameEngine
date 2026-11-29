// test_robothalls.cpp
// XML Game Engine
// author: beefviper
// date: Nov 29, 2026
//
// Catch2 tests for games/descriptions/robothalls.xml, played frame by frame
// through a real xge::Engine with no window, with the keys a player would
// press: Space starts, W, A, S, D (or the arrows) walk and set which way the
// scout faces, Space fires, P pauses.
//
// The rooms are the scenes of the playing state (playing.room1 to room4),
// each with its own maze of walls and exits and its own robots, named by
// room: y1 to y3 in room one, r1 to r4, c1 to c5, g1 to g6
// (playing.room2.r3).
//
// Window::init() normally measures each object's size once a backend exists;
// measure() gives every shape the size its sprite implies instead.

#include "engine/engine.h"
#include "game/game.h"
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
	// A room is 5 cells across and 3 down, each cell 112 by 128 with an 8
	// pixel wall, starting 48 pixels down the window (below the score); the
	// exits are the middle of each side. The scout is 14 by 22 and the robots
	// 14 by 18. Every room keeps the cell of the left exit and the one
	// beside it (cells 0 and 1 of row 1) open between them, and no robot
	// stands in a cell the scout comes in at (the middle of each side).
	constexpr float cellWidth = 112.0f;
	constexpr float cellHeight = 128.0f;
	constexpr float mazeTop = 48.0f;
	constexpr float roomRight = 568.0f;
	constexpr float roomBottom = 440.0f;

	struct Play
	{
		Game game;
		Engine engine;

		explicit Play(const char* file = "descriptions/robothalls.xml")
			: game(file), engine(game, std::make_unique<NullWindow>())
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

		// Holds a key down for some frames.
		void walk(KeyCode key, int count)
		{
			engine.handleKeyPressed(key);
			frames(count);
			engine.handleKeyReleased(key);
		}

		std::string state() { return game.getCurrentState().name; }
		// The room the scout is in: 1 to 4, or 0 when the game is not being played.
		int room()
		{
			if (state() != "playing") { return 0; }
			const std::string scene = game.currentScene("playing");
			return scene.back() - '0';
		}
		static std::string inRoom(int n, const std::string& name) { return "playing.room" + std::to_string(n) + "." + name; }
		// A robot of a room, by its number in the room: y1, r1, c1 or g1 for
		// the first of rooms one to four.
		static std::string robot(int n, int member) { return inRoom(n, std::string(1, "yrcg"[n - 1]) + std::to_string(member)); }
		Object& object(const std::string& name) { return game.object(name); }
		Object& scout() { return object("player"); }
		// His shot, a copy of the bullet piece, while one is out.
		Object& bullet() { return object("bullet.1"); }
		float variable(const char* name) { return scout().variable.at(name); }
		float lives() { return variable("lives"); }
		float score() { return variable("score"); }

		int alive(const std::string& objClass)
		{
			int n = 0;
			for (auto& object : game.getCurrentObjects())
			{
				if (object.objClass == objClass && object.isVisible) { ++n; }
			}
			return n;
		}

		// The robots of a room still standing.
		int robotsLeft(int n)
		{
			return alive("robot", inRoom(n, ""));
		}

		int alive(const std::string& objClass, const std::string& prefix)
		{
			int k = 0;
			for (auto& object : game.getCurrentObjects())
			{
				if (object.objClass == objClass && object.isVisible && object.name.str().rfind(prefix, 0) == 0) { ++k; }
			}
			return k;
		}

		// Puts the scout in the middle of a cell, counting cells from 0 across
		// and down, without a walk.
		void placeScout(int cellX, int cellY)
		{
			scout().position = { static_cast<float>(cellX) * cellWidth + 53.0f, mazeTop + static_cast<float>(cellY) * cellHeight + 57.0f };
		}

		void placeRobot(const std::string& name, int cellX, int cellY)
		{
			object(name).position = { static_cast<float>(cellX) * cellWidth + 53.0f, mazeTop + static_cast<float>(cellY) * cellHeight + 59.0f };
		}

		// Holds every robot of the room still and keeps it from firing, so a
		// test is not about a patrol walking into the thing it checks.
		void freezeRobots()
		{
			for (auto& object : game.getCurrentObjects())
			{
				if (object.objClass == "robot")
				{
					object.velocity = { 0.0f, 0.0f };
					if (auto* clocks = game.clocksOf(object)) { clocks->clear(); }
				}
			}
		}

		// Plays a frame with the robots standing where they are (they keep
		// their timers, so they still fire), and the scout's lives kept up.
		void standingFrame()
		{
			frames(1);
			scout().variable.at("lives") = 3.0f;
			for (auto& object : game.getCurrentObjects())
			{
				if (object.objClass == "robot") { object.velocity = { 0.0f, 0.0f }; }
			}
		}

		// Takes every robot of a room out of play, as if they were all shot.
		void killRobots(int n)
		{
			const std::string prefix = inRoom(n, "");
			for (auto& object : game.getCurrentObjects())
			{
				if (object.objClass == "robot" && object.name.str().rfind(prefix, 0) == 0) { object.isVisible = false; object.collisionsOn = false; }
			}
		}

		// Starts the game and holds the robots still.
		void begin(bool freezeThem = true)
		{
			tap(KeyCode::Num1);
			if (freezeThem) { freezeRobots(); }
		}

		// Walks out of the room by one of the exits from just in front of it,
		// and stops once through (the scout is put back at the start of the
		// next room, still walking, so a longer walk would go out again).
		void leaveByTheLeft() { placeScout(0, 1); scout().position.x = 10.0f; walk(KeyCode::A, 6); }
		void leaveByTheRight() { placeScout(4, 1); scout().position.x = roomRight - 24.0f; walk(KeyCode::D, 6); }
		void leaveByTheTop() { placeScout(2, 0); scout().position.y = mazeTop + 10.0f; walk(KeyCode::W, 6); }
		void leaveByTheBottom() { placeScout(2, 2); scout().position.y = roomBottom - 34.0f; walk(KeyCode::S, 6); }

		// The rooms are two by two, going round: 1 and 2 on top, 3 and 4
		// below. On round all four, 1, 2, 4, 3 and 1 again: west from the
		// top left and the bottom right, north from the other two.
		void leaveForTheNext()
		{
			if (room() == 1 || room() == 4) { leaveByTheLeft(); }
			else { leaveByTheTop(); }
		}

		// Walks into the top wall of the second cell of the first row.
		void touchTheWall() { placeScout(1, 0); scout().position.y = mazeTop + 9.0f; walk(KeyCode::W, 2); }

		// The scout in the cell of the left exit facing the robot it has put
		// in the next cell, and a shot fired at it.
		void shootRobot(const std::string& name)
		{
			placeScout(0, 1);
			placeRobot(name, 1, 1);
			walk(KeyCode::D, 1);
			tap(KeyCode::Space);
			frames(60);
		}
	};

	int count(Play& play, const std::string& prefix)
	{
		int n = 0;
		for (auto& object : play.game.getCurrentObjects())
		{
			if (object.name.str().rfind(prefix, 0) == 0) { ++n; }
		}
		return n;
	}
}

// ------------------------------------------------------------------ the game

TEST_CASE("robothalls.xml loads the scout, four rooms of robots, exits, a warden and a robot shot to copy", "[robothalls]")
{
	Play play;

	CHECK(play.state() == "title");
	CHECK(play.scout().isVisible);
	CHECK(play.lives() == 3.0f);
	CHECK(play.score() == 0.0f);
	CHECK(play.alive("bullet") == 0);
	CHECK_FALSE(play.object("warden").isVisible);
	CHECK(play.alive("robotshot") == 0);
	CHECK(play.game.currentScene("playing") == "playing.room1");

	// The scout and what is its are the playing state's, there in every room.
	CHECK(play.scout().ownerState == "playing");
	CHECK(play.scout().ownerScene.empty());
	CHECK(play.object("score").ownerState == "playing");
	CHECK_FALSE(play.game.isShown(play.object("score")));

	// Each room is a map of the same frame: a pillar at every corner of a
	// cell, the walls between them, more robots than the room before, and
	// four exits that are never drawn.
	for (int room = 1; room <= 4; ++room)
	{
		Object& corner = play.object(Play::inRoom(room, "maze.post.1"));
		CHECK(corner.position.x == 0.0f);
		CHECK(corner.position.y == mazeTop);
		CHECK(corner.size.x == 8.0f);
		Object& last = play.object(Play::inRoom(room, "maze.post.24"));
		CHECK(last.position.x == roomRight - 8.0f);
		CHECK(last.position.y == roomBottom - 8.0f);
		CHECK(play.object(Play::inRoom(room, "maze.across.1")).size.x == cellWidth - 8.0f);
		CHECK(play.object(Play::inRoom(room, "maze.down.1")).size.y == cellHeight - 8.0f);
		CHECK(play.object(Play::inRoom(room, "maze.down.1")).isDrawn);
		CHECK(play.robotsLeft(room) == room + 2);
		for (const char* side : { "north", "south", "west", "east" })
		{
			CHECK(play.alive(std::string(side) + "exit", Play::inRoom(room, "")) == 1);
			CHECK_FALSE(play.object(Play::inRoom(room, "maze." + std::string(side) + ".1")).isDrawn);
		}
	}
	CHECK(count(play, "playing.robotshot.") == 0); // made when a robot fires
	CHECK(play.object("playing.robotshot").most == 4);
}

TEST_CASE("Space starts Robot Halls, and the scout walks the four ways and faces the way it walked", "[robothalls]")
{
	Play play;
	play.begin();
	CHECK(play.room() == 1);

	Object& scout = play.scout();
	play.placeScout(1, 1);
	const Vector2f start = scout.position;

	play.walk(KeyCode::D, 5);
	CHECK(scout.position.x > start.x);
	CHECK(scout.facing == Direction::Right);
	CHECK(scout.lookName() == "right");

	play.walk(KeyCode::Up, 5);
	CHECK(scout.position.y < start.y);
	CHECK(scout.facing == Direction::Up);
	CHECK(scout.lookName() == "up");

	play.walk(KeyCode::A, 5);
	CHECK(scout.facing == Direction::Left);
	CHECK(scout.lookName() == "left");

	play.walk(KeyCode::S, 5);
	CHECK(scout.facing == Direction::Down);
	CHECK(scout.lookName() == "down");
}

TEST_CASE("the scout shoots the way it faces, one shot at a time", "[robothalls]")
{
	Play play;
	play.begin();
	play.placeScout(1, 1);

	struct Way { KeyCode key; float vx; float vy; };
	for (const Way& way : { Way{ KeyCode::A, -1.0f, 0.0f }, Way{ KeyCode::D, 1.0f, 0.0f }, Way{ KeyCode::W, 0.0f, -1.0f }, Way{ KeyCode::S, 0.0f, 1.0f } })
	{
		play.walk(way.key, 1);
		play.tap(KeyCode::Space);
		play.frames(1);
		REQUIRE(play.alive("bullet") == 1);
		const Object& bullet = play.bullet();
		CHECK((bullet.velocity.x > 0.0f) == (way.vx > 0.0f));
		CHECK((bullet.velocity.x < 0.0f) == (way.vx < 0.0f));
		CHECK((bullet.velocity.y > 0.0f) == (way.vy > 0.0f));
		CHECK((bullet.velocity.y < 0.0f) == (way.vy < 0.0f));

		// It flies on until it meets a wall (or the edge of the window).
		play.frames(120);
		CHECK(play.alive("bullet") == 0);
		play.placeScout(1, 1);
	}

	// While one is in flight another cannot be fired.
	play.tap(KeyCode::Space);
	play.frames(1);
	REQUIRE(play.alive("bullet") == 1);
	const Object& bullet = play.bullet();
	play.frames(1);
	const Vector2f flying = bullet.position;
	play.tap(KeyCode::Space);
	play.frames(1);
	CHECK(bullet.position.x == Approx(flying.x + bullet.velocity.x / 60.0f).margin(0.01));
	CHECK(bullet.position.y == Approx(flying.y + bullet.velocity.y / 60.0f).margin(0.01));
}

TEST_CASE("a shot robot is gone and scores fifty, and the shot goes with it", "[robothalls]")
{
	Play play;
	play.begin();

	Object& robot = play.object(Play::robot(1, 1));
	REQUIRE(robot.isVisible);
	play.shootRobot(Play::robot(1, 1));

	CHECK_FALSE(robot.isVisible);
	CHECK(play.robotsLeft(1) == 2);
	CHECK(play.score() == 50.0f);
	// The scout counts the robots gone in this room.
	CHECK(play.variable("kills") == 1.0f);
	CHECK(play.alive("bullet") == 0);
}

TEST_CASE("a robot touching the scout costs a life and sends it back to the start", "[robothalls]")
{
	Play play;
	play.begin();

	Object& scout = play.scout();
	const Vector2f start = scout.position;
	const std::string robot = Play::robot(1, 1);
	play.placeScout(0, 1);
	play.placeRobot(robot, 1, 1);
	scout.position.x = play.object(robot).position.x - 20.0f;
	play.walk(KeyCode::D, 4);
	CHECK(play.state() == "zapped");
	play.frames(90); // zapped first, the room standing still

	CHECK(play.lives() == 2.0f);
	CHECK(scout.position.x == Approx(start.x).margin(10.0));
	CHECK(scout.position.y == Approx(start.y).margin(4.0));
	CHECK(play.object(robot).isVisible);
	CHECK(play.score() == 0.0f);
}

TEST_CASE("the walls are live", "[robothalls]")
{
	Play play;
	play.begin();
	Object& scout = play.scout();
	const Vector2f start = scout.position;

	// The top wall of the second cell (the exit is the third's).
	play.touchTheWall();
	play.frames(90); // zapped first, the room standing still
	CHECK(play.lives() == 2.0f);
	CHECK(scout.position.x == Approx(start.x).margin(4.0));
	CHECK(scout.position.y == Approx(start.y).margin(4.0));
}

TEST_CASE("the scout is safe at the start of every room, and can walk out of each", "[robothalls]")
{
	Play play;
	play.begin();

	for (int room : { 1, 2, 4, 3 })
	{
		REQUIRE(play.room() == room);
		play.frames(120);
		CHECK(play.lives() == 3.0f);
		play.killRobots(room);
		play.leaveForTheNext();
	}
	CHECK(play.room() == 1);
	CHECK(play.lives() == 3.0f);
}

// ---------------------------------------------------------------- the robots

TEST_CASE("robots stand a while, then come for the scout, and one that walks into a wall is destroyed", "[robothalls]")
{
	Play play;
	play.begin(false);

	// Each first turns to the scout between one and two and a half seconds in.
	const std::string robot = Play::robot(1, 1);
	const Vector2f started = play.object(robot).position;
	play.frames(59);
	CHECK(play.object(robot).position.x == started.x);
	CHECK(play.object(robot).position.y == started.y);
	CHECK(play.object(robot).velocity.x == 0.0f);

	const auto apart = [&](const Object& object) { return std::hypot(object.position.x - play.scout().position.x, object.position.y - play.scout().position.y); };
	const float before = apart(play.object(robot));
	play.frames(150);
	play.scout().variable.at("lives") = 3.0f;
	CHECK(apart(play.object(robot)) < before);

	// One walked into the wall between the first two cells of row one is gone,
	// and scores as if shot.
	Play again;
	again.begin();
	Object& walker = again.object(robot);
	walker.position = { 2 * cellWidth - 18.0f, mazeTop + cellHeight + 59.0f };
	walker.velocity = { 60.0f, 0.0f };
	again.frames(6);
	CHECK_FALSE(walker.isVisible);
	CHECK(again.score() == 50.0f);
	CHECK(again.variable("kills") == 1.0f);
	CHECK(again.robotsLeft(1) == 2);
}

TEST_CASE("a robot fires only when it sees the scout and is lined up with it, across, up or down or on a diagonal", "[robothalls]")
{
	Play play;
	play.begin(false);
	play.leaveByTheLeft();
	REQUIRE(play.room() == 2);

	// Off every robot's eight ways (room two's stand at 165,107, 389,235,
	// 165,363 and 389,363): nothing fires.
	const auto still = [&](const Vector2f& at, int frames)
	{
		bool fired = false;
		for (int frame = 0; frame < frames && !fired; ++frame)
		{
			play.scout().position = at;
			play.standingFrame();
			fired = play.alive("robotshot") > 0;
		}
		return fired;
	};
	CHECK_FALSE(still({ 53.0f, 263.0f }, 600));

	// Level with the first, but in the top middle cell, the wall between
	// them: it cannot see it, so it does not fire.
	CHECK_FALSE(still({ 277.0f, 105.0f }, 600));

	// Level with it in its own cell: it fires straight across.
	REQUIRE(still({ 200.0f, 105.0f }, 600));
	for (auto& object : play.game.getCurrentObjects())
	{
		if (object.objClass == "robotshot" && object.isVisible)
		{
			CHECK(object.velocity.y == Approx(0.0f).margin(0.001f));
			CHECK(object.velocity.x > 0.0f);
		}
	}
}

TEST_CASE("the first room's robots never fire; the next room's fire at the scout, and a shot that reaches it costs a life", "[robothalls]")
{
	Play play;
	play.begin(false);
	for (int frame = 0; frame < 600; ++frame) { play.standingFrame(); }
	CHECK(play.alive("robotshot") == 0);

	// In room two, within ten seconds a robot has fired.
	play.leaveByTheLeft();
	REQUIRE(play.room() == 2);
	bool fired = false;
	for (int frame = 0; frame < 600 && !fired; ++frame)
	{
		play.standingFrame();
		fired = play.alive("robotshot") > 0;
	}
	REQUIRE(fired);

	// Straight at it (<aim>), along one of the eight ways it is lined up on:
	// towards its middle.
	Object* shot = nullptr;
	for (auto& object : play.game.getCurrentObjects())
	{
		if (object.objClass == "robotshot" && object.isVisible) { shot = &object; break; }
	}
	REQUIRE(shot);
	const Vector2f toScout = (play.scout().position + play.scout().size * 0.5f) - (shot->position + shot->size * 0.5f);
	const float along = (toScout.x * shot->velocity.x + toScout.y * shot->velocity.y)
		/ (std::hypot(toScout.x, toScout.y) * std::hypot(shot->velocity.x, shot->velocity.y));
	CHECK(along > 0.99f);

	// Nothing else fires while this is looked at: the robots' waits are random,
	// and another robot's shot would come out of the pool in the very slot this
	// one is put away into (which is what made this test fail one run in fifty).
	for (auto& object : play.game.getCurrentObjects())
	{
		if (auto* clocks = play.game.clocksOf(object)) for (auto& timer : *clocks) { timer.counting = true; timer.secondsLeft = 100000.0; }
	}

	// And one that meets the scout ends a life (a wall in the way would do as much).
	play.scout().variable.at("lives") = 3.0f;
	play.scout().position = { shot->position.x - 4.0f, shot->position.y - 8.0f };
	const std::string shotName = shot->name;
	play.frames(3);
	CHECK(play.state() == "zapped");
	play.frames(90); // zapped first, the room standing still
	CHECK(play.lives() < 3.0f);
	CHECK_FALSE(play.game.find(shotName));
}

TEST_CASE("robots fire more often, and the warden comes sooner, the deeper the scout has gone", "[robothalls]")
{
	// A robot's wait is worked out when its timer starts, from player.depth:
	// between 2.75 and 6.5 seconds at depth 1, between 0.8 and 2 at depth 12
	// (every robot's first wait starts on the first frame of the room, so
	// the depth is given before the scout goes into room two and it counts one
	// more). The warden's wait is 14 seconds, less the depth, but never under 6.
	const auto firstShot = [](float depth)
	{
		Play play;
		play.game.addTo({ "player", "depth" }, depth);
		play.begin(false);
		play.leaveByTheLeft();
		int frame = 0;
		while (play.alive("robotshot") == 0 && frame < 1000)
		{
			play.standingFrame();
			++frame;
		}
		return frame;
	};
	CHECK(firstShot(0.0f) >= 155);
	CHECK(firstShot(11.0f) <= 2 * 60 + 2);

	const auto wardenAt = [](float depth)
	{
		Play play;
		play.game.addTo({ "player", "depth" }, depth);
		play.begin();
		int frame = 0;
		while (!play.object("warden").isVisible && frame < 2000)
		{
			play.frames(1);
			++frame;
		}
		return frame;
	};
	CHECK(wardenAt(0.0f) == Approx(14 * 60).margin(2));
	CHECK(wardenAt(5.0f) == Approx(9 * 60).margin(2));
	CHECK(wardenAt(20.0f) == Approx(6 * 60).margin(2));
}

// ------------------------------------------------------------ rooms and exits

TEST_CASE("walking through a gap leaves the room: the next room, the scout in at the side opposite, that doorway shut", "[robothalls]")
{
	Play play;
	play.begin();
	REQUIRE(play.room() == 1);
	const auto shut = [&](const char* door) { return play.object(door).isVisible; };
	for (const char* door : { "northdoor", "southdoor", "westdoor", "eastdoor" }) { CHECK_FALSE(shut(door)); }

	// Out by the left, in at the right, with the right-hand doorway shut.
	play.leaveByTheLeft();
	CHECK(play.room() == 2);
	CHECK(play.variable("depth") == 1.0f);
	CHECK(play.lives() == 3.0f);
	CHECK(play.scout().position.x > 500.0f);
	CHECK(play.scout().position.y == Approx(233));
	CHECK(shut("eastdoor"));
	CHECK_FALSE(shut("westdoor"));

	// Out by the top, in at the bottom of the room below; the doorway before
	// opens again.
	play.leaveByTheTop();
	CHECK(play.room() == 4);
	CHECK(play.scout().position.x == Approx(277));
	CHECK(play.scout().position.y > 380.0f);
	CHECK(shut("southdoor"));
	CHECK_FALSE(shut("eastdoor"));

	// East of the bottom right is the bottom left, round the side.
	play.leaveByTheRight();
	CHECK(play.room() == 3);
	CHECK(play.scout().position.x < 40.0f);
	CHECK(shut("westdoor"));

	// South of the bottom left is the top left, round the bottom.
	play.leaveByTheBottom();
	CHECK(play.room() == 1);
	CHECK(play.scout().position.y < 100.0f);
	CHECK(shut("northdoor"));
	CHECK(play.variable("depth") == 4.0f);
	CHECK(play.lives() == 3.0f);

	// The shut doorway is live like the walls.
	play.scout().position.y = mazeTop + 20.0f;
	play.walk(KeyCode::W, 4);
	play.frames(90); // zapped first, the room standing still
	CHECK(play.lives() == 2.0f);
	CHECK(play.room() == 1);
}

TEST_CASE("only the room the scout is in plays: the others' robots are away and stand still", "[robothalls]")
{
	Play play;
	play.begin();
	play.leaveByTheLeft();
	REQUIRE(play.room() == 2);

	Object& left = play.object(Play::robot(1, 1));
	CHECK(play.game.isAway(left));
	CHECK_FALSE(play.game.isShown(left));
	CHECK(play.game.isShown(play.object(Play::robot(2, 1))));
	CHECK_FALSE(play.game.isShown(play.object(Play::inRoom(1, "maze.post.1"))));
	CHECK(play.game.isShown(play.object(Play::inRoom(2, "maze.post.1"))));

	const Vector2f robotBefore = left.position;
	play.frames(60);
	CHECK(left.position.x == robotBefore.x);
	CHECK(left.position.y == robotBefore.y);
}

TEST_CASE("a room left keeps where it was, and is put back as it started when the scout comes in again", "[robothalls]")
{
	Play play;
	play.begin(false);

	// Room one's first robot walks off from where it started.
	Object& robot = play.object(Play::robot(1, 1));
	const Vector2f started = robot.position;
	play.frames(200);
	play.scout().variable.at("lives") = 3.0f;

	// Away, it stands where it was left.
	play.leaveByTheLeft();
	REQUIRE(play.room() == 2);
	const Vector2f left = robot.position;
	REQUIRE(std::hypot(left.x - started.x, left.y - started.y) > 10.0f);
	play.frames(60);
	CHECK(robot.position.x == Approx(left.x));
	CHECK(robot.position.y == Approx(left.y));

	// Round the four rooms, the way out of room three puts room one back: the
	// robot is at its start again, and stands there a while.
	for (int step = 0; step < 3; ++step) { play.leaveForTheNext(); }
	REQUIRE(play.room() == 1);
	CHECK(robot.position.x == Approx(started.x).margin(4));
	CHECK(robot.position.y == Approx(started.y).margin(4));
}

TEST_CASE("a room with no robot left pays ten more for each destroyed in it, and leaving puts the count back", "[robothalls]")
{
	Play play;
	play.begin();

	// Two of room one's three gone is only fifty each.
	play.game.addTo({ "player", "kills" }, 2.0f);
	play.frames(2);
	CHECK(play.score() == 0.0f);

	// Leaving forgets them: room two counts its own.
	play.leaveByTheLeft();
	REQUIRE(play.room() == 2);
	CHECK(play.variable("kills") == 0.0f);

	// All four of room two gone.
	play.killRobots(2);
	play.game.addTo({ "player", "kills" }, 4.0f);
	play.frames(2);
	CHECK(play.score() == 40.0f);
	CHECK(play.variable("kills") == 0.0f);
	play.frames(10);
	CHECK(play.score() == 40.0f);
}

TEST_CASE("three shots at three robots clear room one and make the bonus", "[robothalls]")
{
	Play play;
	play.begin();

	for (int member = 1; member <= 3; ++member)
	{
		const std::string name = Play::robot(1, member);
		REQUIRE(play.object(name).isVisible);
		play.shootRobot(name);
		CHECK_FALSE(play.object(name).isVisible);
	}
	play.frames(2);
	CHECK(play.robotsLeft(1) == 0);
	CHECK(play.score() == 3 * 50.0f + 30.0f);
}

TEST_CASE("coming round again, the rooms have their robots back", "[robothalls]")
{
	Play play;
	play.begin();
	play.killRobots(1);
	REQUIRE(play.robotsLeft(1) == 0);

	for (int step = 0; step < 4; ++step) { play.leaveForTheNext(); }
	REQUIRE(play.room() == 1);
	CHECK(play.robotsLeft(1) == 3);
}

// ----------------------------------------------------------------- the warden

TEST_CASE("the warden turns up after a while, and one touch costs the scout a life", "[robothalls]")
{
	Play play;
	play.begin();
	Object& warden = play.object("warden");
	CHECK_FALSE(warden.isVisible);

	play.frames(13 * 60);
	CHECK_FALSE(warden.isVisible);
	play.frames(2 * 60);
	REQUIRE(warden.isVisible);

	// It comes for the scout (<chase>), and meeting it is the end of one life.
	const auto apart = [&] { return std::hypot(warden.position.x - play.scout().position.x, warden.position.y - play.scout().position.y); };
	const float before = apart();
	play.frames(30);
	CHECK(apart() < before - 25.0f);
	play.placeScout(0, 1);
	warden.position = { play.scout().position.x + 20.0f, play.scout().position.y - 2.0f };
	warden.velocity = { 0.0f, 0.0f };
	play.walk(KeyCode::D, 4);
	play.frames(90); // zapped first, the room standing still
	CHECK(play.lives() == 2.0f);
}

TEST_CASE("each room's wait for the warden starts when the scout comes in", "[robothalls]")
{
	Play play;
	play.begin();

	// Ten seconds in room one, then into room two at depth one: its wait is
	// thirteen seconds from the door, not what was left of room one's.
	play.frames(10 * 60);
	play.leaveByTheLeft();
	REQUIRE(play.room() == 2);
	Object& warden = play.object("warden");
	REQUIRE_FALSE(warden.isVisible);
	int frame = 0;
	while (!warden.isVisible && frame < 2000)
	{
		play.frames(1);
		++frame;
	}
	CHECK(frame == Approx(13 * 60).margin(6));
}

TEST_CASE("the warden comes at once and faster when every robot is gone, goes when the scout leaves, and cannot be shot", "[robothalls]")
{
	Play play;
	play.begin();
	CHECK_FALSE(play.object("warden").isVisible);

	play.killRobots(1);
	play.frames(2);
	REQUIRE(play.object("warden").isVisible);
	CHECK(play.object("warden").variable.at("speed") == Approx(120.0f)); // and faster than when it lingers

	// It goes when the scout leaves the room, and room two's robots keep it away.
	play.leaveByTheLeft();
	CHECK(play.room() == 2);
	CHECK(play.object("warden").variable.at("speed") == Approx(66.0f)); // and it is slow again
	CHECK_FALSE(play.object("warden").isVisible);
	play.frames(2);
	CHECK_FALSE(play.object("warden").isVisible);

	// A shot meeting it is put away and it stays.
	Object& warden = play.object("warden");
	warden.isVisible = true;
	warden.collisionsOn = true;
	warden.velocity = { 0.0f, 0.0f };
	play.placeScout(0, 1);
	warden.position = { play.scout().position.x + 60.0f, play.scout().position.y - 2.0f };
	play.walk(KeyCode::D, 1);
	play.tap(KeyCode::Space);
	play.frames(40);
	CHECK(warden.isVisible);
	CHECK(play.alive("bullet") == 0);
	CHECK(play.lives() == 3.0f);
}

// ------------------------------------------------------------- score and lives

TEST_CASE("an extra life at every two thousand points", "[robothalls]")
{
	Play play;
	play.begin();

	// A robot is fifty points; the fortieth makes the scout.
	play.scout().variable.at("lifepoints") = 1950.0f;
	play.shootRobot(Play::robot(1, 1));
	CHECK(play.lives() == 4.0f);
	CHECK(play.variable("lifepoints") == 0.0f);
	play.frames(10);
	CHECK(play.lives() == 4.0f);
}

TEST_CASE("no lives left is game over, over the room standing still, and Space plays again", "[robothalls]")
{
	Play play;
	play.begin();
	play.leaveByTheLeft();
	REQUIRE(play.room() == 2);

	play.scout().variable.at("lives") = 1.0f;
	play.touchTheWall();
	play.frames(92);
	CHECK(play.state() == "over");
	CHECK(play.game.isStill(play.object(Play::inRoom(2, "maze.post.1"))));
	CHECK(play.game.isShown(play.object("gameover")));
	CHECK(play.game.isStill(play.object("score")));

	play.tap(KeyCode::Space);
	CHECK(play.state() == "title");
	CHECK(play.lives() == 3.0f);
	CHECK(play.score() == 0.0f);
	CHECK(play.variable("depth") == 0.0f);
	CHECK(play.robotsLeft(1) == 3);
	CHECK(play.game.currentScene("playing") == "playing.room1");
}

TEST_CASE("Pause pauses over the room standing still, and only Pause carries on", "[robothalls]")
{
	Play play;
	play.begin(false);

	play.tap(KeyCode::Pause);
	CHECK(play.state() == "paused");
	const std::string robot = Play::robot(1, 1);
	const Vector2f standing = play.object(robot).position;
	play.frames(60);
	CHECK(play.object(robot).position.x == standing.x);

	// The room, the scout and the score are drawn still under PAUSED.
	CHECK(play.game.isStill(play.object(robot)));
	CHECK(play.game.isStill(play.scout()));
	CHECK(play.game.isStill(play.object(Play::inRoom(1, "maze.post.1"))));
	CHECK_FALSE(play.game.isStill(play.object(Play::inRoom(2, "maze.post.1"))));
	CHECK(play.game.isShown(play.object("paused")));
	CHECK(play.game.isStill(play.object("score")));

	play.tap(KeyCode::Space);
	CHECK(play.state() == "paused");
	play.tap(KeyCode::Pause);
	CHECK(play.state() == "playing");
}
