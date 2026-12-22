// test_steering.cpp
// XML Game Engine
// author: beefviper
// date: Oct 17, 2026
//
// Catch2 tests for being pulled toward something (<pull>), turning toward
// it (<seek>, a homing missile), hopping on a diagonal (Cube Hop), hops that
// take time and hunting by hops (the hornet), and a control moving an object
// along a path (<track path>).

#include "scratch.h"
#include "engine/engine.h"
#include "game/game.h"
#include "play/collision.h"
#include "play/executor.h"
#include "play/geometry.h"
#include "play/maze.h"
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

		explicit Played(const std::string& file) : game(file), engine(game, std::make_unique<NullWindow>())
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
		// How many copies of a piece are in the game.
		int count(const std::string& piece)
		{
			int found = 0;
			for (const auto& object : game.getCurrentObjects())
			{
				if (object.exists && object.isCopy() && object.groupName.size() >= piece.size() && object.groupName.str().compare(object.groupName.size() - piece.size(), piece.size(), piece) == 0) { ++found; }
			}
			return found;
		}
	};

	// A game of one state, "playing", with these objects and these commands
	// on the space bar (and `paths` before them), written out to be played.
	class Scratch
	{
	public:
		Scratch(const std::string& objects, const std::string& onSpace, const std::string& paths = "")
		{
			std::ofstream out(path);
			out << "<game xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\" xsi:noNamespaceSchemaLocation=\"../xgedef.xsd\">"
				"<window name=\"steering\"><width>800</width><height>600</height><background>black</background>"
				"<framerate>60</framerate></window>"
				"<variables><variable name=\"unused\">0</variable></variables>" << paths <<
				"<states><state name=\"playing\"><objects>" << objects << "</objects>"
				"<inputs><input button=\"space\">" << onSpace << "</input></inputs></state></states></game>";
		}
		~Scratch() { std::filesystem::remove(path); }
		Scratch(const Scratch&) = delete;
		Scratch& operator=(const Scratch&) = delete;

		const std::string path = scratchName("descriptions/steering_scratch.xml");
	};

	std::string box(const std::string& name, float x, float y, const std::string& rest = "")
	{
		return "<object name=\"" + name + "\"><sprite><rectangle><width>10</width><height>10</height></rectangle></sprite>"
			"<position><x>" + std::to_string(x) + "</x><y>" + std::to_string(y) + "</y></position>" + rest + "</object>";
	}

	float length(const Vector2f& v) { return std::hypot(v.x, v.y); }
}

TEST_CASE("a turn toward a way goes no further than it is let, and keeps the speed", "[steering]")
{
	const Vector2f east{ 3, 0 };
	const Vector2f turned = turnedToward(east, { 0, 10 }, 10.0f);
	CHECK(length(turned) == Approx(3));
	CHECK(std::atan2(turned.y, turned.x) * 180.0f / 3.14159265f == Approx(10).margin(0.01));

	// Close enough, it goes straight there.
	const Vector2f straight = turnedToward(east, { 10, 1 }, 45.0f);
	CHECK(straight.y / straight.x == Approx(0.1f).margin(0.0001));

	// The short way round, and still stays still.
	CHECK(turnedToward(east, { -1, -0.1f }, 5.0f).y < 0.0f);
	CHECK(turnedToward({ 0, 0 }, { 1, 1 }, 5.0f).x == 0.0f);
}

TEST_CASE("<pull> draws an object toward the nearest of what pulls it, a little more every frame", "[steering]")
{
	const Scratch file(box("ship", 100, 295, "<pull object=\"sun\">1800</pull>") + box("sun", 400, 295), "<pop />");
	Played play(file.path);

	play.frames(1);
	CHECK(play.get("ship").velocity.x == Approx(30));
	play.frames(9);
	CHECK(play.get("ship").velocity.x == Approx(300));
	CHECK(play.get("ship").velocity.y == Approx(0));
	CHECK(play.get("ship").position.x > 100.0f);

	const auto load = [](const std::string& objects)
	{
		const Scratch bad(objects, "<pop />");
		Game game(bad.path);
	};
	CHECK_THROWS_WITH(load(box("ship", 0, 0, "<pull object=\"moon\">1</pull>")), ContainsSubstring("<pull>: there is no object named 'moon'"));
}

