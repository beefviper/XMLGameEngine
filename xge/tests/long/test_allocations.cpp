// test_allocations.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// How often every game asks for memory a frame, and how much more the program
// holds after a minute's play and after three. Not a check, and hidden in
// xgetest ([.long]): `xgetest "[every_allocation]"` prints the table. A game
// going along makes next to nothing anew; one that keeps growing keeps
// something it should let go of.

#include "allocations.h"
#include "played.h"
#include "engine/memory.h"
#include "game/random.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <cstdio>
#include <filesystem>
#include <optional>
#include <string>
#include <vector>

TEST_CASE("How often every game asks for memory", "[.long][every_allocation]")
{
	std::vector<std::string> games;
	for (const auto& entry : std::filesystem::directory_iterator("descriptions"))
	{
		const std::string stem = entry.path().stem().string();
		if (entry.path().extension() == ".xml" && stem.find("_scratch") == std::string::npos) { games.push_back(stem); }
	}
	std::sort(games.begin(), games.end());

	xge::fixRandomSeed(1);
	std::printf("%-16s %10s %10s %14s %14s\n", "game", "loading", "a frame", "+KB, 1 minute", "+KB, 3 minutes");
	for (const std::string& name : games)
	{
		const unsigned long long before = xge::allocationsMade();
		played::Played play{ "descriptions/" + name + ".xml" };
		const unsigned long long loaded = xge::allocationsMade();
		const xge::KeyCode keys[] = { xge::KeyCode::D, xge::KeyCode::W, xge::KeyCode::A, xge::KeyCode::S };
		const std::string title = play.state();
		const auto go = [&](int frames)
		{
			for (int frame = 0; frame < frames; ++frame)
			{
				if (frame % 60 == 0)
				{
					play.engine.handleKeyReleased(keys[(frame / 60 + 3) % 4]);
					play.engine.handleKeyPressed(keys[(frame / 60) % 4]);
				}
				// 1 starts a game, and starts it again once it is over.
				if (frame % 45 == 0) { play.tap(play.state() == title ? xge::KeyCode::Num1 : xge::KeyCode::Space); }
				play.engine.input(); play.engine.update(xge::kSixtieth);
			}
		};
		const std::size_t held = xge::memoryInUse();
		const auto grown = [&] { return (static_cast<double>(xge::memoryInUse()) - static_cast<double>(held)) / 1024.0; };
		go(3600);
		const double first = grown();
		go(7200);
		std::printf("%-16s %10llu %10.1f %14.0f %14.0f\n", name.c_str(), loaded - before, static_cast<double>(xge::allocationsMade() - loaded) / 10800.0, first, grown());
	}
	xge::fixRandomSeed(std::nullopt);
	SUCCEED();
}
