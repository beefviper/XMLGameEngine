// test_cellarpests.cpp
// XML Game Engine
// author: beefviper
// date: Nov 29, 2026
//
// Catch2 tests for Cellar Pests beyond the knock through a floor (which
// test_knock.cpp plays): the phases one after another, a rat's two
// bumps, a frog's hops, the third colour of a pest that got up
// twice, the coin out of a pipe and the bonus phase's coins, and Bess as a
// second player.

#include "played.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <string>

using namespace xge;
using played::Played;
using Catch::Approx;

namespace
{
	constexpr float kLow = 160.0f;      // the top of the low floors
	constexpr float kGround = 208.0f;

	struct Cellar : Played
	{
		explicit Cellar(KeyCode start = KeyCode::Num1) : Played("descriptions/cellarpests.xml")
		{
			tap(start);
			REQUIRE(state() == "playing");
			frames(2);
		}

		Object& tam() { return get("tam"); }
		Object& bess() { return get("bess"); }
		float kicked() { return get("tally").variable.at("kicked"); }

		void phase(const std::string& name) { game.enterScene("playing." + name); }
		std::string scene() { return game.currentScene("playing"); }

		// One of a phase's pests let out at once, standing still on the low
		// left floor.
		Object& pest(const std::string& name)
		{
			Object& one = get(name);
			game.reveal(one.name, 1);
			one.position = { 40.0f, kLow - one.size.y };
			one.velocity.x = 0.0f;
			frames(5);
			return one;
		}

		// Tam under it on the ground, and up into the floor.
		void bump(const Object& under)
		{
			tam().position = { under.position.x, kGround - tam().size.y };
			tam().velocity = {};
			frames(2);
			tap(KeyCode::Space);
			frames(40);
		}
	};
}

TEST_CASE("cellarpests.xml: each phase cleared leads to the next, the bonus phase after two, and the sixth wins", "[cellarpests]")
{
	Cellar play;
	CHECK(play.scene() == "playing.phase1");
	CHECK(play.get("phase1.label").isVisible);
	play.frames(160);
	CHECK_FALSE(play.get("phase1.label").isVisible);     // PHASE 1 for a moment

	play.game.setVariable("tally", "kicked", 4.0f);
	play.frames(2);
	CHECK(play.scene() == "playing.phase2");
	play.game.setVariable("tally", "kicked", 10.0f);
	play.frames(2);
	CHECK(play.scene() == "playing.phase3");

	// The bonus phase ends when its twenty seconds run out.
	play.frames(19 * 60);
	CHECK(play.scene() == "playing.phase3");
	CHECK(play.get("phase3.clock").variable.at("left") == Approx(1.0f));
	play.frames(70);
	CHECK(play.scene() == "playing.phase4");

	play.game.setVariable("tally", "kicked", 14.0f);
	play.frames(2);
	CHECK(play.scene() == "playing.phase5");
	play.game.setVariable("tally", "kicked", 20.0f);
	play.frames(2);
	CHECK(play.scene() == "playing.phase6");
	play.game.setVariable("tally", "kicked", 24.0f);
	play.frames(2);
	CHECK(play.state() == "over");
	CHECK(play.game.object("over.message").lookName() == "won");
}

TEST_CASE("cellarpests.xml: catching all ten coins of the bonus phase ends it at once", "[cellarpests]")
{
	Cellar play;
	play.phase("phase3");
	play.frames(2);
	for (int i = 1; i <= 10; ++i)
	{
		Object& coin = play.get("phase3.coins." + std::to_string(i));
		REQUIRE(coin.isVisible);
		play.tam().position = coin.position;
		play.tam().velocity = {};
		play.frames(1);
	}
	play.frames(2);
	CHECK(play.tam().variable.at("score") == Approx(8000.0f));
	CHECK(play.scene() == "playing.phase4");
}

TEST_CASE("cellarpests.xml: a rat takes two bumps: the first makes it mad and quicker", "[cellarpests]")
{
	Cellar play;
	play.phase("phase4");
	Object& rat = play.pest("phase4.rats.3");
	REQUIRE(rat.lookName() == "walking");
	rat.velocity.x = 30.0f;
	play.frames(1);

	play.bump(rat);
	CHECK(rat.lookName() == "mad");
	CHECK(rat.velocity.x == Approx(60.0f));
	CHECK(play.tam().variable.at("lives") == Approx(3.0f));

	// Back over Tam's head, and the second bump turns it over.
	rat.position.x = 40.0f;
	rat.velocity.x = 0.0f;
	play.frames(30);
	REQUIRE(rat.lookName() == "mad");
	play.bump(rat);
	CHECK(rat.lookName() == "flipped");
}

TEST_CASE("cellarpests.xml: a frog hops along, and only one standing on a floor is turned over", "[cellarpests]")
{
	Cellar play;
	play.phase("phase6");
	Object& frog = play.pest("phase6.frogs.3");
	const float standing = frog.position.y;

	// Bumped while held in the air: left alone.
	play.tam().position = { frog.position.x, kGround - play.tam().size.y };
	play.tam().velocity = {};
	play.frames(2);
	play.tap(KeyCode::Space);
	for (int i = 0; i < 40; ++i)
	{
		frog.position.y = standing - 20.0f;
		frog.velocity = { 0.0f, -60.0f };
		play.frames(1);
	}
	CHECK(frog.lookName() == "walking");

	// Let go, it lands and hops: up off the floor and down again.
	play.frames(30);
	float highest = frog.position.y;
	for (int i = 0; i < 90; ++i)
	{
		play.frames(1);
		highest = std::min(highest, frog.position.y);
	}
	CHECK(highest < standing - 10.0f);

	// Standing, it goes over.
	frog.position = { 40.0f, standing };
	frog.velocity = {};
	play.game.become(frog.name, "walking");      // its hop starts over
	play.frames(2);
	play.bump(frog);
	CHECK(frog.lookName() == "flipped");
}

