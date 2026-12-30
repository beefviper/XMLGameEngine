// test_stepped.cpp
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026
//
// The other physics (play/steps.cpp): many small steps, each looking for what
// overlaps, with fractions or in whole numbers. What a touch does is the same
// as in a sweep; what is missed is not. And what is measured of a frame (engine/work.h), which counts them.

#include "allocations.h"
#include "cli.h"
#include "engine/playtest.h"
#include "engine/work.h"
#include "file_text.h"
#include "load/xml.h"
#include "play/geometry.h"
#include "play/physics.h"
#include "played.h"
#include "scratch.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <algorithm>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <optional>
#include <sstream>
#include <string>
#include <vector>

using namespace xge;
using Catch::Matchers::WithinAbs;

namespace
{
	std::size_t of(Deed deed) { return static_cast<std::size_t>(deed); }

	// A ball going right at `speed` from x 100 to a wall 10 wide at x 350.
	std::string ballAndWall(int speed)
	{
		return played::box("ball", 100, 100, "<velocity><x>" + std::to_string(speed) + "</x></velocity>"
			"<collisions><collision object=\"wall\"><bounce /></collision></collisions>") + played::box("wall", 350, 100, "<collisions />");
	}

	struct PlayedBy : played::Played
	{
		PlayedBy(const played::Scratch& written, Physics::Method method, float rate = 200.0f) : Played(written.path) { game.playBy(Physics{ method, rate }); }
	};

	std::vector<std::string> linesIn(const std::string& path)
	{
		std::ifstream in(path);
		std::vector<std::string> lines;
		for (std::string line; std::getline(in, line);) { lines.push_back(line); }
		return lines;
	}
}

TEST_CASE("a ball bounces in small steps where it does in a sweep", "[stepped]")
{
	const Physics::Method method = GENERATE(Physics::Method::Stepped, Physics::Method::Whole);
	const played::Scratch game(ballAndWall(400), "");
	PlayedBy swept(game, Physics::Method::Swept);
	PlayedBy stepped(game, method);
	for (int frame = 0; frame < 60; ++frame)
	{
		swept.frames(1);
		stepped.frames(1);
		CHECK_THAT(stepped.get("ball").position.x, WithinAbs(swept.get("ball").position.x, 0.01));
	}
	CHECK(stepped.get("ball").velocity.x == -400.0f);
}

TEST_CASE("what goes further in a small step than two things are wide is missed, and more steps meet it", "[stepped]")
{
	const Physics::Method small = GENERATE(Physics::Method::Stepped, Physics::Method::Whole);
	const played::Scratch game(ballAndWall(12000), "");
	const auto bounces = [&](Physics::Method method, float rate)
	{
		PlayedBy play(game, method, rate);
		play.frames(2);
		return play.get("ball").velocity.x < 0.0f;
	};
	CHECK(bounces(Physics::Method::Swept, 200.0f));
	// 100 a step, from 100: at 300, then 400.
	CHECK_FALSE(bounces(small, 100.0f));
	CHECK(bounces(small, 1000.0f));
}

TEST_CASE("a frame is cut into at least so many small steps, and a copy of a game plays as it does", "[stepped][work]")
{
	const played::Scratch game(ballAndWall(100), "");
	PlayedBy play(game, Physics::Method::Stepped);
	const auto stepsIn = [&](float seconds)
	{
		Work work;
		unsigned long long steps = 0;
		work.each = [&](const Work::Frame& frame) { steps = frame.deeds[of(Deed::Steps)]; };
		play.engine.measure(&work);
		play.engine.update(seconds);
		play.engine.measure(nullptr);
		return steps;
	};
	CHECK(stepsIn(1.0f / 60.0f) == 4);
	CHECK(stepsIn(1.0f / 200.0f) == 1);
	CHECK(stepsIn(1.0f / 1000.0f) == 1);
	CHECK(stepsIn(0.1f) == 20);
	// In whole numbers a frame is halved, and halved again.
	play.game.playBy(Physics{ Physics::Method::Whole });
	CHECK(stepsIn(1.0f / 60.0f) == 4);
	CHECK(stepsIn(1.0f / 200.0f) == 1);
	CHECK(stepsIn(0.1f) == 32);

	play.game.playBy({});
	CHECK(stepsIn(1.0f / 60.0f) == 0);

	play.game.playBy(Physics{ Physics::Method::Stepped, 300.0f });
	play.game.copyFrom(copiesOf(game.path, XmlDocumentFactory::defaultBackend()));
	CHECK(play.game.makeCopy()->physics().rate == 300.0f);
}

