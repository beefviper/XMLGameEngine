// test_computer.cpp
// XML Game Engine
// author: beefviper
// date: Oct 17, 2026
//
// Catch2 tests for a state's <computer>: conditions tested every frame, each
// holding down the buttons of its <hold>s while it holds, as a player would;
// what a condition compares can be where things are and how they go. Then
// the far player of games/descriptions/baseline.xml.

#include "scratch.h"
#include "played.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <cmath>
#include <filesystem>
#include <fstream>
#include <string>

using namespace xge;
using namespace played;
using Catch::Approx;
using Catch::Matchers::ContainsSubstring;

namespace
{
	const std::string bat = box("bat", 300, 500, "<actions><action name=\"left\"><move direction=\"left\">120</move></action>"
		"<action name=\"right\"><move direction=\"right\">120</move></action></actions>");
	const std::string keys = "<input button=\"j\"><trigger object=\"bat\" action=\"left\" /></input>"
		"<input button=\"l\"><trigger object=\"bat\" action=\"right\" /></input>";
	const std::string follows = "<computer>"
		"<condition object=\"bat\" variable=\"x\"><below>ball.x</below><hold button=\"l\" /></condition>"
		"<condition object=\"bat\" variable=\"x\"><above>ball.x</above><hold button=\"j\" /></condition>"
		"</computer>";

	// A game with the bat, a ball and the keys, and what else the state has.
	std::string gameWith(const std::string& ball, const std::string& more)
	{
		return "<game xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\" xsi:noNamespaceSchemaLocation=\"../xgedef.xsd\">"
			"<window name=\"computer\"><width>800</width><height>600</height><background>black</background>"
			"<framerate>60</framerate></window>"
			"<variables><variable name=\"unused\">0</variable></variables><states><state name=\"playing\"><objects>" + bat + ball + "</objects>"
			"<inputs>" + keys + "</inputs>" + more + "</state></states></game>";
	}

	struct Written
	{
		const std::string path = scratchName("descriptions/computer_scratch.xml");
		explicit Written(const std::string& text) { std::ofstream(path) << text; }
		~Written()
		{
			std::error_code ignored;
			std::filesystem::remove(path, ignored);
		}
		Written(const Written&) = delete;
		Written& operator=(const Written&) = delete;
	};
}

TEST_CASE("a <computer> holds a button down while its condition holds, and lets it go after", "[computer]")
{
	const Written file(gameWith(box("ball", 100, 100, "<velocity><x>60</x><y>0</y></velocity>"), follows));
	Played play(file.path);

	// The ball is to the left: the bat goes left, 120 a second, held.
	play.frames(1);
	CHECK(play.get("bat").velocity.x == Approx(-120));

	// It catches the ball up, then keeps with it, never more than a step off.
	play.frames(200);
	CHECK(std::abs(play.get("bat").position.x - play.get("ball").position.x) <= 2.0f);
}

TEST_CASE("every condition of a <computer> is tested, not only the first that holds", "[computer]")
{
	const Written file(gameWith(box("ball", 100, 100),
		"<computer><condition object=\"bat\" variable=\"x\"><above>0</above><hold button=\"j\" /></condition>"
		"<condition object=\"bat\" variable=\"y\"><above>0</above><hold button=\"l\" /></condition></computer>"));
	Played play(file.path);
	// Left and right held together: going neither way.
	play.frames(1);
	CHECK(play.get("bat").velocity.x == Approx(0));
	CHECK(play.get("bat").position.x == Approx(300));
}

TEST_CASE("a <hold> is only for a <computer>, and holds a key there is", "[computer]")
{
	const auto load = [](const std::string& more)
	{
		const Written file(gameWith(box("ball", 100, 100), more));
		Game game(file.path);
	};
	// The schema turns these away first; written naming no schema, the loader does.
	const auto loose = [](const std::string& more)
	{
		std::string text = gameWith(box("ball", 100, 100), more);
		const std::string named = " xsi:noNamespaceSchemaLocation=\"../xgedef.xsd\"";
		text.erase(text.find(named), named.size());
		const Written file(text);
		Game game(file.path);
	};
	CHECK_THROWS_WITH(load("<conditions><condition object=\"bat\" variable=\"x\"><above>0</above><hold button=\"j\" /></condition></conditions>"),
		ContainsSubstring("'hold'"));
	CHECK_THROWS_WITH(loose("<conditions><condition object=\"bat\" variable=\"x\"><above>0</above><hold button=\"j\" /></condition></conditions>"),
		ContainsSubstring("condition[1]: unexpected element <hold>"));
	CHECK_THROWS_WITH(load("<computer><condition object=\"bat\" variable=\"x\"><above>0</above><hold button=\"joystick\" /></condition></computer>"),
		ContainsSubstring("no key named 'joystick'"));
	CHECK_THROWS_WITH(load("<computer><condition object=\"bat\" variable=\"x\"><above>0</above><pop /></condition></computer>"),
		ContainsSubstring("'pop'"));
	CHECK_THROWS_WITH(loose("<computer><condition object=\"bat\" variable=\"x\"><above>0</above><pop /></condition></computer>"),
		ContainsSubstring("/computer/condition") && ContainsSubstring("unexpected element <pop>"));
}

