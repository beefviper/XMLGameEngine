// tests.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

#include "engine/tests.h"

#include "engine/log.h"
#include "engine/played.h"
#include "engine/testplay.h"
#include "game/random.h"
#include "window/picture.h"

#include <cctype>
#include <filesystem>
#include <fstream>
#include <map>
#include <memory>
#include <optional>
#include <set>
#include <sstream>
#include <utility>

namespace xge
{
	namespace
	{
		// The random numbers fixed while the tests play, then as they were.
		class SeedFor
		{
		public:
			explicit SeedFor(unsigned int seed) : before(fixedRandomSeed()) { fixRandomSeed(seed); }
			~SeedFor() { fixRandomSeed(before); }
			SeedFor(const SeedFor&) = delete;
			SeedFor& operator=(const SeedFor&) = delete;

		private:
			std::optional<unsigned int> before;
		};

		// The maps a test begins from: those of the test it is from, its own
		// in place of one of the same name.
		MapRows beginOf(const GameTest& test, const std::map<std::string, const GameTest*>& byName)
		{
			MapRows begin = test.begin;
			if (!test.from.empty()) { begin.merge(beginOf(*byName.at(test.from), byName)); }
			return begin;
		}

		// The tests a same= names, in these steps and those within them.
		void addCompared(const std::vector<TestStep>& steps, std::set<std::string>& names)
		{
			for (const TestStep& step : steps)
			{
				if (step.kind == TestStep::Kind::Same) { names.insert(step.name); }
				for (const std::vector<TestStep>* const inner : { &step.asked, &step.steps, &step.otherwise }) { addCompared(*inner, names); }
			}
		}

		// A test's steps after those of the test it is from.
		std::vector<TestStep> stepsOf(const GameTest& test, const std::map<std::string, const GameTest*>& byName)
		{
			std::vector<TestStep> steps;
			if (!test.from.empty()) { steps = stepsOf(*byName.at(test.from), byName); }
			steps.insert(steps.end(), test.steps.begin(), test.steps.end());
			return steps;
		}

		// What is wrong with how often an <expect> held over all the tries.
		std::string wrongShare(const std::map<const TestStep*, Tally>& tallies, const std::vector<std::string>& lines)
		{
			for (const auto& [step, tally] : tallies)
			{
				const float percent = 100.0f * static_cast<float>(tally.held) / static_cast<float>(tally.looked);
				if (comparesInTest(step->often->compare, percent, step->often->percent)) { continue; }
				std::ostringstream problem;
				problem << "line " << step->line << ": " << (step->line > 0 && static_cast<std::size_t>(step->line) <= lines.size() ? lines[static_cast<std::size_t>(step->line) - 1] : "")
					<< "\nso " << tally.held << " times of " << tally.looked << ", " << percent << " in a hundred";
				return problem.str();
			}
			return {};
		}

		// Played as many times as its <tries>, each with other random numbers.
		// The seed of the last one played goes into `lastSeed`.
		PlayEnd playTest(const GameTest& test, PlaySetup setup, const std::vector<TestStep>& steps, unsigned int& lastSeed)
		{
			std::map<const TestStep*, Tally> tallies;
			PlayEnd end;
			for (int time = 0; time < test.tries; ++time)
			{
				const SeedFor each(setup.seed);
				lastSeed = setup.seed;
				PlayEnd played = playSteps(setup, steps, tallies);
				++setup.seed;
				if (time == 0) { end.seen = std::move(played.seen); }
				if (played.problem.empty()) { continue; }
				end.problem = (test.tries > 1 ? "try " + std::to_string(time + 1) + " of " + std::to_string(test.tries) + ", " : "") + played.problem;
				return end;
			}
			if (test.tries > 1) { end.problem = wrongShare(tallies, setup.lines); }
			return end;
		}

