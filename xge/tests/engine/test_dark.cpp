// test_dark.cpp
// XML Game Engine
// author: beefviper
// date: Oct 17, 2026
//
// Catch2 tests for <light> and <dark>: what is dark is drawn only where a
// light reaches it, or, unseen, from the first time one does; then the dark
// manor of games/descriptions/darkmanor.xml.

#include "played.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <algorithm>
#include <memory>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using namespace played;
using Catch::Approx;
using Catch::Matchers::ContainsSubstring;

namespace
{
	// A window that notes what it drew.
	class SeeingWindow : public NullWindow
	{
	public:
		void draw(Object& object) override { drawn.push_back(object.name); }
		std::vector<std::string> drawn;
	};

	bool wasDrawn(const std::vector<std::string>& names, const std::string& name)
	{
		return std::find(names.begin(), names.end(), "playing." + name) != names.end();
	}
}

TEST_CASE("what is <dark> is drawn only while a <light> reaches some part of it, or from the first time, if unseen", "[dark]")
{
	const Scratch file(box("lamp", 100, 100, "<velocity><x>240</x><y>0</y></velocity><light>30</light>")
		+ box("near", 135, 100, "<dark>unlit</dark>") + box("far", 400, 100, "<dark>unlit</dark>")
		+ box("map", 200, 100, "<dark>unseen</dark>"), "<set variable=\"lamp.light\">0</set>");
	Game game(file.path);
	auto window = std::make_unique<SeeingWindow>();
	SeeingWindow& seen = *window;
	Engine engine(game, std::move(window));
	for (auto& object : game.getCurrentObjects()) { object.size = measureShapeSize(object.drawn.picture); }

	const auto frame = [&]
	{
		engine.input(); engine.update(xge::kSixtieth);
		seen.drawn.clear();
		engine.render();
		return seen.drawn;
	};

	// The lamp's middle is at 109 after a frame; near's left side 135 is
	// within 30 of it, the rest are not.
	std::vector<std::string> names = frame();
	CHECK(wasDrawn(names, "lamp"));
	CHECK(wasDrawn(names, "near"));
	CHECK_FALSE(wasDrawn(names, "far"));
	CHECK_FALSE(wasDrawn(names, "map"));

	// Moving on: past near (out of reach behind), lighting the map, which stays.
	for (int i = 0; i < 20; ++i) { names = frame(); }
	CHECK(wasDrawn(names, "map"));
	for (int i = 0; i < 20; ++i) { names = frame(); }
	CHECK_FALSE(wasDrawn(names, "near"));
	CHECK(wasDrawn(names, "map"));

	// A light put out lights nothing; a reset forgets what was seen.
	engine.handleKeyPressed(KeyCode::Space);
	engine.handleKeyReleased(KeyCode::Space);
	game.object("lamp").position.x = 125;
	game.object("lamp").velocity.x = 0;
	names = frame();
	CHECK_FALSE(wasDrawn(names, "near"));
	game.resetObject("map");
	names = frame();
	CHECK_FALSE(wasDrawn(names, "map"));
	CHECK(game.object("lamp").light == Approx(0));
	game.resetObject("lamp");
	CHECK(game.object("lamp").light == Approx(30));
}

TEST_CASE("a <dark> object still moves and touches while it is not drawn", "[dark]")
{
	const Scratch file(box("ghost", 100, 100, "<velocity><x>300</x><y>0</y></velocity><dark>unlit</dark><collisions>"
		"<collision object=\"wall\"><stop /></collision></collisions>") + box("wall", 150, 100, "<collisions></collisions>"), "<pop />");
	Played play(file.path);
	play.frames(20);
	CHECK(play.get("ghost").dark.hidden);
	CHECK(play.get("ghost").velocity.x == Approx(0));
	CHECK(play.get("ghost").position.x < 150);
}

TEST_CASE("a <dark> is unlit or unseen, and a <light> reaches 0 or more", "[dark]")
{
	const auto load = [](const std::string& objects)
	{
		const Scratch file(objects, "<pop />");
		Game game(file.path);
	};
	CHECK_THROWS(load(box("ghost", 0, 0, "<dark>gloomy</dark>")));
	CHECK_THROWS_WITH(load(box("lamp", 0, 0, "<light>-5</light>")), ContainsSubstring("<light> reaches -5"));
}

TEST_CASE("a <light> with a <past class> does not shine through that class: a wall leaves the far side dark", "[dark]")
{
	// A lamp, a wall to its right, and a thing past the wall and one above it, all in reach.
	const Scratch file(box("lamp", 100, 300, "<light>200<past class=\"wall\" /></light>")
		+ "<object name=\"wall\" class=\"wall\"><sprite><rectangle><width>10</width><height>60</height></rectangle></sprite>"
			"<position><x>150</x><y>275</y></position><dark>unlit</dark></object>"
		+ box("behind", 200, 300, "<dark>unlit</dark>") + box("above", 200, 200, "<dark>unlit</dark>"), "<pop />");
	Played play(file.path);
	play.frames(2);
	CHECK(play.get("behind").dark.hidden);
	CHECK_FALSE(play.get("above").dark.hidden);
	CHECK_FALSE(play.get("wall").dark.hidden); // the wall itself is lit, on the lamp's side

	const Scratch bad(box("lamp", 0, 0, "<light>20<past class=\"wal\" /></light>"), "<pop />");
	CHECK_THROWS_WITH(Played(bad.path), Catch::Matchers::ContainsSubstring("no object has the class 'wal'"));
}
