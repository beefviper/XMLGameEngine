// test_flippers.cpp
// XML Game Engine
// author: beefviper
// date: Oct 31, 2026
//
// Catch2 tests for the third stage of tables and tracks: a picture turned
// about its <pivot>, which stays put; a <swing> that turns it by an angle
// while its key is held and back when it is let go; the frame's sweep
// following the turn, so a ball in the way is struck however fast the
// flipper swings; the speed a turning thing lends what it knocks, faster
// the further from the pivot it is struck; a swing as one eased stroke,
// hardest half way; and <friction>, which brings a ball to rest on a shallow slope
// or wedged in a corner, but lets it roll down a steep one.

#include "played.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <cmath>
#include <filesystem>
#include <fstream>
#include <string>

using namespace xge;
using Catch::Approx;
using played::Played;

namespace
{
	struct Written
	{
		explicit Written(const std::string& objects)
		{
			std::ofstream out(path);
			out << "<game xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\" xsi:noNamespaceSchemaLocation=\"../xgedef.xsd\">"
				"<window name=\"scratch\"><width>800</width><height>600</height><background>black</background>"
				"<framerate>60</framerate></window>"
				"<variables><variable name=\"unused\">0</variable></variables>"
				"<states><state name=\"playing\"><objects>" << objects << "</objects><inputs>"
				<< (objects.find("name=\"flipper\"") != std::string::npos ? "<input button=\"d\"><trigger object=\"flipper\" action=\"flip\" /></input>" : "")
				<< "<input button=\"escape\"><pop /></input></inputs></state></states></game>";
		}
		~Written()
		{
			std::error_code ignored;
			std::filesystem::remove(path, ignored);
		}
		Written(const Written&) = delete;
		Written& operator=(const Written&) = delete;

		const std::string path = scratchName("descriptions/flippers_scratch.xml");
	};

	// A flipper 80 long, hinged at its left end, which sits at 300, 400; it
	// rests tilted 30 degrees down to the right and swings up to 30 above
	// level in a stroke `frames` frames long (the game runs at 60 a second).
	// Its rule knocks a ball; with no ball in the game, give it none.
	std::string flipper(int frames, const std::string& rules = "<collision class=\"ball\"><knock>0.5</knock></collision>")
	{
		return "<object name=\"flipper\" class=\"flipper\"><sprite><line><from><x>0</x><y>0</y></from><to><x>80</x><y>0</y></to>"
			"<color>white</color><thickness>8</thickness></line></sprite>"
			"<position><x>300</x><y>400</y></position><heading>30</heading><pivot><x>0</x><y>0</y></pivot>"
			"<collisions><type>pixel</type>" + rules + "</collisions>"
			"<actions><action name=\"flip\"><swing direction=\"counterclockwise\"><degrees>60</degrees><seconds>" + std::to_string(static_cast<float>(frames) / 60.0f) + "</seconds></swing></action></actions></object>";
	}

	// A ball of radius 5 with its middle at x, y, still, with a mass.
	std::string ball(float x, float y)
	{
		return "<object name=\"ball\" class=\"ball\"><sprite><circle><radius>5</radius><color>white</color></circle></sprite>"
			"<position><x>" + std::to_string(x - 5.0f) + "</x><y>" + std::to_string(y - 5.0f) + "</y></position>"
			"<mass>1</mass><collisions /></object>";
	}

	// Where along the flipper, `along` from its hinge, the top of it is
	// turned to `degrees` (heading 0 is level, to the right).
	Vector2f onFlipper(float along, float degrees, float above)
	{
		const float radians = degrees * 3.14159265f / 180.0f;
		return Vector2f{ 300.0f + along * std::cos(radians) + above * std::sin(radians), 400.0f + along * std::sin(radians) - above * std::cos(radians) };
	}
}

TEST_CASE("a picture turned about its pivot keeps the pivot where it is", "[flippers][pivot]")
{
	Written file(flipper(4, ""));
	Played play(file.path);
	Object& flip = play.get("flipper");

	const Vector2f hinge = flip.pivotOnScreen();
	CHECK(hinge.x == Approx(300.0f).margin(1.0f));
	CHECK(hinge.y == Approx(400.0f).margin(1.0f));

	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(2);
	CHECK(flip.heading == Approx(0.0f).margin(0.01f));
	play.frames(2);
	CHECK(flip.heading == Approx(330.0f).margin(0.01f));
	CHECK(flip.pivotOnScreen().x == Approx(hinge.x).margin(0.01f));
	CHECK(flip.pivotOnScreen().y == Approx(hinge.y).margin(0.01f));
}

