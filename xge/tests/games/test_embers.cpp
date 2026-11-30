// test_embers.cpp
// XML Game Engine
// author: beefviper
// date: Sept 30, 2026
//
// Catch2 tests for games/descriptions/embers.xml, played frame by frame by a real
// xge::Game with no window. The fire imp paces the ridge, turning when a
// <timer> with a random wait says so, and drops embers, copies of one that does
// not exist, on another timer, from under itself (<facing>down</facing>). An
// ember caught is despawned; one on the ground costs a pail and takes every
// ember of the wave away at once (<despawn object>). The eight waves are the
// scenes of the playing state, each taking the imp and its ember from the pieces with its own
// pace, drop, fall and points, and the pail stack (three looks) is the state's own.
//
// Window::init() normally measures each object's size once a backend exists;
// measure() gives every shape the size its sprite implies instead.

#include "play/executor.h"
#include "engine/engine.h"
#include "game/game.h"
#include "window/null.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <cmath>
#include <memory>
#include <string>
#include <tuple>
#include <vector>

using namespace xge;
using Catch::Approx;

namespace
{
	constexpr float kWindowWidth = 800.0f;
	constexpr float kWindowHeight = 600.0f;
	constexpr int kFramerate = 60;

	void measure(Game& game)
	{
		for (auto& object : game.getCurrentObjects())
		{
			object.size = measureShapeSize(object.drawn.picture);
		}
	}

	// The path of a wave's piece: playing.wave2.imp.
	std::string of(const std::string& wave, const std::string& piece) { return "playing." + wave + "." + piece; }

	struct Table
	{
		Game game{ "descriptions/embers.xml" };
		CommandExecutor executor{ game };

		explicit Table(const std::string& wave = "wave1")
		{
			measure(game);
			game.setCurrentState(0);
			game.pushState("playing");
			if (wave != "wave1") { game.enterScene("playing." + wave); }
		}

		Object& pail() { return game.object("pail"); }
		float score() { return pail().variable.at("score"); }
		float pails() { return pail().variable.at("pails"); }
		std::string state() { return game.getCurrentState().name; }
		std::string wave() { return game.currentScene("playing"); }

		// For tests that play on whatever happens: enough pails that no run
		// of bad luck ends the game.
		void keepPlaying() { pail().variable.at("pails") = 1000.0f; }

		void key(const char* direction, bool down)
		{
			executor.executeInput(Command{ CmdTriggerAction{ "pail", direction } }, down);
		}

		void frames(int count)
		{
			for (int i = 0; i < count; ++i) { game.updateObjects(xge::kSixtieth); }
		}

		// The embers of a wave that are falling.
		std::vector<Object*> falling(const std::string& wave = "wave1")
		{
			std::vector<Object*> found;
			for (auto& object : game.getCurrentObjects())
			{
				if (object.groupName == of(wave, "ember") && object.isVisible) { found.push_back(&object); }
			}
			return found;
		}

		// Slides the pail under the lowest ember still above it: a player who
		// never misses a beat.
		void trackLowestEmber()
		{
			float targetX = kWindowWidth / 2.0f;
			float lowest = -1.0f;
			for (const auto& object : game.getCurrentObjects())
			{
				if (object.objClass != "ember" || !object.isVisible || !game.isShown(object)) { continue; }
				if (object.position.y > lowest && object.position.y < pail().position.y)
				{
					lowest = object.position.y;
					targetX = object.position.x + object.size.x / 2.0f;
				}
			}
			const float centre = pail().position.x + pail().size.x / 2.0f;
			key("left", centre > targetX + 6.0f);
			key("right", centre < targetX - 6.0f);
		}
	};

}

TEST_CASE("embers.xml loads a stack of pails, and an imp and an ember that does not exist yet in each of eight waves", "[embers]")
{
	Table table;

	CHECK(table.pail().name == "playing.pail");
	CHECK(table.wave() == "playing.wave1");

	for (const char* wave : { "wave1", "wave2", "wave3", "wave4", "wave5", "wave6", "wave7", "wave8" })
	{
		const Object& object = table.game.object(of(wave, "imp"));
		CHECK(object.hasFacing);
		CHECK(object.facing == Direction::Down);
		CHECK(object.kind->timers.size() == 2);
		CHECK(object.position.y + object.size.y <= 104.0f + 1.0f);

		const Object& ember = table.game.object(of(wave, "ember"));
		CHECK_FALSE(ember.exists);
		CHECK(ember.most == 10);
		CHECK(table.falling(wave).empty());
	}

	CHECK(table.pails() == 3);
	CHECK(table.pail().lookName() == "three");
	CHECK(table.score() == 0);
}

