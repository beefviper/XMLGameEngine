// test_game_tests.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// The games' own tests (games/tests/, load/tests, engine/tests): each file
// holds, a rule broken on purpose fails the test about it and no other, and
// a file that is wrong says what is wrong and where.

#include "cli.h"
#include "engine/tests.h"
#include "file_text.h"
#include "load/tests.h"
#include "scratch.h"

#include <catch2/catch_test_macros.hpp>

#include <filesystem>
#include <fstream>
#include <sstream>
#include <string>
#include <vector>

using namespace xge;

namespace
{
	std::string problemsOf(const std::vector<TestResult>& results)
	{
		std::string all;
		for (const TestResult& result : results)
		{
			if (!result.problem.empty()) { all += result.name + ": " + result.problem + "\n"; }
		}
		return all;
	}

	std::string namesThatFail(const std::vector<TestResult>& results)
	{
		std::string names;
		for (const TestResult& result : results)
		{
			if (!result.problem.empty()) { names += (names.empty() ? "" : " ") + result.name; }
		}
		return names;
	}

	// A file written for one test and taken away again.
	class Written
	{
	public:
		Written(const std::string& name, const std::string& text) : path(scratchName(name)) { std::ofstream(path, std::ios::binary) << text; }
		~Written()
		{
			std::error_code ignored;
			std::filesystem::remove(path, ignored);
		}
		Written(const Written&) = delete;
		Written& operator=(const Written&) = delete;

		const std::string path;
	};

	// The game with `from` made `to`, then its tests played: the names of
	// those that fail.
	std::string failWith(const std::string& game, const std::string& from, const std::string& to)
	{
		std::ifstream file("descriptions/" + game + ".xml", std::ios::binary);
		std::string text = fileText(file);
		const std::size_t at = text.find(from);
		REQUIRE(at != std::string::npos);
		text.replace(at, from.size(), to);
		const Written broken("descriptions/broken_" + game + ".xml", text);
		return namesThatFail(playTests(readTests("tests/" + game + ".xml"), broken.path));
	}

	GameTests testsSaying(const std::string& steps, const std::string& game = "volley")
	{
		const Written file("tests/scratch_tests.xml", "<tests game=\"" + game + "\">\n<test name=\"one\"><says>one</says>\n" + steps + "\n</test>\n</tests>\n");
		return readTests(file.path);
	}

	std::string problemPlaying(const std::string& steps, const std::string& game = "volley")
	{
		return playTests(testsSaying(steps, game), "descriptions/" + game + ".xml").front().problem;
	}

	std::string problemReading(const std::string& steps)
	{
		try { testsSaying(steps); }
		catch (const std::exception& error) { return error.what(); }
		return {};
	}
}

// ctest has a test per game for these two (scripts/cmake/tests.cmake).
TEST_CASE("every game's own tests hold", "[tests][own]")
{
	const std::vector<std::string> files = gameFilesIn("tests");
	REQUIRE_FALSE(files.empty());
	for (const std::string& file : files)
	{
		DYNAMIC_SECTION(std::filesystem::path(file).stem().string())
		{
			const GameTests tests = readTests(file);
			const std::string problems = problemsOf(playTests(tests, "descriptions/" + tests.game + ".xml"));
			INFO(problems);
			CHECK(problems.empty());
		}
	}
}

TEST_CASE("a game's tests hold on steps of another length and from other random numbers", "[.long][tests][ownsteps]")
{
	for (const std::string& file : gameFilesIn("tests"))
	{
		DYNAMIC_SECTION(std::filesystem::path(file).stem().string())
		{
			const GameTests tests = readTests(file);
			for (const float step : { 1.0f / 60.0f, 1.0f / 20.0f, 1.0f / 144.0f })
			{
				for (const unsigned int seed : { 2u, 3u })
				{
					INFO("step " << step << ", seed " << seed);
					const std::string problems = problemsOf(playTests(tests, "descriptions/" + tests.game + ".xml", XmlDocumentFactory::defaultBackend(), { step, seed }));
					INFO(problems);
					CHECK(problems.empty());
				}
			}
		}
	}
}

TEST_CASE("a rule broken on purpose fails the tests about it and no others", "[tests]")
{
	// The speed-up at the fourth hit; the fifth is from the fourth.
	CHECK(failWith("volley", "<value>ball.velocity.x</value><value>1.3</value>", "<value>ball.velocity.x</value><value>1.2</value>") == "fourthhit fifthhit twelfthhit point");
	CHECK(failWith("volley", "<atleast>11</atleast>", "<atleast>12</atleast>") == "over choicekept");
	CHECK(failWith("volley", "<keep object=\"computer\" />", "<keep object=\"title\" />") == "choicekept");

	CHECK(failWith("homefold", "<inc variable=\"status.pace\">15</inc>", "<inc variable=\"status.pace\">10</inc>") == "cleared");
	CHECK(failWith("homefold", "heel</near>", "20</near>") == "follows");
	CHECK(failWith("checkers", "variable=\"repeats\"><atleast>3</atleast>", "variable=\"repeats\"><atleast>4</atleast>") == "draw");
	CHECK(failWith("checkers", "<action name=\"only\"><pick><only /></pick>", "<action name=\"only\"><pick />") == "jumper");
	CHECK(failWith("crownfall", "<promote sprite=\"sage\"><row>1</row></promote>", "<promote sprite=\"sage\"><row>6</row></promote>") == "sage");
	CHECK(failWith("crosswise", "<become object=\"over.winner\" sprite=\"blue\" />", "<become object=\"over.winner\" sprite=\"red\" />") == "leftright");
}