TEST_CASE("in whole numbers a slow thing goes as far as it should, and the furthest place is kept", "[stepped]")
{
	const std::string velocity = "<velocity><x>0.3</x><y>-0.01</y></velocity>";
	const played::Scratch game(played::box("slow", 100, 100, velocity) + played::box("far", 100, 200, "<velocity><x>900000</x></velocity>"), "");
	PlayedBy whole(game, Physics::Method::Whole);
	whole.frames(600);
	CHECK_THAT(whole.get("slow").position.x, WithinAbs(103.0, 0.02));
	CHECK_THAT(whole.get("slow").position.y, WithinAbs(99.9, 0.02));
	CHECK_THAT(whole.get("far").position.x, WithinAbs(9000100.0, 100.0));
}

TEST_CASE("in whole numbers a box and a round thing leave each other as in a sweep", "[stepped]")
{
	const auto disc = [](const std::string& name, int x, int y, const std::string& more)
	{
		return "<object name=\"" + name + "\"><sprite><circle><radius>10</radius><color>white</color></circle></sprite><position><x>" +
			std::to_string(x) + "</x><y>" + std::to_string(y) + "</y></position>" + more + "</object>";
	};
	const std::string bounces = "<collisions><collision object=\"wall\"><bounce /></collision></collisions>";
	const played::Scratch game(disc("ball", 100, 100, "<velocity><x>300</x><y>40</y></velocity>" + bounces) +
		played::box("wall", 350, 135, "<collisions />"), "");
	PlayedBy swept(game, Physics::Method::Swept);
	PlayedBy whole(game, Physics::Method::Whole);
	swept.frames(90);
	whole.frames(90);
	CHECK(whole.get("ball").velocity.x < 300.0f);
	CHECK_THAT(whole.get("ball").position.x, WithinAbs(swept.get("ball").position.x, 0.5));
	CHECK_THAT(whole.get("ball").position.y, WithinAbs(swept.get("ball").position.y, 0.5));
}

TEST_CASE("a game's <physics> says how it is played, and the program can say otherwise", "[stepped][load]")
{
	const auto with = [](const std::string& physics)
	{
		const played::Scratch game(played::box("ball", 100, 100, ""), "");
		std::ifstream in(game.path);
		std::string file = fileText(in);
		in.close();
		file.insert(file.find("</window>") + 9, physics);
		std::ofstream(game.path) << file;
		return Game(game.path).physics();
	};
	CHECK(with("").method == Physics::Method::Swept);
	CHECK(with("<physics method=\"swept\" />").method == Physics::Method::Swept);
	CHECK(with("<physics method=\"whole\" />").method == Physics::Method::Whole);
	const Physics stepped = with("<physics method=\"stepped\"><rate>400</rate></physics>");
	CHECK(stepped.method == Physics::Method::Stepped);
	CHECK(stepped.rate == 400.0f);
	CHECK_THROWS(with("<physics method=\"guessed\" />"));
	CHECK_THROWS(with("<physics method=\"swept\"><rate>400</rate></physics>"));

	struct AsFilesSay
	{
		~AsFilesSay() { givePhysics(std::nullopt); }
	} asFilesSay;
	givePhysics(Physics{ Physics::Method::Swept });
	CHECK(with("<physics method=\"whole\" />").method == Physics::Method::Swept);
}

TEST_CASE("a climb down begins from just over the ladder's top, however short the step", "[ladders][steps]")
{
	Vector2f position{ 0.0f, 79.5f };
	Vector2f velocity;
	bool climbing = false;
	const Box ladder{ { 0.0f, 100.0f }, { 20.0f, 50.0f } };
	REQUIRE(climbLadder(position, velocity, { 20.0f, 20.0f }, 90.0f, 0.005f, climbing, true, ladder, false, false));
	CHECK(climbing);
	CHECK(velocity.y > 0.0f);
}

