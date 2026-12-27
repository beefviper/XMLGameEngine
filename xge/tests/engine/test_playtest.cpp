// test_playtest.cpp
// XML Game Engine
// author: beefviper
// date: Dec 27, 2026
//
// What a game tells as it plays, and what is made of it: the log
// (engine/log.h), what never came up (engine/coverage.h) and the playtest
// report (engine/playtest.h).

#include "cli.h"
#include "engine/coverage.h"
#include "engine/log.h"
#include "engine/package.h"
#include "engine/playtest.h"
#include "engine/tests.h"
#include "engine/unseen.h"
#include "game/warning.h"
#include "load/tests.h"
#include "scratch.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <filesystem>
#include <fstream>
#include <optional>
#include <set>
#include <sstream>
#include <string>
#include <vector>

using namespace xge;

namespace
{
	// A ball falls onto a floor three times and the game is over. Nothing is
	// a ghost, the bell never rings, and no key goes to the cellar.
	const std::string dropGame = R"(<game xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="../xgedef.xsd">
  <window name="Drop"><width>200</width><height>200</height></window>
  <variables><variable name="unused">0</variable></variables>
  <states>
    <state name="title">
      <inputs><input><button>num1</button><push state="playing" /></input></inputs>
    </state>
    <state name="playing">
      <objects>
        <object name="ball" class="ball">
          <sprite name="whole"><circle><radius>5</radius></circle></sprite>
          <sprite name="broken"><rectangle><width>10</width><height>10</height></rectangle></sprite>
          <position><x>100</x><y>20</y></position>
          <velocity><x>0</x><y>300</y></velocity>
          <collisions>
            <collision class="floor"><inc variable="ball.drops" /><play sound="thud" /><reset /></collision>
            <collision class="ghost"><die /></collision>
          </collisions>
          <variables><variable name="drops">0</variable></variables>
        </object>
        <object name="floor" class="floor">
          <sprite><rectangle><width>200</width><height>10</height></rectangle></sprite>
          <position><x>0</x><y>180</y></position>
          <collisions />
        </object>
      </objects>
      <inputs><input button="space"><become object="ball" sprite="whole" /></input></inputs>
      <conditions>
        <condition object="ball" variable="drops"><atleast>3</atleast><push state="over" /></condition>
        <condition object="ball" variable="drops"><atleast>50</atleast><play sound="bell" /></condition>
      </conditions>
    </state>
    <state name="over">
      <inputs><input button="space"><reset /></input></inputs>
    </state>
    <state name="cellar"><objects><object name="ghost" class="ghost"><sprite><circle><radius>5</radius></circle></sprite><position><x>0</x><y>0</y></position><collisions /></object></objects><inputs><input button="space"><pop /></input></inputs></state>
  </states>
  <sounds>
    <sound name="thud"><note pitch="C3">0.1</note></sound>
    <sound name="bell"><note pitch="C6">0.1</note></sound>
  </sounds>
</game>
)";

	class DropGame
	{
	public:
		DropGame() { std::ofstream(path, std::ios::binary) << dropGame; }
		~DropGame()
		{
			std::error_code ignored;
			std::filesystem::remove(path, ignored);
		}
		DropGame(const DropGame&) = delete;
		DropGame& operator=(const DropGame&) = delete;

		const std::string path{ scratchName("descriptions/drop.xml") };
	};

	class TemporaryFolder
	{
	public:
		TemporaryFolder() { std::filesystem::create_directories(path); }
		~TemporaryFolder()
		{
			std::error_code ignored;
			std::filesystem::remove_all(path, ignored);
		}
		TemporaryFolder(const TemporaryFolder&) = delete;
		TemporaryFolder& operator=(const TemporaryFolder&) = delete;

		const std::filesystem::path path{ std::filesystem::temp_directory_path() / scratchName("xge_playtest") };
	};

	std::string textOf(const std::filesystem::path& file) { return wholeFile(file).value_or(""); }

	bool holds(const std::string& text, const std::string& part) { return text.find(part) != std::string::npos; }

	std::string loggedDrop(const LogWants& wants = {}, int steps = 240)
	{
		const DropGame drop;
		std::ostringstream text;
		Unseen play(drop.path);
		{
			Log log(text, drop.path, wants);
			log.follow(play.game());
			play.engine().handleKeyPressed(KeyCode::Num1);
			for (int i = 0; i < steps; ++i) { play.step(kSixtieth); }
			log.values();
		}
		CHECK_FALSE(play.game().isHeard());
		return text.str();
	}

	bool says(const std::vector<NeverSeen>& never, const std::string& kind, const std::string& part)
	{
		return std::any_of(never.begin(), never.end(), [&](const NeverSeen& each) { return each.kind == kind && holds(each.how, part); });
	}
}

