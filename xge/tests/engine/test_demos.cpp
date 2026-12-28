// test_demos.cpp
// XML Game Engine
// author: beefviper
// date: Oct 16, 2026
//
// What a game keeps written to a file, a recorded demo played back, and a game
// recorded, tried with Swarm Dive.

#include "scratch.h"
#include "engine/engine.h"
#include "game/game.h"
#include "load/xml.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <cmath>
#include <filesystem>
#include <memory>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using Catch::Approx;

namespace
{
	// Keys pressed at the window (as a player's would be) go in `typed`.
	class FakeWindow : public Window
	{
	public:
		explicit FakeWindow(std::vector<std::pair<KeyCode, bool>>& keys) : typed(keys) {}
		bool isOpen() const override { return true; }
		void close() override {}
		void init(std::vector<Object>&) override {}
		std::vector<std::pair<KeyCode, bool>> pollEvents() override { return std::exchange(typed, {}); }
		void clear(const std::string&) override {}
		void draw(Object&) override {}
		void display() override {}

	private:
		std::vector<std::pair<KeyCode, bool>>& typed;
	};

	struct Play
	{
		std::vector<std::pair<KeyCode, bool>> typed;
		Game game;
		Engine engine;

		explicit Play(const char* file) : Play(readGame(file)) {}

		explicit Play(GameData data)
			: game(std::move(data)), engine(game, std::make_unique<FakeWindow>(typed))
		{
			for (auto& object : game.getCurrentObjects())
			{
				object.size = measureShapeSize(object.drawn.picture);
			}
		}

		void tap(KeyCode key)
		{
			engine.handleKeyPressed(key);
			engine.handleKeyReleased(key);
		}

		void frames(int count)
		{
			for (int i = 0; i < count; ++i) { engine.input(); engine.update(xge::kSixtieth); }
		}

		std::string state() { return game.getCurrentState().name; }
		Object& object(const char* name) { return game.object(name); }
	};
}

TEST_CASE("what Swarm Dive keeps lasts in a file from one run to the next", "[swarmdive][scores][keeps]")
{
	const std::filesystem::path file = scratchName("saves/swarmdive_test.xml");
	std::filesystem::remove(file);
	{
		Play play("descriptions/swarmdive.xml");
		play.engine.keepIn(file.string());
		CHECK_FALSE(std::filesystem::exists(file)); // nothing to read yet
		play.object("table.1").variable.at("score") = 500.0f;
		play.object("table.1").variable.at("first") = 6.0f;
		play.object("best").variable.at("score") = 500.0f;
		play.game.resetAll();
		play.frames(1); // a new game writes it
		REQUIRE(std::filesystem::exists(file));
	}
	{
		Play play("descriptions/swarmdive.xml");
		CHECK(play.object("table.1").variable.at("score") == 0.0f);
		play.engine.keepIn(file.string());
		CHECK(play.object("table.1").variable.at("score") == 500.0f);
		CHECK(play.object("table.1").drawn.picture->text == "GAA 500");
		CHECK(play.object("best").drawn.picture->text == "500");
		CHECK(play.object("table.2").variable.at("score") == 0.0f);
	}
	std::filesystem::remove(file);
	std::error_code notEmpty; // other games' saves stay
	std::filesystem::remove(file.parent_path(), notEmpty);
}

TEST_CASE("a demo given to Swarm Dive plays to its end, or until a key is pressed, and the title comes back", "[swarmdive][demo]")
{
	// The game dragonflies with none (the author: new ones are recorded later);
	// one given to it, 1 then Left held.
	WrittenDemo demo;
	demo.recorded = true;
	demo.seed = 20261016;
	demo.seconds = 5;
	demo.keys = { { "num1", true, 0.5 }, { "num1", false, 0.567 }, { "left", true, 3.333 }, { "left", false, 4.333 } };
	const auto given = [&]
	{
		GameData data = readGame("descriptions/swarmdive.xml");
		data.demo = demo;
		return data;
	};

	Play play(given());
	play.object("best").variable.at("score") = 70.0f;
	play.game.requestDemo();
	play.frames(1);
	REQUIRE(play.engine.isPlayingDemo());
	CHECK(play.state() == "title"); // a new game, from the start
	CHECK(play.object("best").variable.at("score") == 70.0f); // kept

	// The recording presses 1, and then plays.
	play.frames(40);
	CHECK(play.state() == "playing");
	const float startX = play.object("dragonfly").position.x;
	play.frames(230);
	CHECK(play.object("dragonfly").position.x != Approx(startX)); // it moved the dragonfly

	// To its end, and the title comes back.
	play.frames(300 - 271);
	CHECK(play.engine.isPlayingDemo());
	play.frames(1);
	CHECK_FALSE(play.engine.isPlayingDemo());
	CHECK(play.state() == "title");
	CHECK(play.object("dragonfly").variable.at("score") == 0.0f);

	// A key pressed: the demo ends, without the key doing anything, and
	// the game is as it was before it.
	Play stopped(given());
	stopped.object("best").variable.at("score") = 70.0f;
	stopped.game.requestDemo();
	stopped.frames(100);
	REQUIRE(stopped.engine.isPlayingDemo());
	stopped.object("best").variable.at("score") = 900.0f; // as if the demo had scored
	stopped.typed = { { KeyCode::Num2, true }, { KeyCode::Num2, false } };
	stopped.frames(1);
	CHECK_FALSE(stopped.engine.isPlayingDemo());
	CHECK(stopped.state() == "title");
	CHECK(stopped.game.playerCount() == 0); // the 2 did not start a game
	CHECK(stopped.object("best").variable.at("score") == 70.0f);
	CHECK(stopped.object("best").drawn.picture->text == "70");
}