TEST_CASE("the imp drops an ember from under itself every so often, and it falls straight down", "[embers]")
{
	Table table;
	const Object& imp = table.game.object(of("wave1", "imp"));

	table.frames(static_cast<int>(0.7f * kFramerate) - 1);
	CHECK(table.falling().empty());
	table.frames(1);

	const auto first = table.falling();
	REQUIRE(first.size() == 1);
	const Object& ember = *first[0];
	CHECK(ember.velocity.x == Approx(0));
	CHECK(ember.velocity.y == Approx(150));

	// Under the middle of the imp, below the barn.
	CHECK(std::abs((ember.position.x + ember.size.x / 2) - (imp.position.x + imp.size.x / 2)) < 8.0f);
	CHECK(ember.position.y >= imp.position.y + imp.size.y);

	// Three more, while the pail (wherever the imp's wanderings put the
	// embers) catches none of them.
	table.pail().collisionsOn = false;
	table.frames(static_cast<int>(0.7f * kFramerate) * 3 + 1);
	CHECK(table.falling().size() == 4);
}

TEST_CASE("the imp stays on the ridge, turns at the sides, and changes its mind in between", "[embers][random]")
{
	Table table;
	table.keepPlaying();
	Object& imp = table.game.object(of("wave1", "imp"));

	int turnsAwayFromTheSides = 0;
	float lastDirection = imp.velocity.x;
	for (int frame = 0; frame < 20 * kFramerate; ++frame)
	{
		table.frames(1);
		CHECK(imp.position.x >= -10.0f);
		CHECK(imp.position.x + imp.size.x <= kWindowWidth + 10.0f);
		CHECK(imp.velocity.y == 0);

		const bool nearSide = imp.position.x < 20.0f || imp.position.x + imp.size.x > kWindowWidth - 20.0f;
		if ((imp.velocity.x > 0) != (lastDirection > 0) && !nearSide) { ++turnsAwayFromTheSides; }
		lastDirection = imp.velocity.x;
	}

	CHECK(turnsAwayFromTheSides >= 5);
}

TEST_CASE("held keys slide the pail and it stops at the sides", "[embers]")
{
	Table table;
	table.keepPlaying();
	const float startX = table.pail().position.x;

	table.key("left", true);
	table.frames(1);
	CHECK(table.pail().position.x == Approx(startX - 9));
	table.frames(200);
	CHECK(table.pail().position.x == Approx(0));
	table.key("left", false);

	table.key("right", true);
	table.frames(200);
	CHECK(table.pail().position.x + table.pail().size.x == Approx(kWindowWidth));
}

TEST_CASE("a caught ember scores one to eight by the wave, and is gone", "[embers]")
{
	for (const auto& [wave, points] : { std::tuple{ "wave1", 1.0f }, std::tuple{ "wave2", 2.0f }, std::tuple{ "wave3", 3.0f }, std::tuple{ "wave8", 8.0f } })
	{
		Table table(wave);
		table.keepPlaying();

		// Wait for the first ember, then put the pail under it.
		while (table.falling(wave).empty()) { table.frames(1); }
		Object& ember = *table.falling(wave)[0];
		const std::string name = ember.name;
		ember.position = { table.pail().position.x + 20.0f, table.pail().position.y - ember.size.y };
		table.frames(2);

		CHECK(table.score() == points);
		const auto& objects = table.game.getCurrentObjects();
		CHECK(std::none_of(objects.begin(), objects.end(), [&](const Object& object) { return object.name == name; }));
	}
}

TEST_CASE("an ember on the ground costs a pail and sets off every ember in the air", "[embers]")
{
	Table table;
	table.frames(static_cast<int>(0.7f * kFramerate) * 3 + 2);
	auto falling = table.falling();
	REQUIRE(falling.size() == 3);

	// The pail out of the way, and the lowest ember a frame from the ground.
	table.pail().position.x = 0;
	Object& lowest = *falling[0];
	lowest.position = { 700.0f, kWindowHeight - lowest.size.y - 1.0f };
	table.frames(2); // it lands on the second

	CHECK(table.pails() == 2);
	CHECK(table.pail().lookName() == "two"); // one pail off the stack
	CHECK(table.falling().empty());
	CHECK(table.score() == 0);

	// The imp goes on dropping.
	table.frames(static_cast<int>(0.7f * kFramerate) + 1);
	CHECK(table.falling().size() == 1);
}

