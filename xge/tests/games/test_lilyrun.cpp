// test_lilyrun.cpp
// XML Game Engine
// author: beefviper
// date: Sept 30, 2026
//
// Catch2 tests for games/descriptions/lilyrun.xml, played frame by frame by a real
// xge::Game with no window: the verbs it needed (hop, ride, wrap, dec, the
// atmost condition, collision rules with unless=, and inc/dec/reset in a rule
// about another object) and the game they make up.
//
// Window::init() normally measures each object's size once a backend exists;
// a Game built on its own has {0, 0}, so measure() gives every shape the size
// its sprite implies, which is what the backends would measure too.

#include "play/executor.h"
#include "engine/engine.h"
#include "game/game.h"
#include "load/xml.h"
#include "window/null.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <cmath>
#include <memory>

using namespace xge;

namespace
{
	constexpr float kCell = 48.0f;
	constexpr float kInsetX = 4.0f;
	constexpr float kInsetY = 8.0f;
	constexpr float kWindowWidth = 624.0f;

	// The duckling's own place on a grid of cells.
	Vector2f cellPosition(float column, float row)
	{
		return { column * kCell + kInsetX, row * kCell + kInsetY };
	}

	void measure(Game& game)
	{
		for (auto& object : game.getCurrentObjects())
		{
			object.size = measureShapeSize(object.drawn.picture);
		}
	}

	// A game in the "playing" state, ready to be stepped a frame at a time.
	struct Table
	{
		Game game{ "descriptions/lilyrun.xml" };
		CommandExecutor executor{ game };

		Table()
		{
			measure(game);
			game.setCurrentState("playing");
		}

		Object& duckling() { return game.object("duckling"); }
		float lives() { return duckling().variable.at("lives"); }
		float score() { return duckling().variable.at("score"); }
		float homes() { return duckling().variable.at("homes"); }

		void hop(const char* direction)
		{
			executor.executeInput(Command{ CmdTriggerAction{ "duckling", direction } }, true);
			executor.executeInput(Command{ CmdTriggerAction{ "duckling", direction } }, false);
		}

		void frames(int count)
		{
			for (int i = 0; i < count; ++i) { game.updateObjects(xge::kSixtieth); }
		}

		// Puts the duckling in a cell and lets it settle, nothing else moving it.
		void place(float column, float row)
		{
			duckling().position = cellPosition(column, row);
		}

		bool atStart()
		{
			return duckling().position.x == game.startOf(duckling()).position.x && duckling().position.y == game.startOf(duckling()).position.y;
		}
	};

}

TEST_CASE("lilyrun.xml loads with a duckling, five nests and three lives", "[lilyrun]")
{
	Table table;

	CHECK(table.lives() == 3.0f);
	CHECK(table.score() == 0.0f);
	CHECK(table.duckling().position.x == cellPosition(6, 13).x);
	CHECK(table.duckling().position.y == cellPosition(6, 13).y);

	int nests = 0;
	int logs = 0;
	int hazards = 0;
	for (const auto& object : table.game.getCurrentObjects())
	{
		if (object.objClass == "nests") { ++nests; }
		if (object.objClass == "logs") { ++logs; }
		if (object.objClass == "hazard") { ++hazards; }
	}
	CHECK(nests == 5);
	CHECK(logs == 8 + 7); // logs, and lily pads
	CHECK(hazards == 14 + 1); // lorries and cars, and the reeds
}

TEST_CASE("lilyrun.xml loads under every XML backend, checked against the schema", "[lilyrun]")
{
	// The new attributes (unless, atmost) are in the schema, so the built-in
	// validator the other three backends use has to accept them as well.
	for (const XmlBackend backend : { XmlBackend::Xerces, XmlBackend::TinyXml2, XmlBackend::PugiXml, XmlBackend::RapidXml })
	{
		Game game{ readGame("descriptions/lilyrun.xml", backend) };
		const Object& duckling = game.object("duckling");
		CHECK(game.startOf(duckling).variable.at("lives") == 3.0f);

		// One rule with unless, and the condition with atmost, came through.
		bool unlessSeen = false;
		for (const auto& rule : duckling.kind->collisionData.others)
		{
			if (rule.unlessClass == "logs") { unlessSeen = true; }
		}
		CHECK(unlessSeen);

		game.setCurrentState("playing");
		REQUIRE(game.getCurrentState().conditions.size() == 3);
		CHECK(game.getCurrentState().conditions[0].compare == Compare::AtMost);
	}
}

