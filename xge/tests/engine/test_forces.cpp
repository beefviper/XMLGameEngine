// test_forces.cpp
// XML Game Engine
// author: beefviper
// date: Dec 28, 2026
//
// Catch2 tests for what moves a thing from outside it: ground with a <flow>,
// an <air>, a <water>, a <gravity> of its own and a <throw>.

#include "played.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <cmath>
#include <string>
#include <utility>

using namespace xge;
using Catch::Matchers::ContainsSubstring;
using Catch::Matchers::WithinAbs;
using played::Played;

namespace
{
	std::string box(const std::string& name, const std::string& objClass, float x, float y, float wide, float tall, const std::string& rest = "")
	{
		return "<object name=\"" + name + "\" class=\"" + objClass + "\"><sprite><rectangle><width>" + std::to_string(wide) + "</width><height>" + std::to_string(tall) + "</height></rectangle></sprite>"
			"<position><x>" + std::to_string(x) + "</x><y>" + std::to_string(y) + "</y></position>" + rest + "</object>";
	}

	const std::string rides = "<collisions><collision class=\"belt\"><ride /></collision></collisions>";
	const std::string on = "<collisions />";
	std::string belt(const std::string& name, float x, float y, float wide, float tall, const std::string& flow)
	{
		return box(name, "belt", x, y, wide, tall, "<surface><flow>" + flow + "</flow></surface>" + on);
	}

	std::string errorOf(const std::string& objects, const std::string& commands = "<pop />")
	{
		const played::Scratch file(objects, commands);
		try { Game game(file.path); }
		catch (const std::exception& error) { return error.what(); }
		return {};
	}
}

TEST_CASE("<flow>: ground carries what rides it at its speed, to its end", "[forces]")
{
	const played::Scratch file(belt("belt", 100, 100, 100, 40, "<x>60</x>") + box("crate", "crate", 110, 110, 20, 20, rides)
		+ box("bird", "bird", 110, 110, 20, 20), "<set variable=\"belt.flow.x\">-30</set>");
	Played play(file.path);
	play.frames(60);
	CHECK_THAT(play.get("crate").position.x, WithinAbs(170.0, 1.1));
	CHECK(play.get("bird").position.x == 110.0f);
	CHECK(play.get("crate").velocity.x == 0.0f);

	// Turned round, and back as it was by a reset.
	play.tap(KeyCode::Space);
	const float then = play.get("crate").position.x;
	play.frames(30);
	CHECK_THAT(play.get("crate").position.x, WithinAbs(then - 15.0f, 1.1));
	play.game.resetObject("belt");
	play.frames(300);
	CHECK_THAT(play.get("crate").position.x, WithinAbs(200.0, 1.1));
}

TEST_CASE("<flow>: a thing left still on a belt that starts later is taken along", "[forces]")
{
	const played::Scratch file(belt("belt", 100, 100, 200, 40, "") + box("crate", "crate", 110, 110, 20, 20, rides), "<set variable=\"belt.flow.x\">60</set>");
	Played play(file.path);
	play.frames(30);
	CHECK(play.get("crate").position.x == 110.0f);
	play.tap(KeyCode::Space);
	play.frames(60);
	CHECK_THAT(play.get("crate").position.x, WithinAbs(170.0, 2.1));
}

TEST_CASE("<flow>: of two belts the one nearest its middle carries it", "[forces]")
{
	for (const bool turned : { false, true })
	{
		const std::string first = belt("across", 100, 100, 100, 40, "<x>60</x>");
		const std::string second = belt("down", 200, 100, 40, 200, "<y>60</y>");
		const played::Scratch file((turned ? second + first : first + second) + box("crate", "crate", 160, 110, 20, 20, rides), "<pop />");
		Played play(file.path);
		play.frames(90);
		const Object& crate = play.get("crate");
		CHECK_THAT(crate.position.x, WithinAbs(190.0, 1.1));
		CHECK_THAT(crate.position.y, WithinAbs(170.0, 1.1));
	}
}

