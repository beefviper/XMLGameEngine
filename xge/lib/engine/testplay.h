// testplay.h
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

#pragma once

#include "engine/played.h"
#include "load/tests.h"

#include <map>
#include <string>
#include <vector>

namespace xge
{
	// What a play can be seen to hold as it ends, each thing by its name
	// (paddle2.y) and written out: what a same= compares.
	using SeenThings = std::map<std::string, std::string>;

	// For an <expect> with <often>: how many of the times it was come to it held.
	struct Tally
	{
		int looked{};
		int held{};
	};

	struct PlaySetup
	{
		Played& played;
		MapRows begin;
		unsigned int seed;
		float step;
		const std::vector<std::string>& lines;             // of the tests file, to show a step that did not hold
		const std::map<std::string, SeenThings>& ends;     // how the tests played before ended
		bool compared;                                     // whether a later one is compared with how it ends
	};

	struct PlayEnd
	{
		std::string problem; // what did not hold, and where; "" when all of it did
		SeenThings seen;
	};

	// One play of a new game, with the steps done in it in
	// order, up to the first that does not hold.
	PlayEnd playSteps(const PlaySetup& setup, const std::vector<TestStep>& steps, std::map<const TestStep*, Tally>& tallies);

	// Whether a number of a test compares so, equal being to a hundredth:
	// another machine, or steps of another length, need not agree past it.
	bool comparesInTest(Compare compare, float number, float against);
}