TEST_CASE("<seek> turns a missile toward its target a few degrees a frame, heading and all", "[steering]")
{
	const Scratch file(box("ship", 400, 500) + "<object name=\"missile\"><sprite><line><from><x>0</x><y>0</y></from><to><x>0</x><y>10</y></to></line></sprite>"
		"<position><x>100</x><y>100</y></position><velocity><x>240</x><y>0</y></velocity><heading>90</heading><seek object=\"ship\">180</seek></object>",
		"<pop />");
	Played play(file.path);

	play.frames(1);
	const Object& missile = play.get("missile");
	CHECK(length(missile.velocity) == Approx(240));
	CHECK(missile.heading == Approx(93).margin(0.01));

	// In time it comes round and goes over the ship.
	float nearest = 1000.0f;
	for (int i = 0; i < 300; ++i)
	{
		play.frames(1);
		nearest = std::min(nearest, length(play.get("ship").position - play.get("missile").position));
	}
	CHECK(nearest < 10.0f);

	const auto load = [](const std::string& objects)
	{
		const Scratch bad(objects, "<pop />");
		Game game(bad.path);
	};
	CHECK_THROWS_WITH(load(box("missile", 0, 0, "<seek object=\"ship\">-1</seek>") + box("ship", 50, 50)), ContainsSubstring("expected 0 or more"));
}

TEST_CASE("a diagonal <hop> goes one distance along both, or its own across and down", "[steering]")
{
	const Scratch file(box("pip", 300, 300, "<actions><action name=\"downright\"><hop direction=\"down-right\"><x>32</x><y>48</y></hop></action>"
		"<action name=\"upleft\"><hop direction=\"up-left\">20</hop></action></actions>"),
		"<trigger object=\"pip\" action=\"downright\" />");
	Played play(file.path);

	play.tap(KeyCode::Space);
	play.frames(1);
	CHECK(play.get("pip").position.x == Approx(332));
	CHECK(play.get("pip").position.y == Approx(348));
	CHECK(play.get("pip").facing == Direction::Down);

	CommandExecutor executor(play.game);
	executor.executeInput(CmdTriggerAction{ "pip", "upleft" }, true);
	play.frames(1);
	CHECK(play.get("pip").position.x == Approx(312));
	CHECK(play.get("pip").position.y == Approx(328));

	const auto load = [](const std::string& objects)
	{
		const Scratch bad(objects, "<pop />");
		Game game(bad.path);
	};
	CHECK_THROWS_WITH(load(box("pip", 0, 0, "<actions><action name=\"down\"><hop direction=\"down\"><x>1</x><y>2</y></hop></action></actions>")),
		ContainsSubstring("is not diagonal"));
}

TEST_CASE("a <hop> with <seconds> goes through the air that long, and a second waits for the landing", "[steering]")
{
	const Scratch file(box("frog", 100, 300, "<actions><action name=\"right\"><hop direction=\"right\">40<seconds>0.5</seconds></hop></action>"
		"<action name=\"up\"><hop direction=\"up-right\"><x>10</x><y>20</y><seconds>0.25</seconds></hop></action></actions>"),
		"<trigger object=\"frog\" action=\"right\" />");
	Played play(file.path);
	Object& frog = play.get("frog");
	CommandExecutor executor(play.game);

	play.tap(KeyCode::Space);
	play.frames(15);
	CHECK(frog.isAirborne());
	CHECK(frog.position.x == Approx(120));
	executor.executeInput(CmdTriggerAction{ "frog", "up" }, true); // in the air: nothing
	play.frames(15);
	CHECK_FALSE(frog.isAirborne());
	CHECK(frog.position.x == Approx(140));
	CHECK(frog.position.y == Approx(300));

	executor.executeInput(CmdTriggerAction{ "frog", "up" }, true);
	play.frames(15);
	CHECK(frog.position.x == Approx(150));
	CHECK(frog.position.y == Approx(280));
	CHECK(frog.facing == Direction::Up);

	const auto load = [](const std::string& hop)
	{
		const Scratch bad(box("frog", 0, 0, "<actions><action name=\"go\">" + hop + "</action></actions>"), "<pop />");
		Game game(bad.path);
	};
	CHECK_THROWS_WITH(load("<hop direction=\"up\">4<seconds>0</seconds></hop>"), ContainsSubstring("expected more than 0"));
	CHECK_THROWS_WITH(load("<hop direction=\"up\"><x>4</x><y>4</y></hop>"), ContainsSubstring("is not diagonal"));
}

