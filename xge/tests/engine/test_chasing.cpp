// test_chasing.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027
//
// The ways to chase (<chase method>), round what is in the way (<avoid>), and
// the mistakes a game file can make with them and with a <flock>. How whole
// games play with them is in the games' own tests.

#include "scratch.h"
#include "game/game.h"
#include "play/chasing.h"
#include "play/geometry.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <filesystem>
#include <fstream>
#include <string>

using namespace xge;
using Catch::Approx;
using Catch::Matchers::ContainsSubstring;

namespace
{
	Box boxAt(float x, float y, float width, float height)
	{
		Box box;
		box.position = { x, y };
		box.size = { width, height };
		return box;
	}

	// A game of one chaser and its quarry, loaded with what the chaser does
	// each tenth of a second.
	void load(const std::string& does)
	{
		const std::filesystem::path path = std::filesystem::temp_directory_path() / scratchName("xge_chasing_scratch.xml");
		const auto box = [](const std::string& name, const std::string& extra)
		{
			return "<object name=\"" + name + "\"><sprite><rectangle><width>4</width><height>4</height><color>white</color></rectangle></sprite>"
				"<position><x>10</x><y>10</y></position>" + extra + "</object>";
		};
		std::ofstream(path) << "<game><window name=\"chasing\"><width>200</width><height>100</height><background>black</background></window>"
			"<variables><variable name=\"unused\">0</variable></variables>"
			"<states><objects>" << box("a", "<timers><timer><every>0.1</every>" + does + "</timer></timers>") << box("b", "") << "</objects>"
			"<state name=\"playing\"><shows><show object=\"a\" /><show object=\"b\" /></shows><inputs /></state></states></game>";
		const auto removed = [&path]() { std::error_code ignored; std::filesystem::remove(path, ignored); };
		try { Game game(path.string()); }
		catch (...) { removed(); throw; }
		removed();
	}
}

TEST_CASE("a chaser that runs to meet its quarry heads for where both are at the same time", "[chase]")
{
	const Vector2f met = meetingPoint({ 0.0f, 0.0f }, { 300.0f, 0.0f }, { 0.0f, 40.0f }, 50.0f);
	CHECK(met.x == Approx(300.0f));
	CHECK(met.y == Approx(400.0f));

	// one that gets away is gone straight at, and one that stands too
	const Vector2f away = meetingPoint({ 0.0f, 0.0f }, { 300.0f, 0.0f }, { 60.0f, 0.0f }, 50.0f);
	CHECK(away.x == Approx(300.0f));
	CHECK(away.y == Approx(0.0f));
	CHECK(meetingPoint({ 0.0f, 0.0f }, { 30.0f, 40.0f }, {}, 50.0f).y == Approx(40.0f));

	// as fast as its chaser, and coming nearer: halfway
	CHECK(meetingPoint({ 0.0f, 0.0f }, { 100.0f, 0.0f }, { -50.0f, 0.0f }, 50.0f).x == Approx(50.0f));
}

TEST_CASE("a chaser along the axes goes both at once or the longer alone, and never past", "[chase]")
{
	const Vector2f both = alongAxes(ChaseWay::Eight, { 300.0f, -3.0f }, 60.0f, 0.1f);
	CHECK(both.x == Approx(60.0f));
	CHECK(both.y == Approx(-30.0f));

	const Vector2f longer = alongAxes(ChaseWay::Four, { 30.0f, -90.0f }, 60.0f, 0.1f);
	CHECK(longer.x == 0.0f);
	CHECK(longer.y == Approx(-60.0f));
}

TEST_CASE("one that walks freely heads round what is in the way, and straight where nothing is", "[chase][avoid]")
{
	OpenGround ground({ 200.0f, 200.0f }, { 10.0f, 10.0f }, 10.0f);
	CHECK_FALSE(ground.toward({ 100.0f, 20.0f }, { 100.0f, 180.0f }));

	// a wall with its gap on the right
	ground.blockedBy({ boxAt(0.0f, 95.0f, 160.0f, 10.0f) });
	CHECK_FALSE(ground.toward({ 180.0f, 20.0f }, { 180.0f, 180.0f }));

	Vector2f at{ 40.0f, 20.0f };
	const Vector2f there{ 40.0f, 180.0f };
	float walked = 0.0f;
	while (const auto next = ground.toward(at, there))
	{
		const Vector2f way = *next - at;
		const float length = lengthOf(way);
		at += length > 4.0f ? way * (4.0f / length) : way;
		walked += 4.0f;
		CHECK_FALSE((at.x < 165.0f && at.y > 90.0f && at.y < 110.0f));
		REQUIRE(walked < 800.0f);
	}
	CHECK(at.x > 160.0f);
	CHECK(walked < 250.0f);

	// with no gap there is no way, so it goes straight at it
	ground.blockedBy({ boxAt(0.0f, 95.0f, 200.0f, 10.0f) });
	const auto shut = ground.toward({ 40.0f, 20.0f }, there);
	CHECK_FALSE(shut);
}

TEST_CASE("mistakes with chasing and flocks are turned away when the game loads, saying where", "[chase][flock][errors]")
{
	CHECK_NOTHROW(load("<chase object=\"b\" method=\"four\">20<near>5</near><avoid object=\"b\"><tile>8</tile></avoid></chase>"));
	CHECK_THROWS_WITH(load("<chase object=\"b\" method=\"luck\">20</chase>"), ContainsSubstring("luck"));
	CHECK_THROWS_WITH(load("<chase object=\"b\">20<avoid /></chase>"), ContainsSubstring("one of the two"));
	CHECK_THROWS_WITH(load("<chase object=\"b\">20<avoid class=\"wall\" object=\"b\" /></chase>"), ContainsSubstring("one of the two"));
	CHECK_THROWS_WITH(load("<chase object=\"b\">20<avoid object=\"c\" /></chase>"), ContainsSubstring("'c'"));
	CHECK_THROWS_WITH(load("<chase object=\"b\">20<avoid object=\"b\"><tile>0</tile></avoid></chase>"), ContainsSubstring("<tile>"));

	CHECK_NOTHROW(load("<flock object=\"b\">20<near>50</near><apart>1</apart><from object=\"b\">2</from></flock>"));
	CHECK_THROWS_WITH(load("<flock>20<near>50</near></flock>"), ContainsSubstring("one of the two"));
	CHECK_THROWS_WITH(load("<flock object=\"b\">20</flock>"), ContainsSubstring("near"));
	CHECK_THROWS_WITH(load("<flock object=\"b\">20<near>50</near><apart>-1</apart></flock>"), ContainsSubstring("the <apart> is below 0"));
	CHECK_THROWS_WITH(load("<flock object=\"b\">20<near>50</near><toward object=\"c\">1</toward></flock>"), ContainsSubstring("'c'"));
	CHECK_THROWS_WITH(load("<flock object=\"b\">20<near>50</near><toward>1</toward></flock>"), ContainsSubstring("one of the two"));
}