TEST_CASE("a hop moves the duckling one cell, once", "[lilyrun][hop]")
{
	Table table;
	const Vector2f start = table.duckling().position;

	table.hop("up");
	table.frames(1);
	CHECK(table.duckling().position.x == start.x);
	CHECK(table.duckling().position.y == start.y - kCell);

	// Nothing keeps it going.
	table.frames(10);
	CHECK(table.duckling().position.y == start.y - kCell);
	CHECK(table.duckling().velocity.y == 0.0f);

	// (To the right: a car in the lane would take the duckling on the left.)
	table.hop("right");
	table.frames(1);
	CHECK(table.duckling().position.x == start.x + kCell);
	CHECK(table.lives() == 3.0f);
}

TEST_CASE("a hop that would leave the window is refused", "[lilyrun][hop]")
{
	Table table;

	table.place(0, 13);
	table.hop("left");
	table.frames(1);
	CHECK(table.duckling().position.x == cellPosition(0, 13).x);

	table.place(12, 13);
	table.hop("right");
	table.frames(1);
	CHECK(table.duckling().position.x == cellPosition(12, 13).x);

	table.place(6, 13);
	table.hop("down");
	table.frames(1);
	CHECK(table.duckling().position.y == cellPosition(6, 13).y);

	// Refused is not a loss.
	CHECK(table.lives() == 3.0f);
}

TEST_CASE("a held hop key hops once, and a state change never repeats it", "[lilyrun][hop][engine_input]")
{
	Game game{ "descriptions/lilyrun.xml" };
	measure(game);
	Engine engine(game, std::make_unique<NullWindow>());
	Object& duckling = game.object("duckling");
	const float startY = duckling.position.y;

	engine.handleKeyPressed(KeyCode::Num1); // title -> playing
	REQUIRE(game.getCurrentState().name == "playing");

	engine.handleKeyPressed(KeyCode::Up);
	game.updateObjects(xge::kSixtieth);
	CHECK(duckling.position.y == startY - kCell);

	// Still held: no more hops, however long.
	engine.handleKeyPressed(KeyCode::Up); // a repeat event
	for (int i = 0; i < 30; ++i) { game.updateObjects(xge::kSixtieth); }
	CHECK(duckling.position.y == startY - kCell);

	// Pause and come back with the key still down: it has to be pressed again.
	engine.handleKeyPressed(KeyCode::Pause);
	engine.handleKeyReleased(KeyCode::Pause);
	CHECK(game.getCurrentState().name == "paused");
	engine.handleKeyPressed(KeyCode::Pause);
	engine.handleKeyReleased(KeyCode::Pause);
	CHECK(game.getCurrentState().name == "playing");
	for (int i = 0; i < 5; ++i) { game.updateObjects(xge::kSixtieth); }
	CHECK(duckling.position.y == startY - kCell);

	// Let go and press again: one more hop.
	engine.handleKeyReleased(KeyCode::Up);
	engine.handleKeyPressed(KeyCode::Up);
	game.updateObjects(xge::kSixtieth);
	CHECK(duckling.position.y == startY - 2 * kCell);
}

TEST_CASE("a car takes a life and sends the duckling back to the start", "[lilyrun][collision]")
{
	Table table;
	Object& car = table.game.object("carrow12.1.1");

	// The duckling is put in the car's lane, right where the car is.
	table.duckling().position = { car.position.x, car.position.y };
	table.frames(1);
	CHECK(table.lives() == 3.0f); // the duckling goes flat first
	table.frames(100); // the duckling goes flat or splashes first

	CHECK(table.lives() == 2.0f);
	CHECK(table.atStart());
}

TEST_CASE("a car that only grazes the tips of the duckling's wings and feet misses it", "[lilyrun][collision][hitbox]")
{
	Table table;
	Object& car = table.game.object("carrow12.1.1");

	// Just over the car's lane, its legs 3 pixels into it: the car goes by underneath.
	table.duckling().position = { car.position.x, car.position.y - table.duckling().size.y + 3.0f };
	table.frames(10);
	CHECK(table.game.getCurrentState().name == "playing");
	CHECK(table.duckling().isVisible);
}

