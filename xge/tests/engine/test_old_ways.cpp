// test_old_ways.cpp
// XML Game Engine
// author: beefviper
// date: Dec 30, 2026
//
// What early machines did in place of many hard sums, each a method a game
// picks: coarse places, tables, formations, turns.

#include "engine/work.h"
#include "file_text.h"
#include "game/game.h"
#include "play/frame.h"
#include "play/geometry.h"
#include "play/numbers.h"
#include "play/physics.h"
#include "play/search.h"
#include "play/sums.h"
#include "played.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <cmath>
#include <cstddef>
#include <fstream>
#include <optional>
#include <string>
#include <vector>

using namespace xge;
using Catch::Matchers::WithinAbs;

namespace
{
	// A game with this between its <window> and its <variables>.
	void sayAfterWindow(const std::string& path, const std::string& said)
	{
		std::ifstream in(path);
		std::string file = fileText(in);
		in.close();
		file.insert(file.find("</window>") + 9, said);
		std::ofstream(path) << file;
	}

	std::string row(const std::string& march, const std::string& rules = "")
	{
		return "<group name=\"row\"><columns>4</columns><padding><x>10</x></padding><sprite><rectangle><width>10</width><height>10</height></rectangle></sprite>"
			"<position><x>100</x><y>100</y></position><velocity><x>60</x></velocity>"
			"<collisions><lockstep" + march + " />" + rules + "</collisions></group>";
	}

	std::vector<float> across(played::Played& play)
	{
		std::vector<float> xs;
		for (const Object& object : play.game.getCurrentObjects()) { if (object.isVisible) { xs.push_back(object.position.x); } }
		return xs;
	}
}

TEST_CASE("a place has only so many bits for its part of a pixel, and loses no speed by it", "[old_ways][stepped]")
{
	const int bits = GENERATE(0, 3, 8, 16);
	const float unit = std::ldexp(1.0f, -bits);
	const played::Scratch file(played::box("ball", 100, 100, "<velocity><x>19</x><y>-7</y></velocity>"), "");
	played::Played play(file.path);
	play.game.playBy(Physics{ Physics::Method::Whole, 200.0f, bits });
	for (int frame = 1; frame <= 120; ++frame)
	{
		play.frames(1);
		const Vector2f at = play.get("ball").position;
		if (bits < 16)
		{
			CHECK(std::fmod(at.x, unit) == 0.0f);
			CHECK(std::fmod(at.y, unit) == 0.0f);
		}
		CHECK_THAT(at.x, WithinAbs(100.0f + 19.0f * static_cast<float>(frame) / 60.0f, unit * 0.5f + 0.01f));
		CHECK_THAT(at.y, WithinAbs(100.0f - 7.0f * static_cast<float>(frame) / 60.0f, unit * 0.5f + 0.01f));
	}
}

TEST_CASE("whole pixels still stop at a wall", "[old_ways][stepped]")
{
	const played::Scratch file(played::box("ball", 100, 100, "<velocity><x>77</x></velocity><collisions><collision object=\"wall\"><stop /></collision></collisions>")
		+ played::box("wall", 150, 100, "<collisions />"), "");
	played::Played play(file.path);
	play.game.playBy(Physics{ Physics::Method::Whole, 200.0f, 0 });
	play.frames(90);
	CHECK(play.get("ball").position.x == 140.0f);
	CHECK(play.get("ball").position.y == 100.0f);
}

TEST_CASE("<fraction> is for whole numbers, and up to 16 bits", "[old_ways][load]")
{
	const auto with = [](const std::string& physics)
	{
		const played::Scratch game(played::box("ball", 100, 100), "");
		sayAfterWindow(game.path, physics);
		return Game(game.path).physics().fraction;
	};
	CHECK(with("") == 16);
	CHECK(with("<physics method=\"whole\"><fraction>8</fraction></physics>") == 8);
	CHECK(with("<physics method=\"whole\"><rate>100</rate><fraction>0</fraction></physics>") == 0);
	CHECK_THROWS(with("<physics method=\"whole\"><fraction>17</fraction></physics>"));
	CHECK_THROWS(with("<physics method=\"stepped\"><fraction>8</fraction></physics>"));
}