TEST_CASE("a log says what happened, when, and the line of the game file that did it", "[log]")
{
	const std::string log = loggedDrop();
	INFO(log);
	CHECK(holds(log, "num1 pressed by a player"));
	CHECK(holds(log, "playing began"));
	CHECK(holds(log, "playing.ball met playing.floor: its rule ran\tline 16: <collision class=\"floor\">"));
	CHECK(holds(log, "playing.ball.drops 2 -> 3"));
	CHECK(holds(log, "\tsound\tthud played"));
	CHECK(holds(log, "over began"));
	CHECK(holds(log, "\tvalue\tstate=over"));
}

TEST_CASE("a log keeps to the topics and names it is asked for, and to how the state changes", "[log]")
{
	const std::string sounds = loggedDrop({ { Topic::Sound }, {} });
	CHECK(holds(sounds, "thud played"));
	CHECK(holds(sounds, "over began"));
	CHECK_FALSE(holds(sounds, "\ttouch\t"));
	const std::string floor = loggedDrop({ {}, { "floor" } });
	CHECK(holds(floor, "met playing.floor"));
	CHECK_FALSE(holds(floor, "thud played"));
}

TEST_CASE("a log writes what goes on every step once, and once more when it stops", "[log]")
{
	std::ostringstream text;
	{
		Log log(text, "descriptions/volley.xml");
		for (int step = 0; step < 20; ++step)
		{
			log.stepBegan(kSixtieth);
			if (step < 10) { log.hear({ Topic::Number, Did::Changed, Name::of("ball"), Name::of("height"), 0, static_cast<float>(step), static_cast<float>(step + 1) }); }
		}
	}
	INFO(text.str());
	CHECK(holds(text.str(), "ball.height 0 -> 1\n"));
	CHECK(holds(text.str(), "ball.height 9 more times, until step 10, now 10\n"));
	CHECK_FALSE(holds(text.str(), "4 -> 5"));
}

TEST_CASE("a warning goes into the log, and only there when it is taken quietly", "[log]")
{
	std::ostringstream text;
	std::vector<std::string> taken;
	{
		const WarningsTaken quietly([&](const std::string& warning) { taken.push_back(warning); }, true);
		const Log log(text, "descriptions/volley.xml");
		warn("the ball has ", 2, " sides");
	}
	CHECK(taken == std::vector<std::string>{ "the ball has 2 sides" });
	CHECK(holds(text.str(), "\twarning\tthe ball has 2 sides\n"));
}

TEST_CASE("xgecli --log writes a picture every so often, and in the log how everything then was", "[log][cli]")
{
	const TemporaryFolder folder;
	const std::string file = (folder.path / "play.txt").string();
	std::ostringstream out;
	const CliOptions options = parseCommandLine({ "volley", "--frames", "60", "--seed", "1", "--log", file, "--picture-every", "30" });
	REQUIRE(playFrames("descriptions/volley.xml", options, out) == EXIT_SUCCESS);
	for (const char* const name : { "play-000000.png", "play-000030.png", "play-000060.png" })
	{
		INFO(name);
		CHECK(std::filesystem::exists(folder.path / name));
		CHECK(holds(textOf(file), std::string("\tpicture\t") + name + "\n"));
	}
	CHECK(holds(textOf(file), "60\t1.000\tvalue\tstate=title"));
	CHECK(holds(textOf(file), "title.start"));
}

TEST_CASE("logging a game changes nothing in how it plays", "[log]")
{
	const auto playedOut = [](bool logged)
	{
		std::ostringstream log;
		std::ostringstream state;
		Unseen play("descriptions/brickbat.xml");
		std::optional<Log> writing;
		if (logged) { writing.emplace(log, "descriptions/brickbat.xml"); writing->follow(play.game()); }
		play.game().letComputerPlay(true);
		play.engine().lookAheadThreads(0);
		play.engine().record(5);
		play.engine().handleKeyPressed(KeyCode::Num1);
		for (int i = 0; i < 300; ++i) { play.step(kSixtieth); }
		writing.reset();
		play.game().describe(state, 300, 5.0);
		return state.str();
	};
	CHECK(playedOut(true) == playedOut(false));
}