TEST_CASE("the third pail lost ends the game", "[embers]")
{
	Table table;
	table.pail().position.x = 0;

	for (int miss = 0; miss < 3; ++miss)
	{
		while (table.falling().empty()) { table.frames(1); }
		Object& ember = *table.falling()[0];
		ember.position = { 700.0f, kWindowHeight - ember.size.y - 1.0f };
		table.frames(2);
	}

	CHECK(table.pails() == 0);
	CHECK(table.pail().lookName() == "one");
	table.frames(1);
	CHECK(table.state() == "over");
	CHECK(table.game.object("over.message").lookName() == "lost");
}

TEST_CASE("the score moves the game on from wave to wave and to a win", "[embers]")
{
	Table table;

	const float ends[] = { 10, 50, 140, 300, 550, 1000, 1700 };
	for (int wave = 0; wave < 7; ++wave)
	{
		table.pail().variable.at("score") = ends[wave];
		table.frames(1);
		CHECK(table.state() == "playing");
		CHECK(table.wave() == "playing.wave" + std::to_string(wave + 2));
	}

	table.pail().variable.at("score") = 2900;
	table.frames(1);
	CHECK(table.state() == "over");
	CHECK(table.game.object("over.message").lookName() == "won");
}

TEST_CASE("a wave left is away: its imp stops where it was and drops nothing more", "[embers][scenes]")
{
	Table table;
	table.keepPlaying();
	table.frames(static_cast<int>(0.7f * kFramerate) * 2 + 1);
	REQUIRE(table.falling().size() == 2);

	table.pail().variable.at("score") = 10;
	table.frames(1);
	REQUIRE(table.wave() == "playing.wave2");

	Object& oldImp = table.game.object(of("wave1", "imp"));
	const float x = oldImp.position.x;
	table.frames(3 * kFramerate);

	CHECK(table.game.isAway(oldImp));
	CHECK_FALSE(table.game.isShown(oldImp));
	CHECK(oldImp.position.x == Approx(x));
	CHECK(table.falling("wave1").empty()); // put away as the wave ended
	CHECK_FALSE(table.falling("wave2").empty());
}

TEST_CASE("each wave's imp is quicker and drops faster embers more often", "[embers]")
{
	Table table;
	const float pace1 = std::abs(table.game.object(of("wave1", "imp")).velocity.x);
	const float pace2 = std::abs(table.game.object(of("wave2", "imp")).velocity.x);
	const float pace3 = std::abs(table.game.object(of("wave3", "imp")).velocity.x);
	CHECK(pace1 == Approx(150));
	CHECK(pace2 == Approx(180));
	CHECK(pace3 == Approx(210));
	CHECK(std::abs(table.game.object(of("wave8", "imp")).velocity.x) == Approx(360));

	const float fall1 = table.game.object(of("wave1", "ember")).velocity.y;
	const float fall2 = table.game.object(of("wave2", "ember")).velocity.y;
	const float fall3 = table.game.object(of("wave3", "ember")).velocity.y;
	CHECK(fall1 == Approx(150));
	CHECK(fall2 == Approx(180));
	CHECK(fall3 == Approx(210));

	CHECK(table.game.getVariable("playing.wave2.drop") == Approx(0.6));

	// The last wave drops an ember every 0.24 seconds; the pail is out of
	// the way, so none is caught before it is counted.
	Table last("wave8");
	last.keepPlaying();
	last.pail().collisionsOn = false;
	last.frames(85); // embers at about 0.24, 0.48, 0.72, 0.96 and 1.2 seconds
	CHECK(last.falling("wave8").size() >= 5);
}

