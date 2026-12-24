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

	// Volley with `from` made `to`, then its tests played.
	std::vector<TestResult> volleyWith(const std::string& from, const std::string& to)
	{
		std::ifstream file("descriptions/volley.xml", std::ios::binary);
		std::string text = fileText(file);
		const std::size_t at = text.find(from);
		REQUIRE(at != std::string::npos);
		text.replace(at, from.size(), to);
		const Written broken("descriptions/broken_volley.xml", text);
		return playTests(readTests("tests/volley.xml"), broken.path);
	}

	GameTests testsSaying(const std::string& steps)
	{
		const Written file("tests/scratch_tests.xml", "<tests game=\"volley\">\n<test name=\"one\"><says>one</says>\n" + steps + "\n</test>\n</tests>\n");
		return readTests(file.path);
	}

	std::string problemPlaying(const std::string& steps)
	{
		return playTests(testsSaying(steps), "descriptions/volley.xml").front().problem;
	}

	std::string problemReading(const std::string& steps)
	{
		try { testsSaying(steps); }
		catch (const std::exception& error) { return error.what(); }
		return {};
	}
}

TEST_CASE("every game's own tests hold", "[tests]")
{
	const std::vector<std::string> files = gameFilesIn("tests");
	REQUIRE_FALSE(files.empty());
	for (const std::string& file : files)
	{
		DYNAMIC_SECTION(file)
		{
			const GameTests tests = readTests(file);
			const std::string problems = problemsOf(playTests(tests, "descriptions/" + tests.game + ".xml"));
			INFO(problems);
			CHECK(problems.empty());
		}
	}
}

TEST_CASE("a game's tests hold on steps of another length and from other random numbers", "[tests]")
{
	const GameTests tests = readTests("tests/volley.xml");
	for (const float step : { 1.0f / 60.0f, 1.0f / 20.0f, 1.0f / 144.0f })
	{
		for (const unsigned int seed : { 2u, 3u })
		{
			INFO("step " << step << ", seed " << seed);
			const std::string problems = problemsOf(playTests(tests, "descriptions/volley.xml", XmlDocumentFactory::defaultBackend(), { step, seed }));
			INFO(problems);
			CHECK(problems.empty());
		}
	}
}

TEST_CASE("a rule broken on purpose fails the tests about it and no others", "[tests]")
{
	// The speed-up at the fourth hit; the fifth is from the fourth.
	CHECK(namesThatFail(volleyWith("<value>ball.velocity.x</value><value>1.3</value>", "<value>ball.velocity.x</value><value>1.2</value>")) == "fourthhit fifthhit twelfthhit point");
	CHECK(namesThatFail(volleyWith("<atleast>11</atleast>", "<atleast>12</atleast>")) == "over choicekept");
	CHECK(namesThatFail(volleyWith("<keep object=\"computer\" />", "<keep object=\"title\" />")) == "choicekept");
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
