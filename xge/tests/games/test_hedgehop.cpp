// test_hedgehop.cpp
// XML Game Engine
// author: beefviper
// date: Sept 30, 2026
//
// Catch2 tests for games/descriptions/hedgehop.xml, played frame by frame by a real
// xge::Game with no window. Hedgehop is written with verbs the language already
// had (hop, wrap, reset, inc, an atleast condition), so these tests are about
// the game those make up: two hedgehogs crossing ten lanes of traffic as often
// as they can before the clock runs out; a hedgehog hit is knocked back a lane.
//
// Window::init() normally measures each object's size once a backend exists;
// measure() gives every shape the size its sprite implies instead.

#include "play/executor.h"
#include "engine/engine.h"
#include "game/game.h"
#include "window/null.h"

#include <catch2/catch_test_macros.hpp>

#include <memory>
#include <string>
#include <vector>

using namespace xge;

namespace
{
	constexpr float kCell = 50.0f;
	constexpr float kInset = 9.0f;
	constexpr float kWindowWidth = 800.0f;

	void measure(Game& game)
	{
		for (auto& object : game.getCurrentObjects())
		{
			object.size = measureShapeSize(object.drawn.picture);
		}
	}

	// The top of a hedgehog standing in a row.
	float rowY(int row) { return static_cast<float>(row) * kCell + kInset; }
	// The top of the cars in a lane.
	float laneY(int row) { return static_cast<float>(row) * kCell + 11.0f; }

	struct Table
	{
		Game game{ "descriptions/hedgehop.xml" };
		CommandExecutor executor{ game };

		Table()
		{
			measure(game);
			game.setCurrentState("playing");
		}

		Object& hedgehog(int player) { return game.object("hedgehog" + std::to_string(player)); }
		float score(int player) { return hedgehog(player).variable.at("score"); }

		void hop(int player, const char* direction)
		{
			const std::string name = "hedgehog" + std::to_string(player);
			executor.executeInput(Command{ CmdTriggerAction{ name, direction } }, true);
			executor.executeInput(Command{ CmdTriggerAction{ name, direction } }, false);
		}

		void timeUp(float one, float two)
		{
			hedgehog(1).variable.at("score") = one;
			hedgehog(2).variable.at("score") = two;
			game.object("clock").variable.at("seconds") = 0.0f;
			frames(2);
		}

		void frames(int count)
		{
			for (int i = 0; i < count; ++i) { game.updateObjects(xge::kSixtieth); }
		}

		// Every car and bus parked far off to the left, so a test about the
		// hedgehogs is not about the traffic.
		void clearTraffic()
		{
			for (auto& object : game.getCurrentObjects())
			{
				if (object.objClass == "traffic")
				{
					object.position.x = -5000.0f;
					object.velocity = { 0.0f, 0.0f };
				}
			}
		}

		bool atStart(int player)
		{
			return hedgehog(player).position.x == game.startOf(hedgehog(player)).position.x
				&& hedgehog(player).position.y == game.startOf(hedgehog(player)).position.y;
		}
	};

}

TEST_CASE("hedgehop.xml loads two hedgehogs at the bottom and ten lanes of traffic", "[hedgehop]")
{
	Table table;

	CHECK(table.score(1) == 0.0f);
	CHECK(table.score(2) == 0.0f);
	CHECK(table.hedgehog(1).position.y == rowY(11));
	CHECK(table.hedgehog(2).position.y == rowY(11));
	// Each in its own half of the road.
	CHECK(table.hedgehog(1).position.x + table.hedgehog(1).size.x / 2.0f == kWindowWidth / 4.0f);
	CHECK(table.hedgehog(2).position.x + table.hedgehog(2).size.x / 2.0f == kWindowWidth * 3.0f / 4.0f);

	int traffic = 0;
	for (const auto& object : table.game.getCurrentObjects())
	{
		if (object.objClass == "traffic") { ++traffic; }
	}
	CHECK(traffic == 2 * 2 + 8 * 3); // two lanes of two buses and lorries, eight of three cars
}