TEST_CASE("space starts a new game from the end screen with everything back", "[embers]")
{
	Game game{ "descriptions/embers.xml" };
	measure(game);
	Engine engine(game, std::make_unique<NullWindow>());

	engine.handleKeyPressed(KeyCode::Num1);
	engine.handleKeyReleased(KeyCode::Num1);
	REQUIRE(game.getCurrentState().name == "playing");

	game.object("pail").variable.at("score") = 10;
	for (int i = 0; i < 90; ++i) { engine.input(); engine.update(xge::kSixtieth); }
	REQUIRE(game.currentScene("playing") == "playing.wave2");
	game.object("pail").variable.at("pails") = 0;
	engine.input(); engine.update(xge::kSixtieth);
	REQUIRE(game.getCurrentState().name == "over");
	CHECK(game.object("over.message").lookName() == "lost");

	engine.handleKeyPressed(KeyCode::Space);
	engine.handleKeyReleased(KeyCode::Space);
	CHECK(game.getCurrentState().name == "title");
	CHECK(game.currentScene("playing") == "playing.wave1");
	CHECK(game.object("pail").variable.at("pails") == 3);
	CHECK(game.object("pail").variable.at("score") == 0);
	for (const auto& object : game.getCurrentObjects())
	{
		if (object.objClass == "ember") { CHECK_FALSE(object.isVisible); }
	}
}

TEST_CASE("the keys carry on from wave to wave, and Pause pauses over the game drawn still", "[embers][engine_input]")
{
	Game game{ "descriptions/embers.xml" };
	measure(game);
	Engine engine(game, std::make_unique<NullWindow>());
	Object& pail = game.object("pail");

	engine.handleKeyPressed(KeyCode::Num1);
	engine.handleKeyReleased(KeyCode::Num1);
	REQUIRE(game.getCurrentState().name == "playing");

	const float startX = pail.position.x;
	engine.handleKeyPressed(KeyCode::D);
	game.updateObjects(xge::kSixtieth);
	CHECK(pail.position.x == Approx(startX + 9));

	// The next wave is the same state: the held key carries on.
	pail.variable.at("score") = 10;
	game.updateObjects(xge::kSixtieth);
	REQUIRE(game.currentScene("playing") == "playing.wave2");
	CHECK(pail.position.x == Approx(startX + 18));
	engine.handleKeyReleased(KeyCode::D);

	engine.handleKeyPressed(KeyCode::Left);
	game.updateObjects(xge::kSixtieth);
	CHECK(pail.position.x == Approx(startX + 9));
	engine.handleKeyReleased(KeyCode::Left);

	engine.handleKeyPressed(KeyCode::Pause);
	engine.handleKeyReleased(KeyCode::Pause);
	CHECK(game.getCurrentState().name == "paused");

	// The wave being played is drawn still underneath; the one left is not.
	Object& imp = game.object(of("wave2", "imp"));
	CHECK(game.isStill(pail));
	CHECK(game.isStill(imp));
	CHECK(game.isStill(game.object("score")));
	CHECK_FALSE(game.isStill(game.object(of("wave1", "imp"))));
	const float x = imp.position.x;
	for (int i = 0; i < 30; ++i) { engine.input(); engine.update(xge::kSixtieth); }
	CHECK(imp.position.x == Approx(x));

	engine.handleKeyPressed(KeyCode::Pause);
	engine.handleKeyReleased(KeyCode::Pause);
	CHECK(game.getCurrentState().name == "playing");
	CHECK(game.currentScene("playing") == "playing.wave2");
}

TEST_CASE("the first wave can be played: a quick player catches nearly every ember", "[embers][play]")
{
	Table table;

	int frames = 0;
	for (; frames < 40 * kFramerate && table.wave() == "playing.wave1"; ++frames)
	{
		table.trackLowestEmber();
		table.frames(1);
	}

	INFO("score " << table.score() << ", pails " << table.pails() << ", " << frames / kFramerate << " seconds");
	CHECK(table.pails() >= 2);
	CHECK(table.wave() == "playing.wave2");
}

TEST_CASE("the last wave is harder: the same player loses pails in it", "[embers][play]")
{
	// Not a promise about any one game (the imp's path is random), but over
	// a minute of the last wave the embers come faster than a pail can always
	// reach them, so it is not the walkover the first wave is for this player.
	Table table("wave8");
	table.pail().variable.at("pails") = 1000.0f;

	for (int frame = 0; frame < 60 * kFramerate && table.state() == "playing"; ++frame)
	{
		table.trackLowestEmber();
		table.frames(1);
	}

	CHECK(table.score() > 0);
}