TEST_CASE("a table faces the direction nearest to any angle or way", "[old_ways][sums]")
{
	const int directions = GENERATE(4, 8, 32, 60, 256);
	const SumTable table(Sums{ directions });
	const float step = 360.0f / static_cast<float>(directions);
	const UsingSums using_(table);
	for (int tenth = -3600; tenth < 7200; tenth += 7)
	{
		const float degrees = static_cast<float>(tenth) / 10.0f;
		const float facing = facingFor(degrees);
		INFO(degrees << " of " << directions);
		CHECK(facing >= 0.0f);
		CHECK(facing < 360.0f);
		CHECK(std::abs(turnBetween(degrees, facing)) <= step * 0.5f + 0.001f);
		CHECK_THAT(sine(degrees), WithinAbs(std::sin(radiansOf(facing)), 0.0001));
		CHECK_THAT(cosine(degrees), WithinAbs(std::cos(radiansOf(facing)), 0.0001));
		const Vector2f way = exactlyAhead(degrees) * 50.0f;
		CHECK(std::abs(turnBetween(degrees, headingOf(way))) <= step * 0.5f + 0.01f);
	}
	CHECK(headingOf({ 0.0f, -3.0f }) == 0.0f);
	CHECK(headingOf({ 3.0f, 0.0f }) == 90.0f);
	CHECK(headingOf({ 0.0f, 3.0f }) == 180.0f);
	CHECK(headingOf({ -3.0f, 0.0f }) == 270.0f);
}

TEST_CASE("a rough distance is the longer side and half the shorter", "[old_ways][sums]")
{
	CHECK(howFar({ 3.0f, -4.0f }) == 5.0f);
	const SumTable table(Sums{ 0, Sums::Distances::Rough });
	{
		const UsingSums rough(table);
		CHECK(howFar({ 3.0f, -4.0f }) == 5.5f);
		CHECK(howFar({ -10.0f, 0.0f }) == 10.0f);
	}
	CHECK(howFar({ 3.0f, -4.0f }) == 5.0f);
}

TEST_CASE("a game's <sums> says how they are done, and the program can say otherwise", "[old_ways][sums][load]")
{
	// Which way a chaser goes, the one it is after 100 across and 30 down.
	const auto chasing = [](const std::string& sums)
	{
		const played::Scratch file(played::box("hero", 200, 130) + played::box("cat", 100, 100, "<actions><action name=\"go\"><chase object=\"hero\">60</chase></action></actions>"),
			"<trigger object=\"cat\" action=\"go\" />");
		sayAfterWindow(file.path, sums);
		played::Played play(file.path);
		play.tap(KeyCode::Space);
		play.frames(1);
		return play.get("cat").velocity;
	};
	CHECK_THAT(chasing("").y / chasing("").x, WithinAbs(0.3, 0.001));
	CHECK(chasing("<sums><angles method=\"table\"><directions>4</directions></angles></sums>") == Vector2f{ 60.0f, 0.0f });
	const Vector2f usual = chasing("<sums><angles method=\"table\" /></sums>");
	CHECK_THAT(usual.y / usual.x, WithinAbs(std::tan(radiansOf(11.25f)), 0.001));
	const Vector2f rough = chasing("<sums><distances method=\"rough\" /></sums>");
	CHECK_THAT(rough.x, WithinAbs(60.0f * 100.0f / 115.0f, 0.01));
	CHECK_THROWS(chasing("<sums><angles method=\"table\"><directions>30</directions></angles></sums>"));
	CHECK_THROWS(chasing("<sums><angles method=\"exact\"><directions>32</directions></angles></sums>"));
	CHECK_THROWS(chasing("<sums><distances method=\"guessed\" /></sums>"));

	struct AsFilesSay
	{
		~AsFilesSay() { giveSums({}); }
	} asFilesSay;
	giveSums({ 4, std::nullopt });
	CHECK(chasing("") == Vector2f{ 60.0f, 0.0f });
}

TEST_CASE("a block goes as each by itself would, looked for as one thing", "[old_ways][lockstep]")
{
	const std::string rules = "<collision edge=\"horizontal\"><bounce /><move direction=\"down\">5</move></collision><collision class=\"shot\"><die /></collision>";
	const std::string shots = played::box("low", 215, 500, "<velocity><y>-400</y></velocity><collisions />");
	const auto shot = shots.substr(0, shots.find('>')) + " class=\"shot\"" + shots.substr(shots.find('>'));
	const NearWay::Method near = GENERATE(NearWay::Method::Pairs, NearWay::Method::Grid, NearWay::Method::Sorted, NearWay::Method::Tiles, NearWay::Method::Rows);
	const played::Scratch eachFile(row("", rules) + shot, "");
	played::Played each(eachFile.path);
	const played::Scratch blockFile(row(" method=\"block\"", rules) + shot, "");
	played::Played block(blockFile.path);
	each.game.findBy(NearWay{ near });
	block.game.findBy(NearWay{ near });
	std::size_t left = 5;
	for (int frame = 0; frame < 900; ++frame)
	{
		each.frames(1);
		block.frames(1);
		left = across(each).size();
		REQUIRE(across(each) == across(block));
	}
	CHECK(left == 4);
}

