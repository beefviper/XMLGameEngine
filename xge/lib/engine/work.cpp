// work.cpp
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#include "engine/work.h"

#include <algorithm>
#include <array>
#include <chrono>
#include <cstddef>
#include <cstdio>
#include <numeric>
#include <ostream>
#include <string>
#include <utility>

namespace xge
{
	namespace
	{
		using Clock = std::chrono::steady_clock;

		constexpr std::array<const char*, kStages> stageNames{
			"keys", "computer player", "animations", "timers", "paths and cells", "mazes and fields", "ground and around", "speeds and pulls",
			"moving", "rules of touches", "carried and followed", "particles", "pictures drawn again", "conditions", "drawing", "the rest"
		};
		constexpr std::array<const char*, kDeeds> deedNames{
			"pairs that could touch", "looks for what is near", "tests for a touch", "pixels compared", "small steps", "touches", "looks past walls", "maze tiles searched", "boards looked at", "verbs run", "conditions looked at", "pixels drawn"
		};

		// What this thread is measured by, and the stage it is in, since when.
		thread_local Work* current = nullptr;
		thread_local Stage stage = Stage::Rest;
		thread_local Clock::time_point since;
		thread_local unsigned long long askedBefore = 0;

		constexpr std::size_t at(Stage of) { return static_cast<std::size_t>(of); }

		std::string fixed(double number, int places)
		{
			char text[64];
			std::snprintf(text, sizeof text, "%.*f", places, number);
			return text;
		}

		std::string column(const std::string& text, std::size_t width) { return std::string(width > text.size() ? width - text.size() : 0, ' ') + text; }

		void row(std::ostream& out, std::string name, const std::string& mean, const std::string& longest, const std::string& asks = {}, const std::string& mostAsks = {})
		{
			name.resize(std::max<std::size_t>(name.size(), 24), ' ');
			out << "  " << name << column(mean, 10) << column(longest, 10);
			if (!asks.empty()) { out << column(asks, 12) << column(mostAsks, 10); }
			out << '\n';
		}

		double sumOf(const std::array<double, kStages>& times) { return std::accumulate(times.begin(), times.end(), 0.0); }
		unsigned long long sumOf(const std::array<unsigned long long, kStages>& asks) { return std::accumulate(asks.begin(), asks.end(), 0ull); }

		template <typename Number, std::size_t count>
		void addEach(std::array<Number, count>& to, const std::array<Number, count>& from)
		{
			std::transform(to.begin(), to.end(), from.begin(), to.begin(), [](Number a, Number b) { return a + b; });
		}

		template <typename Number, std::size_t count>
		void mostOfEach(std::array<Number, count>& to, const std::array<Number, count>& from)
		{
			std::transform(to.begin(), to.end(), from.begin(), to.begin(), [](Number a, Number b) { return std::max(a, b); });
		}
	}

	const char* nameOf(Stage of) noexcept { return stageNames[at(of)]; }
	const char* nameOf(Deed deed) noexcept { return deedNames[static_cast<std::size_t>(deed)]; }

	void Work::endFrame()
	{
		const Frame ended = std::exchange(now, {});
		++played;
		if (each) { each(ended); }
		if (played == 1) { return; }

		++counted;
		addEach(total.milliseconds, ended.milliseconds);
		addEach(total.asks, ended.asks);
		addEach(total.deeds, ended.deeds);
		mostOfEach(most.milliseconds, ended.milliseconds);
		mostOfEach(most.asks, ended.asks);
		mostOfEach(most.deeds, ended.deeds);
		const double took = sumOf(ended.milliseconds);
		if (took > longestMilliseconds) { longestMilliseconds = took; longest = played; }
		mostAsks = std::max(mostAsks, sumOf(ended.asks));
	}