TEST_CASE("the duckling is safe on the path and the grass while the traffic goes by", "[lilyrun][collision]")
{
	Table table;

	table.frames(900); // fifteen seconds of traffic past the path
	CHECK(table.lives() == 3.0f);

	table.place(6, 7);
	table.frames(900);
	CHECK(table.lives() == 3.0f);
	CHECK(table.duckling().position.x == cellPosition(6, 7).x);
}

TEST_CASE("hopping into the river with no log there costs a life", "[lilyrun][river]")
{
	Table table;

	// Row 5 has logs at 0, 252 and 504, 132 long: 180 is between the first two.
	table.duckling().position = { 180.0f, cellPosition(0, 6).y };
	table.hop("up");
	table.frames(1);
	table.frames(100); // the duckling goes flat or splashes first

	CHECK(table.lives() == 2.0f);
	CHECK(table.atStart());
}

TEST_CASE("hopping onto a log is safe, and the duckling rides it", "[lilyrun][river][ride]")
{
	Table table;
	const Object& log = table.game.object("logrow5.1.1"); // 132 long, +1 a frame

	table.duckling().position = { log.position.x + 40.0f, cellPosition(0, 6).y };
	table.hop("up");
	table.frames(1);

	REQUIRE(table.lives() == 3.0f);
	const float landed = table.duckling().position.x;

	table.frames(20);
	CHECK(table.lives() == 3.0f);
	CHECK(table.duckling().position.x == Catch::Approx(landed + 20.0f * log.velocity.x / 60.0f).margin(0.01f));
	CHECK(table.duckling().position.y == cellPosition(0, 5).y);
}

TEST_CASE("riding a log off the side of the screen costs a life", "[lilyrun][river][ride]")
{
	Table table;
	Object& log = table.game.object("logrow5.3.1"); // heading right
	log.position.x = 480.0f;

	// Hop up onto its first cells, as far right as a hop can go.
	table.duckling().position = { 580.0f, cellPosition(0, 6).y };
	table.hop("up");
	table.frames(1);
	REQUIRE(table.lives() == 3.0f);
	REQUIRE(table.duckling().position.x > log.position.x);

	// Ridden right until the duckling's side crosses the edge of the screen.
	for (int i = 0; i < 40 && table.duckling().isVisible; ++i) { table.frames(1); }
	CHECK_FALSE(table.duckling().isVisible);
	table.frames(100); // the duckling goes flat or splashes first
	CHECK(table.lives() == 2.0f);
	CHECK(table.atStart());
}

TEST_CASE("the reeds cost a life", "[lilyrun][collision]")
{
	Table table;

	table.place(3, 2); // under the reeds between the first two nests
	table.hop("up");
	table.frames(1);
	table.frames(100); // the duckling goes flat or splashes first

	CHECK(table.lives() == 2.0f);
	CHECK(table.atStart());
}

TEST_CASE("reaching a nest scores, fills it and sends the duckling back; a filled nest is a loss", "[lilyrun][nests]")
{
	Table table;
	Object& nest = table.game.object("nests.1.1");
	REQUIRE(nest.lookName() == "empty");

	table.place(2, 2);
	table.hop("up");
	table.frames(1);

	CHECK(table.homes() == 1.0f);
	CHECK(table.score() == 50.0f + 10.0f * 40.0f); // and ten for every second left
	CHECK(table.lives() == 3.0f);
	CHECK(table.atStart());
	CHECK(nest.lookName() == "home");

	table.place(2, 2);
	table.hop("up");
	table.frames(1);
	table.frames(100); // the duckling goes flat or splashes first
	CHECK(table.homes() == 1.0f);
	CHECK(table.lives() == 2.0f);
	CHECK(table.atStart());
}

TEST_CASE("a lily pad that has sunk drowns the duckling on it", "[lilyrun][river]")
{
	Table table;
	Object& lily = table.game.object("lilyrow3.1.1");
	lily.velocity = { 0.0f, 0.0f };
	lily.position.x = 200.0f;

	table.duckling().position = { 220.0f, cellPosition(0, 3).y };
	table.frames(1);
	REQUIRE(table.lives() == 3.0f);

	table.frames(10);
	CHECK(table.lives() == 3.0f);
	lily.velocity = { 0.0f, 0.0f };

	// Up for three and a half seconds, then under: the duckling goes with it.
	table.frames(210);
	CHECK(lily.lookName() == "under");
	table.frames(100); // the duckling goes flat or splashes first
	CHECK(table.lives() == 2.0f);
	// Back at the start (the lily pad's rule ran first; the duckling's own rule to ride
	// it still lends it that frame's drift, so x is within a frame's ride).
	CHECK(table.duckling().position.y == table.game.startOf(table.duckling()).position.y);
	CHECK(std::abs(table.duckling().position.x - table.game.startOf(table.duckling()).position.x) <= 2.0f);
}

