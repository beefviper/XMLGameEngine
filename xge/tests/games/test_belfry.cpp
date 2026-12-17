// test_belfry.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026
//
// Catch2 tests for games/descriptions/belfry.xml, the peal rung back: a
// sequence kept in holders (a shuffled pool, "tune" read from its top,
// "heard" taking each stroke read), growing a stroke a round, the ringer
// ringing it from its start and the player's keys checked against it.

#include "played.h"

#include <catch2/catch_test_macros.hpp>

#include <array>
#include <string>
#include <vector>

using namespace xge;
using played::Played;

namespace
{
	constexpr std::array<const char*, 4> kBells{ "north", "west", "east", "south" };
	constexpr std::array<KeyCode, 4> kKeys{ KeyCode::W, KeyCode::A, KeyCode::D, KeyCode::S };

	struct Tower : Played
	{
		Tower() : Played("descriptions/belfry.xml")
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			frames(1);
		}

		float status(const std::string& name) { return get("status").variable.at(name); }

		// The strokes a holder holds, its top first.
		std::vector<int> strokes(const char* holder)
		{
			std::vector<int> bells;
			for (const Object* stroke : game.holders().heldIn(Name::of(holder))) { bells.insert(bells.begin(), static_cast<int>(stroke->variable.at("bell"))); }
			return bells;
		}

		// Frames until the player's turn, the bells the ringer rang meanwhile
		// in order (each as it starts ringing).
		std::vector<int> listen()
		{
			std::vector<int> rung;
			std::array<bool, 4> ringing{};
			for (std::size_t bell = 0; bell < kBells.size(); ++bell) { ringing[bell] = get(kBells[bell]).lookName() == "ringing"; }
			for (int frame = 0; frame < 3000 && status("turn") != 1.0f; ++frame)
			{
				frames(1);
				for (std::size_t bell = 0; bell < kBells.size(); ++bell)
				{
					const bool now = get(kBells[bell]).lookName() == "ringing";
					if (now && !ringing[bell]) { rung.push_back(static_cast<int>(bell) + 1); }
					ringing[bell] = now;
				}
			}
			return rung;
		}

		void ring(int bell)
		{
			tap(kKeys[static_cast<std::size_t>(bell - 1)]);
			frames(2);
		}
	};
}

TEST_CASE("the ringer rings a peal a stroke longer each round, from its start, and it is rung back", "[belfry]")
{
	Tower tower;
	CHECK(tower.strokes("pool").size() == 128);
	std::vector<int> peal;
	for (int round = 1; round <= 6; ++round)
	{
		INFO("round " << round);
		const std::vector<int> rung = tower.listen();
		REQUIRE(tower.status("turn") == 1.0f);
		CHECK(tower.get("cue").lookName() == "ring");
		const std::vector<int> tune = tower.strokes("tune");
		REQUIRE(tune.size() == static_cast<std::size_t>(round));
		// The old peal kept, one stroke added at its end, and all of it rung.
		CHECK(std::vector<int>(tune.begin(), tune.end() - 1) == peal);
		CHECK(rung == tune);
		peal = tune;
		for (const int bell : peal) { tower.ring(bell); }
		CHECK(tower.status("score") == static_cast<float>(round));
		CHECK(tower.get("cue").lookName() == "listen");
		CHECK(tower.strokes("tune").empty());
		CHECK(tower.strokes("heard").size() == peal.size());
	}
	CHECK(tower.strokes("pool").size() == 122);
}

TEST_CASE("a key on the ringer's turn does nothing; a wrong bell breaks the peal", "[belfry]")
{
	Tower tower;
	tower.frames(50);
	REQUIRE(tower.status("turn") == 0.0f);
	tower.ring(1);
	CHECK(tower.status("turn") == 0.0f);
	CHECK(tower.state() == "playing");

	tower.listen();
	const int right = tower.strokes("tune").front();
	tower.ring(right % 4 + 1);
	tower.frames(2);
	CHECK(tower.state() == "over");
	CHECK(tower.status("score") == 0.0f);
}