TEST_CASE("a playtest says how the plays ended and what never came up", "[playtest]")
{
	const DropGame drop;
	PlaytestWants wants;
	wants.seeds = 2;
	wants.seconds = 20.0f;
	const Playtest played = playtest(drop.path, wants);
	REQUIRE(played.plays.size() == 4);
	for (const Playtest::Play& play : played.plays)
	{
		INFO(play.error);
		CHECK(play.error.empty());
		CHECK(play.ended);
		CHECK(play.state == "over");
	}
	std::ostringstream report;
	writePlaytest(report, played);
	INFO(report.str());
	CHECK(says(played.never, "state", "cellar never began"));
	CHECK(says(played.never, "rule", "never met"));
	CHECK(says(played.never, "look", "broken"));
	CHECK(says(played.never, "sound", "bell"));
	CHECK(says(played.never, "condition", "never held"));
	CHECK(played.never.size() == 5);

	std::ostringstream again;
	writePlaytest(again, playtest(drop.path, wants));
	CHECK(report.str() == again.str());
}

TEST_CASE("whoever watches is told of each engine as it begins and ends", "[log]")
{
	struct Watcher : EngineWatcher
	{
		void began(Game& game) override { told.push_back("began " + std::filesystem::path(game.file()).filename().string()); }
		void ends(Game& game) override { told.push_back("ends " + std::filesystem::path(game.file()).filename().string()); }
		std::vector<std::string> told;
	} watcher;

	EngineWatcher* const before = Engine::watchedBy(&watcher);
	{
		const Unseen volley("descriptions/volley.xml");
		Engine::watchedBy(before);
		const Unseen notTold("descriptions/brickbat.xml");
	}
	CHECK(watcher.told == std::vector<std::string>{ "began volley.xml", "ends volley.xml" });
}

TEST_CASE("warnings go on being taken when the first to take them ends first", "[log]")
{
	std::vector<std::string> first, second;
	auto one = std::make_unique<WarningsTaken>([&](const std::string& text) { first.push_back(text); }, true);
	auto two = std::make_unique<WarningsTaken>([&](const std::string& text) { second.push_back(text); }, true);
	one.reset();
	warn("the lamp is out");
	two.reset();
	CHECK(first.empty());
	CHECK(second == std::vector<std::string>{ "the lamp is out" });
}

TEST_CASE("a game ends in the states that start over and go nowhere back", "[playtest]")
{
	Unseen play("descriptions/volley.xml");
	CHECK(endStatesOf(play.game()) == std::vector<Name>{ Name::of("over") });
}

TEST_CASE("a test that does not hold leaves a log and a picture, gone once it holds", "[playtest][tests]")
{
	const DropGame drop;
	const TemporaryFolder folder;
	const std::string stem = std::filesystem::path(drop.path).stem().string();
	const auto playedWith = [&](const std::string& state)
	{
		const std::string file = (folder.path / "tests.xml").string();
		std::ofstream(file, std::ios::binary) << "<tests xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\" game=\"" + stem + "\"><test name=\"starts\"><says>it starts</says><tap button=\"num1\" /><expect state=\"" + state + "\" /></test></tests>";
		TestPace pace;
		pace.evidence = (folder.path / "left").string();
		return playTests(readTests(file), drop.path, XmlDocumentFactory::defaultBackend(), pace).front();
	};

	const TestResult failed = playedWith("over");
	REQUIRE_FALSE(failed.problem.empty());
	REQUIRE_FALSE(failed.evidence.empty());
	CHECK(failed.end.find("key num1 pressed") != std::string::npos);
	CHECK(failed.end.find("it did not hold") != std::string::npos);
	const std::filesystem::path left(failed.evidence);
	CHECK(std::filesystem::exists(left / "picture.png"));
	CHECK(holds(textOf(left / "log.txt"), "playing began"));
	CHECK(holds(textOf(left / "log.txt"), "it did not hold"));

	CHECK(playedWith("playing").evidence.empty());
	CHECK_FALSE(std::filesystem::exists(left));
}

TEST_CASE("the options of --log and --playtest go with what plays a game", "[cli][playtest]")
{
	const CliOptions some = parseCommandLine({ "volley", "crumbs", "--playtest", "3", "--seed", "7", "--seconds", "30" });
	CHECK(some.playtest == 3);
	CHECK(some.seconds == 30);
	CHECK(some.games.size() == 2);
	const CliOptions only = parseCommandLine({ "volley", "--log", "a.txt", "--log-only", "touch", "--log-only", "ball" });
	CHECK(only.logOnly.topics == std::set<Topic>{ Topic::Touch });
	CHECK(only.logOnly.names == std::vector<std::string>{ "ball" });
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--playtest", "3", "--frames", "10" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--playtest", "0" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--seconds", "3" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "crumbs", "--playtest", "3", "--log", "a.txt" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--test", "--log", "a.txt" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--check", "--log", "a.txt" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--picture-every", "3" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--log-only", "touch" }), CliError);
	CHECK(holds(usageText(), "--playtest"));
}
