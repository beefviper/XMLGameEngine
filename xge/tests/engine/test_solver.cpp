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
#include <chrono>
#include <cstdint>
#include <cstdio>
#include <memory>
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
		BodyWay way{};
		std::unique_ptr<Solver> solver{ makeSolver(way) };

		template <typename Look>
		void play(double seconds, const Look& look)
		{
			for (int i = 0; i < static_cast<int>(std::lround(seconds * rate)); ++i)
			{
				solver->play(solids, bonds, 1.0 / rate);
				look();
			}
		}
		void play(double seconds) { play(seconds, [] {}); }
	};

	double apart(const Solid& one, const Solid& other) { return std::hypot(one.at.x - other.at.x, one.at.y - other.at.y); }

	int anyRate() { return GENERATE(15, 30, 60, 144); }

	// Ten boxes of 24, one on another, on the ground at 600.
	World pileOfTen(int rate, BodyWay way = {})
	{
		World world{ rate, { box(100, 400, 610, 2000, 20, 0) }, {}, way };
		for (int i = 0; i < 10; ++i) { world.solids.push_back(box(static_cast<std::uint64_t>(i) + 1, 400, 588 - 24 * i, 24, 24, 1)); }
		return world;
	}

	// A plank of 160, held level by one end and let go.
	World plank(int rate, BodyWay way = {})
	{
		World world{ rate, { box(1, 400, 300, 8, 8, 0), box(2, 480, 300, 160, 10, 4) }, {}, way };
		Bond pin;
		pin.kind = Bond::Kind::Pin;
		pin.first = 1;
		pin.second = 2;
		pin.onSecond = { -80.0, 0.0 };
		world.bonds.push_back(pin);
		return world;
	}

	// Twenty links of 12 and a load fifty times as heavy as one, held out level
	// and let go; whole, its ends are never further apart than it is long.
	World rope(int rate, bool whole, BodyWay way = {})
	{
		World world{ rate, { box(1, 400, 0, 10, 10, 0) }, {}, way };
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
		if (whole)
		{
			Bond limit;
			limit.kind = Bond::Kind::Limit;
			limit.first = 1;
			limit.second = 21;
			limit.length = 240.0;
			world.bonds.push_back(limit);
		}
		return world;
	}

	// How far below its load a spring of 2 bounces a second hangs: the pull over
	// (2 pi times its bounces) squared.
	const double kSags = kPull / std::pow(2.0 * 3.14159265358979 * 2.0, 2.0);

	World spring(int rate, BodyWay way = {})
	{
		World world{ rate, { box(1, 400, 100, 10, 10, 0), box(2, 400, 200, 20, 20, 3) }, {}, way };
		Bond tie;
		tie.kind = Bond::Kind::Spring;
		tie.first = 1;
		tie.second = 2;
		tie.length = 100.0;
		tie.bounces = 2.0;
		tie.damping = 0.3;
		world.bonds.push_back(tie);
		return world;
	}

	// How far the furthest of the ten has slid aside.
	double leans(const World& world)
	{
		double most = 0.0;
		for (std::size_t i = 1; i < world.solids.size(); ++i) { most = std::max(most, std::abs(world.solids[i].at.x - 400.0)); }
		return most;
	}
}

TEST_CASE("solver: a pile stands, sleeps, and wakes when what it lies on is gone", "[solver]")
{
	World world = pileOfTen(anyRate());
	world.play(10.0);
	CHECK(leans(world) < 0.5);
	for (std::size_t i = 1; i < world.solids.size(); ++i)
	{
		CHECK(world.solids[i].asleep);
		CHECK(world.solver->stands(world.solids[i].id));
	}
	CHECK_THAT(world.solids.back().at.y, WithinAbs(372.0, 2.0));

	world.solids.erase(world.solids.begin() + 1);
	world.play(3.0);
	CHECK_THAT(world.solids.back().at.y, WithinAbs(396.0, 2.0));
}

