// count.cpp
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

// Plays each game given as xgecli --playtest does, in an engine built with
// pass.cpp, and prints the sums a frame of it takes: a line for each part of
// the frame and each kind of sum, tab between.
//   xgecount [stepped|whole] [pairs|grid|sorted|tiles|rows] [dijkstra|astar|shared] <seeds> <seconds> <step> <game.xml>...

#include "parts.h"

#include "engine/playtest.h"
#include "engine/unseen.h"
#include "play/physics.h"
#include "play/search.h"

#include <algorithm>
#include <array>
#include <cstdint>
#include <cstdlib>
#include <exception>
#include <filesystem>
#include <iostream>
#include <map>
#include <mutex>
#include <stdexcept>
#include <string>
#include <vector>

namespace
{
	using Sums = std::array<std::uint64_t, kSums>;
	using Counts = std::array<Sums, kParts>;

	std::mutex framesAsked;
	std::vector<Counts> frames;

	constexpr int kComputer = static_cast<int>(Part::Computer);
}

extern "C"
{
	// Written by the code pass.cpp puts in.
	constinit thread_local Counts xgeCounts{};
	constinit thread_local int xgeCountPart = 0;

	int xgeCountEnter(int next)
	{
		const int before = xgeCountPart;
		if (before != kComputer) { xgeCountPart = next; }
		return before;
	}

	void xgeCountLeave(int before)
	{
		xgeCountPart = before;
	}

	// A step has been played: what it took is kept, unless it was the title's,
	// or the first, whose counts hold the loading too.
	void xgeCountFrame(xge::Unseen* play)
	{
		const Counts took = xgeCounts;
		const xge::Game& game = play->game();
		if (play->steps() > 1 && &game.getCurrentState() != &game.getStates().front())
		{
			const std::lock_guard<std::mutex> lock(framesAsked);
			frames.push_back(took);
		}
		xgeCounts = {};
		xgeCountPart = 0;
	}
}

namespace
{
	void print(const std::string& game, const char* partName, const char* sumName, std::vector<std::uint64_t> took)
	{
		std::sort(took.begin(), took.end());
		std::uint64_t all = 0;
		for (const std::uint64_t one : took) { all += one; }
		if (all == 0) { return; }
		const double mean = static_cast<double>(all) / static_cast<double>(took.size());
		std::cout << game << '\t' << partName << '\t' << sumName << '\t' << took.size() << '\t' << mean << '\t'
			<< took[took.size() / 2] << '\t' << took[(took.size() - 1) * 99 / 100] << '\t' << took.back() << '\n';
	}
}

int main(int argc, char** argv)
{
	for (; argc > 1; --argc, ++argv)
	{
		const std::string way = argv[1];
		if (way == "stepped") { xge::givePhysics(xge::Physics{ xge::Physics::Method::Stepped }); }
		else if (way == "whole") { xge::givePhysics(xge::Physics{ xge::Physics::Method::Whole }); }
		else if (way == "pairs") { xge::giveNearWay(xge::NearWay{ xge::NearWay::Method::Pairs }); }
		else if (way == "grid") { xge::giveNearWay(xge::NearWay{ xge::NearWay::Method::Grid }); }
		else if (way == "sorted") { xge::giveNearWay(xge::NearWay{ xge::NearWay::Method::Sorted }); }
		else if (way == "tiles") { xge::giveNearWay(xge::NearWay{ xge::NearWay::Method::Tiles }); }
		else if (way == "rows") { xge::giveNearWay(xge::NearWay{ xge::NearWay::Method::Rows }); }
		else if (way == "dijkstra") { xge::giveSearch(xge::WaySearch::Dijkstra); }
		else if (way == "astar") { xge::giveSearch(xge::WaySearch::AStar); }
		else if (way == "shared") { xge::giveSearch(xge::WaySearch::Shared); }
		else { break; }
	}
	if (argc < 5)
	{
		std::cerr << "usage: xgecount [stepped|whole] [pairs|grid|sorted|tiles|rows] [dijkstra|astar|shared] <seeds> <seconds> <step> <game.xml>...\n";
		return EXIT_FAILURE;
	}
	xge::PlaytestWants wants;
	wants.seeds = std::atoi(argv[1]);
	wants.seconds = static_cast<float>(std::atof(argv[2]));
	wants.step = static_cast<float>(std::atof(argv[3]));

	int failed = 0;
	for (int i = 4; i < argc; ++i)
	{
		const std::string game = std::filesystem::path(argv[i]).stem().string();
		frames.clear();
		try
		{
			for (const xge::Playtest::Play& play : xge::playtest(argv[i], wants).plays)
			{
				if (!play.error.empty()) { throw std::runtime_error(play.error); }
			}
		}
		catch (const std::exception& error)
		{
			std::cerr << game << ": " << error.what() << '\n';
			++failed;
			continue;
		}
		if (frames.empty()) { std::cerr << game << ": never left its title\n"; ++failed; continue; }
		for (unsigned sum = 0; sum < kSums; ++sum)
		{
			std::vector<std::uint64_t> whole(frames.size(), 0);
			for (unsigned p = 0; p < kParts; ++p)
			{
				std::vector<std::uint64_t> took;
				for (std::size_t f = 0; f < frames.size(); ++f)
				{
					took.push_back(frames[f][p][sum]);
					if (static_cast<int>(p) != kComputer) { whole[f] += frames[f][p][sum]; }
				}
				print(game, kPartNames[p], kSumNames[sum], took);
			}
			print(game, "game", kSumNames[sum], whole);
		}
		std::cout << std::flush;
	}
	return failed == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
}
