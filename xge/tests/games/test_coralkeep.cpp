// test_coralkeep.cpp
// XML Game Engine
// author: beefviper
// date: Oct 15, 2026
//
// Catch2 tests for games/descriptions/coralkeep.xml, played frame by frame by a
// real xge::Game with no window. Raiders cross the water in four lanes,
// launched by a timer of the wave named "launch" and dropping a lane each
// pass; from the lowest they fire bolts at the keep. Three posts fire
// at their own angles. The waves are scenes: the second is the first
// (from=), and the third the second with a "launch" and a "quota" of its own
// in place of the copied ones.
//
// Window::init() normally measures each object's size once a backend exists;
// measure() gives every shape the size its sprite implies instead.

#include "play/executor.h"
#include "engine/engine.h"
#include "game/game.h"
#include "window/null.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <memory>
#include <string>
#include <vector>

using namespace xge;
using Catch::Approx;

namespace
{
	constexpr float kWindowWidth = 640.0f;
	constexpr int kFramerate = 60;

	void measure(Game& game)
	{
		for (auto& object : game.getCurrentObjects())
		{
			object.size = measureShapeSize(object.drawn.picture);
		}
	}

	// The path of a wave's piece: playing.wave2.lane1.
	std::string of(const std::string& wave, const std::string& piece) { return "playing." + wave + "." + piece; }

	struct Keep
	{
		Game game{ "descriptions/coralkeep.xml" };
		CommandExecutor executor{ game };

		explicit Keep(const std::string& wave = "wave1")
		{
			measure(game);
			game.setCurrentState(0);
			game.pushState("playing");
			if (wave != "wave1") { game.enterScene("playing." + wave); }
		}

		std::string state() { return game.getCurrentState().name; }
		std::string wave() { return game.currentScene("playing"); }
		float score() { return game.object("status").variable.at("score"); }
		float downed() { return game.object("tally").variable.at("downed"); }

		void frames(int count)
		{
			for (int i = 0; i < count; ++i) { game.updateObjects(xge::kSixtieth); }
		}

		// A post fires; the harpoon is in the game at once (not at the next frame).
		void fire(const char* post)
		{
			executor.executeInput(Command{ CmdTriggerAction{ post, "fire" } }, true);
			game.settleSpawns();
		}
		void reveal(const std::string& group, int count = 1) { executor.executeInput(Command{ CmdReveal{ group, count } }, true); }

		// What of a group (a lane, the harpoons) is in play.
		std::vector<Object*> inPlay(const std::string& group)
		{
			std::vector<Object*> found;
			for (auto& object : game.getCurrentObjects())
			{
				if (object.inGroup(group) && object.isVisible) { found.push_back(&object); }
			}
			return found;
		}

		int buildings()
		{
			int count = 0;
			for (const auto& object : game.getCurrentObjects())
			{
				if (object.objClass == "building" && object.isVisible) { ++count; }
			}
			return count;
		}
	};

}

TEST_CASE("coralkeep.xml loads a keep of six, three posts at their angles, and four lanes of hidden raiders in each of three waves", "[coralkeep]")
{
	Keep keep;
	CHECK(keep.wave() == "playing.wave1");
	CHECK(keep.buildings() == 6);

	CHECK(keep.game.object("leftpost").heading == Approx(45));
	CHECK(keep.game.object("middlepost").heading == Approx(0));
	CHECK(keep.game.object("rightpost").heading == Approx(315));

	for (const char* wave : { "wave1", "wave2", "wave3" })
	{
		int raiders = 0;
		for (const auto& object : keep.game.getCurrentObjects())
		{
			if (!object.inGroup(of(wave, "raiders"))) { continue; }
			++raiders;
			CHECK_FALSE(object.isVisible);
		}
		CHECK(raiders == 12);
	}
	CHECK(keep.game.object(of("wave1", "lane1.1")).velocity.x == Approx(120));
	CHECK(keep.game.object(of("wave2", "lane1.1")).velocity.x == Approx(168));
	CHECK(keep.game.object(of("wave3", "lane1.1")).velocity.x == Approx(210));
}

