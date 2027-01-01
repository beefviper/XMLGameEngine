// test_moving_in_time.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027
//
// <time>, and the <pulls> and <speeds> of <sums>: when a game moves, how a
// pull is added up over a step, and steps of whole pixels.

#include "engine/engine.h"
#include "file_text.h"
#include "game/game.h"
#include "play/collision.h"
#include "play/sums.h"
#include "played.h"
#include "window/null.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <cmath>
#include <fstream>
#include <memory>
#include <string>
#include <tuple>

using namespace xge;
using Catch::Matchers::ContainsSubstring;
using Catch::Matchers::WithinAbs;

namespace
{
	// A game of one state with this after its <window>.
	class Said : public played::Scratch
	{
	public:
		Said(const std::string& said, const std::string& objects, const std::string& onSpace = "") : Scratch(objects, onSpace)
		{
			std::ifstream in(path);
			std::string file = fileText(in);
			in.close();
			file.insert(file.find("</window>") + 9, said);
			std::ofstream(path) << file;
		}
	};

	std::string ticks(int rate, const std::string& more = "")
	{
		return "<time method=\"ticks\"><rate>" + std::to_string(rate) + "</rate>" + more + "</time>";
	}

	// A moon on a circle of 100 round a sun, once round every 5.2 seconds.
	std::string moonAndSun()
	{
		return played::box("sun", 395, 295) + played::box("moon", 495, 295, "<velocity><y>120</y></velocity><pull object=\"sun\">144</pull>");
	}

	float fromSun(played::Played& play)
	{
		const Vector2f apart = play.get("moon").position - play.get("sun").position;
		return std::hypot(apart.x, apart.y);
	}

	class NotingWindow : public NullWindow
	{
	public:
		explicit NotingWindow(float& seenAt) : at(seenAt) {}
		void draw(Object& object) override
		{
			NullWindow::draw(object);
			if (played::Played::calls(object.name, "ball")) { at = object.position.x; }
		}

	private:
		float& at;
	};
}

TEST_CASE("a pull toward a thing keeps its circle, or drifts as its way of adding up does", "[moving_in_time][sums]")
{
	const auto [method, rate, low, high] = GENERATE(table<std::string, int, float, float>({
		{ "", 60, 99.9f, 100.1f }, { "verlet", 15, 99.5f, 100.5f },
		{ "exact", 60, 120.0f, 127.0f }, { "exact", 15, 180.0f, 205.0f },
		{ "euler", 60, 143.0f, 153.0f }, { "symplectic", 15, 92.0f, 108.0f } }));
	INFO(method << " at " << rate);
	const Said game(ticks(rate) + (method.empty() ? "" : "<sums><pulls method=\"" + method + "\" /></sums>"), moonAndSun());
	played::Played play(game.path);
	play.frames(30 * 60);
	CHECK(fromSun(play) > low);
	CHECK(fromSun(play) < high);
}

TEST_CASE("only the class named is pulled another way", "[moving_in_time][sums]")
{
	const auto falling = [](const std::string& name, float x, const std::string& ofClass)
	{
		const std::string box = played::box(name, x, 100, "<acceleration><x>0</x><y>600</y></acceleration>");
		return "<object class=\"" + ofClass + "\" " + box.substr(8);
	};
	const Said game(ticks(10) + "<sums><pulls class=\"late\" method=\"euler\" /><pulls class=\"early\" method=\"symplectic\" /></sums>",
		falling("one", 100, "late") + falling("two", 200, "early") + falling("three", 300, "other"));
	played::Played play(game.path);
	play.frames(60);
	// Half of 600 for a second, and a half tick's gain less and more of it a tick.
	CHECK_THAT(play.get("three").position.y, WithinAbs(400, 0.1));
	CHECK_THAT(play.get("one").position.y, WithinAbs(370, 0.2));
	CHECK_THAT(play.get("two").position.y, WithinAbs(430, 0.1));
	for (const char* name : { "one", "two", "three" }) { CHECK_THAT(play.get(name).velocity.y, WithinAbs(600, 0.1)); }
}

TEST_CASE("what stands on a floor stands on it by every way", "[moving_in_time]")
{
	const std::string sums = GENERATE("<pulls method=\"euler\" />", "<pulls method=\"symplectic\" />", "<pulls method=\"exact\" />", "<speeds method=\"pixels\" />");
	INFO(sums);
	const Said game(ticks(60) + "<sums>" + sums + "</sums>",
		played::box("crate", 100, 100, "<acceleration><x>0</x><y>600</y></acceleration><collisions><collision object=\"belt\"><land /><ride /></collision></collisions>")
		+ "<object name=\"belt\"><sprite><rectangle><width>600</width><height>10</height></rectangle></sprite>"
		"<position><x>50</x><y>110</y></position><surface><flow><x>60</x><y>0</y></flow></surface><collisions /></object>");
	played::Played play(game.path);
	play.frames(120);
	CHECK_THAT(play.get("crate").position.y, WithinAbs(100, 1.1));
	CHECK(play.get("crate").position.x > 190.0f);
}