TEST_CASE("a timed <hop> with an <arc> is drawn up off its way and back down, highest halfway", "[steering]")
{
	const Scratch file(box("ball", 100, 300, "<actions><action name=\"hop\"><hop direction=\"down-right\"><x>40</x><y>20</y><seconds>0.5</seconds><arc>12</arc></hop></action>"
		"<action name=\"left\"><hop direction=\"left\">40<seconds>0.5</seconds><arc>8</arc></hop></action></actions>"),
		"<trigger object=\"ball\" action=\"hop\" />");
	Played play(file.path);
	Object& ball = play.get("ball");
	CommandExecutor executor(play.game);

	play.tap(KeyCode::Space);
	play.frames(15);
	CHECK(ball.isAirborne());
	CHECK(ball.altitude == Approx(12)); // halfway: the top
	CHECK(ball.position.x == Approx(120)); // its way is still a straight line
	CHECK(ball.position.y == Approx(310));
	play.frames(5);
	CHECK(ball.altitude > 0.0f);
	CHECK(ball.altitude < 12.0f);
	play.frames(10);
	CHECK_FALSE(ball.isAirborne());
	CHECK(ball.altitude == 0.0f);
	CHECK(ball.position.y == Approx(320));

	executor.executeInput(CmdTriggerAction{ "ball", "left" }, true);
	play.frames(15);
	CHECK(ball.altitude == Approx(8));
	play.game.resetObject("ball");
	CHECK(ball.altitude == 0.0f);
	CHECK_FALSE(ball.isAirborne());

	const auto load = [](const std::string& hop)
	{
		const Scratch bad(box("frog", 0, 0, "<actions><action name=\"go\">" + hop + "</action></actions>"), "<pop />");
		Game game(bad.path);
	};
	CHECK_THROWS_WITH(load("<hop direction=\"up\">4<arc>3</arc></hop>"), ContainsSubstring("has an <arc> but no <seconds>"));
	CHECK_THROWS_WITH(load("<hop direction=\"up\">4<seconds>0.5</seconds><arc>-1</arc></hop>"), ContainsSubstring("expected 0 or more"));
}

TEST_CASE("a <hunt> by <hop>s makes the one hop that lands nearest what it hunts", "[steering]")
{
	const std::string hunts = "<actions>"
		"<action name=\"diagonal\"><hunt object=\"prey\"><hop><x>20</x><y>30</y></hop></hunt></action>"
		"<action name=\"straight\"><hunt object=\"prey\"><hop>20<seconds>0.1</seconds></hop></hunt></action></actions>";
	const Scratch file(box("hunter", 100, 100, hunts) + box("prey", 300, 160), "<pop />");
	Played play(file.path);
	Object& hunter = play.get("hunter");
	CommandExecutor executor(play.game);

	// Down and right is nearest.
	executor.executeInput(CmdTriggerAction{ "hunter", "diagonal" }, true);
	play.frames(1);
	CHECK(hunter.position.x == Approx(120));
	CHECK(hunter.position.y == Approx(130));

	// Level with it now, up and down tie: up goes first.
	play.get("prey").position = { 300, 130 };
	executor.executeInput(CmdTriggerAction{ "hunter", "diagonal" }, true);
	play.frames(1);
	CHECK(hunter.position.x == Approx(140));
	CHECK(hunter.position.y == Approx(100));

	// By straight hops, which take their time.
	executor.executeInput(CmdTriggerAction{ "hunter", "straight" }, true);
	play.frames(7);
	CHECK(hunter.position.x == Approx(160));
	CHECK(hunter.position.y == Approx(100));

	const auto load = [](const std::string& hunt)
	{
		const Scratch bad(box("hunter", 0, 0, "<actions><action name=\"go\">" + hunt + "</action></actions>") + box("prey", 50, 50), "<pop />");
		Game game(bad.path);
	};
	CHECK_THROWS_WITH(load("<hunt object=\"prey\"><hop direction=\"up\">20</hop></hunt>"), ContainsSubstring("direction"));
	CHECK_THROWS_WITH(load("<hunt object=\"ghost\"><hop>20</hop></hunt>"), ContainsSubstring("names 'ghost'"));
}

