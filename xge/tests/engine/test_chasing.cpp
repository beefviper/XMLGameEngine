// test_chasing.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027
//
// The ways to chase (<chase method>), round what is in the way (<avoid>), and
// the mistakes a game file can make with them and with a <flock>. How whole
// games play with them is in the games' own tests.

#include "scratch.h"
#include "game/game.h"
#include "play/chasing.h"
#include "play/geometry.h"
#include "play/round.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <filesystem>
#include <fstream>
#include <random>
#include <string>
#include <vector>

using namespace xge;
using Catch::Approx;
using Catch::Matchers::ContainsSubstring;

namespace
{
	Box boxAt(float x, float y, float width, float height)
	{
		Box box;
		box.position = { x, y };
		box.size = { width, height };
		return box;
	}

	// A game of one chaser and its quarry, loaded with what the chaser does
	// each tenth of a second.
	void load(const std::string& does)
	{
		const std::filesystem::path path = std::filesystem::temp_directory_path() / scratchName("xge_chasing_scratch.xml");
		const auto box = [](const std::string& name, const std::string& extra)
		{
			return "<object name=\"" + name + "\"><sprite><rectangle><width>4</width><height>4</height><color>white</color></rectangle></sprite>"
				"<position><x>10</x><y>10</y></position>" + extra + "</object>";
		};
		std::ofstream(path) << "<game><window name=\"chasing\"><width>200</width><height>100</height><background>black</background></window>"
			"<variables><variable name=\"unused\">0</variable></variables>"
			"<states><objects>" << box("a", "<timers><timer><every>0.1</every>" + does + "</timer></timers>") << box("b", "") << "</objects>"
			"<state name=\"playing\"><shows><show object=\"a\" /><show object=\"b\" /></shows><inputs /></state></states></game>";
		const auto removed = [&path]() { std::error_code ignored; std::filesystem::remove(path, ignored); };
		try { Game game(path.string()); }
		catch (...) { removed(); throw; }
		removed();
	}
}

TEST_CASE("a chaser that runs to meet its quarry heads for where both are at the same time", "[chase]")
{
	const Vector2f met = meetingPoint({ 0.0f, 0.0f }, { 300.0f, 0.0f }, { 0.0f, 40.0f }, 50.0f);
	CHECK(met.x == Approx(300.0f));
	CHECK(met.y == Approx(400.0f));

	// one that gets away is gone straight at, and one that stands too
	const Vector2f away = meetingPoint({ 0.0f, 0.0f }, { 300.0f, 0.0f }, { 60.0f, 0.0f }, 50.0f);
	CHECK(away.x == Approx(300.0f));
	CHECK(away.y == Approx(0.0f));
	CHECK(meetingPoint({ 0.0f, 0.0f }, { 30.0f, 40.0f }, {}, 50.0f).y == Approx(40.0f));

	// as fast as its chaser, and coming nearer: halfway
	CHECK(meetingPoint({ 0.0f, 0.0f }, { 100.0f, 0.0f }, { -50.0f, 0.0f }, 50.0f).x == Approx(50.0f));
}

TEST_CASE("a chaser along the axes goes both at once or the longer alone, and never past", "[chase]")
{
	const Vector2f both = alongAxes(ChaseWay::Eight, { 300.0f, -3.0f }, 60.0f, 0.1f);
	CHECK(both.x == Approx(60.0f));
	CHECK(both.y == Approx(-30.0f));

	const Vector2f longer = alongAxes(ChaseWay::Four, { 30.0f, -90.0f }, 60.0f, 0.1f);
	CHECK(longer.x == 0.0f);
	CHECK(longer.y == Approx(-60.0f));
}

