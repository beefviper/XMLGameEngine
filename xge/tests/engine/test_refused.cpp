// test_refused.cpp
// XML Game Engine
// author: beefviper
// date: Oct 18, 2026
//
// Catch2 tests for a press that cannot be done: an action stops at a verb
// that is refused (a <fire> with every shot in flight, a hop in the air),
// so the sound and the look written after it are not given either. A
// collision rule, a key of a state and a condition stop the same way.

#include "copies.h"
#include "played.h"
#include "file_text.h"

#include <catch2/catch_test_macros.hpp>

#include <fstream>
#include <iterator>
#include <string>
#include <vector>

using namespace xge;
using played::Played;

TEST_CASE("prismfall.xml: a press of shine while the beam is in flight makes no sound", "[refused]")
{
	Played play("descriptions/prismfall.xml");
	play.tap(KeyCode::Num1);
	REQUIRE(play.state() == "playing");
	play.frames(1);
	(void)play.game.sounds().takeRequests();

	play.tap(KeyCode::Space);
	play.game.settleSpawns();
	CHECK(copies::count(play.game, "beam") == 1);
	CHECK(play.game.sounds().takeRequests() == std::vector<std::string>{ "beam" });

	play.frames(2);
	(void)play.game.sounds().takeRequests();
	play.tap(KeyCode::Space);
	CHECK(play.game.sounds().takeRequests().empty());
}

TEST_CASE("ravine.xml: a rope let go of does not take up the explorer it still touches, nor does the rest of its rule run", "[refused][carry]")
{
	Played play("descriptions/ravine.xml");
	play.tap(KeyCode::Num1);
	REQUIRE(play.state() == "playing");
	Object& explorer = play.get("playing.explorer");
	const Object& rope = play.get("playing.second.1");
	explorer.position = rope.pivotOnScreen() + Vector2f{ 0.0f, 172.0f } - explorer.size * 0.5f;
	play.frames(2);
	REQUIRE(explorer.variable.at("hanging") == 1.0f);

	play.tap(KeyCode::Space);
	play.frames(1);
	CHECK(play.game.carrying(rope).empty());
	CHECK(explorer.variable.at("hanging") == 0.0f);
}

TEST_CASE("ravine.xml: a rope that sways stops under a pause", "[sway][pause]")
{
	Played play("descriptions/ravine.xml");
	play.tap(KeyCode::Num1);
	play.frames(10);
	const Object& rope = play.get("playing.first.1");
	play.tap(KeyCode::Pause);
	REQUIRE(play.state() == "paused");
	const float heading = rope.heading;
	play.frames(10);
	CHECK(rope.heading == heading);
}

TEST_CASE("cubehop.xml: a key pressed in the air changes neither Pip's look nor makes a sound", "[refused][cubehop]")
{
	Played play("descriptions/cubehop.xml");
	play.tap(KeyCode::Num1);
	REQUIRE(play.state() == "playing");
	play.frames(1);
	(void)play.game.sounds().takeRequests();

	play.tap(KeyCode::D);
	CHECK(play.get("pip").lookName() == "front");
	CHECK(play.game.sounds().takeRequests().size() == 1);

	play.frames(4);
	REQUIRE(play.get("pip").isAirborne());
	(void)play.game.sounds().takeRequests();
	play.tap(KeyCode::A);
	CHECK(play.get("pip").lookName() == "front");
	CHECK(play.game.sounds().takeRequests().empty());
}