TEST_CASE("the time runs out a duckling", "[lilyrun][timers]")
{
	Table table;
	table.frames(60 * 40 + 2 + 100);
	CHECK(table.lives() == 2.0f);
	CHECK(table.game.object("clock").variable.at("time") >= 39.0f);
}

TEST_CASE("all five nests is a win", "[lilyrun][nests]")
{
	Table table;

	for (int i = 0; i < 5; ++i)
	{
		CHECK(table.game.getCurrentState().name == "playing");
		table.place(static_cast<float>(2 + 2 * i), 2);
		table.hop("up");
		table.frames(1);
	}

	CHECK(table.homes() == 5.0f);
	CHECK(table.game.getCurrentState().name == "over");
	CHECK(table.game.object("over.message").lookName() == "won");
}

TEST_CASE("running out of lives is game over, and space starts again", "[lilyrun][conditions]")
{
	Table table;

	for (int i = 0; i < 3; ++i)
	{
		CHECK(table.game.getCurrentState().name == "playing");
		table.place(3, 2);
		table.hop("up"); // into the reeds
		table.frames(100);
	}

	CHECK(table.lives() == 0.0f);
	CHECK(table.game.getCurrentState().name == "over");
	CHECK(table.game.object("over.message").lookName() == "lost");

	table.executor.executeInput(Command{ CmdReset{} }, true);
	CHECK(table.game.getCurrentState().name == "title");
	CHECK(table.lives() == 3.0f);
	CHECK(table.score() == 0.0f);
}

TEST_CASE("dec takes a life off the bound text as well as the variable", "[lilyrun][dec]")
{
	Table table;

	// The duckling is the playing state's own, so its full name is the one a
	// <dec variable="duckling.lives" /> in the game is loaded as.
	table.game.addTo({ "playing.duckling", "lives" }, -1.0f);
	CHECK(table.lives() == 2.0f);
	CHECK(table.game.object("lives").drawn.picture->text == "LIVES 2");

	table.game.addTo({ "playing.duckling", "lives" });
	CHECK(table.lives() == 3.0f);
	CHECK(table.game.object("lives").drawn.picture->text == "LIVES 3");
}

TEST_CASE("cars, lorries and logs loop round the screen without losing their spacing", "[lilyrun][wrap]")
{
	Table table;

	struct Lane { const char* prefix; int count; };
	const Lane lanes[] = {
		{ "truckrow8", 2 }, { "carrow9", 2 }, { "carrow10", 4 }, { "carrow11", 3 }, { "carrow12", 3 },
		{ "logrow2", 3 }, { "lilyrow3", 4 }, { "logrow4", 2 }, { "logrow5", 3 }, { "lilyrow6", 3 },
	};

	const auto lane = [&](const Lane& l)
	{
		std::vector<Object*> members;
		for (int i = 0; i < l.count; ++i)
		{
			members.push_back(&table.game.object(std::string(l.prefix) + "." + std::to_string(i + 1) + ".1"));
		}
		return members;
	};

	// Positions in a lane's own loop: the distance from the first member,
	// modulo the length of the loop.
	const auto spacing = [](const std::vector<Object*>& members)
	{
		const float loop = kWindowWidth + members[0]->size.x;
		std::vector<float> gaps;
		for (std::size_t i = 1; i < members.size(); ++i)
		{
			gaps.push_back(std::fmod(members[i]->position.x - members[0]->position.x + 2 * loop, loop));
		}
		return gaps;
	};

	std::vector<std::vector<float>> before;
	for (const auto& l : lanes) { before.push_back(spacing(lane(l))); }

	for (int frame = 0; frame < 2000; ++frame)
	{
		table.frames(1);

		for (const auto& l : lanes)
		{
			for (const Object* member : lane(l))
			{
				REQUIRE(member->position.x > -member->size.x - 4.0f);
				REQUIRE(member->position.x < kWindowWidth + 4.0f);
			}
		}
	}

	for (std::size_t i = 0; i < std::size(lanes); ++i)
	{
		const auto after = spacing(lane(lanes[i]));
		REQUIRE(after.size() == before[i].size());
		for (std::size_t g = 0; g < after.size(); ++g)
		{
			INFO(lanes[i].prefix);
			// Everything moves at one speed, so the gaps are the same to within
			// what a float adds up over two thousand frames.
			CHECK(std::abs(after[g] - before[i][g]) < 0.5f);
		}
	}
}