TEST_CASE("solver: a <pin> holds the two together while one swings", "[solver]")
{
	World world = plank(anyRate());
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
	World world = rope(anyRate(), true);
	double longest = 0.0;
	world.play(8.0, [&] { longest = std::max(longest, apart(world.solids.front(), world.solids.back())); });
	CHECK(longest < 241.5);
}

TEST_CASE("solver: a spring comes to rest where the pull stretches it to", "[solver]")
{
	World world = spring(anyRate());
	double lowest = 0.0;
	world.play(10.0, [&] { lowest = std::max(lowest, world.solids[1].at.y); });
	CHECK_THAT(world.solids[1].at.y, WithinAbs(200.0 + kSags, 0.2));
	CHECK(lowest > 200.0 + kSags * 1.2);
	CHECK_THAT(world.bonds.front().pulling, WithinAbs(3.0 * kPull, 90.0));
}

// Every other way, and every library built in, does what the words say; only
// our usual one is held to the numbers above.
TEST_CASE("solver: whatever plays it, a pile stands, a pin holds and a spring carries", "[solver]")
{
	for (const auto& [name, method] : bodyMethods())
	{
		CAPTURE(name);
		const BodyWay way{ method, 0.0 };

		World pile = pileOfTen(60, way);
		pile.play(5.0);
		CHECK(leans(pile) < 4.0);
		CHECK_THAT(pile.solids.back().at.y, WithinAbs(372.0, 4.0));
		CHECK(pile.solver->stands(10));

		World swung = plank(60, way);
		double off = 0.0;
		swung.play(3.0, [&] { off = std::max(off, std::abs(apart(swung.solids[0], swung.solids[1]) - 80.0)); });
		CHECK(off < 2.0);

		World hung = spring(60, way);
		hung.play(10.0);
		CHECK_THAT(hung.solids[1].at.y, WithinAbs(200.0 + kSags, 1.0));
	}
}

// Not a check: a table of them all, by xgetest "[bodies-table]".
TEST_CASE("solver: how each way plays and what it costs", "[.bodies-table]")
{
	std::printf("%-10s %10s %10s %10s %10s %12s %12s\n", "way", "pile leans", "plank off", "swings to", "rope, of 1", "spring off", "200: us/frame");
	for (const auto& [name, method] : bodyMethods())
	{
		const BodyWay way{ method, 0.0 };
		World pile = pileOfTen(60, way);
		pile.play(10.0);

		World swung = plank(60, way);
		double off = 0.0;
		double furthest = 0.0;
		swung.play(5.0, [&]
		{
			off = std::max(off, std::abs(apart(swung.solids[0], swung.solids[1]) - 80.0));
			furthest = std::max(furthest, 400.0 - swung.solids[1].at.x);
		});

		World hanging = rope(60, false, way);
		double longest = 0.0;
		hanging.play(8.0, [&] { longest = std::max(longest, apart(hanging.solids.front(), hanging.solids.back()) / 240.0); });

		World hung = spring(60, way);
		hung.play(10.0);

		// Two hundred boxes tipped into a bin, three seconds of them.
		World heap{ 60, { box(1, 400, 610, 600, 20, 0), box(2, 200, 300, 20, 640, 0), box(3, 600, 300, 20, 640, 0) }, {}, way };
		for (int i = 0; i < 200; ++i) { heap.solids.push_back(box(static_cast<std::uint64_t>(i) + 10, 230 + 25 * (i % 14) + i / 14 % 2 * 9, 560 - 26 * (i / 14), 18 + i % 5, 16 + i % 7, 1)); }
		const auto began = std::chrono::steady_clock::now();
		heap.play(3.0);
		const double took = std::chrono::duration<double, std::micro>(std::chrono::steady_clock::now() - began).count();

		std::printf("%-10.*s %10.2f %10.2f %10.1f %10.3f %12.2f %12.0f\n", static_cast<int>(name.size()), name.data(), leans(pile), off, furthest, longest, hung.solids[1].at.y - 200.0 - kSags, took / 180.0);
	}
}