TEST_CASE("the second wave copies the first's named launch and quota; the third puts its own in their places", "[coralkeep][scenes]")
{
	Keep keep;
	const State& playing = keep.game.getStates()[1];
	REQUIRE(playing.name == "playing");
	REQUIRE(playing.scenes.size() == 3);

	for (const Scene& scene : playing.scenes)
	{
		CHECK(scene.timers.size() == 1);
		CHECK(scene.conditions.size() == 1);
	}
	// launch: one <reveal>, then two in the third wave
	CHECK(playing.scenes[0].timers[0].commands.size() == 1);
	CHECK(playing.scenes[1].timers[0].commands.size() == 1);
	CHECK(playing.scenes[2].timers[0].commands.size() == 2);
	// quota: on to the next wave (play, three resets, enter), then a win (play, become, push)
	CHECK(playing.scenes[1].conditions[0].commands.size() == 5);
	CHECK(playing.scenes[2].conditions[0].commands.size() == 3);
	CHECK(playing.scenes[1].ways.at("next") == "playing.wave3");
}

TEST_CASE("the launch timer sends a raider across the top lane, and a raider at the right edge comes back a lane lower", "[coralkeep]")
{
	Keep keep;
	keep.frames(3 * kFramerate - 10);
	CHECK(keep.inPlay(of("wave1", "raiders")).empty());
	keep.frames(20);

	const auto launched = keep.inPlay(of("wave1", "lane1"));
	REQUIRE(launched.size() == 1);
	Object& raider = *launched[0];
	CHECK(raider.position.y == Approx(50));
	CHECK(raider.velocity.x == Approx(120));

	raider.position.x = kWindowWidth - raider.size.x - 1.0f;
	keep.frames(2);
	CHECK_FALSE(raider.isVisible);

	const auto lower = keep.inPlay(of("wave1", "lane2"));
	REQUIRE(lower.size() == 1);
	CHECK(lower[0]->position.y == Approx(105));
	CHECK(lower[0]->position.x < 0.0f);
}

TEST_CASE("in the third wave the launch fills the top lane and the third at once", "[coralkeep][scenes]")
{
	Keep keep("wave3");
	keep.frames(static_cast<int>(2.2f * kFramerate) + 10);
	CHECK(keep.inPlay(of("wave3", "lane1")).size() == 1);
	CHECK(keep.inPlay(of("wave3", "lane3")).size() == 1);
	CHECK(keep.inPlay(of("wave3", "lane2")).empty());
}

TEST_CASE("the lowest lane goes round and round and fires bolts that take the keep a building at a time", "[coralkeep]")
{
	Keep keep;
	keep.reveal(of("wave1", "lane4"));
	const auto low = keep.inPlay(of("wave1", "lane4"));
	REQUIRE(low.size() == 1);
	Object& raider = *low[0];
	CHECK(raider.position.y == Approx(215));

	// Round once off the right edge, still in the lowest lane.
	raider.position.x = kWindowWidth + 1.0f;
	keep.frames(2);
	CHECK(raider.isVisible);
	CHECK(raider.position.x < 100.0f);
	CHECK(raider.position.y == Approx(215));

	// A bolt from under it, falling.
	int frames = 0;
	while (keep.inPlay("playing.bolt").empty() && frames < 5 * kFramerate) { keep.frames(1); ++frames; }
	const auto bolts = keep.inPlay("playing.bolt");
	REQUIRE(bolts.size() == 1);
	CHECK(bolts[0]->velocity.y == Approx(300));
	CHECK(bolts[0]->position.y >= raider.position.y + raider.size.y - 1.0f);

	// One over a dome takes it.
	Object& dome = keep.game.object("playing.domes.1.1");
	bolts[0]->position = { dome.position.x + 10.0f, dome.position.y - bolts[0]->size.y - 2.0f };
	keep.frames(2);
	CHECK_FALSE(dome.isVisible);
	CHECK(keep.buildings() == 5);

	// It leaves a burst, gone once its frames are played.
	CHECK(keep.game.find("ruin.1"));
	keep.frames(kFramerate);
	CHECK_FALSE(keep.game.find("ruin.1"));
}