TEST_CASE("cellarpests.xml: a pest that gets up by itself turns red, and blue the second time", "[cellarpests]")
{
	Cellar play;
	Object& beetle = play.pest("phase1.beetles.3");
	play.tam().position.x = 200.0f;

	for (const char* colour : { "angry", "furious" })
	{
		play.game.become(beetle.name, "flipped");
		play.frames(3);
		played::clocksOf(play.game, beetle).at(2).counting = true; played::clocksOf(play.game, beetle).at(2).secondsLeft = 1.0 / 60.0;
		play.frames(3);
		REQUIRE(beetle.lookName() == "walking");
		REQUIRE_FALSE(beetle.looks.set->palettes.empty());
		CHECK(beetle.looks.set->palettes.at(beetle.looks.worn).name == colour);
		beetle.position.x = 40.0f;
	}
}

TEST_CASE("cellarpests.xml: a pest kicked off sends a coin out of a top pipe, worth 800 to whoever catches it", "[cellarpests]")
{
	Cellar play;
	Object& beetle = play.pest("phase1.beetles.3");
	play.game.become(beetle.name, "flipped");
	play.frames(3);
	play.tam().position = { beetle.position.x - 30.0f, kLow - play.tam().size.y };
	play.tam().velocity = {};
	play.frames(2);
	play.engine.handleKeyPressed(KeyCode::D);
	play.frames(50);
	play.engine.handleKeyReleased(KeyCode::D);
	play.frames(30); // its kicking over
	REQUIRE_FALSE(beetle.isVisible);
	CHECK(play.kicked() == Approx(1.0f));
	CHECK(play.tam().variable.at("score") == Approx(800.0f));

	REQUIRE(play.has("coin.1"));
	Object& coin = play.get("playing.phase1.coin.1");
	CHECK(coin.position.x < 60.0f);
	CHECK(coin.position.y < 64.0f);
	CHECK(coin.velocity.x > 0.0f);

	play.tam().position = coin.position;
	play.tam().velocity = {};
	play.frames(2);
	CHECK(play.tam().variable.at("score") == Approx(1600.0f));
	CHECK_FALSE(play.has("coin.1"));
}

TEST_CASE("cellarpests.xml: one player leaves Bess out; 2 on the title brings Bess in on the arrows", "[cellarpests]")
{
	Cellar one;
	CHECK_FALSE(one.bess().isVisible);
	CHECK_FALSE(one.get("score2").isVisible);
	one.game.setVariable("tam", "lives", 0.0f);
	one.frames(2);
	CHECK(one.state() == "over");
	CHECK(one.game.object("over.message").lookName() == "lost");

	Cellar two(KeyCode::Num2);
	REQUIRE(two.bess().isVisible);
	CHECK(two.get("score2").isVisible);
	CHECK(two.bess().variable.at("lives") == Approx(3.0f));
	CHECK(two.bess().looks.set->palettes.at(two.bess().looks.worn).name == "bess");

	// The arrows walk Bess, not Tam.
	const float tamWas = two.tam().position.x;
	const float bessWas = two.bess().position.x;
	two.engine.handleKeyPressed(KeyCode::Right);
	two.frames(30);
	two.engine.handleKeyReleased(KeyCode::Right);
	CHECK(two.bess().position.x > bessWas + 10.0f);
	CHECK(two.tam().position.x == Approx(tamWas));

	// Tam out of lives leaves the game to Bess; both out is the end.
	two.game.setVariable("tam", "lives", 0.0f);
	two.frames(2);
	CHECK(two.state() == "playing");
	CHECK_FALSE(two.has("tam"));
	two.game.setVariable("bess", "lives", 0.0f);
	two.frames(2);
	CHECK(two.state() == "over");
	CHECK(two.game.object("over.message").lookName() == "lost");
}

TEST_CASE("cellarpests.xml: Bess's kicks and coins are Bess's own score", "[cellarpests]")
{
	Cellar play(KeyCode::Num2);
	Object& beetle = play.pest("phase1.beetles.3");
	play.game.become(beetle.name, "flipped");
	play.frames(3);
	play.tam().position.x = 200.0f;
	play.bess().position = { beetle.position.x - 30.0f, kLow - play.bess().size.y };
	play.bess().velocity = {};
	play.frames(2);
	play.engine.handleKeyPressed(KeyCode::Right);
	play.frames(50);
	play.engine.handleKeyReleased(KeyCode::Right);
	play.frames(30); // its kicking over
	REQUIRE_FALSE(beetle.isVisible);
	CHECK(play.bess().variable.at("score") == Approx(800.0f));
	CHECK(play.tam().variable.at("score") == Approx(0.0f));
}

TEST_CASE("cellarpests.xml: a pest that only grazes a keeper's outline does not cost a life; one that meets the body does", "[cellarpests][hitbox]")
{
	Cellar play;
	Object& beetle = play.pest("phase1.beetles.3");
	REQUIRE(beetle.lookName() == "walking");

	// Coming down beside it, the keeper's outline over its side by one pixel: a miss.
	play.tam().position = { beetle.position.x + beetle.size.x - 1.0f, kLow - play.tam().size.y - 2.0f };
	play.tam().velocity = {};
	play.frames(1);
	CHECK(play.state() == "playing");

	// Into its body: a hit.
	play.tam().position = { beetle.position.x + beetle.size.x - 6.0f, kLow - play.tam().size.y - 2.0f };
	play.tam().velocity = {};
	play.frames(2);
	CHECK(play.state() == "down");
}