TEST_CASE("<track path> puts the object that far along the path a control moves it on", "[steering]")
{
	const std::string paths = "<paths><path name=\"rail\"><speed>60</speed><start><x>100</x><y>100</y></start>"
		"<step><x>300</x><y>0</y></step><step><x>0</x><y>100</y></step></path></paths>";
	const Scratch file(box("gun", 0, 0, "<actions><action name=\"steer\"><track path=\"rail\" /></action></actions>"), "<pop />", paths);
	Played play(file.path);

	CommandExecutor executor(play.game);
	const auto at = [&](float fraction)
	{
		executor.executeAxis(CmdTriggerAction{ "gun", "steer" }, Axis::MouseX, fraction);
		return play.get("gun").position + Vector2f{ 5, 5 };
	};

	CHECK(at(0.0f).x == Approx(100));
	CHECK(at(0.5f).x == Approx(300));   // 200 of the 400 along it
	CHECK(at(0.5f).y == Approx(100));
	CHECK(at(0.875f).x == Approx(400)); // 350: round the corner
	CHECK(at(0.875f).y == Approx(150));
	CHECK(at(2.0f).y == Approx(200));   // held to the end

	const auto load = [&](const std::string& path)
	{
		const Scratch bad(box("gun", 0, 0, "<actions><action name=\"steer\"><track path=\"" + path + "\" /></action></actions>"), "<pop />",
			"<paths><path name=\"loose\"><speed>1</speed><step><x>10</x><y>0</y></step></path></paths>");
		Game game(bad.path);
	};
	CHECK_THROWS_WITH(load("rail"), ContainsSubstring("names no path of the game"));
	CHECK_THROWS_WITH(load("loose"), ContainsSubstring("the path needs a <start>"));
}

TEST_CASE("a leg with a <bend> goes round an arc to the same end, flown or tracked", "[steering][paths]")
{
	// 200 across turning through 180 clockwise: a half circle of radius 100
	// over the top, 100 pi long, flown in a second.
	const std::string paths = "<paths><path name=\"arch\"><speed>314.159265</speed><start><x>100</x><y>200</y></start>"
		"<step><x>200</x><y>0</y><bend>180</bend></step></path></paths>";
	const Scratch file(box("gun", 0, 0, "<collisions><off /></collisions><actions><action name=\"steer\"><track path=\"arch\" /></action>"
		"<action name=\"fly\"><follow path=\"arch\" /></action></actions>"), "<pop />", paths);
	Played play(file.path);
	CommandExecutor executor(play.game);
	const auto middle = [&] { return play.get("gun").position + Vector2f{ 5, 5 }; };

	executor.executeAxis(CmdTriggerAction{ "gun", "steer" }, Axis::MouseX, 0.5f);
	CHECK(middle().x == Approx(200).margin(0.01));
	CHECK(middle().y == Approx(100).margin(0.01));
	executor.executeAxis(CmdTriggerAction{ "gun", "steer" }, Axis::MouseX, 0.25f);
	CHECK(middle().x == Approx(200 - 100 / std::sqrt(2.0f)).margin(0.01));
	CHECK(middle().y == Approx(200 - 100 / std::sqrt(2.0f)).margin(0.01));

	// Flown, the start is where its top left corner is put.
	executor.executeInput(CmdTriggerAction{ "gun", "fly" }, true);
	const auto corner = [&] { return play.get("gun").position; };
	play.frames(30);
	CHECK(corner().x == Approx(200).margin(1.0));
	CHECK(corner().y == Approx(100).margin(1.0));
	play.frames(40);
	CHECK(corner().x == Approx(300).margin(0.01));
	CHECK(corner().y == Approx(200).margin(0.01));

	const auto load = [&](const char* bend)
	{
		const Scratch bad(box("gun", 0, 0), "<pop />",
			std::string("<paths><path name=\"loop\"><speed>1</speed><step><x>10</x><y>0</y><bend>") + bend + "</bend></step></path></paths>");
		Game game(bad.path);
	};
	CHECK_THROWS_WITH(load("360"), ContainsSubstring("less than a whole circle"));
	CHECK_NOTHROW(load("-270"));
}

