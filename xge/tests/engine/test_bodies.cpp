// test_bodies.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027
//
// Catch2 tests for <body>: what stacks, topples and slides, at any frame
// rate. The solver alone is in test_solver.cpp.

#include "play/verbs.h"
#include "played.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <algorithm>
#include <cmath>
#include <string>

using namespace xge;
using Catch::Matchers::ContainsSubstring;
using Catch::Matchers::WithinAbs;
using played::Played;

namespace
{
	std::string tag(const std::string& name, float value) { return "<" + name + ">" + std::to_string(value) + "</" + name + ">"; }

	// After its picture, its place and then the rest, each in the schema's order.
	std::string box(const std::string& name, const std::string& objClass, float x, float y, float wide, float tall, const std::string& rest)
	{
		return "<object name=\"" + name + "\" class=\"" + objClass + "\"><sprite><rectangle>" + tag("width", wide) + tag("height", tall) + "</rectangle></sprite><position>"
			+ tag("x", x) + tag("y", y) + "</position>" + rest + "</object>";
	}

	const std::string falls = "<acceleration><x>0</x><y>600</y></acceleration>";
	const std::string ground = box("floor", "ground", 0, 500, 800, 40, "<body />");

	void play(Played& game, double seconds, int rate)
	{
		for (int i = 0; i < static_cast<int>(std::lround(seconds * rate)); ++i)
		{
			game.engine.input();
			game.engine.update(1.0f / static_cast<float>(rate));
		}
	}

	Vector2f middle(Played& game, const std::string& name)
	{
		return middleOf(game.get(name));
	}

	std::string errorOf(const std::string& objects, const std::string& commands = "<pop />")
	{
		const played::Scratch file(objects, commands);
		try { Game game(file.path); }
		catch (const std::exception& error) { return error.what(); }
		return {};
	}
}

TEST_CASE("<body>: a tower of ten stands at any frame rate", "[bodies]")
{
	const int rate = GENERATE(15, 30, 60, 144);
	CAPTURE(rate);
	const played::Scratch file(ground + "<group name=\"boxes\" class=\"box\"><rows>10</rows><sprite><rectangle><width>24</width><height>24</height></rectangle></sprite>"
		"<position><x>300</x><y>260</y></position>" + falls + "<mass>1</mass><body /></group>", "<pop />");
	Played game(file.path);
	play(game, 20.0, rate);
	for (int i = 1; i <= 10; ++i)
	{
		const Vector2f at = middle(game, "boxes." + std::to_string(i));
		CHECK_THAT(at.x, WithinAbs(312.0, 0.5));
		CHECK_THAT(at.y, WithinAbs(260.0 + 24.0 * i - 12.0, 2.0));
	}
}

TEST_CASE("<body>: what is under a pile taken away lets it down", "[bodies]")
{
	const played::Scratch file(ground + box("low", "box", 300, 460, 40, 40, falls + "<mass>1</mass><body />") + box("high", "box", 300, 420, 40, 40, falls + "<mass>1</mass><body />"),
		"<despawn object=\"low\" />");
	Played game(file.path);
	play(game, 3.0, 60);
	CHECK_THAT(middle(game, "high").y, WithinAbs(440.0, 1.0));
	game.tap(KeyCode::Space);
	play(game, 2.0, 60);
	CHECK_THAT(middle(game, "high").y, WithinAbs(480.0, 0.5));
}

TEST_CASE("<body>: one dropped on its corner comes to lie on a side", "[bodies]")
{
	const played::Scratch file(ground + box("crate", "box", 300, 300, 60, 40, falls + "<heading>28</heading><mass>1</mass><body />"), "<reset />");
	Played game(file.path);
	// Written, its place is where it is drawn upright.
	CHECK_THAT(middle(game, "crate").x, WithinAbs(330.0, 0.5));
	CHECK_THAT(middle(game, "crate").y, WithinAbs(320.0, 0.5));
	play(game, 4.0, 60);
	CHECK_THAT(std::fmod(game.get("crate").heading + 45.0f, 90.0f), WithinAbs(45.0, 0.3));
	CHECK(game.get("crate").velocity == Vector2f{});
	game.tap(KeyCode::Space);
	play(game, 1.0 / 60.0, 60);
	CHECK_THAT(middle(game, "crate").y, WithinAbs(320.0, 1.0));
	CHECK_THAT(game.get("crate").heading, WithinAbs(28.0, 1.0));
}

TEST_CASE("<body>: a pushed one slides on by its <friction>", "[bodies]")
{
	const auto slidesFor = [](const std::string& friction)
	{
		const played::Scratch file(ground + box("crate", "box", 100, 470, 30, 30, "<velocity><x>240</x></velocity>" + falls + friction + "<mass>2</mass><body />"), "<pop />");
		Played game(file.path);
		play(game, 4.0, 60);
		return middle(game, "crate").x - 115.0f;
	};
	// Its speed squared over twice the friction's share of the pull.
	CHECK_THAT(slidesFor("<friction>0.4</friction>"), WithinAbs(120.0, 2.0));
	CHECK_THAT(slidesFor("<friction>0.2</friction>"), WithinAbs(240.0, 4.0));
	// Left out by both it is a half.
	CHECK_THAT(slidesFor(""), WithinAbs(96.0, 2.0));
}