TEST_CASE("a condition can test where an object is and how it goes, against a number or another's", "[computer][conditions]")
{
	const Written file(gameWith(box("ball", 100, 100, "<velocity><x>180</x><y>0</y></velocity>"),
		"<conditions><condition object=\"ball\" variable=\"x\"><above>bat.x</above><set variable=\"bat.y\">0</set></condition>"
		"<condition object=\"ball\" variable=\"velocity.x\"><atleast>180</atleast><set variable=\"ball.y\"><add><value>ball.y</value><value>1</value></add></set></condition></conditions>"));
	Played play(file.path);

	// The first that holds runs: the ball going at 3 moves down a pixel a
	// frame until it passes the bat, and then the bat jumps to the top.
	play.frames(60);
	CHECK(play.get("bat").position.y == Approx(500));
	CHECK(play.get("ball").position.y == Approx(160));
	play.frames(10);
	CHECK(play.get("bat").position.y == Approx(0));
}

TEST_CASE("baseline.xml: the computer walks its racket under the ball", "[computer][baseline]")
{
	Played play("descriptions/baseline.xml");
	play.tap(KeyCode::Num1);
	Object& ball = play.get("ball");
	Object& cpu = play.get("cpu");
	ball.position.x = 200;
	ball.velocity = { 0, 0 };
	play.frames(120);
	CHECK(std::abs(cpu.position.x - ball.position.x) <= 3.0f);
}

namespace
{
	// Two bats, each in its own seat, the second played by the computer
	// while nobody has it; 2 seats a second person.
	std::string seated(const std::string& computer)
	{
		const std::string moves = "<actions><action name=\"left\"><move direction=\"left\">120</move></action>"
			"<action name=\"right\"><move direction=\"right\">120</move></action></actions>";
		return "<game xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\" xsi:noNamespaceSchemaLocation=\"../xgedef.xsd\">"
			"<window name=\"seats\"><width>800</width><height>600</height><background>black</background>"
			"<framerate>60</framerate></window>"
			"<variables><variable name=\"unused\">0</variable></variables><states><state name=\"playing\"><objects>"
			+ box("one", 300, 100, moves) + box("two", 300, 500, moves) + "</objects><inputs>"
			"<seat number=\"1\"><input button=\"a\"><trigger object=\"one\" action=\"left\" /></input></seat>"
			"<seat number=\"2\"><input button=\"j\"><trigger object=\"two\" action=\"left\" /></input>"
			"<input button=\"l\"><trigger object=\"two\" action=\"right\" /></input></seat>"
			"<input button=\"num2\"><people>2</people></input>"
			"</inputs>" + computer + "</state></states></game>";
	}
	const std::string goesRight = "<computer seat=\"2\"><condition object=\"two\" variable=\"x\"><below>600</below><hold button=\"l\" /></condition></computer>";
}

TEST_CASE("a seat nobody has is the computer's: its keys do nothing from the keyboard", "[computer][seats]")
{
	const Written file(seated(goesRight));
	Played play(file.path);
	play.frames(1);
	CHECK(play.get("two").velocity.x == Approx(120));

	// The keyboard's j is refused; seat 1's a is the person's.
	play.engine.handleKeyPressed(KeyCode::J);
	play.engine.handleKeyPressed(KeyCode::A);
	play.frames(1);
	CHECK(play.get("two").velocity.x == Approx(120));
	CHECK(play.get("one").velocity.x == Approx(-120));
}

TEST_CASE("<people>2</people> gives seat 2 to a person, and the computer stops", "[computer][seats]")
{
	const Written file(seated(goesRight));
	Played play(file.path);
	play.tap(KeyCode::Num2);
	play.frames(1);
	CHECK(play.game.personSeat(2));
	CHECK(play.get("two").velocity.x == Approx(0));

	play.engine.handleKeyPressed(KeyCode::J);
	play.frames(1);
	CHECK(play.get("two").velocity.x == Approx(-120));
}

namespace
{
	// Two bats; seat 1's keys are A and its pad's left, seat 2's what it is given.
	std::string padded(const std::string& seat2, const std::string& more = "")
	{
		const std::string moves = "<actions><action name=\"left\"><move direction=\"left\">120</move></action></actions>";
		return "<game xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\" xsi:noNamespaceSchemaLocation=\"../xgedef.xsd\">"
			"<window name=\"pads\"><width>800</width><height>600</height><background>black</background>"
			"<framerate>60</framerate></window>"
			"<variables><variable name=\"unused\">0</variable></variables><states><state name=\"playing\"><objects>"
			+ box("one", 300, 100, moves) + box("two", 300, 500, moves) + "</objects><inputs>"
			"<seat number=\"1\"><input><button>a</button><button>pad.left</button><trigger object=\"one\" action=\"left\" /></input></seat>"
			+ seat2 + more +
			"<input button=\"num2\"><people>2</people></input>"
			"</inputs></state></states></game>";
	}
}

