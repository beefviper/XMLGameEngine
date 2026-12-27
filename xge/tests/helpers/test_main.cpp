// test_main.cpp
// XML Game Engine
// author: beefviper
// date: Oct 13, 2026
//
// The tests load the shipped games as descriptions/<game>.xml and their media
// as assets/, relative to the working directory, the way xgecli and xgegui
// play them: from inside the games folder. ctest starts xgetest there; this
// listener moves into it (see engine/folder.h) when xgetest is started from
// anywhere else, such as the top of the repository.
//
// The engine's randomness (<random>, a wander's turns) is seeded from Catch's
// own seed as each test case starts, so a run that fails is played again,
// exactly, with the seed it printed: xgetest --rng-seed N. Without it the
// engine drew its seed from the machine, and a failure seen once could not
// be brought back. A test that fixes a seed of its own still can.
//
// A test case that fails is played once more after the rest, and every game an
// engine was playing as something in it did not hold is left in a folder of
// the system's temporary files: its log, its file and a picture of that moment.
// The folder goes when that test is next run.

#include "engine/engine.h"
#include "engine/folder.h"
#include "engine/log.h"
#include "engine/tests.h"
#include "game/random.h"
#include "window/picture.h"

#include <catch2/catch_get_random_seed.hpp>
#include <catch2/catch_session.hpp>
#include <catch2/catch_test_case_info.hpp>
#include <catch2/reporters/catch_reporter_event_listener.hpp>
#include <catch2/reporters/catch_reporter_registrars.hpp>

#include <algorithm>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <memory>
#include <optional>
#include <string>
#include <system_error>
#include <vector>

namespace
{
	std::filesystem::path evidenceOf(const std::string& testName)
	{
		return std::filesystem::path(xge::evidenceFolderOf("xgetest")) / xge::asFolderName(testName);
	}

	// The games of a test case as it is played again, a folder each: those
	// being played as something did not hold stay, the rest go.
	class GamesLeft : public xge::EngineWatcher
	{
	public:
		explicit GamesLeft(std::filesystem::path inFolder) : folder(std::move(inFolder)), before(xge::Engine::watchedBy(this)) {}

		~GamesLeft() override
		{
			xge::Engine::watchedBy(before);
			// Thrown out of, or looked at only after: the last one played.
			if (!hasFailed && !games.empty()) { games.back()->stays = true; }
			for (const auto& each : games) { drop(*each); }
		}

		GamesLeft(const GamesLeft&) = delete;
		GamesLeft& operator=(const GamesLeft&) = delete;

		void began(xge::Game& game) override
		{
			for (const auto& each : games) { if (!each->log) { drop(*each); } }
			std::erase_if(games, [](const auto& each) { return !each->log; });

			auto made = std::make_unique<Playing>();
			made->folder = folder / (std::to_string(++count) + "-" + std::filesystem::path(game.file()).stem().string());
			std::error_code error;
			std::filesystem::create_directories(made->folder, error);
			// A game a test wrote for itself is gone with the test.
			std::filesystem::copy_file(game.file(), made->folder / "game.xml", error);
			made->file.open(made->folder / "log.txt", std::ios::binary | std::ios::trunc);
			made->game = &game;
			made->log.emplace(made->file, game.file());
			made->log->follow(game);
			games.push_back(std::move(made));
		}

		void ends(xge::Game& game) override
		{
			for (const auto& each : games) { if (each->game == &game) { each->close(); } }
		}

		void didNotHold(const std::string& what)
		{
			hasFailed = true;
			const bool anyPlays = std::any_of(games.begin(), games.end(), [](const auto& each) { return each->log.has_value(); });
			if (!anyPlays && !games.empty()) { games.back()->stays = true; }
			for (const auto& each : games)
			{
				if (!each->log) { continue; }
				each->stays = true;
				each->log->noteFailure(what);
				each->log->values();
				xge::writePng(xge::pictureNow(*each->game), (each->folder / ("picture-" + std::to_string(++each->pictures) + ".png")).string());
			}
		}

	private:
		struct Playing
		{
			std::filesystem::path folder;
			std::ofstream file;
			std::optional<xge::Log> log; // none: it has ended
			xge::Game* game{ nullptr };
			int pictures{ 0 };
			bool stays{ false };

			void close()
			{
				log.reset();
				file.close();
				game = nullptr;
			}
		};

