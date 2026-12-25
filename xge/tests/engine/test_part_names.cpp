// test_part_names.cpp
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026
//
// What another program that plays a game's tests may call the things of the
// game (engine/partnames.h), which need not be all the engine calls them.

#include "played.h"
#include "engine/partnames.h"

#include <catch2/catch_test_macros.hpp>

#include <string>

using namespace xge;
using played::box;
using played::Played;
using played::Scratch;

TEST_CASE("a thing that is always there has its own name in a program", "[tests][partnames]")
{
	const Scratch file(box("ball", 10, 10), "<spawn object=\"ball\" />");
	Played play(file.path);
	PartNames names(play.game, { "playing.ball" }, {});
	CHECK(names.of(play.get("ball")) == "playing.ball");
	CHECK(names.listOf("playing.ball").empty());
	CHECK_FALSE(names.isShared(play.get("ball")));
}

TEST_CASE("one of a group may be known by its number in it", "[tests][partnames]")
{
	const Scratch file("<group name=\"foxes\"><sprite><circle><radius>5</radius></circle></sprite>"
		"<member name=\"red\"><position><x>10</x><y>10</y></position></member><member name=\"grey\"><position><x>40</x><y>10</y></position></member></group>" + box("ball", 10, 10),
		"<spawn object=\"ball\" />");
	Played play(file.path);
	PartNames names(play.game, { "playing.foxes.1", "playing.foxes.2" }, {});
	CHECK(names.of(play.get("red")) == "playing.foxes.1");
	CHECK(names.of(play.get("grey")) == "playing.foxes.2");
}

TEST_CASE("what comes and goes is in a list of the program, by its number", "[tests][partnames]")
{
	const Scratch file(box("shot", 10, 10), "<spawn object=\"shot\" />");
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(2);
	PartNames names(play.game, {}, { "playing.shot" });
	REQUIRE(play.has("shot.1"));
	CHECK(names.of(play.get("shot.1")) == "playing.shot.1");
	CHECK(names.listOf("playing.shot.1") == "playing.shot");
	CHECK(names.inGame("playing.shot", "") == "playing.shot");
}