TEST_CASE("the time and the work of a frame are measured by its stages", "[work]")
{
	const played::Scratch game(ballAndWall(12000), "");
	PlayedBy play(game, Physics::Method::Swept);
	Work work(allocationsMade);
	std::vector<Work::Frame> frames;
	work.each = [&](const Work::Frame& frame) { frames.push_back(frame); };
	play.engine.measure(&work);
	play.frames(3);
	play.engine.measure(nullptr);
	play.frames(1);

	REQUIRE(frames.size() == 3);
	CHECK(work.frames() == 2);
	for (const Work::Frame& frame : frames)
	{
		CHECK(std::all_of(frame.milliseconds.begin(), frame.milliseconds.end(), [](double took) { return took >= 0.0; }));
		CHECK(frame.milliseconds[static_cast<std::size_t>(Stage::Moves)] > 0.0);
	}
	const auto pairs = [&](std::size_t frame) { return frames[frame].deeds[of(Deed::Pairs)]; };
	const auto touches = [&](std::size_t frame) { return frames[frame].deeds[of(Deed::Touches)]; };
	const auto commands = [&](std::size_t frame) { return frames[frame].deeds[of(Deed::Commands)]; };
	CHECK(pairs(0) + pairs(1) + pairs(2) == 1);
	CHECK(touches(0) + touches(1) + touches(2) == 1);
	CHECK(commands(0) + commands(1) + commands(2) == 1);
}

TEST_CASE("a stage inside another is its own, and all a computer tries is the computer's", "[work]")
{
	unsigned long long moves = 0;
	unsigned long long computer = 0;
	unsigned long long touches = 0;
	Work work(allocationsMade);
	work.each = [&](const Work::Frame& frame)
	{
		moves = frame.asks[static_cast<std::size_t>(Stage::Moves)];
		touches = frame.asks[static_cast<std::size_t>(Stage::Touches)];
		computer = frame.asks[static_cast<std::size_t>(Stage::Computer)];
	};
	std::vector<std::vector<int>> kept;
	kept.reserve(10);
	const auto ask = [&] { kept.emplace_back(100); };
	{
		const Measuring measuring(&work, Stage::Rest);
		{
			const Timed moving(Stage::Moves);
			ask();
			{ const Timed touching(Stage::Touches); ask(); ask(); }
			ask();
		}
		{
			const Timed thinking(Stage::Computer);
			{ const Timed moving(Stage::Moves); ask(); countWork(Deed::Tests); }
		}
		{ const Measuring nothing(nullptr, Stage::Rest); ask(); countWork(Deed::Tests); }
	}
	work.endFrame();
	// Visual C++'s Debug library asks for its own; those are not counted.
	CHECK(moves == 2);
	CHECK(touches == 2);
	CHECK(computer == 1);
}

TEST_CASE("what is measured is shown as a table, and written a line a frame", "[work][cli]")
{
	const std::string file = (std::filesystem::temp_directory_path() / scratchName("xge_measured.csv")).string();
	std::ostringstream out;
	REQUIRE(playFrames("descriptions/volley.xml", parseCommandLine({ "volley", "--frames", "10", "--measure-to", file }), out) == EXIT_SUCCESS);
	for (const char* said : { "work, over 9 frames", "moving", "conditions", "a whole frame", "tests for a touch", "memory asks" })
	{
		INFO(said);
		CHECK(out.str().find(said) != std::string::npos);
	}
	const std::vector<std::string> lines = linesIn(file);
	std::error_code ignored;
	std::filesystem::remove(file, ignored);
	REQUIRE(lines.size() == 11);
	const auto columns = [](const std::string& line) { return std::count(line.begin(), line.end(), ','); };
	for (const std::string& line : lines) { CHECK(columns(line) == static_cast<long>(kStages * 2 + kDeeds)); }
	CHECK(lines.back().substr(0, 3) == "10,");

	PlaytestWants wants;
	wants.seeds = 1;
	wants.seconds = 5.0f;
	wants.measure = true;
	wants.asked = allocationsMade;
	const Playtest played = playtest("descriptions/volley.xml", wants);
	CHECK(played.work.frames() > 300);
	std::ostringstream report;
	writePlaytest(report, played);
	CHECK(report.str().find("a whole frame") != std::string::npos);
}
