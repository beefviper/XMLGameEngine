// test_solver.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027
//
// Catch2 tests for the solver alone: solids, their touches and the bonds
// between them, as plain numbers.

#include "play/solver.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <utility>
#include <vector>

using namespace xge;
using Catch::Matchers::WithinAbs;

namespace
{
	constexpr double kPull = 600.0;

	Solid box(std::uint64_t id, double x, double y, double wide, double tall, double mass)
	{
		Solid solid;
		solid.id = id;
		solid.at = { x, y };
		solid.corners = { { -wide / 2, -tall / 2 }, { wide / 2, -tall / 2 }, { wide / 2, tall / 2 }, { -wide / 2, tall / 2 } };
		solid.reach = std::hypot(wide, tall) / 2;
		if (mass > 0.0)
		{
			solid.lightness = 1.0 / mass;
			solid.turnability = 12.0 / (mass * (wide * wide + tall * tall));
			solid.pull = { 0.0, kPull };
		}
		return solid;
	}

	// Solids, their bonds and a solver, played at one rate.
	struct World
	{
		int rate;
		std::vector<Solid> solids;
		std::vector<Bond> bonds;
		Solver solver{};

		template <typename Look>
		void play(double seconds, const Look& look)
		{
			for (int i = 0; i < static_cast<int>(std::lround(seconds * rate)); ++i)
			{
				solver.play(solids, bonds, 1.0 / rate);
				look();
			}
		}
		void play(double seconds) { play(seconds, [] {}); }
	};

	double apart(const Solid& one, const Solid& other) { return std::hypot(one.at.x - other.at.x, one.at.y - other.at.y); }

	int anyRate() { return GENERATE(15, 30, 60, 144); }
}

TEST_CASE("solver: a pile stands, sleeps, and wakes when what it lies on is gone", "[solver]")
{
	World world{ anyRate(), { box(100, 400, 610, 2000, 20, 0) }, {} };
	for (int i = 0; i < 10; ++i) { world.solids.push_back(box(static_cast<std::uint64_t>(i) + 1, 400, 588 - 24 * i, 24, 24, 1)); }
	world.play(10.0);
	for (std::size_t i = 1; i < world.solids.size(); ++i)
	{
		CHECK_THAT(world.solids[i].at.x, WithinAbs(400.0, 0.5));
		CHECK(world.solids[i].asleep);
		CHECK(world.solver.stands(world.solids[i].id));
	}
	CHECK_THAT(world.solids.back().at.y, WithinAbs(372.0, 2.0));

	world.solids.erase(world.solids.begin() + 1);
	world.play(3.0);
	CHECK_THAT(world.solids.back().at.y, WithinAbs(396.0, 2.0));
}

TEST_CASE("solver: a <pin> holds the two together while one swings", "[solver]")
{
	World world{ anyRate(), { box(1, 400, 300, 8, 8, 0), box(2, 480, 300, 160, 10, 4) }, {} };
	Bond pin;
	pin.kind = Bond::Kind::Pin;
	pin.first = 1;
	pin.second = 2;
	pin.onSecond = { -80.0, 0.0 };
	world.bonds.push_back(pin);
	double furthest = 0.0;
	double off = 0.0;
	world.play(5.0, [&]
	{
		furthest = std::max(furthest, 400.0 - world.solids[1].at.x);
		off = std::max(off, std::abs(apart(world.solids[0], world.solids[1]) - 80.0));
	});
	CHECK(off < 0.5);
	// As far to the left as it began to the right.
	CHECK(furthest > 77.0);
	CHECK(furthest < 80.5);
}

TEST_CASE("solver: a rope of links holds fifty times a link's mass", "[solver]")
{
	World world{ anyRate(), { box(1, 400, 0, 10, 10, 0) }, {} };
	for (int i = 1; i <= 20; ++i)
	{
		world.solids.push_back(box(static_cast<std::uint64_t>(i) + 1, 400 + 12 * i, 0, 6, 6, i == 20 ? 50 : 1));
		world.solids.back().link = i < 20;
		Bond rod;
		rod.kind = Bond::Kind::Rod;
		rod.first = static_cast<std::uint64_t>(i);
		rod.second = static_cast<std::uint64_t>(i) + 1;
		rod.length = 12.0;
		world.bonds.push_back(rod);
	}
	// And no further from end to end than it is long.
	Bond whole;
	whole.kind = Bond::Kind::Limit;
	whole.first = 1;
	whole.second = 21;
	whole.length = 240.0;
	world.bonds.push_back(whole);
	double longest = 0.0;
	world.play(8.0, [&] { longest = std::max(longest, apart(world.solids.front(), world.solids.back())); });
	CHECK(longest < 241.5);
}

TEST_CASE("solver: a spring comes to rest where the pull stretches it to", "[solver]")
{
	World world{ anyRate(), { box(1, 400, 100, 10, 10, 0), box(2, 400, 200, 20, 20, 3) }, {} };
	Bond spring;
	spring.kind = Bond::Kind::Spring;
	spring.first = 1;
	spring.second = 2;
	spring.length = 100.0;
	spring.bounces = 2.0;
	spring.damping = 0.3;
	world.bonds.push_back(spring);
	double lowest = 0.0;
	world.play(10.0, [&] { lowest = std::max(lowest, world.solids[1].at.y); });
	// The pull over (2 pi times its bounces) squared.
	const double sags = kPull / std::pow(2.0 * 3.14159265358979 * 2.0, 2.0);
	CHECK_THAT(world.solids[1].at.y, WithinAbs(200.0 + sags, 0.2));
	CHECK(lowest > 200.0 + sags * 1.2);
	CHECK_THAT(world.bonds.front().pulling, WithinAbs(3.0 * kPull, 90.0));
}