TEST_CASE("a demo goes through the scenes one after another, and its end is back in the first", "[crates][demo][scenes]")
{
	GameData data = readGame("descriptions/crates.xml");
	WrittenDemo demo;
	demo.recorded = true;
	demo.seed = 1;
	demo.seconds = 2;
	demo.keys = { { "num1", true, 0.1 }, { "num1", false, 0.15 }, { "n", true, 0.5 }, { "n", false, 0.55 }, { "n", true, 1 }, { "n", false, 1.05 } };
	data.demo = demo;

	Play play(std::move(data));
	play.game.requestDemo();
	play.frames(20);
	CHECK(play.object("roomlabel").drawn.picture->text == "room 1");
	play.frames(20);
	CHECK(play.object("roomlabel").drawn.picture->text == "room 2");
	play.frames(30);
	REQUIRE(play.engine.isPlayingDemo());
	CHECK(play.object("roomlabel").drawn.picture->text == "room 3");
	play.frames(60);
	CHECK_FALSE(play.engine.isPlayingDemo());
	CHECK(play.state() == "title");
	CHECK(play.object("roomlabel").drawn.picture->text == "room 1");
}

TEST_CASE("a game recorded plays back the same as it was played", "[swarmdive][demo]")
{
	Play played("descriptions/swarmdive.xml");
	played.engine.record();
	played.tap(KeyCode::Num1);
	played.frames(150);
	played.engine.handleKeyPressed(KeyCode::Left);
	played.frames(40);
	played.engine.handleKeyReleased(KeyCode::Left);
	for (int i = 0; i < 6; ++i)
	{
		played.tap(KeyCode::Space);
		played.frames(30);
	}
	played.engine.handleKeyPressed(KeyCode::Right);
	played.frames(98);

	// Where everything is, a frame before the end (the last frame of a
	// demo ends it).
	struct Seen { std::string name; float x; float y; bool visible; };
	std::vector<Seen> seen;
	for (const auto& object : played.game.getCurrentObjects())
	{
		seen.push_back({ object.name, object.position.x, object.position.y, object.isVisible });
	}
	const std::string state = played.state();
	const float score = played.object("dragonfly").variable.at("score");
	played.frames(1);

	const WrittenDemo demo = played.engine.recorded();
	CHECK(demo.recorded);
	CHECK(demo.seconds == Approx(469.0 / 60));
	REQUIRE(demo.keys.size() == 17);
	CHECK(demo.keys[0].button == "num1");
	CHECK(demo.keys[0].pressed);
	CHECK(demo.keys[0].seconds == 0);
	CHECK(demo.keys[2].button == "left");
	CHECK(demo.keys[3].seconds == Approx(190.0 / 60));
	CHECK(demo.keys.back().button == "right");

	// Played back, frame for frame.
	GameData data = readGame("descriptions/swarmdive.xml");
	data.demo = demo;
	Play replay(std::move(data));
	replay.game.requestDemo();
	replay.frames(1);
	REQUIRE(replay.engine.isPlayingDemo());
	replay.frames(469 - 1);
	REQUIRE(replay.engine.isPlayingDemo());

	CHECK(replay.state() == state);
	CHECK(replay.object("dragonfly").variable.at("score") == score);
	int same = 0;
	for (const Seen& was : seen)
	{
		const Object& now = replay.object(was.name.c_str());
		if (std::abs(now.position.x - was.x) < 0.01f && std::abs(now.position.y - was.y) < 0.01f && now.isVisible == was.visible) { ++same; }
		else { UNSCOPED_INFO(was.name << " was at " << was.x << "," << was.y << " and is at " << now.position.x << "," << now.position.y); }
	}
	CHECK(same == static_cast<int>(seen.size()));
	CHECK(seen.size() > 36);
}