TEST_CASE("one that walks freely heads round what is in the way, and straight where nothing is", "[chase][avoid]")
{
	OpenGround ground({ 200.0f, 200.0f }, { 10.0f, 10.0f }, 10.0f);
	CHECK_FALSE(ground.toward({ 100.0f, 20.0f }, { 100.0f, 180.0f }));

	// a wall with its gap on the right
	ground.blockedBy({ boxAt(0.0f, 95.0f, 160.0f, 10.0f) });
	CHECK_FALSE(ground.toward({ 180.0f, 20.0f }, { 180.0f, 180.0f }));

	Vector2f at{ 40.0f, 20.0f };
	const Vector2f there{ 40.0f, 180.0f };
	float walked = 0.0f;
	while (const auto next = ground.toward(at, there))
	{
		const Vector2f way = *next - at;
		const float length = lengthOf(way);
		at += length > 4.0f ? way * (4.0f / length) : way;
		walked += 4.0f;
		CHECK_FALSE((at.x < 165.0f && at.y > 90.0f && at.y < 110.0f));
		REQUIRE(walked < 800.0f);
	}
	CHECK(at.x > 160.0f);
	CHECK(walked < 250.0f);

	// with no gap there is no way, so it goes straight at it
	ground.blockedBy({ boxAt(0.0f, 95.0f, 200.0f, 10.0f) });
	const auto shut = ground.toward({ 40.0f, 20.0f }, there);
	CHECK_FALSE(shut);
}

namespace
{
	const Vector2f kYard{ 640.0f, 400.0f };
	const Vector2f kWalker{ 18.0f, 18.0f };

	// Boxes here and there with room to pass between, always the same for a number.
	std::vector<Box> yardOf(unsigned number, std::size_t count, float least, float most)
	{
		std::mt19937 random(number);
		const auto between = [&](float low, float high) { return low + (high - low) * static_cast<float>(random() % 1000u) / 1000.0f; };
		std::vector<Box> boxes;
		for (int tries = 0; tries < 4000 && boxes.size() < count; ++tries)
		{
			const Vector2f size{ between(least, most), between(least, most) };
			const Box box = boxAt(between(0.0f, kYard.x - size.x), between(0.0f, kYard.y - size.y), size.x, size.y);
			const bool apart = std::none_of(boxes.begin(), boxes.end(), [&](const Box& each)
				{
					return box.left() < each.right() + 24.0f && each.left() < box.right() + 24.0f && box.top() < each.bottom() + 24.0f && each.top() < box.bottom() + 24.0f;
				});
			if (apart) { boxes.push_back(box); }
		}
		return boxes;
	}

	float lengthOfWay(const std::vector<Vector2f>& way)
	{
		float length = 0.0f;
		for (std::size_t i = 1; i < way.size(); ++i) { length += lengthOf(way[i] - way[i - 1]); }
		return length;
	}

	struct Walked { bool arrived{}; bool clipped{}; float length{}; float sharpest{}; };

	// Walks a ground as a <chase> does: two pixels at a time, asking anew each time.
	template <typename Ground>
	Walked walkOver(Ground& ground, const std::vector<Box>& boxes, Vector2f at, Vector2f to)
	{
		const Obstacles solid = [&] { Obstacles made(kYard, kWalker); made.take(boxes); return made; }();
		Walked walk;
		Vector2f before{};
		while (walk.length < 3000.0f)
		{
			const auto next = ground.toward(at, to);
			if (!next && !solid.clear(at, to)) { return walk; }
			const Vector2f way = next.value_or(to) - at;
			const float length = lengthOf(way);
			if (!next && length < 2.0f)
			{
				walk.arrived = true;
				return walk;
			}
			const Vector2f step = way * (std::min(2.0f, length) / std::max(length, 0.0001f));
			if (lengthOf(before) > 1.0f && length > 1.0f)
			{
				const float cosine = (before.x * step.x + before.y * step.y) / (lengthOf(before) * lengthOf(step));
				walk.sharpest = std::max(walk.sharpest, std::acos(std::clamp(cosine, -1.0f, 1.0f)) * 57.29578f);
			}
			before = step;
			at += step;
			walk.length += lengthOf(step);
			for (const Box& box : solid.grown())
			{
				walk.clipped = walk.clipped || (at.x > box.left() + 0.01f && at.x < box.right() - 0.01f && at.y > box.top() + 0.01f && at.y < box.bottom() - 0.01f);
			}
		}
		return walk;
	}
}