		static void drop(Playing& playing)
		{
			playing.close();
			std::error_code error;
			if (!playing.stays) { std::filesystem::remove_all(playing.folder, error); }
		}

		std::filesystem::path folder;
		xge::EngineWatcher* before;
		std::vector<std::unique_ptr<Playing>> games;
		int count{ 0 };
		bool hasFailed{ false };
	};

	struct Run
	{
		std::vector<std::string> failed; // the names of the test cases
		bool isAgain{ false };
		bool heldAgain{ false };
		std::optional<GamesLeft> games;
	};

	Run& run()
	{
		static Run its;
		return its;
	}

	class EachTest : public Catch::EventListenerBase
	{
	public:
		using Catch::EventListenerBase::EventListenerBase;

		void testRunStarting(const Catch::TestRunInfo&) override
		{
			xge::enterDataFolder();
		}

		void testCaseStarting(const Catch::TestCaseInfo& test) override
		{
			xge::fixRandomSeed(Catch::getSeed());
			std::error_code error;
			if (run().isAgain) { run().games.emplace(evidenceOf(test.name)); }
			else { std::filesystem::remove_all(evidenceOf(test.name), error); }
		}

		void assertionEnded(const Catch::AssertionStats& stats) override
		{
			const Catch::AssertionResult& result = stats.assertionResult;
			if (!run().games || result.isOk()) { return; }
			const Catch::SourceLineInfo at = result.getSourceInfo();
			run().games->didNotHold(std::filesystem::path(at.file).filename().string() + " line " + std::to_string(at.line) + ": " + result.getExpressionInMacro());
		}

		void testCaseEnded(const Catch::TestCaseStats& stats) override
		{
			run().games.reset();
			const bool failed = stats.totals.testCases.failed > 0;
			if (run().isAgain) { run().heldAgain = !failed; }
			// The games' own tests leave theirs themselves (engine/tests.h).
			else if (failed && !leavesItsOwn(*stats.testInfo)) { run().failed.push_back(stats.testInfo->name); }
		}

	private:
		static bool leavesItsOwn(const Catch::TestCaseInfo& test)
		{
			return std::any_of(test.tags.begin(), test.tags.end(), [](const Catch::Tag& tag) { return tag == Catch::Tag("own") || tag == Catch::Tag("ownsteps"); });
		}
	};

	// As a name is given on Catch's command line.
	std::string asSpec(const std::string& testName)
	{
		std::string spec;
		for (const char c : testName)
		{
			if (std::string("\\,[]\"*~").find(c) != std::string::npos) { spec += '\\'; }
			spec += c;
		}
		return spec;
	}

	void playAgain(Catch::Session& session, const std::string& testName)
	{
		const std::filesystem::path folder = evidenceOf(testName);
		std::error_code error;
		std::filesystem::create_directories(folder, error);
		if (error) { return; }

		Catch::ConfigData asked = session.configData();
		asked.testsOrTags = { asSpec(testName) };
		asked.reporterSpecifications.clear();
		asked.defaultOutputFilename = (folder / "said.txt").string();
		asked.shardCount = 1;
		asked.shardIndex = 0;
		asked.waitForKeypress = Catch::WaitForKeypress::Never;
		session.useConfigData(asked);
		run().heldAgain = false;
		session.run();

		if (run().heldAgain) { std::cerr << "  " << testName << ": it held when played again\n"; }
		std::string ends;
		for (const auto& each : std::filesystem::directory_iterator(folder, error))
		{
			if (each.is_directory()) { ends += "    the end of the log of " + each.path().filename().string() + ":\n" + xge::endOfLog((each.path() / "log.txt").string(), "      "); }
		}
		if (!ends.empty() && !run().heldAgain) { std::cerr << "  " << testName << ": " << folder.string() << '\n' << ends; }
		else { std::filesystem::remove_all(folder, error); }
	}
}

CATCH_REGISTER_LISTENER(EachTest)

int main(int argc, char* argv[])
{
	Catch::Session session;
	if (const int wrong = session.applyCommandLine(argc, argv); wrong != 0) { return wrong; }
	const int result = session.run();

	// More than these at once have one cause, and one is enough to see it.
	constexpr std::size_t most = 5;
	std::vector<std::string> failed = run().failed;
	if (failed.size() > most) { failed.resize(most); }
	if (!failed.empty()) { std::cerr << "Played again, for a log and pictures of the games in it:\n"; }
	run().isAgain = true;
	for (const std::string& testName : failed) { playAgain(session, testName); }
	return result;
}