		// The play that failed, once more, with all that happens in it written
		// into `logFile`, and a picture beside it of the game as it then is.
		// What did not hold this time, or nothing when it could not be done.
		std::optional<std::string> playLogged(const std::filesystem::path& logFile, const std::string& gameFile, const PlaySetup& setup, const std::vector<TestStep>& steps)
		{
			std::error_code error;
			std::filesystem::create_directories(logFile.parent_path(), error);
			std::ofstream file(logFile, std::ios::binary | std::ios::trunc);
			if (!file) { return std::nullopt; }
			Log log(file, gameFile);
			if (!setup.played.logTo(&log)) { return std::nullopt; }
			std::map<const TestStep*, Tally> tallies;
			const SeedFor again(setup.seed);
			std::string problem = playSteps(setup, steps, tallies).problem;
			if (problem.empty()) { log.note("it held to its end"); }
			else { log.noteFailure(problem.substr(0, problem.find('\n'))); }
			// One that did not even load has nothing to show, nor has another program.
			if (log.isFollowing())
			{
				log.values();
				writePng(pictureNow(setup.played.game()), (logFile.parent_path() / "picture.png").string());
			}
			setup.played.logTo(nullptr);
			return problem;
		}
	}

	std::string asFolderName(std::string name)
	{
		constexpr std::size_t longest = 100; // a path on Windows ends at 260
		if (name.size() > longest) { name.resize(longest); }
		for (char& c : name) { if (!std::isalnum(static_cast<unsigned char>(c))) { c = '-'; } }
		return name;
	}

	std::string evidenceFolderOf(const std::string& gameFile)
	{
		std::error_code error;
		const std::filesystem::path temporary = std::filesystem::temp_directory_path(error);
		return error ? std::string() : (temporary / "xge-failed-tests" / std::filesystem::path(gameFile).stem()).string();
	}

	std::vector<TestResult> playTests(const GameTests& tests, const std::string& gameFile, XmlBackend backend, const TestPace& pace)
	{
		std::map<std::string, const GameTest*> byName;
		std::set<std::string> compared;
		for (const GameTest& test : tests.tests)
		{
			byName[test.name] = &test;
			addCompared(test.steps, compared);
		}

		if (!pace.evidence.empty())
		{
			std::error_code error;
			std::filesystem::remove_all(pace.evidence, error);
		}

		const std::unique_ptr<Played> played = pace.program.empty() ? playedHere(gameFile, backend) : playedBy(pace.program, gameFile, backend);
		std::set<std::string> failed;
		std::map<std::string, SeenThings> ends;
		std::vector<TestResult> results;
		for (const GameTest& test : tests.tests)
		{
			TestResult result{ test.name, test.says, {} };
			if (failed.contains(test.from))
			{
				result.problem = "not played: it is from '" + test.from + "', which does not hold";
			}
			else
			{
				const PlaySetup setup{ *played, beginOf(test, byName), pace.seed, pace.step, tests.lines, ends, compared.contains(test.name) };
				const std::vector<TestStep> steps = stepsOf(test, byName);
				unsigned int lastSeed = pace.seed;
				PlayEnd end = playTest(test, setup, steps, lastSeed);
				result.problem = std::move(end.problem);
				ends[test.name] = std::move(end.seen);
				if (!result.problem.empty() && !pace.evidence.empty())
				{
					const std::filesystem::path folder = std::filesystem::path(pace.evidence) / asFolderName(test.name);
					const auto playedAgain = [&](Played& by, const char* logFile)
					{
						const PlaySetup failing{ by, setup.begin, lastSeed, setup.step, setup.lines, setup.ends, setup.compared };
						return playLogged(folder / logFile, gameFile, failing, steps);
					};
					const auto leave = [&](Played& by, const char* logFile, const char* title)
					{
						const std::optional<std::string> problem = playedAgain(by, logFile);
						if (!problem) { return false; }
						result.evidence = folder.string();
						result.end += title + endOfLog((folder / logFile).string(), "  ");
						return problem->empty();
					};
					if (pace.program.empty()) { leave(*played, "log.txt", "the end of its log:\n"); }
					else
					{
						leave(*played, "program.txt", "the last the program was told and answered:\n");
						result.heldByEngine = leave(*playedHere(gameFile, backend), "log.txt", "the end of the engine's log:\n");
					}
				}
			}
			if (!result.problem.empty()) { failed.insert(test.name); }
			results.push_back(std::move(result));
		}
		return results;
	}
}