TEST_CASE("hivebreaker.xml: the guard homes on the wasp, and the haze keeps it safe", "[steering][hivebreaker]")
{
	Played play("descriptions/hivebreaker.xml");
	play.tap(KeyCode::Num1);
	REQUIRE(play.state() == "playing");

	// The guard turns toward the wasp, wherever it is.
	play.get("wasp").position = { 100, 500 };
	play.frames(30);
	CHECK(play.get("guard").velocity.y > 0.5f);

	// In the haze the guard goes over the wasp.
	play.get("wasp").position = { 320, 300 };
	play.get("guard").position = { 322, 302 };
	play.frames(2);
	CHECK(play.get("player").variable.at("lives") == Approx(4));

	// Out of the haze, it bursts the wasp, costs one and goes back to the queen.
	play.get("wasp").position = { 100, 300 };
	play.get("guard").position = { 104, 304 };
	play.frames(2);
	CHECK(play.state() == "hit"); // the wasp bursts first, everything standing still
	CHECK(play.get("player").variable.at("lives") == Approx(4));
	play.frames(90);
	CHECK(play.state() == "playing");
	CHECK(play.get("player").variable.at("lives") == Approx(3));
	CHECK(play.get("wasp").position.x == Approx(60));
	CHECK(play.get("guard").position.x > 600.0f);

	// Off the top, the wasp comes in at the bottom.
	play.get("guard").position = { 700, 500 };
	play.get("wasp").position = { 100, 4 };
	play.engine.handleKeyPressed(KeyCode::W);
	play.frames(12);
	play.engine.handleKeyReleased(KeyCode::W);
	CHECK(play.get("wasp").position.y > 500.0f);
}

TEST_CASE("hivebreaker.xml: the comb and the queen go up and down together", "[steering][hivebreaker]")
{
	Played play("descriptions/hivebreaker.xml");
	play.tap(KeyCode::Num1);
	play.get("guard").position = { 10, 10 };
	const Object& queen = play.get("queen");
	const Object& cell = play.get("cells.1");
	const float gap = queen.position.y - cell.position.y;
	const float top = cell.position.y;

	play.frames(180);
	CHECK(cell.position.y > top + 100.0f);
	CHECK(queen.position.y - cell.position.y == Approx(gap));

	// Past the turn: on the way back up, still together.
	play.frames(300);
	CHECK(cell.velocity.y < 0.0f);
	CHECK(queen.velocity.y < 0.0f);
	CHECK(queen.position.y - cell.position.y == Approx(gap));
}

TEST_CASE("hivebreaker.xml: a bite brings the stinger level with the wasp, and its blast takes the queen", "[steering][hivebreaker]")
{
	Played play("descriptions/hivebreaker.xml");
	play.tap(KeyCode::Num1);
	play.get("guard").position = { 10, 10 };

	// With no stinger, Space fires only the wasp's dart.
	play.tap(KeyCode::Space);
	play.frames(1);
	CHECK(play.count("dart") == 1);
	CHECK_FALSE(play.get("stinger").isVisible);
	CHECK(play.count("blast") == 0);

	// The wasp eats a cell of the comb.
	const Object& cell = play.get("cells.1");
	play.get("wasp").position = cell.position - Vector2f{ 26, 0 };
	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(3);
	play.engine.handleKeyReleased(KeyCode::D);
	CHECK_FALSE(cell.isVisible);
	CHECK(play.get("player").variable.at("score") >= 69.0f);

	// The stinger is in at the left edge, following it up and down.
	const Object& stinger = play.get("stinger");
	REQUIRE(stinger.isVisible);
	CHECK(stinger.position.x == Approx(0));
	play.get("wasp").position = { 120, 400 };
	play.frames(2);
	CHECK(stinger.position.y == Approx(404));

	// Space fires it, and it is gone until the next bite.
	play.tap(KeyCode::Space);
	play.frames(1);
	CHECK(play.count("blast") == 1);
	CHECK_FALSE(stinger.isVisible);

	// Into the queen: 1000, and a moment later the comb is back whole.
	Object& queen = play.get("queen");
	play.get("blast.1").position = { queen.position.x - 25, queen.position.y + 4 };
	play.frames(4);
	CHECK_FALSE(queen.isVisible);
	CHECK(play.get("player").variable.at("score") >= 1069.0f);
	play.frames(1);
	CHECK(play.state() == "destroyed");
	play.frames(130);
	CHECK(play.state() == "playing");
	CHECK(queen.isVisible);
	CHECK(cell.isVisible);
}