TEST_CASE("an action runs what comes before a refused verb, and nothing after it", "[refused]")
{
	const played::Scratch scratch(
		played::box("gun", 100, 300,
			"<actions><action name=\"shoot\"><play sound=\"click\" /><fire object=\"shot\" /><play sound=\"bang\" /></action></actions>"),
		"<trigger object=\"gun\" action=\"shoot\" />", {},
		played::box("shot", 100, 200, "<velocity><x>0</x><y>-60</y></velocity><most>1</most>"));
	// The scratch game has no sounds; put two in before it is loaded.
	{
		std::ifstream in(scratch.path);
		std::string text = fileText(in);
		const std::string sounds = "<sounds><sound name=\"click\" wave=\"square\"><note pitch=\"C5\">0.05</note></sound>"
			"<sound name=\"bang\" wave=\"square\"><note pitch=\"C4\">0.05</note></sound></sounds>";
		text.insert(text.find("</states>") + std::string("</states>").size(), sounds);
		std::ofstream(scratch.path) << text;
	}
	Played play(scratch.path);

	play.tap(KeyCode::Space);
	CHECK(play.game.sounds().takeRequests() == std::vector<std::string>{ "click", "bang" });
	play.tap(KeyCode::Space);
	CHECK(play.game.sounds().takeRequests() == std::vector<std::string>{ "click" });
}

namespace
{
	const std::string kCappedShot = "<object name=\"shot\"><sprite><rectangle><width>4</width><height>8</height></rectangle></sprite><most>2</most></object>";
}

TEST_CASE("a state's key stops at a refused spawn", "[refused][spawn]")
{
	const played::Scratch file(played::box("ship", 300, 400, "<variables><variable name=\"shots\">0</variable></variables>"),
		"<spawn object=\"shot\" /><inc variable=\"ship.shots\" />", {}, kCappedShot);
	Played play(file.path);

	for (int i = 0; i < 4; ++i) { play.tap(KeyCode::Space); }
	play.frames(1);
	CHECK(play.count("shot") == 2);
	CHECK(play.get("ship").variable.at("shots") == 2.0f);
}

TEST_CASE("an edge rule stops at a refused spawn, and the rules after it still run", "[refused][spawn]")
{
	const played::Scratch file(played::box("ship", 0, 400,
		"<velocity><x>-60</x><y>0</y></velocity>"
		"<collisions><collision edge=\"left\"><spawn object=\"shot\" /><inc who=\"self\" variable=\"shots\" /></collision>"
		"<collision edge=\"left\"><inc who=\"self\" variable=\"touches\" /></collision></collisions>"
		"<variables><variable name=\"shots\">0</variable><variable name=\"touches\">0</variable></variables>"),
		"", {}, kCappedShot);
	Played play(file.path);

	play.frames(5);
	CHECK(play.count("shot") == 2);
	CHECK(play.get("ship").variable.at("shots") == 2.0f);
	CHECK(play.get("ship").variable.at("touches") > 2.0f);
}

TEST_CASE("a rule about another object stops at a refused spawn", "[refused][spawn]")
{
	const played::Scratch file(played::box("ship", 300, 400,
		"<collisions><collision object=\"rock\"><spawn object=\"shot\" /><inc who=\"self\" variable=\"shots\" /></collision>"
		"<collision object=\"rock\"><inc who=\"self\" variable=\"touches\" /></collision></collisions>"
		"<variables><variable name=\"shots\">0</variable><variable name=\"touches\">0</variable></variables>")
		+ played::box("rock", 312, 400, "<velocity><x>-60</x><y>0</y></velocity><collisions></collisions>"),
		"", {}, kCappedShot);
	Played play(file.path);

	play.frames(8);
	CHECK(play.count("shot") == 2);
	CHECK(play.get("ship").variable.at("shots") == 2.0f);
	CHECK(play.get("ship").variable.at("touches") > 2.0f);
}

TEST_CASE("a condition stops at a refused spawn", "[refused][spawn]")
{
	const played::Scratch file(played::box("ship", 300, 400, "<variables><variable name=\"shots\">0</variable></variables>"),
		"", "<conditions><condition object=\"ship\" variable=\"shots\"><below>10</below>"
		"<spawn object=\"shot\" /><inc variable=\"ship.shots\" /></condition></conditions>", kCappedShot);
	Played play(file.path);

	play.frames(5);
	CHECK(play.count("shot") == 2);
	CHECK(play.get("ship").variable.at("shots") == 2.0f);
}