TEST_CASE("a swing is one eased stroke: from still, fastest half way, to still, and back when let go", "[flippers][swing]")
{
	Written file(flipper(6, ""));
	Played play(file.path);
	Object& flip = play.get("flipper");

	// 60 degrees in six frames along half a wave: 4, 11, 15, 15, 11 and 4
	// degrees, never past the 60.
	play.engine.handleKeyPressed(KeyCode::D);
	float was = flip.heading;
	for (const float turn : { 4.02f, 10.98f, 15.0f, 15.0f, 10.98f, 4.02f })
	{
		play.frames(1);
		CHECK(flip.turning.spin == Approx(-turn).margin(0.05f));
		CHECK(turnBetween(was, flip.heading) == Approx(-turn).margin(0.05f));
		was = flip.heading;
	}
	CHECK(flip.heading == Approx(330.0f));
	play.frames(3);
	CHECK(flip.heading == Approx(330.0f));
	CHECK(flip.turning.spin == 0.0f);

	// Let go, back down the same way; pressed again on the way, it turns
	// round where it is.
	play.engine.handleKeyReleased(KeyCode::D);
	play.frames(1);
	CHECK(flip.turning.spin == Approx(4.02f).margin(0.05f));
	play.frames(2);
	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(1);
	CHECK(flip.turning.spin == Approx(-15.0f).margin(0.05f));
	play.engine.handleKeyReleased(KeyCode::D);
	play.frames(10);
	CHECK(flip.heading == Approx(30.0f));
	CHECK(flip.turning.spin == 0.0f);
}

TEST_CASE("a swing turns the way it says, by as many degrees as it says, past half a turn too", "[flippers][swing]")
{
	// Clockwise adds to the heading, as <turn direction="clockwise"> does; 270 goes
	// the long way round, not the shorter 90 back.
	std::string object = flipper(6, "");
	const std::string counter = "<swing direction=\"counterclockwise\"><degrees>60</degrees>";
	object.replace(object.find(counter), counter.size(), "<swing direction=\"clockwise\"><degrees>270</degrees>");
	Written file(object);
	Played play(file.path);
	Object& flip = play.get("flipper");

	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(3);
	CHECK(flip.heading == Approx(165.0f).margin(0.05f));
	CHECK(flip.turning.spin > 0.0f);
	play.frames(3);
	CHECK(flip.heading == Approx(300.0f).margin(0.05f));
	play.engine.handleKeyReleased(KeyCode::D);
	play.frames(6);
	CHECK(flip.heading == Approx(30.0f).margin(0.05f));
}

TEST_CASE("a ball in a flipper's way is struck as it swings, however fast", "[flippers][sweep]")
{
	// The ball sits where the flipper's top passes halfway through its swing,
	// level; a 60 degree swing in one frame goes right past it.
	const Vector2f at = onFlipper(60.0f, 0.0f, 10.0f);
	Written file(flipper(1) + ball(at.x, at.y));
	Played play(file.path);
	Object& ball = play.get("ball");

	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(1);
	CHECK(play.get("flipper").heading == Approx(330.0f));

	// Knocked up, and off along the way the flipper faced when it struck.
	CHECK(ball.velocity.y < -10.0f);
	play.frames(1);
	CHECK(ball.position.y < at.y - 5.0f);
}

TEST_CASE("a flipper lends more speed the further from its pivot it strikes", "[flippers][knock]")
{
	const auto struck = [](float along)
	{
		const Vector2f at = onFlipper(along, 0.0f, 10.0f);
		Written file(flipper(4) + ball(at.x, at.y));
		Played play(file.path);
		Object& ball = play.get("ball");
		play.engine.handleKeyPressed(KeyCode::D);
		for (int i = 0; i < 6 && ball.velocity.y >= 0.0f; ++i) { play.frames(1); }
		return std::hypot(ball.velocity.x, ball.velocity.y);
	};

	const float nearHinge = struck(20.0f);
	const float nearTip = struck(70.0f);
	CHECK(nearHinge > 0.0f);
	// Lent speed is the turn times the distance from the pivot.
	CHECK(nearTip > nearHinge * 2.0f);
}

TEST_CASE("a flipper strikes hardest half way through its stroke", "[flippers][knock]")
{
	// The same ball, lying where the flipper passes at the start of its
	// stroke, half way and near its end: how fast the first strike sends it
	// (a ball left lying on a flipper is struck again as the flipper speeds
	// up).
	const auto struck = [](float degrees)
	{
		const Vector2f at = onFlipper(60.0f, degrees, 11.0f);
		Written file(flipper(6) + ball(at.x, at.y));
		Played play(file.path);
		Object& ball = play.get("ball");
		play.engine.handleKeyPressed(KeyCode::D);
		for (int i = 0; i < 8 && ball.velocity.x == 0.0f && ball.velocity.y == 0.0f; ++i) { play.frames(1); }
		return std::hypot(ball.velocity.x, ball.velocity.y);
	};
	const float early = struck(30.0f);
	const float middle = struck(5.0f);
	const float late = struck(334.0f);
	CHECK(middle > early * 1.4f);
	CHECK(middle > late * 1.4f);
}