TEST_CASE("each lane sits in its own row, the top five driving left and the bottom five right", "[hedgehop]")
{
	Table table;

	for (int row = 1; row <= 10; ++row)
	{
		const std::string lane = "lane" + std::to_string(row);
		const Object& first = table.game.object(lane + ".1.1");
		INFO(lane);
		CHECK(first.position.y == laneY(row));
		CHECK(first.velocity.y == 0.0f);
		CHECK((first.velocity.x < 0.0f) == (row <= 5));

		// Everything in a lane shares its row and speed.
		for (int member = 2; member <= 3; ++member)
		{
			const std::string name = lane + "." + std::to_string(member) + ".1";
			bool found = false;
			for (const auto& object : table.game.getCurrentObjects())
			{
				if (object.name == "playing." + name) { found = true; } // the playing state's own
			}
			if (!found) { continue; }
			const Object& other = table.game.object(name);
			CHECK(other.position.y == first.position.y);
			CHECK(other.velocity.x == first.velocity.x);
		}
	}
}

TEST_CASE("traffic loops: a car that has left one side comes in from the other", "[hedgehop][wrap]")
{
	Table table;

	// Lane 7 heads right, lane 1 heads left.
	Object& rightward = table.game.object("lane7.1.1");
	rightward.position.x = kWindowWidth + 1.0f; // completely off the right side
	Object& leftward = table.game.object("lane1.1.1");
	leftward.position.x = -leftward.size.x - 1.0f; // completely off the left side
	table.frames(1);

	CHECK(rightward.position.x < 0.0f);
	CHECK(leftward.position.x > kWindowWidth - leftward.size.x - 10.0f);
}

TEST_CASE("a hop is one lane, once, and the bottom edge refuses it", "[hedgehop][hop]")
{
	Table table;
	table.clearTraffic();

	table.hop(1, "up");
	table.frames(1);
	CHECK(table.hedgehog(1).position.y == rowY(10));
	table.frames(10);
	CHECK(table.hedgehog(1).position.y == rowY(10)); // nothing keeps it going

	table.hop(1, "down");
	table.frames(1);
	CHECK(table.hedgehog(1).position.y == rowY(11));

	table.hop(1, "down"); // nothing below the start
	table.frames(1);
	CHECK(table.hedgehog(1).position.y == rowY(11));
}

TEST_CASE("the hedgehogs are driven separately", "[hedgehop][hop]")
{
	Table table;
	table.clearTraffic();

	table.hop(2, "up");
	table.frames(1);
	CHECK(table.hedgehog(2).position.y == rowY(10));
	CHECK(table.hedgehog(1).position.y == rowY(11));

	table.hop(1, "up");
	table.hop(1, "up");
	table.frames(1); // two hops in one frame keep the later one
	CHECK(table.hedgehog(1).position.y == rowY(10));
	CHECK(table.hedgehog(2).position.y == rowY(10));
}

TEST_CASE("crossing scores a point and sends the hedgehog back to the start", "[hedgehop]")
{
	Table table;
	table.clearTraffic();

	table.hedgehog(1).position.y = rowY(1);
	table.hop(1, "up");
	table.frames(1);

	CHECK(table.score(1) == 1.0f);
	CHECK(table.score(2) == 0.0f);
	CHECK(table.atStart(1));
	CHECK(table.game.object("score1").drawn.picture->text == "1");
	CHECK(table.game.object("score2").drawn.picture->text == "0");
	CHECK(table.game.getCurrentState().name == "playing");
}