TEST_CASE("a ripple moves one of them a tick, and goes faster the fewer are left", "[old_ways][lockstep]")
{
	const played::Scratch file(row(" method=\"ripple\""), "");
	played::Played play(file.path);
	play.frames(1);
	CHECK(across(play) == std::vector<float>{ 100.0f, 120.0f, 140.0f, 164.0f });
	play.frames(1);
	CHECK(across(play) == std::vector<float>{ 100.0f, 120.0f, 144.0f, 164.0f });
	play.frames(58);
	CHECK(across(play) == std::vector<float>{ 160.0f, 180.0f, 200.0f, 220.0f });

	play.get("row.1").isVisible = false;
	play.get("row.3").isVisible = false;
	play.frames(60);
	CHECK(across(play) == std::vector<float>{ 300.0f, 340.0f });
}

TEST_CASE("a ripple turns once at a side, a round later, and keeps its shape", "[old_ways][lockstep]")
{
	const played::Scratch file(row(" method=\"ripple\"", "<collision edge=\"horizontal\"><bounce /><move direction=\"down\">5</move></collision>"), "");
	played::Played play(file.path);
	int turned = 0;
	float down = play.get("row.1").position.y;
	for (int round = 0; round < 700; ++round)
	{
		play.frames(4);
		const std::vector<float> xs = across(play);
		REQUIRE(xs.size() == 4);
		for (std::size_t i = 1; i < xs.size(); ++i) { REQUIRE(xs[i] - xs[i - 1] == 20.0f); }
		const float now = play.get("row.1").position.y;
		if (now != down)
		{
			CHECK(now == down + 5.0f);
			down = now;
			++turned;
		}
	}
	CHECK(turned == 3);
}

TEST_CASE("those with <shifts> look at their timers in turn, and lose no time by it", "[old_ways][timers]")
{
	const played::Scratch file("<group name=\"crowd\"><columns>4</columns><sprite><rectangle><width>10</width><height>10</height></rectangle></sprite>"
		"<position><x>0</x><y>0</y></position><variables><variable name=\"thought\">0</variable></variables><shifts>4</shifts>"
		"<timers><timer><every>0.01</every><inc who=\"self\" variable=\"thought\">1</inc></timer></timers></group>"
		+ played::box("slow", 0, 100, "<variables><variable name=\"beats\">0</variable></variables><shifts>7</shifts>"
			"<timers><timer><every>0.5</every><inc who=\"self\" variable=\"beats\">1</inc></timer></timers>"), "");
	played::Played play(file.path);
	const auto thoughts = [&]
	{
		std::vector<float> each;
		for (int i = 1; i <= 4; ++i) { each.push_back(play.get("crowd." + std::to_string(i)).variable.find("thought")->second); }
		return each;
	};
	float before = 0.0f;
	for (int tick = 1; tick <= 40; ++tick)
	{
		play.frames(1);
		float all = 0.0f;
		for (const float each : thoughts()) { all += each; }
		CHECK(all == before + 1.0f);
		before = all;
	}
	CHECK(thoughts() == std::vector<float>{ 10.0f, 10.0f, 10.0f, 10.0f });
	play.frames(600 - 40);
	const float beats = play.get("slow").variable.find("beats")->second;
	CHECK(beats >= 17.0f);
	CHECK(beats <= 20.0f);
}

TEST_CASE("a search a few tiles at a time finds the way it would have found at once, later", "[old_ways][search]")
{
	struct Open : Ground
	{
		Open() : Ground(12, 9) {}
		bool leads(Tile, Direction) const override { return true; }
		unsigned char looks(Tile) const override { return 0; }
	};
	const Open ground;
	Searcher searcher;
	const std::vector<int> whole = searcher.distances(ground, { 3, 4 });
	PiecemealSearch search;
	const int tiles = 12 * 9;
	for (int looked = 0; looked < tiles; looked += 9)
	{
		CHECK(search.done().empty());
		search.goOn(ground, { 3, 4 }, 9, 1);
	}
	search.goOn(ground, { 10, 1 }, 9, 1);
	CHECK(search.done() == whole);
	for (int looked = 0; looked < tiles; looked += 9) { search.goOn(ground, { 10, 1 }, 9, 1); }
	search.goOn(ground, { 10, 1 }, 9, 1);
	CHECK(search.done() == searcher.distances(ground, { 10, 1 }));
	search.goOn(ground, { 10, 1 }, 9, 2);
	CHECK(search.done().empty());
}