namespace
{
	// A still slope of `degrees` (down to the right), drawn as a line, and a
	// ball with `friction` under a pull straight down, let go just above it.
	std::string slope(float degrees)
	{
		const float radians = degrees * 3.14159265f / 180.0f;
		return "<object name=\"slope\" class=\"wall\"><sprite><line><from><x>0</x><y>0</y></from><to><x>200</x><y>"
			+ std::to_string(200.0f * std::tan(radians)) + "</y></to><color>white</color><thickness>4</thickness></line></sprite>"
			"<position><x>200</x><y>300</y></position><collisions><type>pixel</type></collisions></object>";
	}

	std::string rubbing(float x, float y, const std::string& friction)
	{
		return "<object name=\"ball\" class=\"ball\"><sprite><circle><radius>5</radius><color>white</color></circle></sprite>"
			"<position><x>" + std::to_string(x - 5.0f) + "</x><y>" + std::to_string(y - 5.0f) + "</y></position>"
			"<acceleration><x>0</x><y>720</y></acceleration>" + friction + "<mass>1</mass>"
			"<collisions><collision class=\"wall\"><bounce>0.5</bounce></collision></collisions></object>";
	}
}

TEST_CASE("friction brings a ball to rest on a slope its pull cannot slide it down", "[friction]")
{
	// 10 degrees: friction 0.3 holds it (the pull along it, tan 10 = 0.18,
	// is less than 0.3 of the pull into it).
	Written file(slope(10.0f) + rubbing(250.0f, 290.0f, "<friction>0.3</friction>"));
	Played play(file.path);
	Object& ball = play.get("ball");
	play.frames(90);
	REQUIRE(play.game.parts().rests.get(ball.id).resting);
	const Vector2f still = ball.position;
	play.frames(60);
	CHECK(ball.position == still);
	CHECK(ball.velocity.x == 0.0f);
	CHECK(ball.velocity.y == 0.0f);
}

TEST_CASE("a ball rolling on what its pull cannot slide it along rolls on, however long the steps", "[friction]")
{
	Written file(slope(0.0f) + rubbing(250.0f, 293.0f, "<friction>0.05</friction>"));
	for (const float step : { 1.0f / 60.0f, 1.0f / 20.0f })
	{
		CAPTURE(step);
		Played play(file.path);
		Object& ball = play.get("ball");
		ball.velocity.x = 130.0f;
		for (float played = 0.0f; played < 0.5f; played += step) { play.engine.input(); play.engine.update(step); }
		CHECK_FALSE(play.game.parts().rests.get(ball.id).resting);
		CHECK(ball.velocity.x > 60.0f);
	}
}

TEST_CASE("friction too small for the slope lets a ball roll down it", "[friction]")
{
	Written file(slope(30.0f) + rubbing(250.0f, 315.0f, "<friction>0.3</friction>"));
	Played play(file.path);
	Object& ball = play.get("ball");
	play.frames(60);
	CHECK_FALSE(play.game.parts().rests.get(ball.id).resting);
	CHECK(ball.velocity.x > 0.5f);
}

TEST_CASE("without friction a ball never comes to rest on a slope", "[friction]")
{
	Written file(slope(10.0f) + rubbing(250.0f, 290.0f, ""));
	Played play(file.path);
	Object& ball = play.get("ball");
	play.frames(90);
	CHECK_FALSE(play.game.parts().rests.has(ball.id));
	CHECK(ball.velocity.x > 0.1f);
}

TEST_CASE("a ball at rest on a flipper wakes when the flipper moves", "[friction][flippers]")
{
	// Lying on the flipper raised and still, a little friction does not hold
	// it on 30 degrees; on the flipper turned level (heading 0), it does.
	std::string level = flipper(4);
	level.replace(level.find("<heading>30</heading>"), 21, "<heading>0</heading>");
	const std::string up = "<swing direction=\"counterclockwise\"><degrees>60</degrees>";
	level.replace(level.find(up), up.size(), "<swing direction=\"clockwise\"><degrees>30</degrees>");
	const Vector2f at = onFlipper(40.0f, 0.0f, 11.0f);
	std::string resting = rubbing(at.x, at.y, "<friction>0.2</friction>");
	const std::string offWalls = "<collision class=\"wall\"><bounce>0.5</bounce></collision>"; // there are none here
	resting.replace(resting.find(offWalls), offWalls.size(), "");
	Written file(level + resting);
	Played play(file.path);
	Object& ball = play.get("ball");
	play.frames(30);
	REQUIRE(play.game.parts().rests.get(ball.id).resting);

	// Swung down to the right, away under it: the ball falls and rolls.
	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(10);
	CHECK_FALSE(play.game.parts().rests.get(ball.id).resting);
	CHECK(ball.velocity.y > 0.2f);
}