TEST_CASE("an object only wraps once it has gone right off the screen", "[lilyrun][wrap]")
{
	Table table;
	Object& car = table.game.object("carrow9.1.1"); // 40 wide, +3.2 a frame

	car.position.x = kWindowWidth - 20.0f; // still partly in view
	table.frames(1);
	CHECK(car.position.x == kWindowWidth - 20.0f + 3.2f);

	car.position.x = kWindowWidth + 1.0f; // gone, still heading right
	table.frames(1);
	CHECK(car.position.x == kWindowWidth + 1.0f - (kWindowWidth + 40.0f) + 3.2f);

	Object& other = table.game.object("carrow10.1.1"); // heading left, -1.6
	other.position.x = -40.0f - 2.0f; // gone off the left
	table.frames(1);
	CHECK(other.position.x == -42.0f + (kWindowWidth + 40.0f) - 1.6f);
}

TEST_CASE("each state has its own objects: the title, the board, the signs", "[lilyrun][states]")
{
	Game game{ "descriptions/lilyrun.xml" };
	game.setCurrentState("title");
	CHECK(game.isShown(game.object("title")));
	CHECK_FALSE(game.isShown(game.object("duckling")));
	CHECK_FALSE(game.isStill(game.object("duckling")));

	game.pushState("playing");
	CHECK(game.object("duckling").name == "playing.duckling");
	CHECK(game.object("carrow9.1.1").name == "playing.carrow9.1.1");
	CHECK(game.isShown(game.object("duckling")));
	CHECK(game.isShown(game.object("carrow9.1.1")));
	CHECK(game.isShown(game.object("lives")));
	CHECK_FALSE(game.isShown(game.object("title")));
	CHECK_FALSE(game.isShown(game.object("paused.paused")));
}

TEST_CASE("paused, the board is drawn still underneath and nothing on it moves", "[lilyrun][states]")
{
	Table table;
	Object& car = table.game.object("carrow9.1.1"); // +3.2 a frame
	const float x = car.position.x;

	table.game.pushState("paused");
	table.frames(30);
	CHECK(car.position.x == x);
	CHECK(table.game.isStill(car));
	CHECK(table.game.isStill(table.duckling()));
	CHECK(table.game.isShown(table.game.object("paused.paused")));

	table.game.popState();
	table.frames(1);
	CHECK(table.game.isShown(car));
	CHECK(car.position.x == x + 3.2f);
}

TEST_CASE("game over and the win draw the board still, with their own words over it", "[lilyrun][states]")
{
	Table table;
	for (int i = 0; i < 3; ++i)
	{
		table.place(3, 2);
		table.hop("up"); // into the reeds
		table.frames(100);
	}
	REQUIRE(table.game.getCurrentState().name == "over");
	CHECK(table.game.object("over.message").lookName() == "lost");
	CHECK(table.game.isStill(table.duckling()));
	CHECK(table.game.isStill(table.game.object("nests.1.1")));
	CHECK(table.game.isShown(table.game.object("over.message")));
	CHECK(table.game.isShown(table.game.object("over.continue")));

	Table won;
	for (int i = 0; i < 5; ++i)
	{
		won.place(static_cast<float>(2 + 2 * i), 2);
		won.hop("up");
		won.frames(1);
	}
	REQUIRE(won.game.getCurrentState().name == "over");
	CHECK(won.game.object("over.message").lookName() == "won");
	CHECK(won.game.isStill(won.duckling()));
	CHECK(won.game.isStill(won.game.object("nests.5.1")));
	CHECK(won.game.isShown(won.game.object("over.message")));
	CHECK(won.game.isShown(won.game.object("over.continue")));
}