TEST_CASE("a game in ticks plays as many as the time that passed holds, however it comes", "[moving_in_time]")
{
	const Said game(ticks(20), played::box("ball", 100, 100, "<velocity><x>40</x></velocity>"));
	const auto [frames, seconds] = GENERATE(table<int, float>({ { 60, 1.0f / 60 }, { 144, 1.0f / 144 }, { 10, 0.1f }, { 30, 1.0f / 30 } }));
	played::Played play(game.path);
	for (int i = 0; i < frames; ++i)
	{
		play.engine.update(seconds);
		CHECK(std::fmod(play.get("ball").position.x, 2.0f) == 0.0f);
	}
	CHECK_THAT(play.get("ball").position.x, WithinAbs(140, 2.1));
}

TEST_CASE("by frames a slow machine slows the game, by ticks it does not", "[moving_in_time]")
{
	const auto after = [](const std::string& method, int frames, float seconds)
	{
		const Said game("<time method=\"" + method + "\"><rate>60</rate></time>", played::box("ball", 100, 100, "<velocity><x>60</x></velocity>"));
		played::Played play(game.path);
		for (int i = 0; i < frames; ++i) { play.engine.update(seconds); }
		return play.get("ball").position.x;
	};
	CHECK_THAT(after("frames", 20, 0.05f), WithinAbs(120, 0.01));
	CHECK_THAT(after("ticks", 20, 0.05f), WithinAbs(160, 1.01));
	// A fast screen does not hurry either.
	CHECK_THAT(after("frames", 120, 1.0f / 120), WithinAbs(160, 1.01));
}

TEST_CASE("the rate may be a number's name, and change as the game goes", "[moving_in_time]")
{
	const Said game("<time method=\"ticks\"><rate>clock.rate</rate></time>",
		"<object name=\"clock\"><variables><variable name=\"rate\">10</variable></variables></object>"
		+ played::box("ball", 100, 100, "<velocity><x>60</x></velocity>"), "<set variable=\"clock.rate\">60</set>");
	played::Played play(game.path);
	play.frames(1);
	CHECK(play.get("ball").position.x == 100.0f);
	play.frames(5);
	CHECK_THAT(play.get("ball").position.x, WithinAbs(106, 0.01));
	play.tap(KeyCode::Space);
	play.frames(3);
	CHECK_THAT(play.get("ball").position.x, WithinAbs(109, 1.01));
}

TEST_CASE("drawn between ticks it is on its way, and only as it is drawn", "[moving_in_time]")
{
	const bool between = GENERATE(true, false);
	const Said file(ticks(10, between ? "<between />" : ""), played::box("ball", 100, 100, "<velocity><x>60</x></velocity>"));
	Game game(file.path);
	float drawnAt = 0.0f;
	Engine engine(game, std::make_unique<NotingWindow>(drawnAt));
	float before = 100.0f;
	int still = 0;
	for (int frame = 0; frame < 60; ++frame)
	{
		engine.update(kSixtieth);
		const float at = game.object("ball").position.x;
		engine.render();
		CHECK(game.object("ball").position.x == at);
		CHECK(std::fmod(std::round(at) - 100.0f, 6.0f) == 0.0f);
		if (between && frame > 12) { CHECK_THAT(drawnAt - before, WithinAbs(1, 0.05)); }
		if (drawnAt == before) { ++still; }
		before = drawnAt;
	}
	CHECK((still > 40) != between);
}

TEST_CASE("by pixels a step goes whole ones, and less than one is one now and then", "[moving_in_time][sums]")
{
	const auto [speed, distance] = GENERATE(table<int, float>({ { 120, 120.0f }, { 100, 120.0f }, { 80, 60.0f }, { 150, 180.0f }, { 30, 30.0f }, { 20, 20.0f }, { -150, -180.0f } }));
	INFO(speed);
	const Said game(ticks(60) + "<sums><speeds method=\"pixels\" /></sums>", played::box("ball", 300, 100, "<velocity><x>" + std::to_string(speed) + "</x></velocity>"));
	played::Played play(game.path);
	for (int frame = 0; frame < 60; ++frame)
	{
		play.frames(1);
		const float at = play.get("ball").position.x;
		CHECK(std::abs(at - std::round(at)) < 0.001f);
	}
	CHECK_THAT(play.get("ball").position.x, WithinAbs(300.0 + static_cast<double>(distance), 0.01));
}

TEST_CASE("what makes no sense in <time>, <pulls> and <speeds> stops the load", "[moving_in_time][load]")
{
	const auto [said, why] = GENERATE(table<std::string, std::string>({
		{ "<time method=\"passed\"><rate>30</rate></time>", "passed has no <rate>" },
		{ "<time method=\"passed\"><between /></time>", "no <between />" },
		{ "<time method=\"ticks\"><rate>3</rate></time>", "4" },
		{ "<time method=\"ticks\"><rate>2000</rate></time>", "1000" },
		{ "<time method=\"ticks\"><rate>nobody.rate</rate></time>", "nobody.rate" },
		{ "<sums><speeds method=\"pixels\" /></sums>", "<time method=\"ticks\">" },
		{ "<sums><pulls method=\"euler\" /><pulls method=\"exact\" /></sums>", "two <pulls>" },
		{ "<sums><pulls class=\"nobody\" method=\"euler\" /></sums>", "nobody" } }));
	INFO(said);
	const Said game(said, played::box("ball", 100, 100));
	CHECK_THROWS_WITH(Game(game.path), ContainsSubstring(why));
}