TEST_CASE("<body>: <bounce> sends it back at that share of its speed", "[bodies]")
{
	const played::Scratch file(ground + "<object name=\"ball\" class=\"ball\"><sprite><circle><radius>10</radius></circle></sprite><position><x>300</x><y>280</y></position>"
		+ falls + "<mass>1</mass><body><bounce>0.8</bounce></body></object>", "<pop />");
	Played game(file.path);
	const float start = middle(game, "ball").y;
	float top = 1000.0f;
	bool landed = false;
	for (int i = 0; i < 90; ++i)
	{
		play(game, 1.0 / 60.0, 60);
		if (game.get("ball").velocity.y < 0.0f) { landed = true; }
		if (landed) { top = std::min(top, middle(game, "ball").y); }
	}
	CHECK_THAT(490.0f - top, WithinAbs((490.0f - start) * 0.64f, 4.0));
}

TEST_CASE("<body>: two that meet run their rules, and say how hard it was", "[bodies]")
{
	const played::Scratch file("<object name=\"floor\" class=\"ground\"><sprite><rectangle><width>800</width><height>40</height></rectangle></sprite><position><x>0</x><y>500</y></position><body />"
		"<variables><variable name=\"hits\">0</variable></variables></object>"
		+ box("egg", "egg", 300, 380, 20, 20, falls + "<mass>1</mass><body /><collisions><collision class=\"ground\"><inc variable=\"floor.hits\">1</inc></collision></collisions>"), "<pop />");
	Played game(file.path);
	play(game, 3.0, 60);
	// Once for the landing, not for each frame it lies there.
	CHECK(game.get("floor").variable.findText("hits")->second == 1.0f);
	CHECK_THAT(game.game.parts().bodies.find(game.get("egg").id)->struck, WithinAbs(std::sqrt(2.0 * 600.0 * 100.0), 12.0));
}

TEST_CASE("<body>: with anything else its rules are an object's own", "[bodies]")
{
	const played::Scratch file(ground + box("coin", "coin", 300, 470, 20, 20, "<collisions><collision class=\"box\"><despawn /></collision></collisions>")
		+ box("crate", "box", 200, 470, 30, 30, "<velocity><x>300</x></velocity>" + falls + "<friction>0</friction><mass>2</mass><body />"), "<pop />");
	Played game(file.path);
	CHECK(game.has("coin"));
	play(game, 1.0, 60);
	CHECK(!game.has("coin"));
	CHECK_THAT(middle(game, "crate").x, WithinAbs(515.0, 2.0));
}

TEST_CASE("<body>: one that stays <upright /> walks, jumps and pushes a crate", "[bodies]")
{
	const std::string walker = box("walker", "walker", 100, 460, 20, 40, falls + "<mass>10</mass><body><upright /></body>"
		"<actions><action name=\"right\"><move direction=\"right\">120</move></action><action name=\"jump\"><jump>60</jump></action></actions>");
	const std::string keys = "<trigger object=\"walker\" action=\"jump\" /></input><input button=\"d\"><trigger object=\"walker\" action=\"right\" />";
	const played::Scratch file(ground + walker + box("crate", "box", 300, 480, 20, 20, falls + "<mass>1</mass><body />") + box("wall", "ground", 500, 400, 20, 100, "<body />"), keys);
	Played game(file.path);
	play(game, 0.5, 60);
	CHECK_THAT(middle(game, "walker").y, WithinAbs(480.0, 0.5));

	game.tap(KeyCode::Space);
	float top = 1000.0f;
	for (int i = 0; i < 60; ++i)
	{
		play(game, 1.0 / 60.0, 60);
		top = std::min(top, middle(game, "walker").y);
	}
	CHECK_THAT(480.0f - top, WithinAbs(60.0, 3.0));
	CHECK_THAT(middle(game, "walker").y, WithinAbs(480.0, 0.5));

	game.engine.handleKeyPressed(KeyCode::D);
	play(game, 1.0, 60);
	CHECK_THAT(middle(game, "walker").x, WithinAbs(230.0, 8.0));
	play(game, 1.0, 60);
	CHECK(middle(game, "crate").x > 320.0f);
	CHECK_THAT(middle(game, "crate").x - middle(game, "walker").x, WithinAbs(20.0, 1.0));
	// Both come to the wall, and neither goes into it.
	play(game, 3.0, 60);
	CHECK_THAT(middle(game, "crate").x, WithinAbs(490.0, 1.0));
	CHECK(game.get("walker").heading == 0.0f);

	game.engine.handleKeyReleased(KeyCode::D);
	play(game, 0.5, 60);
	CHECK(std::abs(game.get("walker").velocity.x) < 1.0f);
}

TEST_CASE("<body>: what cannot be one stops the load", "[bodies]")
{
	const std::string mass = "<mass>1</mass><body />";
	CHECK_THAT(errorOf("<object name=\"v\"><sprite><polygon><point><x>0</x><y>0</y></point><point><x>20</x><y>10</y></point><point><x>40</x><y>0</y></point><point><x>20</x><y>40</y></point></polygon></sprite><position><x>0</x><y>0</y></position>" + mass + "</object>"),
		ContainsSubstring("a corner that goes in"));
	CHECK_THAT(errorOf(box("a", "a", 0, 0, 10, 10, "<body><bounce>2</bounce></body>")), ContainsSubstring("expected 0 up to 1"));
	const std::string stop = "<body /><collisions><collision class=\"b\"><stop /></collision></collisions>";
	CHECK_THAT(errorOf(box("a", "a", 0, 0, 10, 10, stop) + box("b", "b", 50, 0, 10, 10, "<body />")), ContainsSubstring("<stop /> would push two that each have a <body>"));
	CHECK(errorOf(box("a", "a", 0, 0, 10, 10, stop) + box("b", "b", 50, 0, 10, 10, "<collisions />")).empty());
}