TEST_CASE("each post fires along its own heading, and a hit raider scores and counts", "[coralkeep]")
{
	Keep keep;
	keep.fire("leftpost");
	keep.fire("middlepost");
	keep.fire("rightpost");
	const auto left = keep.inPlay("playing.leftharpoon");
	const auto middle = keep.inPlay("playing.middleharpoon");
	const auto right = keep.inPlay("playing.rightharpoon");
	REQUIRE(left.size() == 1);
	REQUIRE(middle.size() == 1);
	REQUIRE(right.size() == 1);
	CHECK(left[0]->velocity.x > 240.0f);
	CHECK(left[0]->velocity.y < -240.0f);
	CHECK(middle[0]->velocity.x == Approx(0).margin(0.01));
	CHECK(middle[0]->velocity.y == Approx(-420));
	CHECK(right[0]->velocity.x < -240.0f);
	CHECK(right[0]->velocity.y < -240.0f);

	// A raider over the middle harpoon.
	keep.reveal(of("wave1", "lane3"));
	Object& raider = *keep.inPlay(of("wave1", "lane3"))[0];
	raider.position = { middle[0]->position.x - raider.size.x / 2.0f, middle[0]->position.y - raider.size.y - 4.0f };
	const std::string harpoon = middle[0]->name;
	keep.frames(2);
	CHECK_FALSE(raider.isVisible);
	CHECK(keep.game.find(harpoon) == nullptr); // despawned
	CHECK(keep.score() == 100);
	CHECK(keep.downed() == 1);

	// It leaves a burst, gone once its frames are played.
	CHECK(keep.game.find("boom.1"));
	keep.frames(kFramerate / 2);
	CHECK_FALSE(keep.game.find("boom.1"));
}

TEST_CASE("the quota moves the game on from wave to wave, with the tally and the bolts put back, and the third quota wins", "[coralkeep][scenes]")
{
	Keep keep;
	keep.game.object("tally").variable.at("downed") = 12;
	keep.frames(1);
	CHECK(keep.wave() == "playing.wave2");
	CHECK(keep.downed() == 0);

	keep.game.object("tally").variable.at("downed") = 15;
	keep.frames(1);
	CHECK(keep.wave() == "playing.wave2");
	keep.game.object("tally").variable.at("downed") = 16;
	keep.frames(1);
	CHECK(keep.wave() == "playing.wave3");
	CHECK(keep.state() == "playing");

	keep.game.object("tally").variable.at("downed") = 20;
	keep.frames(1);
	CHECK(keep.state() == "over");
	CHECK(keep.game.object("over.message").lookName() == "won");
}

TEST_CASE("the keep gone is game over, and space plays again with everything back", "[coralkeep]")
{
	Game game{ "descriptions/coralkeep.xml" };
	measure(game);
	Engine engine(game, std::make_unique<NullWindow>());

	engine.handleKeyPressed(KeyCode::Num1);
	engine.handleKeyReleased(KeyCode::Num1);
	REQUIRE(game.getCurrentState().name == "playing");

	for (auto& object : game.getCurrentObjects())
	{
		if (object.objClass == "building") { object.isVisible = false; }
	}
	engine.input(); engine.update(xge::kSixtieth);
	REQUIRE(game.getCurrentState().name == "over");
	CHECK(game.object("over.message").lookName() == "lost");
	CHECK(game.isStill(game.object("leftpost")));

	engine.handleKeyPressed(KeyCode::Space);
	engine.handleKeyReleased(KeyCode::Space);
	CHECK(game.getCurrentState().name == "title");
	int buildings = 0;
	for (const auto& object : game.getCurrentObjects())
	{
		if (object.objClass == "building" && object.isVisible) { ++buildings; }
	}
	CHECK(buildings == 6);
}

TEST_CASE("the keys fire the posts, and Pause pauses over the keep drawn still", "[coralkeep][engine_input]")
{
	Game game{ "descriptions/coralkeep.xml" };
	measure(game);
	Engine engine(game, std::make_unique<NullWindow>());
	engine.handleKeyPressed(KeyCode::Num1);
	engine.handleKeyReleased(KeyCode::Num1);
	REQUIRE(game.getCurrentState().name == "playing");

	engine.handleKeyPressed(KeyCode::A);
	engine.handleKeyReleased(KeyCode::A);
	engine.handleKeyPressed(KeyCode::Up);
	engine.handleKeyReleased(KeyCode::Up);
	engine.handleKeyPressed(KeyCode::D);
	engine.handleKeyReleased(KeyCode::D);
	game.settleSpawns(); // the harpoons join the game as the next frame starts
	int harpoons = 0;
	for (const auto& object : game.getCurrentObjects())
	{
		if (object.objClass == "harpoon" && object.isVisible) { ++harpoons; }
	}
	CHECK(harpoons == 3);

	engine.handleKeyPressed(KeyCode::Pause);
	engine.handleKeyReleased(KeyCode::Pause);
	REQUIRE(game.getCurrentState().name == "paused");
	CHECK(game.isStill(game.object("middlepost")));
	CHECK(game.isStill(game.object("playing.domes.1.1")));
}