TEST_CASE("being hit knocks the hedgehog back a lane and costs nothing else", "[hedgehop]")
{
	Table table;
	table.clearTraffic();
	table.hedgehog(2).variable.at("score") = 3.0f;

	// Halfway across, with a car of lane 5 on top of it.
	table.hedgehog(2).position.y = rowY(5);
	// (A pair in which nothing moves is not looked at, so the car keeps its lane's speed.)
	Object& car = table.game.object("lane5.1.1");
	car.position.x = table.hedgehog(2).position.x;
	car.velocity.x = -180.0f;
	table.frames(1);

	CHECK(table.hedgehog(2).position.y == rowY(6));
	CHECK(table.score(2) == 3.0f);
	CHECK(table.score(1) == 0.0f);
	CHECK(table.game.getCurrentState().name == "playing");
}

TEST_CASE("a hop onto a lane where a car is waiting is a hit", "[hedgehop][hop]")
{
	Table table;
	table.clearTraffic();

	Object& car = table.game.object("lane10.1.1");
	car.position.x = table.hedgehog(1).position.x - 5.0f; // over the hedgehog's column
	car.velocity = { 0.0f, 0.0f };
	table.hop(1, "up");
	table.frames(1);

	CHECK(table.atStart(1)); // it landed in the car's lane and was knocked straight back
}

TEST_CASE("the two hedgehogs do not get in each other's way", "[hedgehop]")
{
	Table table;
	table.clearTraffic();

	table.hedgehog(2).position = table.hedgehog(1).position;
	table.frames(5);

	CHECK(table.hedgehog(1).position.y == rowY(11));
	CHECK(table.hedgehog(2).position.y == rowY(11));
	CHECK(table.score(1) == 0.0f);
	CHECK(table.score(2) == 0.0f);
}

TEST_CASE("the clock counts down from 120, and the one with more crossings wins when it runs out", "[hedgehop]")
{
	{
		Table table;
		table.clearTraffic();
		CHECK(table.game.object("clock").variable.at("seconds") == 120.0f);
		table.frames(60);
		CHECK(table.game.object("clock").variable.at("seconds") == 119.0f);
		CHECK(table.game.getCurrentState().name == "playing");
	}
	{
		Table table;
		table.clearTraffic();
		table.timeUp(4.0f, 2.0f);
		CHECK(table.game.getCurrentState().name == "over");
		CHECK(table.game.object("over.winner").lookName() == "player1");
	}
	{
		Table table;
		table.clearTraffic();
		table.timeUp(1.0f, 3.0f);
		CHECK(table.game.getCurrentState().name == "over");
		CHECK(table.game.object("over.winner").lookName() == "player2");
	}
	{
		Table table;
		table.clearTraffic();
		table.timeUp(2.0f, 2.0f);
		CHECK(table.game.getCurrentState().name == "over");
		CHECK(table.game.object("over.winner").lookName() == "draw");
	}
}

TEST_CASE("space starts a new game from the end screen, with both scores and the clock back", "[hedgehop]")
{
	Table table;
	table.clearTraffic();
	table.timeUp(2.0f, 4.0f);
	REQUIRE(table.game.getCurrentState().name == "over");

	table.executor.executeInput(Command{ CmdReset{} }, true);

	CHECK(table.game.getCurrentState().name == "title");
	CHECK(table.score(1) == 0.0f);
	CHECK(table.score(2) == 0.0f);
	CHECK(table.game.object("score1").drawn.picture->text == "0");
	CHECK(table.game.object("score2").drawn.picture->text == "0");
	CHECK(table.game.object("clock").variable.at("seconds") == 120.0f);
	CHECK(table.game.object("over.winner").lookName() == "draw");
}