	void Work::add(const Work& other)
	{
		counted += other.counted;
		addEach(total.milliseconds, other.total.milliseconds);
		addEach(total.asks, other.total.asks);
		addEach(total.deeds, other.total.deeds);
		mostOfEach(most.milliseconds, other.most.milliseconds);
		mostOfEach(most.asks, other.most.asks);
		mostOfEach(most.deeds, other.most.deeds);
		if (other.longestMilliseconds > longestMilliseconds) { longestMilliseconds = other.longestMilliseconds; longest = other.longest; }
		mostAsks = std::max(mostAsks, other.mostAsks);
	}

	void Work::write(std::ostream& out) const
	{
		if (counted == 0) { return; }
		const double count = static_cast<double>(counted);
		const auto asks = [&](unsigned long long times) { return askedSoFar ? fixed(static_cast<double>(times) / count, 1) : std::string(); };

		out << "work, over " << counted << " frames (the first is left out)\n";
		row(out, "", "ms a frame", "longest", askedSoFar ? "memory asks" : "", "most");
		for (std::size_t i = 0; i < kStages; ++i)
		{
			row(out, stageNames[i], fixed(total.milliseconds[i] / count, 4), fixed(most.milliseconds[i], 3), asks(total.asks[i]), std::to_string(most.asks[i]));
		}
		row(out, "a whole frame", fixed(sumOf(total.milliseconds) / count, 4), fixed(longestMilliseconds, 3), asks(sumOf(total.asks)), std::to_string(mostAsks));
		out << "  the longest was frame " << longest << "\n\n";
		row(out, "", "a frame", "most");
		for (std::size_t i = 0; i < kDeeds; ++i)
		{
			row(out, deedNames[i], fixed(static_cast<double>(total.deeds[i]) / count, 1), std::to_string(most.deeds[i]));
		}
	}

	void Work::writeNames(std::ostream& out)
	{
		const char* comma = "";
		for (const char* name : stageNames) { out << comma << name << " ms"; comma = ","; }
		for (const char* name : stageNames) { out << comma << name << " memory asks"; }
		for (const char* name : deedNames) { out << comma << name; }
	}

	void Work::writeNumbers(std::ostream& out, const Frame& frame)
	{
		const char* comma = "";
		for (const double time : frame.milliseconds) { out << comma << fixed(time, 4); comma = ","; }
		for (const unsigned long long asks : frame.asks) { out << comma << asks; }
		for (const unsigned long long times : frame.deeds) { out << comma << times; }
	}

	// The time since the last look is the stage's that was running.
	void Work::look(Stage next) noexcept
	{
		const Clock::time_point then = Clock::now();
		const unsigned long long asked = askedSoFar ? askedSoFar() : 0;
		now.milliseconds[at(stage)] += std::chrono::duration<double, std::milli>(then - since).count();
		now.asks[at(stage)] += asked - askedBefore;
		stage = next;
		askedBefore = asked;
		since = then;
	}

	Measuring::Measuring(Work* work, Stage first) noexcept : before(current), stageBefore(stage)
	{
		if (before) { before->look(stage); }
		current = work;
		if (!current) { return; }
		stage = first;
		since = Clock::now();
		askedBefore = current->askedSoFar ? current->askedSoFar() : 0;
	}

	Measuring::~Measuring()
	{
		if (current) { current->look(stage); }
		current = before;
		stage = stageBefore;
		if (!current) { return; }
		since = Clock::now();
		askedBefore = current->askedSoFar ? current->askedSoFar() : 0;
	}

	Timed::Timed(Stage next) noexcept : switched(current && stage != Stage::Computer)
	{
		if (!switched) { return; }
		before = stage;
		current->look(next);
	}

	Timed::~Timed()
	{
		if (switched && current) { current->look(before); }
	}

	void countWork(Deed deed, std::size_t times) noexcept
	{
		// The boards a computer player looks at are its own work, all else it tries is not.
		if (current && (stage != Stage::Computer || deed == Deed::Boards)) { current->now.deeds[static_cast<std::size_t>(deed)] += times; }
	}
}