TEST_CASE("a group in a game's test is each of its members, and one number of all of them", "[tests]")
{
	const std::string start = "<tap button=\"num1\" />";
	CHECK(problemPlaying(start + "<expect object=\"paddles\" variable=\"x\"><above>400</above></expect><expect object=\"paddles\" variable=\"x\"><below>400</below></expect>").empty());
	CHECK(problemPlaying(start + "<set group=\"paddles\" variable=\"score\">4</set><expect object=\"paddles\" variable=\"score\" total=\"sum\"><equal>8</equal></expect>").empty());
	CHECK(problemPlaying(start + "<set variable=\"paddle2.score\">4</set><expect object=\"paddles\" variable=\"score\" total=\"highest\"><equal>4</equal></expect>"
		"<expect object=\"paddles\" variable=\"score\" total=\"lowest\"><equal>0</equal></expect>").empty());
	CHECK(problemPlaying(start + "\n<expect object=\"paddles\" total=\"count\"><equal>3</equal></expect>").find("the count of paddles is 2") != std::string::npos);
	CHECK(problemPlaying("<expect object=\"paddles\" total=\"count\"><equal>0</equal></expect>").empty());
	CHECK(problemPlaying("<expect object=\"paddles\" variable=\"x\" total=\"highest\"><above>0</above></expect>").find("paddles is not on the screen") != std::string::npos);
}

TEST_CASE("a game's test begins from other rows of a map, and is shown the rows that are", "[tests]")
{
	const auto board = [](const std::string& name, const std::string& first)
	{
		std::string rows = "<map name=\"" + name + "\"><row>" + first + "</row>";
		for (int row = 2; row <= 8; ++row) { rows += "<row>........</row>"; }
		return rows + "</map>";
	};
	const std::string wait = "<wait>0.1</wait>";
	const std::string shown = problemPlaying(board("board", ".w......") + "<tap button=\"num2\" />\n<expect map=\"board\"><row>........</row></expect>", "checkers");
	INFO(shown);
	CHECK(shown.find("map board is\n  .w......\n  ........\n") != std::string::npos);

	CHECK(problemPlaying(board("bored", ".w......") + wait, "checkers").find("no map named 'bored'") != std::string::npos);
	CHECK(problemPlaying(board("board", ".w.....") + wait, "checkers").find("has 8 rows of 8") != std::string::npos);
	CHECK(problemPlaying(board("board", ".x......") + wait, "checkers").find("picked by 'x'") != std::string::npos);
	CHECK(problemPlaying("<expect map=\"bored\"><row>.</row></expect>", "checkers").find("no map of cells named 'bored'") != std::string::npos);
}

TEST_CASE("a test's class= is everything of that class, whatever its group", "[tests]")
{
	const std::string start = "<tap button=\"num2\" />\n";
	CHECK(problemPlaying(start + "<expect class=\"gold\" total=\"count\"><equal>12</equal></expect><expect object=\"goldfootmen\" total=\"count\"><equal>6</equal></expect>", "crownfall").empty());
	CHECK(problemPlaying(start + "<expect class=\"gold\" variable=\"moves\" total=\"sum\"><equal>0</equal></expect>", "crownfall").find("the sum of gold.moves is 16") != std::string::npos);
	CHECK(problemPlaying("<expect class=\"golden\" total=\"count\"><equal>0</equal></expect>", "crownfall").find("nothing is of class 'golden'") != std::string::npos);
	CHECK(problemReading("<expect object=\"ball\" class=\"ball\"><shown /></expect>").find("says one thing") != std::string::npos);
}

TEST_CASE("a test's <for> holds all the while, not at some moment", "[tests]")
{
	const std::string start = "<tap button=\"num1\" />\n";
	CHECK(problemPlaying(start + "<expect state=\"playing\"><for>1</for></expect>").empty());
	CHECK(problemPlaying(start + "<remember name=\"start\" object=\"ball\" /><expect object=\"ball\" variable=\"x\"><equal>start.x</equal><for>5</for></expect>").find("ball.x is") != std::string::npos);
	CHECK(problemReading("<expect state=\"title\"><within>1</within><for>1</for></expect>").find("schema") != std::string::npos);
}

TEST_CASE("a test's <die> takes an object, or a whole group, out of play", "[tests]")
{
	const std::string start = "<tap button=\"num1\" />\n";
	CHECK(problemPlaying(start + "<die object=\"paddle1\" /><expect object=\"paddles\" total=\"count\"><equal>1</equal></expect>").empty());
	CHECK(problemPlaying(start + "<die object=\"paddles\" /><expect object=\"paddles\"><hidden /></expect>").empty());
	CHECK(problemPlaying("<die object=\"padle1\" />").find("did you mean 'paddle1'") != std::string::npos);
}