TEST_CASE("hivebreaker.xml: the fury leaves the queen and flies at where the wasp is", "[steering][hivebreaker]")
{
	Played play("descriptions/hivebreaker.xml");
	play.tap(KeyCode::Num1);
	// The furies there are: none until the queen spawns one.
	const auto furies = [&]()
	{
		std::vector<const Object*> found;
		for (const Object& object : play.game.getCurrentObjects())
		{
			if (object.exists && object.copyOf == "playing.fury") { found.push_back(&object); }
		}
		return found;
	};
	CHECK(furies().empty());

	int waited = 0;
	for (; waited < 600 && furies().empty(); ++waited)
	{
		play.get("guard").position = { 10, 10 };
		play.frames(1);
	}
	REQUIRE(furies().size() == 1);
	CHECK(waited >= 5 * 60 - 1);
	CHECK(furies().front()->position.x > 600.0f);
	CHECK(furies().front()->velocity.x == 0.0f);

	play.get("guard").position = { 10, 10 };
	play.frames(61);
	REQUIRE(furies().size() == 1); // one at a time
	CHECK(furies().front()->velocity.x < -3.0f);
}

TEST_CASE("mazeDistances: the fewest steps from every tile to one, round walls, and none where there is no way", "[steering][maze]")
{
	// # is a wall; T the tile counted to.
	const std::vector<std::string> rows{
		"#####",
		"#T#.#",
		"#.#.#",
		"#...#",
		"###.#" };
	const auto blocked = [&](int column, int row) { return rows[static_cast<std::size_t>(row)][static_cast<std::size_t>(column)] == '#'; };
	const std::vector<int> steps = mazeDistances(5, 5, 1, 1, blocked);
	const auto at = [&](int column, int row) { return steps[static_cast<std::size_t>(row * 5 + column)]; };
	CHECK(at(1, 1) == 0);
	CHECK(at(1, 3) == 2);
	CHECK(at(3, 1) == 6); // round the wall between, not through it
	CHECK(at(3, 4) == 5);
	CHECK(at(0, 0) == -1); // a wall
	CHECK(at(2, 1) == -1);

	// Shut in: no way from anywhere else.
	const std::vector<int> shut = mazeDistances(5, 5, 1, 1, [&](int column, int row) { return blocked(column, row) || (column == 1 && row == 2); });
	CHECK(shut[static_cast<std::size_t>(3 * 5 + 1)] == -1);
}

TEST_CASE("a <hunt> with <search /> takes the shortest way to a target behind a wall, where the nearest-tile rule circles", "[steering][maze]")
{
	// A ring whose one way out (top right) first leads away from the
	// target: at that tile, on round the ring is always nearer.
	const std::string map = "<map name=\"maze\"><tile><width>20</width><height>20</height></tile><position><x>0</x><y>0</y></position>"
		"<row>###############</row>"
		"<row>#H..........###</row>"
		"<row>#.#########...#</row>"
		"<row>#.#########.#.#</row>"
		"<row>#...........#.#</row>"
		"<row>#############.#</row>"
		"<row>#T............#</row>"
		"<row>###############</row>"
		"<group name=\"walls\" char=\"#\" class=\"wall\"><sprite><rectangle><width>20</width><height>20</height></rectangle></sprite></group>"
		"<object name=\"prey\" char=\"T\"><sprite><rectangle><width>10</width><height>10</height></rectangle></sprite></object>"
		"<object name=\"hunter\" char=\"H\"><sprite><rectangle><width>16</width><height>16</height></rectangle></sprite>"
		"<maze map=\"maze\"><wall class=\"wall\" /></maze>"
		"<actions><action name=\"go\"><hunt object=\"prey\">120";
	const auto arrives = [&](const std::string& search)
	{
		const Scratch file(map + search + "</hunt></action></actions></object></map>", "<trigger object=\"hunter\" action=\"go\" />");
		Played play(file.path);
		play.tap(KeyCode::Space);
		const Object& prey = play.game.object("playing.prey");
		for (int frame = 0; frame < 600; ++frame)
		{
			play.frames(1);
			const Object& hunter = play.game.object("playing.hunter");
			const Vector2f apart = (hunter.position + hunter.size * 0.5f) - (prey.position + prey.size * 0.5f);
			if (length(apart) < 10.0f) { return true; }
		}
		return false;
	};
	CHECK_FALSE(arrives(""));
	CHECK(arrives("<search />"));
}
