// test_ahead.cpp
// XML Game Engine
// author: beefviper
// date: Dec 18, 2026
//
// Catch2 tests for a computer that plays any game by looking ahead
// (engine/ahead.cpp): the goals it works out from how a game is written
// (game/goals.h), a game put back from a snapshot playing on as if nothing
// had been tried, and the computer playing Brickbat's bat: the game it
// plays is the one its own keys play back.

#include "played.h"
#include "game/goals.h"
#include "game/random.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <optional>
#include <string>
#include <vector>

using namespace xge;

namespace
{
	// The random numbers of the games loaded while it lives: a load draws its
	// own seed, so one set before it would not last.
	class Seeded
	{
	public:
		explicit Seeded(unsigned int seed) { fixRandomSeed(seed); }
		~Seeded() { fixRandomSeed(before); }
		Seeded(const Seeded&) = delete;
		Seeded& operator=(const Seeded&) = delete;

	private:
		const std::optional<unsigned int> before{ fixedRandomSeed() };
	};

	bool has(const std::vector<std::string>& names, const std::string& name)
	{
		return std::find(names.begin(), names.end(), name) != names.end();
	}

	// Where everything is and what it holds: two games alike are alike here.
	std::string seen(Game& game)
	{
		std::string out = game.getCurrentState().name.str();
		for (const Object& object : game.getCurrentObjects())
		{
			out += '|' + object.name.str() + ' ' + std::to_string(object.position.x) + ',' + std::to_string(object.position.y)
				+ ' ' + std::to_string(object.velocity.x) + ',' + std::to_string(object.velocity.y) + ' ' + std::to_string(object.isVisible);
			for (const auto& [name, value] : object.variable) { out += ' ' + name.str() + '=' + std::to_string(value); }
		}
		return out;
	}
}

TEST_CASE("a game's goals are worked out from how it is written", "[ahead]")
{
	SECTION("lives are taken away and end play when they run low; score is only added to and shown")
	{
		Game game{ "descriptions/brickbat.xml" };
		CHECK(game.goals().lives == std::vector<std::string>{ "playing.status.balls" });
		CHECK(game.goals().score == std::vector<std::string>{ "playing.status.score" });
		CHECK(game.goals().losing.empty());
	}
	SECTION("a clock a timer runs down is no lives")
	{
		Game game{ "descriptions/vinerun.xml" };
		CHECK(has(game.goals().lives, "playing.status.lives"));
		CHECK_FALSE(has(game.goals().lives, "playing.status.time"));
	}
	SECTION("the score of what only another seat's keys move counts against")
	{
		Game game{ "descriptions/volley.xml" };
		CHECK(game.goals().score == std::vector<std::string>{ "playing.paddle1.score" });
		CHECK(game.goals().against == std::vector<std::string>{ "playing.paddle2.score" });
	}
	SECTION("a score added to by a group's own rule is each member's")
	{
		Game game{ "descriptions/hedgehop.xml" };
		CHECK(game.goals().score == std::vector<std::string>{ "playing.hedgehog1.score" });
		CHECK(game.goals().against == std::vector<std::string>{ "playing.hedgehog2.score" });
	}
	SECTION("a state that takes a life itself is one shown losing it")
	{
		Game game{ "descriptions/cubehop.xml" };
		CHECK(has(game.goals().lives, "playing.player.lives"));
		CHECK_FALSE(game.goals().losing.empty());
	}
}

TEST_CASE("a game put back from a snapshot plays on as if nothing were tried", "[ahead]")
{
	const auto played = [](bool tried)
	{
		const Seeded seeded(7);
		played::Played run("descriptions/brickbat.xml");
		run.tap(KeyCode::Num1);
		run.frames(90);
		run.engine.handleKeyPressed(KeyCode::A);
		run.frames(20);
		if (tried)
		{
			// Two seconds of another game: the bat the other way, the ball
			// sent off faster, bricks broken, perhaps a ball lost.
			Game::Snapshot snapshot;
			run.game.takeSnapshot(snapshot);
			run.get("ball").velocity = { 300.0f, -500.0f };
			for (int frame = 0; frame < 120; ++frame) { run.game.updateObjects(kSixtieth); }
			run.game.backTo(snapshot);
		}
		run.frames(40);
		run.engine.handleKeyReleased(KeyCode::A);
		run.frames(120);
		return seen(run.game);
	};
	CHECK(played(true) == played(false));
}

TEST_CASE("the computer plays Brickbat's bat, and its keys play the same game back", "[ahead]")
{
	const Seeded seeded(11);
	played::Played run("descriptions/brickbat.xml");
	run.game.letComputerPlay(true);
	run.engine.recordComputer(true);
	run.engine.record(11);
	run.frames(30);
	run.tap(KeyCode::Num1);
	const float startX = run.get("player").position.x;
	run.frames(300);
	CHECK(run.state() == "playing");
	CHECK(run.get("status").variable.at("balls") == 3.0f);
	CHECK(run.get("status").variable.at("score") > 0.0f);
	CHECK(run.get("player").position.x != startX);

	const WrittenDemo demo = run.engine.recorded();
	REQUIRE_FALSE(demo.keys.empty());
	played::Played again("descriptions/brickbat.xml");
	again.engine.replay(demo);
	again.frames(330);
	CHECK(seen(again.game) == seen(run.game));
}

TEST_CASE("the computer plays the same on the game itself and on any number of threads", "[ahead][.long]")
{
	const auto keysOf = [](const std::string& game, std::size_t threads)
	{
		const Seeded seeded(3);
		played::Played run("descriptions/" + game + ".xml");
		run.engine.lookAheadThreads(threads);
		run.game.letComputerPlay(true);
		run.engine.recordComputer(true);
		run.engine.record(3);
		run.frames(30);
		run.tap(KeyCode::Num1);
		run.frames(240);
		return run.engine.recorded().keys;
	};
	for (const std::string game : { "brickbat", "voiddrift", "lilyrun" })
	{
		INFO(game);
		const auto alone = keysOf(game, 0);
		CHECK(alone.size() > 2);
		CHECK(keysOf(game, 1) == alone);
		CHECK(keysOf(game, 3) == alone);
	}
}

TEST_CASE("the computer takes Hedgehop's hint and crosses the road", "[.long][ahead]")
{
	const Seeded seeded(5);
	played::Played run("descriptions/hedgehop.xml");
	run.game.letComputerPlay(true);
	run.frames(30);
	run.tap(KeyCode::Num1);
	run.frames(1800);
	CHECK(run.get("hedgehog1").variable.at("score") >= 2.0f);
}

TEST_CASE("the computer plays Brickbat for a minute and keeps every ball", "[.long][ahead]")
{
	const Seeded seeded(5);
	played::Played run("descriptions/brickbat.xml");
	run.game.letComputerPlay(true);
	run.frames(30);
	run.tap(KeyCode::Num1);
	run.frames(3600);
	CHECK(run.state() == "playing");
	CHECK(run.get("status").variable.at("balls") == 3.0f);
	CHECK(run.get("status").variable.at("score") > 100.0f);
}