TEST_CASE("pad.left in a seat is that seat's own pad", "[computer][seats][pads]")
{
	const Written file(padded("<seat number=\"2\"><input><button>j</button><button>pad.left</button><trigger object=\"two\" action=\"left\" /></input></seat>"));
	Played play(file.path);
	play.tap(KeyCode::Num2);
	play.engine.handleKeyPressed(KeyCode::Pad2Left);
	play.frames(1);
	CHECK(play.get("one").velocity.x == Approx(0));
	CHECK(play.get("two").velocity.x == Approx(-120));
	play.engine.handleKeyReleased(KeyCode::Pad2Left);
	play.engine.handleKeyPressed(KeyCode::Pad1Left);
	play.frames(1);
	CHECK(play.get("one").velocity.x == Approx(-120));
}

TEST_CASE("a seat from= another takes its keys, and its pad's buttons on its own pad", "[computer][seats][pads]")
{
	const Written file(padded("<seat number=\"2\" from=\"1\" />"));
	Played play(file.path);
	// Seat 2 is nobody's yet: its pad does nothing.
	play.engine.handleKeyPressed(KeyCode::Pad2Left);
	play.frames(1);
	CHECK(play.get("one").velocity.x == Approx(0));
	play.engine.handleKeyReleased(KeyCode::Pad2Left);
	play.tap(KeyCode::Num2);
	play.engine.handleKeyPressed(KeyCode::Pad2Left);
	play.frames(1);
	CHECK(play.get("one").velocity.x == Approx(-120));
}

TEST_CASE("pad.left outside a seat, or in seat 3, stops the load", "[computer][seats][pads]")
{
	{
		const Written file(padded("", "<input><button>pad.left</button><trigger object=\"two\" action=\"left\" /></input>"));
		CHECK_THROWS_WITH(Played(file.path), ContainsSubstring("is in no <seat>; name a pad (pad1.left)"));
	}
	{
		const Written file(padded("<seat number=\"3\"><input><button>pad.left</button><trigger object=\"two\" action=\"left\" /></input></seat>"));
		CHECK_THROWS_WITH(Played(file.path), ContainsSubstring("there are two pads, for seats 1 and 2"));
	}
}

TEST_CASE("baseline.xml: the set's banner says YOU and CPU against the computer, PLAYER 1 and 2 between people", "[computer][baseline][seats]")
{
	const auto banner = [](KeyCode start, const char* winner)
	{
		Played play("descriptions/baseline.xml");
		play.tap(start);
		play.frames(1);
		play.game.setVariable(winner, "games", 6.0f);
		play.frames(2);
		REQUIRE(play.state() == "over");
		return std::make_pair(play.get("over.message").drawn.picture->text, play.get("playing.cpuscore").drawn.picture->text);
	};
	CHECK(banner(KeyCode::Num1, "player").first == "SET, YOU");
	CHECK(banner(KeyCode::Num1, "cpu").first == "SET, CPU");
	CHECK_THAT(banner(KeyCode::Num1, "cpu").second, ContainsSubstring("CPU"));
	CHECK(banner(KeyCode::Num2, "player").first == "SET, PLAYER 1");
	CHECK(banner(KeyCode::Num2, "cpu").first == "SET, PLAYER 2");
	CHECK_THAT(banner(KeyCode::Num2, "cpu").second, ContainsSubstring("P2"));
}

TEST_CASE("a seated computer holds another seat's keys only while no person has that seat: 0 people, to watch", "[computer][seats]")
{
	const std::string both = "<computer seat=\"2\"><condition object=\"one\" variable=\"x\"><above>100</above><hold button=\"a\" /></condition></computer>";
	{
		// One person: seat 1 is theirs, and the computer's a does nothing.
		const Written file(seated(both));
		Played play(file.path);
		play.frames(2);
		CHECK(play.get("one").velocity.x == Approx(0));
	}
	{
		const Written file(seated(both));
		Played play(file.path);
		play.game.seatPeople(0);
		play.frames(2);
		CHECK(play.get("one").velocity.x == Approx(-120));
	}
}

TEST_CASE("baseline.xml and dockside.xml: 0 on the title lets the computer play the near player too, to watch", "[computer][seats][watch]")
{
	{
		Played play("descriptions/baseline.xml");
		play.tap(KeyCode::Num0);
		play.frames(1);
		REQUIRE(play.state() == "playing");
		// The ball off to the near player's right: it walks that way.
		play.get("ball").position.x = play.get("player").position.x + 200.0f;
		play.frames(3);
		CHECK(play.get("player").velocity.x > 0.0f);
	}
	{
		Played play("descriptions/dockside.xml");
		play.tap(KeyCode::Num0);
		play.frames(1);
		REQUIRE(play.state() == "playing");
		// A free hook goes down toward its grouper.
		const float top = play.get("hook1").position.y;
		play.frames(60);
		CHECK(play.get("hook1").position.y > top);
	}
	{
		// With 1 the near hook is the person's, and waits.
		Played play("descriptions/dockside.xml");
		play.tap(KeyCode::Num1);
		play.frames(1);
		const float top = play.get("hook1").position.y;
		play.frames(60);
		CHECK(play.get("hook1").position.y == top);
	}
}