TEST_CASE("a test's rows are not asked about what is no cell", "[tests]")
{
	// Foxfold's lines are drawn between its points; Crownfall is all cells.
	const GameTests foxfold = readTests("tests/foxfold.xml");
	std::string rows;
	for (const GameTest& test : foxfold.tests)
	{
		for (const TestStep& step : test.steps)
		{
			if (rows.empty() && step.kind == TestStep::Kind::Map)
			{
				for (const std::string& row : step.rows) { rows += "<row>" + row + "</row>"; }
			}
		}
	}
	const std::size_t line = rows.find('-');
	REQUIRE(line != std::string::npos);
	rows[line] = '.';
	CHECK(problemPlaying("<tap button=\"num2\" /><expect map=\"board\">" + rows + "</expect>", "foxfold").empty());
}

TEST_CASE("a step that does not hold says its line, when, what it says and what is so", "[tests]")
{
	const std::string problem = problemPlaying("<tap button=\"num1\" />\n<expect object=\"paddle1\" variable=\"score\"><equal>3</equal><within>0.5</within></expect>");
	INFO(problem);
	CHECK(problem.find("line 4, 0.533 seconds in: <expect object=\"paddle1\"") == 0);
	CHECK(problem.find("paddle1.score is 0") != std::string::npos);

	CHECK(problemPlaying("<expect state=\"playing\" />").find("the state is 'title'") != std::string::npos);
	CHECK(problemPlaying("<expect object=\"computer\" sprite=\"smart\" />").find("computer shows 'easy'") != std::string::npos);
	CHECK(problemPlaying("<expect object=\"ball\"><shown /></expect>").find("ball is not on the screen") != std::string::npos);
	CHECK(problemPlaying("<expect object=\"title\"><hidden /></expect>").find("title is on the screen") != std::string::npos);
}

TEST_CASE("a name a test gets wrong is said, with what was meant", "[tests]")
{
	CHECK(problemPlaying("<tap button=\"spcae\" />").find("did you mean 'space'") != std::string::npos);
	CHECK(problemPlaying("<expect state=\"playin\" />").find("did you mean 'playing'") != std::string::npos);
	CHECK(problemPlaying("<expect object=\"bal\"><shown /></expect>").find("no object named 'bal'") != std::string::npos);
	CHECK(problemPlaying("<expect object=\"ball\" variable=\"hist\"><equal>0</equal></expect>").find("no number named 'hist'") != std::string::npos);
	CHECK(problemPlaying("<expect object=\"computer\" sprite=\"smrt\" />").find("did you mean 'smart'") != std::string::npos);
	CHECK(problemPlaying("<set variable=\"ball.hist\">1</set>").find("no number named 'hist'") != std::string::npos);
	CHECK(problemPlaying("<set variable=\"ball.x\">nothing</set>").find("no variable named 'nothing'") != std::string::npos);
}

TEST_CASE("a tests file that is wrong stops, saying where", "[tests]")
{
	CHECK(problemReading("<wait>1</wait>").empty());
	CHECK(problemReading("<expect state=\"title\" object=\"ball\" />").find("says one thing") != std::string::npos);
	CHECK(problemReading("<expect object=\"ball\" variable=\"x\" />").find("(line 3)") != std::string::npos);
	CHECK(problemReading("<set variable=\"ball.x\">ball.x - 4</set>").find("arithmetic is an operation") != std::string::npos);
	CHECK(problemReading("<tap button=\"up\">3</tap>").empty());
	CHECK(problemReading("<tap button=\"up\">twice</tap>").find("not how many times") != std::string::npos);
	CHECK(problemReading("<expect object=\"ball\" variable=\"x\" total=\"count\"><equal>1</equal></expect>").find("says one thing") != std::string::npos);
	CHECK(problemReading("<expect map=\"board\" />").find("says one thing") != std::string::npos);
	CHECK(problemReading("<jump />").find("schema") != std::string::npos);
	CHECK(problemReading("<wait>1</wait></test><test name=\"one\"><says>two</says><wait>1</wait>").find("two tests of that name") != std::string::npos);
	CHECK(problemReading("<wait>1</wait></test><test name=\"two\" from=\"oen\"><says>two</says><wait>1</wait>").find("did you mean 'one'") != std::string::npos);
}

TEST_CASE("test plays the games' tests and says how many hold", "[tests][cli]")
{
	std::ostringstream out;
	CHECK(testGames({ "descriptions/volley.xml" }, CliOptions{}, out) == 0);
	INFO(out.str());
	CHECK(out.str().find("ok    fourthhit: the fourth hit makes the ball faster\n") != std::string::npos);

	std::ostringstream none;
	CHECK(testGames({ "descriptions/nosuchgame.xml" }, CliOptions{}, none) == 1);
	CHECK(none.str().find("it has no tests") != std::string::npos);
}