TEST_CASE("<air>: what has a mass is brought to the wind's speed, the heavier the slower", "[forces]")
{
	const std::string wind = "<air><flow><x>100</x></flow><drag>0.5</drag></air>";
	const played::Scratch file(box("wind", "wind", 0, 0, 640, 300, wind)
		+ box("leaf", "leaf", 10, 10, 10, 10, "<mass>1</mass>") + box("book", "leaf", 10, 40, 10, 10, "<mass>2</mass>")
		+ box("wall", "leaf", 10, 70, 10, 10) + box("half", "leaf", 10, 295, 10, 10, "<mass>1</mass>") + box("out", "leaf", 10, 320, 10, 10, "<mass>1</mass>"), "<pop />");
	Played play(file.path);
	play.frames(30);
	CHECK_THAT(play.get("leaf").velocity.x, WithinAbs(50.0, 0.1));
	CHECK_THAT(play.get("book").velocity.x, WithinAbs(29.3, 0.1));
	CHECK_THAT(play.get("half").velocity.x, WithinAbs(29.3, 0.1));
	CHECK(play.get("wall").velocity.x == 0.0f);
	CHECK(play.get("out").velocity.x == 0.0f);
	play.frames(200);
	CHECK_THAT(play.get("leaf").velocity.x, WithinAbs(100.0, 1.1));
}

TEST_CASE("<water>: a cork rests at the top by its density, a stone goes down slowly", "[forces]")
{
	const std::string falls = "<acceleration><x>0</x><y>300</y></acceleration>";
	const played::Scratch file(box("pond", "pond", 0, 200, 640, 1000, "<water />")
		+ box("cork", "thing", 10, 300, 20, 20, falls + "<mass>1</mass><density>0.25</density>")
		+ box("stone", "thing", 100, 210, 20, 20, falls + "<mass>5</mass><density>2.5</density>")
		+ box("lead", "thing", 200, 210, 20, 20, falls + "<mass>5</mass>"), "<pop />");
	Played play(file.path);
	play.frames(60);
	const float stone = play.get("stone").position.y;
	CHECK(stone > 240.0f);
	CHECK(play.get("lead").position.y > stone);
	play.frames(1200);
	CHECK_THAT(play.get("cork").position.y, WithinAbs(185.0, 0.6));  // a quarter of its 20 under
}

TEST_CASE("<water>: what only just touches it falls as if it did not", "[forces]")
{
	std::string things = box("pond", "pond", 0, 200, 640, 200, "<water />");
	for (int i = 0; i < 20; ++i)
	{
		things += box("drop" + std::to_string(i), "drop", 25.0f * static_cast<float>(i), 180, 20, 20, "<acceleration><x>0</x><y>300</y></acceleration><mass>1</mass><density>0.5</density>");
	}
	for (const float seconds : { 0.003f, 1.0f / 60.0f })
	{
		const played::Scratch file(things, "<pop />");
		Played play(file.path);
		for (int frame = 0; frame < 20; ++frame)
		{
			for (int i = 0; i < 20; ++i)
			{
				Object& drop = play.get("drop" + std::to_string(i));
				drop.velocity.y = 0.0f;
				drop.position.y = std::nextafter(180.0f, 200.0f) + static_cast<float>(i * frame) * 0.00002f;
			}
			play.game.updateObjects(seconds);
			for (int i = 0; i < 20; ++i)
			{
				const Object& drop = play.get("drop" + std::to_string(i));
				INFO(i << " in frame " << frame);
				CHECK_THAT(drop.velocity.y, WithinAbs(300.0 * static_cast<double>(seconds), 0.05));
				CHECK_THAT(drop.position.y, WithinAbs(180.0, 0.1));
			}
		}
	}
}

TEST_CASE("<gravity>: a zone has a pull of its own, whatever a thing weighs", "[forces]")
{
	const std::string falls = "<acceleration><x>0</x><y>300</y></acceleration>";
	const played::Scratch file(box("shaft", "shaft", 0, 0, 300, 480, "<gravity><y>-120</y></gravity>")
		+ box("light", "thing", 10, 300, 10, 10, falls + "<mass>1</mass>") + box("heavy", "thing", 40, 300, 10, 10, falls + "<mass>9</mass>")
		+ box("beside", "thing", 400, 0, 10, 10, falls + "<mass>1</mass>") + box("weightless", "thing", 70, 0, 10, 10, falls), "<pop />");
	Played play(file.path);
	play.frames(60);
	CHECK_THAT(play.get("light").velocity.y, WithinAbs(-120.0, 0.1));
	CHECK_THAT(play.get("heavy").position.y, WithinAbs(play.get("light").position.y, 0.001));
	CHECK_THAT(play.get("beside").velocity.y, WithinAbs(300.0, 0.1));
	CHECK_THAT(play.get("weightless").velocity.y, WithinAbs(300.0, 0.1));
}

