// tests.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

#include "engine/tests.h"

#include "engine/testplay.h"
#include "game/random.h"

#include <map>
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
		PlayEnd playTest(const GameTest& test, const PlaySetup& setup, const std::vector<TestStep>& steps, unsigned int seed)
		{
			std::map<const TestStep*, Tally> tallies;
			PlayEnd end;
			for (int time = 0; time < test.tries; ++time)
			{
				const SeedFor each(seed + static_cast<unsigned int>(time));
				PlayEnd played = playSteps(setup, steps, tallies);
				if (time == 0) { end.seen = std::move(played.seen); }
				if (played.problem.empty()) { continue; }
				end.problem = (test.tries > 1 ? "try " + std::to_string(time + 1) + " of " + std::to_string(test.tries) + ", " : "") + played.problem;
				return end;
			}
			if (test.tries > 1) { end.problem = wrongShare(tallies, setup.lines); }
			return end;
		}
	}

	std::vector<TestResult> playTests(const GameTests& tests, const std::string& gameFile, XmlBackend backend, const TestPace& pace)
	{
		std::map<std::string, const GameTest*> byName;
		for (const GameTest& test : tests.tests) { byName[test.name] = &test; }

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
				const PlaySetup setup{ gameFile, backend, beginOf(test, byName), pace.step, tests.lines, ends };
				PlayEnd end = playTest(test, setup, stepsOf(test, byName), pace.seed);
				result.problem = std::move(end.problem);
				ends[test.name] = std::move(end.seen);
			}
			if (!result.problem.empty()) { failed.insert(test.name); }
			results.push_back(std::move(result));
		}
		return results;
	}
}
