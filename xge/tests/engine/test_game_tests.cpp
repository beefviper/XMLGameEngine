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
#include "play/physics.h"
#include "scratch.h"

#include <catch2/catch_test_macros.hpp>

#include <cmath>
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
			if (!result.problem.empty()) { all += result.name + ": " + result.problem + "\n" + (result.evidence.empty() ? "" : result.end + "a log of it and a picture are in " + result.evidence + "\n"); }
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
			TestPace pace;
			pace.evidence = evidenceFolderOf("descriptions/" + tests.game + ".xml");
			const std::string problems = problemsOf(playTests(tests, "descriptions/" + tests.game + ".xml", XmlDocumentFactory::defaultBackend(), pace));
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
					TestPace pace{ step, seed };
					pace.evidence = evidenceFolderOf("descriptions/" + tests.game + ".xml") + "-long-" + std::to_string(std::lround(1.0f / step)) + "-" + std::to_string(seed);
					const std::string problems = problemsOf(playTests(tests, "descriptions/" + tests.game + ".xml", XmlDocumentFactory::defaultBackend(), pace));
					INFO(problems);
					CHECK(problems.empty());
				}
			}
		}
	}
}

TEST_CASE("a game's tests hold in the stepped physics too", "[.long][tests][ownsteps]")
{
	struct UsualAgain
	{
		~UsualAgain() { givePhysics(std::nullopt); }
	} usualAgain;
	for (const std::string& file : gameFilesIn("tests"))
	{
		DYNAMIC_SECTION(std::filesystem::path(file).stem().string())
		{
			const GameTests tests = readTests(file);
			for (const Physics::Method method : { Physics::Method::Stepped, Physics::Method::Whole })
			{
				const std::string name = method == Physics::Method::Whole ? "-whole-" : "-stepped-";
				givePhysics(Physics{ method });
				for (const float step : { 1.0f / 60.0f, 1.0f / 20.0f, 1.0f / 200.0f })
				{
					INFO(name << " step " << step);
					TestPace pace{ step, 2 };
					pace.evidence = evidenceFolderOf("descriptions/" + tests.game + ".xml") + name + std::to_string(std::lround(1.0f / step));
					const std::string problems = problemsOf(playTests(tests, "descriptions/" + tests.game + ".xml", XmlDocumentFactory::defaultBackend(), pace));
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
	CHECK(failWith("volley", "<value>ball.velocity.x</value><value>1.3</value>", "<value>ball.velocity.x</value><value>1.2</value>") == "fourthhit fifthhit twelfthhit point slantfaster");
	CHECK(failWith("volley", "<atleast>11</atleast>", "<atleast>12</atleast>") == "over choicekept");
	CHECK(failWith("volley", "<keep object=\"computer\" />", "<keep object=\"title\" />") == "choicekept kept");

	CHECK(failWith("homefold", "<inc variable=\"status.pace\">15</inc>", "<inc variable=\"status.pace\">10</inc>") == "cleared");
	CHECK(failWith("homefold", "heel</near>", "20</near>") == "follows heels");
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

TEST_CASE("a game's test asks for silence, and pushes a pad's stick", "[tests]")
{
	const std::string start = "<tap button=\"num2\" />";
	const std::string served = start + "<set variable=\"ball.x\">400</set><set variable=\"ball.y\">20</set><set variable=\"ball.velocity.x\">0</set><set variable=\"ball.velocity.y\">-400</set><wait>0.2</wait>";
	CHECK(problemPlaying(start + "<expect sound=\"wall\"><silent /></expect>").empty());
	CHECK(problemPlaying(served + "\n<expect sound=\"wall\"><silent /></expect>").find("'wall' is heard") != std::string::npos);
	CHECK(problemPlaying("<expect sound=\"wal\"><silent /></expect>").find("no sound named 'wal'") != std::string::npos);

	const std::string before = start + "<remember name=\"was\" object=\"paddle2\" />";
	const std::string lower = "<wait>0.1</wait><expect object=\"paddle2\" variable=\"y\"><above>was.y</above></expect>";
	CHECK(problemPlaying(before + "<point stick=\"pad2\"><x>0</x><y>0.6</y></point>" + lower).empty());
	CHECK_FALSE(problemPlaying(before + "<point stick=\"pad2\"><x>0</x><y>0.4</y></point>" + lower).empty());
	CHECK_FALSE(problemPlaying(before + "<point stick=\"pad1\"><x>0</x><y>0.6</y></point>" + lower).empty());
}

TEST_CASE("a repeat until a sound ends when it is heard at any moment of a round", "[tests]")
{
	const std::string served = "<tap button=\"num2\" /><set variable=\"ball.x\">400</set><set variable=\"ball.y\">20</set><set variable=\"ball.velocity.x\">0</set><set variable=\"ball.velocity.y\">-400</set>";
	const std::string twoWaits = "<until sound=\"wall\"><within>0.6</within></until><wait>0.2</wait><wait>0.2</wait></repeat>";
	CHECK(problemPlaying(served + "<repeat>" + twoWaits + "<expect object=\"ball\" variable=\"y\"><below>200</below></expect>").empty());
	CHECK_FALSE(problemPlaying("<tap button=\"num2\" /><repeat>" + twoWaits).empty());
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

TEST_CASE("a test's <point> moves the mouse, and mouse.left clicks there", "[tests]")
{
	const std::string click = "<tap button=\"num2\" /><point><x>280</x><y>170</y></point><tap button=\"mouse.left\" />";
	CHECK(problemPlaying(click + "<expect map=\"grid\"><row>x..</row><row>...</row><row>...</row></expect>", "tictactoe").empty());
	const std::string anywhere = "<tap button=\"num2\" /><point><x><random><min>220</min><max>330</max></random></x><y>170</y></point><tap button=\"mouse.left\" />";
	CHECK(problemPlaying(anywhere + "<expect map=\"grid\"><row>x..</row><row>...</row><row>...</row></expect>", "tictactoe").empty());
}

TEST_CASE("a test does the games' own verbs, and says when one is refused", "[tests]")
{
	CHECK(problemPlaying("<tap button=\"num1\" /><push state=\"over\" /><expect state=\"over\" />").empty());
	CHECK(problemPlaying("<become object=\"computer\" sprite=\"smart\" /><expect object=\"computer\" sprite=\"smart\" />").empty());
	CHECK(problemPlaying("<become object=\"computer\" sprite=\"smrt\" />").find("did you mean 'smart'") != std::string::npos);
	CHECK(problemPlaying("<tap button=\"num2\" /><pass object=\"players\" /><expect object=\"whiteside\" sprite=\"playing\" />", "backgammon").empty());
	CHECK(problemPlaying("<tap button=\"num2\" /><send from=\"used\" into=\"rolled\">3</send><expect object=\"rolled\" variable=\"held\"><equal>3</equal></expect>", "backgammon").empty());

	const std::string stone = "<spawn object=\"stone\"><position><x>100</x><y>50</y></position></spawn>";
	CHECK(problemPlaying("<tap button=\"num1\" />" + stone + "<expect class=\"stone\" total=\"count\"><equal>1</equal><within>0.1</within></expect>", "hailword").empty());
	std::string nine = "<tap button=\"num1\" />";
	for (int i = 0; i < 9; ++i) { nine += stone; }
	CHECK(problemPlaying(nine, "hailword").find("the game refuses it") != std::string::npos);
}

TEST_CASE("a test asks what scene the game is in, and enters another", "[tests]")
{
	CHECK(problemPlaying("<tap button=\"num1\" /><expect scene=\"wave1\" /><enter scene=\"wave2\" /><expect scene=\"wave2\" />", "embers").empty());
	CHECK(problemPlaying("<tap button=\"num1\" /><expect scene=\"wave2\" />", "embers").find("the scene is 'playing.wave1'") != std::string::npos);
	CHECK(problemPlaying("<tap button=\"num1\" /><trigger object=\"builder\" action=\"lose\" /><expect state=\"fallen\"><within>0.1</within></expect>", "scaffold").empty());
	CHECK(problemPlaying("<trigger object=\"builder\" action=\"jmp\" />", "scaffold").find("jmp") != std::string::npos);
	CHECK(problemPlaying("<enter scene=\"wav2\" />", "embers").find("no scene named 'wav2'") != std::string::npos);
}

TEST_CASE("a test hears the sounds begun since its last step that did something", "[tests]")
{
	const std::string wall = "<tap button=\"num1\" /><set variable=\"ball.y\">1</set><set variable=\"ball.velocity.y\">-200</set>";
	CHECK(problemPlaying(wall + "<wait>0.1</wait><expect state=\"playing\" /><expect sound=\"wall\" />").empty());
	CHECK(problemPlaying(wall + "<expect sound=\"wall\"><within>0.1</within></expect>").empty());
	CHECK(problemPlaying(wall + "<wait>0.1</wait><wait>0.1</wait><expect sound=\"wall\" />").find("no sound is played") != std::string::npos);
	CHECK(problemPlaying(wall + "<wait>0.1</wait><expect sound=\"paddle\" />").find("played: 'wall'") != std::string::npos);
	CHECK(problemPlaying("<expect sound=\"wal\" />").find("did you mean 'wall'") != std::string::npos);
}

TEST_CASE("a test looks at the picture: words, colors, which way round and what is over what", "[tests]")
{
	const std::string stone = "<tap button=\"num1\" /><spawn object=\"stone\" /><wait>0.05</wait><set variable=\"stone.1.word\">BASIL</set>";
	CHECK(problemPlaying(stone + "<expect object=\"stone.1\"><reads>BASIL</reads></expect><tap button=\"b\" /><expect object=\"stone.1\"><reads>ASIL</reads></expect>", "hailword").empty());
	CHECK(problemPlaying(stone + "<expect object=\"stone.1\"><reads>MINT</reads></expect>", "hailword").find("stone.1 reads 'BASIL'") != std::string::npos);
	CHECK(problemPlaying("<tap button=\"num1\" /><expect object=\"ball\"><reads>5</reads></expect>").find("'ball' is no text") != std::string::npos);

	CHECK(problemPlaying("<tap button=\"num2\" /><expect object=\"felt\"><color>darkgreen</color></expect><expect object=\"red\"><color>red</color></expect>", "backgammon").find("no object named 'red'") != std::string::npos);
	CHECK(problemPlaying("<tap button=\"num2\" /><expect object=\"felt\"><color>darkgreen</color></expect><expect class=\"red\"><color>red</color></expect>", "backgammon").empty());
	CHECK(problemPlaying("<tap button=\"num2\" /><expect class=\"red\"><color>cyan</color></expect>", "backgammon").find("nothing of red on the screen is cyan") != std::string::npos);
	CHECK(problemPlaying("<expect object=\"title\"><color>rde</color></expect>").find("no color named 'rde'") != std::string::npos);

	CHECK(problemPlaying("<tap button=\"num2\" /><expect class=\"red\"><infront object=\"felt\" /></expect>", "backgammon").empty());
	CHECK(problemPlaying("<tap button=\"num2\" /><expect object=\"felt\"><infront class=\"red\" /></expect>", "backgammon").find("felt is drawn under") != std::string::npos);

	CHECK(problemPlaying("<tap button=\"num1\" /><expect object=\"pip\"><mirrored>false</mirrored></expect>", "cubehop").empty());
	CHECK(problemPlaying("<tap button=\"num1\" /><expect object=\"pip\"><mirrored /></expect>", "cubehop").find("pip is not mirrored") != std::string::npos);
	CHECK(problemPlaying("<expect object=\"title\"><mirrored /></expect>").find("has no <mirror>") != std::string::npos);
}

TEST_CASE("a test measures how far one thing is from the nearest of another", "[tests]")
{
	const std::string put = "<tap button=\"num1\" /><set variable=\"ball.x\"><add><value>paddle1.x</value><value>100</value></add></set><set variable=\"ball.y\">paddle1.y</set>";
	CHECK(problemPlaying(put + "<expect object=\"ball\" distance=\"paddles\"><below>120</below></expect>").empty());
	CHECK(problemPlaying(put + "<expect object=\"ball\" distance=\"paddle1\"><below>20</below></expect>").find("ball's distance from paddle1 is") != std::string::npos);
}

TEST_CASE("a test repeats its steps until something is so, or for some seconds", "[tests]")
{
	const std::string tapping = "<repeat><until object=\"pip\" sprite=\"nosuchlook\" /><wait>0.1</wait></repeat>";
	CHECK(problemPlaying(tapping, "cubehop").find("has no look named") != std::string::npos);
	const std::string count = "<tap button=\"num1\" /><set variable=\"paddle1.score\">0</set>";
	const std::string more = "<set variable=\"paddle1.score\"><add><value>paddle1.score</value><value>1</value></add></set>";
	const std::string is = "<expect object=\"paddle1\" variable=\"score\"><equal>";
	CHECK(problemPlaying(count + "<repeat><until object=\"paddle1\" variable=\"score\"><atleast>4</atleast></until>" + more + "</repeat>" + is + "4</equal></expect>").empty());
	CHECK(problemPlaying(count + "<repeat><for>0.5</for>" + more + "<wait>0.1</wait></repeat>" + is + "5</equal></expect>").empty());
	CHECK(problemPlaying(count + "<repeat><until state=\"title\"><within>1</within></until><wait>0.1</wait></repeat>").find("after 1 seconds of it, the state is 'playing'") != std::string::npos);
	// A step inside that does not hold is the one shown.
	CHECK(problemPlaying("<repeat>\n<for>1</for>\n<expect state=\"over\" />\n</repeat>").find("line 5") == 0);
}

TEST_CASE("a test's <condition> does its steps when it is so, and its <otherwise> when not", "[tests]")
{
	const std::string either = "\"><tap button=\"num1\" /><otherwise><tap button=\"a\" /></otherwise></condition>";
	CHECK(problemPlaying("<condition state=\"title" + either + "<expect state=\"playing\" />").empty());
	CHECK(problemPlaying("<condition state=\"over" + either + "<expect state=\"title\" />").empty());
	CHECK(problemPlaying("<condition object=\"title\"><shown /><tap button=\"num1\" /></condition><expect state=\"playing\" />").empty());
}

TEST_CASE("a test's <tries> are plays with other random numbers, and <often> says in how many of them", "[tests]")
{
	const std::string tries = "<tries>40</tries><set variable=\"ball.x\"><random><min>0</min><max>100</max></random></set>";
	const std::string half = "<expect object=\"ball\" variable=\"x\"><above>50</above><often>";
	CHECK(problemPlaying(tries + half + "<atleast>25</atleast></often></expect>" + half + "<atmost>75</atmost></often></expect>").empty());
	const std::string problem = problemPlaying(tries + "\n" + half + "<above>90</above></often></expect>");
	INFO(problem);
	CHECK(problem.find("line 4: <expect") == 0);
	CHECK(problem.find("times of 40") != std::string::npos);
	CHECK(problemPlaying(tries + "<expect object=\"ball\" variable=\"x\"><above>50</above></expect>").find("of 40, line 3") != std::string::npos);
	CHECK(problemReading(half + "<atleast>1</atleast></often></expect>").find("played once") != std::string::npos);
}

TEST_CASE("a test's same= compares everything with how another test ends", "[tests]")
{
	const auto second = [](const std::string& steps)
	{
		const GameTests tests = testsSaying("<tap button=\"num1\" /><wait>0.5</wait></test><test name=\"two\"><says>two</says>" + steps + "<expect same=\"one\" />");
		return playTests(tests, "descriptions/volley.xml").back().problem;
	};
	CHECK(second("<tap button=\"num1\" /><wait>0.5</wait>").empty());
	const std::string problem = second("<tap button=\"num1\" /><wait>0.5</wait><set variable=\"paddle1.score\">3</set>");
	INFO(problem);
	CHECK(problem.find("paddle1.score is 3; it is 0 at the end of 'one'") != std::string::npos);
	CHECK(problemReading("<expect same=\"oen\" />").find("names no test above it") != std::string::npos);
}

TEST_CASE("a test's <restart /> keeps only what the game keeps", "[tests]")
{
	const std::string played = "<tap button=\"num2\" /><set variable=\"score.red\">3</set><set variable=\"cube.value\">8</set><restart /><expect state=\"title\" />";
	CHECK(problemPlaying(played + "<expect object=\"score\" variable=\"red\"><equal>3</equal></expect>", "backgammon").empty());
	CHECK(problemPlaying(played + "<expect object=\"cube\" variable=\"value\"><equal>1</equal></expect>", "backgammon").empty());
}

TEST_CASE("a test's rows may be given to a map that only counts its own", "[tests]")
{
	// Quadfall's well is <columns> and <rows> alone.
	const std::string empty = "<row>............</row>";
	std::string rows;
	for (int i = 0; i < 17; ++i) { rows += empty; }
	const std::string floor = rows + "<row>b..........q</row>";
	CHECK(problemPlaying("<map name=\"board\">" + floor + "</map><tap button=\"num1\" /><expect object=\"white\" variable=\"row\"><equal>18</equal></expect>", "quadfall").empty());
	CHECK(problemPlaying("<map name=\"board\">" + rows + "</map><tap button=\"num1\" />", "quadfall").find("has 18 rows of 12") != std::string::npos);
}

TEST_CASE("a test lays one held thing on a holder from wherever it lies, and asks where it is", "[tests]")
{
	const std::string dealt = "<tap button=\"num1\" />";
	const auto problemIn = [&](const std::string& steps) { return problemPlaying(dealt + steps, "klondike"); };
	CHECK(problemIn("<send object=\"cards.9.2\" into=\"waste\" /> <expect object=\"cards.9.2\" holder=\"waste\" /> <expect object=\"cards.9.2\" sprite=\"face\" />").empty());
	// From there to another, the other way up: the pack is still 52.
	CHECK(problemIn("<send object=\"cards.9.2\" into=\"waste\" /> <send object=\"cards.9.2\" into=\"columns.1.1\" sprite=\"back\" /> <expect object=\"waste\" variable=\"held\"><equal>0</equal></expect> <expect object=\"cards.9.2\" sprite=\"back\" /> <expect class=\"place\" variable=\"held\" total=\"sum\"><equal>52</equal></expect>").empty());
	CHECK(problemIn("<send object=\"cards.9.2\" into=\"waste\" /> <expect object=\"cards.9.2\" holder=\"stock\" />").find("cards.9.2 is in 'playing.waste'") != std::string::npos);
	CHECK(problemIn("<send object=\"title\" into=\"waste\" />").find("title") != std::string::npos);
	CHECK(problemIn("<send object=\"cards.9.2\" into=\"winner\" />").find("winner") != std::string::npos);
	CHECK(problemReading("<send into=\"waste\" />").find("needs from=") != std::string::npos);
	CHECK(problemReading("<send object=\"cards.9.2\" into=\"waste\">2</send>").find("nothing is written in it") != std::string::npos);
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