TEST_CASE("<throw>: away from the one doing it, less the further off and the heavier", "[forces]")
{
	const auto thrown = [](const std::string& how)
	{
		return box("bomb", "bomb", 200, 200, 10, 10, "<actions><action name=\"burst\">" + how + "</action></actions>")
			+ box("right", "crate", 250, 200, 10, 10, "<mass>1</mass>") + box("up", "crate", 200, 150, 10, 10, "<mass>2</mass>")
			+ box("far", "crate", 320, 200, 10, 10, "<mass>1</mass>") + box("wall", "crate", 200, 250, 10, 10);
	};
	const std::string go = "<trigger object=\"bomb\" action=\"burst\" />";
	{
		const played::Scratch file(thrown("<throw object=\"right\">400</throw>"), go);
		Played play(file.path);
		play.tap(KeyCode::Space);
		CHECK_THAT(play.get("right").velocity.x, WithinAbs(400.0, 0.1));
		CHECK_THAT(play.get("right").velocity.y, WithinAbs(0.0, 0.1));
		CHECK(play.get("up").velocity.y == 0.0f);
	}
	{
		const played::Scratch file(thrown("<condition class=\"crate\"><distance><below>200</below></distance><throw who=\"other\">400<fade>100</fade></throw></condition>"), go);
		Played play(file.path);
		play.tap(KeyCode::Space);
		CHECK_THAT(play.get("right").velocity.x, WithinAbs(200.0, 0.1));
		CHECK_THAT(play.get("up").velocity.y, WithinAbs(-100.0, 0.1));
		CHECK(play.get("far").velocity.x == 0.0f);
		CHECK(play.get("wall").velocity.y == 0.0f);
	}
}

TEST_CASE("forces: what is said wrong stops the load", "[forces]")
{
	CHECK_THAT(errorOf(box("cork", "thing", 0, 0, 10, 10, "<density>0.3</density>")), ContainsSubstring("give it a <mass> too"));
	CHECK_THAT(errorOf(box("cork", "thing", 0, 0, 10, 10, "<mass>1</mass><density>0</density>")), ContainsSubstring("expected more than 0"));
	CHECK_THAT(errorOf(box("wind", "wind", 0, 0, 10, 10, "<air><drag>0</drag></air>")), ContainsSubstring("more than 0"));
	const std::string bomb = box("bomb", "bomb", 0, 0, 10, 10, "<actions><action name=\"burst\"><throw>5</throw></action></actions>");
	CHECK_THAT(errorOf(bomb), ContainsSubstring("what is thrown"));
}

TEST_CASE("<ride> with a share: only so much on it rides, and unless= asks the same", "[forces][ride]")
{
	const auto after = [](float at, const std::string& ride)
	{
		const std::string rules = "<collisions><collision class=\"water\" unless=\"log\"><set variable=\"duck.drowned\">1</set></collision><collision class=\"log\">" + ride + "</collision></collisions>"
			"<variables><variable name=\"drowned\">0</variable></variables>";
		const played::Scratch file(box("river", "water", 0, 100, 640, 40, on) + box("log", "log", 100, 100, 100, 40, "<velocity><x>60</x></velocity>" + on)
			+ box("duck", "duck", at, 105, 30, 30, "<velocity><x>0</x><y>1</y></velocity>" + rules), "<pop />");
		Played play(file.path);
		play.frames(2);
		return std::pair{ play.get("duck").position.x > at, play.get("duck").variable.at("drowned") == 1.0f };
	};
	CHECK(after(75, "<ride />") == std::pair{ true, false });          // 5 of its 30 on it
	CHECK(after(75, "<ride>0.33</ride>") == std::pair{ false, true });
	CHECK(after(85, "<ride>0.33</ride>") == std::pair{ true, false }); // half
	CHECK_THAT(errorOf(box("log", "log", 0, 0, 10, 10, on) + box("duck", "duck", 0, 50, 10, 10, "<collisions><collision class=\"log\"><ride>2</ride></collision></collisions>")), ContainsSubstring("0 up to 1"));
}