TEST_CASE("the keys drive the right hedgehog through the whole game", "[hedgehop][engine_input]")
{
	Game game{ "descriptions/hedgehop.xml" };
	measure(game);
	Engine engine(game, std::make_unique<NullWindow>());

	engine.handleKeyPressed(KeyCode::Num1); // title -> playing
	REQUIRE(game.getCurrentState().name == "playing");
	for (auto& object : game.getCurrentObjects())
	{
		if (object.objClass == "traffic") { object.position.x = -5000.0f; object.velocity = { 0.0f, 0.0f }; }
	}

	Object& one = game.object("hedgehog1");
	Object& two = game.object("hedgehog2");

	engine.handleKeyPressed(KeyCode::W);
	engine.handleKeyReleased(KeyCode::W);
	game.updateObjects(xge::kSixtieth);
	CHECK(one.position.y == rowY(10));
	CHECK(two.position.y == rowY(11));

	engine.handleKeyPressed(KeyCode::Up);
	engine.handleKeyReleased(KeyCode::Up);
	game.updateObjects(xge::kSixtieth);
	CHECK(two.position.y == rowY(10));
	CHECK(one.position.y == rowY(10));

	engine.handleKeyPressed(KeyCode::S);
	engine.handleKeyReleased(KeyCode::S);
	engine.handleKeyPressed(KeyCode::Down);
	engine.handleKeyReleased(KeyCode::Down);
	game.updateObjects(xge::kSixtieth);
	CHECK(one.position.y == rowY(11));
	CHECK(two.position.y == rowY(11));

	engine.handleKeyPressed(KeyCode::Pause);
	engine.handleKeyReleased(KeyCode::Pause);
	CHECK(game.getCurrentState().name == "paused");
	engine.handleKeyPressed(KeyCode::Pause);
	engine.handleKeyReleased(KeyCode::Pause);
	CHECK(game.getCurrentState().name == "playing");
}

TEST_CASE("a hedgehog that just keeps hopping up is hit by the traffic", "[hedgehop][play]")
{
	// Not a skilled player: hop up five times a second for a minute. Nothing
	// waits for a gap, so the traffic must knock it back at least once, or the
	// lanes are empty.
	Table table;
	int hits = 0;
	int crossings = 0;
	for (int frame = 0; frame < 60 * 60; ++frame)
	{
		const float previousY = table.hedgehog(1).position.y;
		const float previousScore = table.score(1);
		if (frame % 12 == 0) { table.hop(1, "up"); }
		table.frames(1);
		if (table.score(1) > previousScore) { ++crossings; }
		else if (table.hedgehog(1).position.y > previousY) { ++hits; } // knocked back
		if (table.game.getCurrentState().name != "playing") { break; }
	}

	CHECK(hits > 0);
	CHECK(hits + crossings > 0);
}

TEST_CASE("each state has its own objects: the title, the road, the signs", "[hedgehop][states]")
{
	Game game{ "descriptions/hedgehop.xml" };
	game.setCurrentState("title");
	CHECK(game.isShown(game.object("help.2")));
	CHECK_FALSE(game.isShown(game.object("hedgehog1")));

	game.pushState("playing");
	CHECK(game.object("hedgehog1").name == "playing.hedgehog1");
	CHECK(game.object("lane5.1.1").name == "playing.lane5.1.1");
	CHECK(game.isShown(game.object("lane5.1.1")));
	CHECK(game.isShown(game.object("score1")));
	CHECK_FALSE(game.isShown(game.object("help.2")));
}

TEST_CASE("paused and the endings draw the road still underneath, scores and all", "[hedgehop][states]")
{
	Table table;
	Object& car = table.game.object("lane2.1.1"); // a bus, -1.5 a frame
	const float x = car.position.x;

	table.game.pushState("paused");
	table.frames(30);
	CHECK(car.position.x == x);
	CHECK(table.game.isStill(car));
	CHECK(table.game.isStill(table.hedgehog(1)));
	CHECK(table.game.isShown(table.game.object("paused.paused")));
	table.game.popState();
	CHECK(table.game.isShown(car));

	table.timeUp(5.0f, 0.0f);
	REQUIRE(table.game.getCurrentState().name == "over");
	CHECK(table.game.isStill(table.game.object("score1")));
	CHECK(table.game.isStill(table.game.object("score2")));
	CHECK(table.game.isStill(car));
	CHECK(table.game.isShown(table.game.object("over.winner")));
	CHECK(table.game.object("over.winner").lookName() == "player1");
	CHECK(table.game.isShown(table.game.object("over.again")));
}