TEST_CASE("from corner to corner is never longer than over tiles or through the mesh, and all arrive", "[chase][avoid]")
{
	struct Kind { std::size_t count; float least; float most; };
	float overTiles = 0.0f;
	float byCorners = 0.0f;
	float byMesh = 0.0f;
	int walked = 0;
	for (const Kind kind : { Kind{ 7, 40.0f, 110.0f }, Kind{ 18, 20.0f, 60.0f }, Kind{ 50, 6.0f, 20.0f } })
	{
		for (unsigned number = 0; number < 12; ++number)
		{
			const std::vector<Box> boxes = yardOf(number, kind.count, kind.least, kind.most);
			OpenGround field(kYard, kWalker, 18.0f);
			CornerGround corners(kYard, kWalker, 0.0f);
			MeshGround mesh(kYard, kWalker, 0.0f);
			CornerGround cornersBent(kYard, kWalker, 30.0f);
			MeshGround meshBent(kYard, kWalker, 30.0f);
			field.blockedBy(boxes);
			corners.blockedBy(boxes);
			mesh.blockedBy(boxes);
			cornersBent.blockedBy(boxes);
			meshBent.blockedBy(boxes);
			Obstacles solid(kYard, kWalker);
			solid.take(boxes);
			for (const float down : { 30.0f, 200.0f, 370.0f })
			{
				const Vector2f from = solid.nearestOpen({ 12.0f, down });
				const Vector2f to = solid.nearestOpen({ 628.0f, 400.0f - down });
				if (!solid.open(from) || !solid.open(to) || solid.clear(from, to)) { continue; }
				INFO("yard " << number << " of " << kind.count << ", from " << down);
				const float shortest = lengthOfWay(corners.way(from, to));
				if (shortest == 0.0f) { continue; }
				++walked;
				CHECK(shortest <= lengthOfWay(mesh.way(from, to)) + 0.05f);

				const Walked tiles = walkOver(field, boxes, from, to);
				const Walked cornered = walkOver(corners, boxes, from, to);
				const Walked meshed = walkOver(mesh, boxes, from, to);
				CHECK(cornered.arrived);
				CHECK(meshed.arrived);
				CHECK_FALSE(cornered.clipped);
				CHECK_FALSE(meshed.clipped);
				if (tiles.arrived)
				{
					CHECK(cornered.length <= tiles.length + 4.0f);
					overTiles += tiles.length;
					byCorners += cornered.length;
					byMesh += meshed.length;
				}

				const Walked cornersRound = walkOver(cornersBent, boxes, from, to);
				const Walked meshRound = walkOver(meshBent, boxes, from, to);
				CHECK(cornersRound.arrived);
				CHECK(meshRound.arrived);
				CHECK_FALSE(cornersRound.clipped);
				CHECK_FALSE(meshRound.clipped);
				CHECK(cornersRound.length < cornered.length * 1.15f + 10.0f);
			}
		}
	}
	CHECK(walked > 60);
	INFO("over tiles " << overTiles / byCorners << " times as long, through the mesh " << byMesh / byCorners);
	CHECK(byCorners < overTiles);
	CHECK(byMesh < overTiles);
}

TEST_CASE("over tiles a chaser does not stand trembling where a corner hides the next tile", "[chase][avoid]")
{
	const std::vector<Box> boxes{ boxAt(119.0f, 119.0f, 132.0f, 24.0f) };
	OpenGround ground(kYard, kWalker, 20.0f);
	ground.blockedBy(boxes);
	for (float across = 90.0f; across < 180.0f; across += 1.3f)
	{
		INFO("from " << across);
		CHECK(walkOver(ground, boxes, { across, 109.5f }, { 143.0f, 202.0f }).arrived);
	}
}

TEST_CASE("a bend turns a little at a time where without one it turns at once", "[chase][avoid]")
{
	const std::vector<Box> boxes{ boxAt(200.0f, 0.0f, 60.0f, 300.0f) };
	const Vector2f from{ 40.0f, 60.0f };
	const Vector2f to{ 420.0f, 60.0f };
	const auto sharpestBy = [&](auto ground)
	{
		ground.blockedBy(boxes);
		return walkOver(ground, boxes, from, to).sharpest;
	};
	CHECK(sharpestBy(CornerGround(kYard, kWalker, 0.0f)) > 40.0f);
	CHECK(sharpestBy(CornerGround(kYard, kWalker, 40.0f)) < 15.0f);
	CHECK(sharpestBy(MeshGround(kYard, kWalker, 40.0f)) < 15.0f);
}

TEST_CASE("round what moved, by corners and by the mesh, and straight where no way leads", "[chase][avoid]")
{
	const auto tries = [](auto ground)
	{
		ground.blockedBy({ boxAt(200.0f, 0.0f, 20.0f, 300.0f) });
		const auto under = ground.toward({ 100.0f, 100.0f }, { 300.0f, 100.0f });
		REQUIRE(under);
		CHECK(under->y == Approx(309.0f));
		ground.blockedBy({ boxAt(200.0f, 100.0f, 20.0f, 300.0f) });
		const auto over = ground.toward({ 100.0f, 200.0f }, { 300.0f, 200.0f });
		REQUIRE(over);
		CHECK(over->y == Approx(91.0f));
		ground.blockedBy({ boxAt(200.0f, 0.0f, 20.0f, 400.0f) });
		CHECK_FALSE(ground.toward({ 100.0f, 200.0f }, { 300.0f, 200.0f }));
		// a gap the walker is too wide for is none
		ground.blockedBy({ boxAt(200.0f, 0.0f, 20.0f, 192.0f), boxAt(200.0f, 208.0f, 20.0f, 192.0f) });
		CHECK_FALSE(ground.toward({ 100.0f, 200.0f }, { 300.0f, 190.0f }));
		ground.blockedBy({ boxAt(200.0f, 0.0f, 20.0f, 190.0f), boxAt(200.0f, 210.0f, 20.0f, 190.0f) });
		CHECK(ground.toward({ 100.0f, 200.0f }, { 300.0f, 120.0f }));
	};
	tries(CornerGround(kYard, kWalker, 0.0f));
	tries(MeshGround(kYard, kWalker, 0.0f));
}

TEST_CASE("mistakes with chasing and flocks are turned away when the game loads, saying where", "[chase][flock][errors]")
{
	CHECK_NOTHROW(load("<chase object=\"b\" method=\"four\">20<near>5</near><avoid object=\"b\"><tile>8</tile></avoid></chase>"));
	CHECK_THROWS_WITH(load("<chase object=\"b\" method=\"luck\">20</chase>"), ContainsSubstring("luck"));
	CHECK_THROWS_WITH(load("<chase object=\"b\">20<avoid /></chase>"), ContainsSubstring("one of the two"));
	CHECK_THROWS_WITH(load("<chase object=\"b\">20<avoid class=\"wall\" object=\"b\" /></chase>"), ContainsSubstring("one of the two"));
	CHECK_THROWS_WITH(load("<chase object=\"b\">20<avoid object=\"c\" /></chase>"), ContainsSubstring("'c'"));
	CHECK_THROWS_WITH(load("<chase object=\"b\">20<avoid object=\"b\"><tile>0</tile></avoid></chase>"), ContainsSubstring("<tile>"));
	CHECK_NOTHROW(load("<chase object=\"b\">20<avoid object=\"b\" method=\"corners\"><bend>8</bend></avoid></chase>"));
	CHECK_THROWS_WITH(load("<chase object=\"b\">20<avoid object=\"b\" method=\"luck\" /></chase>"), ContainsSubstring("luck"));
	CHECK_THROWS_WITH(load("<chase object=\"b\">20<avoid object=\"b\" method=\"mesh\"><tile>8</tile></avoid></chase>"), ContainsSubstring("no <tile>"));
	CHECK_THROWS_WITH(load("<chase object=\"b\">20<avoid object=\"b\"><bend>8</bend></avoid></chase>"), ContainsSubstring("<bend>"));
	CHECK_THROWS_WITH(load("<chase object=\"b\">20<avoid object=\"b\" method=\"mesh\"><bend>-1</bend></avoid></chase>"), ContainsSubstring("below 0"));

	CHECK_NOTHROW(load("<flock object=\"b\">20<near>50</near><apart>1</apart><from object=\"b\">2</from></flock>"));
	CHECK_THROWS_WITH(load("<flock>20<near>50</near></flock>"), ContainsSubstring("one of the two"));
	CHECK_THROWS_WITH(load("<flock object=\"b\">20</flock>"), ContainsSubstring("near"));
	CHECK_THROWS_WITH(load("<flock object=\"b\">20<near>50</near><apart>-1</apart></flock>"), ContainsSubstring("the <apart> is below 0"));
	CHECK_THROWS_WITH(load("<flock object=\"b\">20<near>50</near><toward object=\"c\">1</toward></flock>"), ContainsSubstring("'c'"));
	CHECK_THROWS_WITH(load("<flock object=\"b\">20<near>50</near><toward>1</toward></flock>"), ContainsSubstring("one of the two"));
}
