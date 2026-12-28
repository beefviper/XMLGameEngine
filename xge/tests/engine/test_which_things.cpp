// test_which_things.cpp
// XML Game Engine
// author: beefviper
// date: Dec 28, 2026
//
// Catch2 tests for asking which things: by how far, by touching, by sight,
// the nearest few, several at once, and what a command does to those found.

#include "played.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <map>
#include <string>
#include <vector>

using namespace xge;
using Catch::Matchers::ContainsSubstring;
using Catch::Matchers::WithinAbs;
using played::Played;

namespace
{
	std::string thing(const std::string& name, const std::string& objClass, float x, float y, const std::string& rest = "")
	{
		return "<object name=\"" + name + "\" class=\"" + objClass + "\"><sprite><rectangle><width>10</width><height>10</height></rectangle></sprite>"
			"<position><x>" + std::to_string(x) + "</x><y>" + std::to_string(y) + "</y></position><collisions />" + rest + "</object>";
	}

	std::string enemy(const std::string& name, float x, float y)
	{
		return thing(name, "enemy", x, y, "<actions><action name=\"flee\"><inc who=\"self\" variable=\"fled\" /></action></actions>"
			"<variables><variable name=\"health\">100</variable><variable name=\"fled\">0</variable></variables>");
	}

	// A bomb at the corner, three enemies along a line to its right 50, 60
	// and 200 off, the second behind a wall, and one 40 below.
	const std::string field = enemy("near", 50, 0) + enemy("hid", 60, 60) + enemy("far", 200, 0) + enemy("under", 0, 40)
		+ thing("wall", "wall", 30, 30);

	// The bomb runs `commands` when space is pressed.
	std::string bomb(const std::string& commands, const std::string& timer = "")
	{
		return played::box("bomb", 0, 0, "<velocity><x>0</x><y>0</y></velocity><actions><action name=\"go\">" + commands + "</action></actions>"
			"<variables><variable name=\"power\">10</variable><variable name=\"n\">0</variable></variables>"
			+ (timer.empty() ? "" : "<timers><timer><every>0.01</every>" + timer + "</timer></timers>"));
	}
	const std::string press = "<trigger object=\"bomb\" action=\"go\" />";

	std::map<std::string, float> healthAfter(const std::string& commands)
	{
		INFO(commands);
		const played::Scratch file(bomb(commands) + field, press);
		Played play(file.path);
		play.tap(KeyCode::Space);
		play.frames(1);
		std::map<std::string, float> left;
		for (const char* name : { "near", "hid", "far", "under" }) { left[name] = play.get(name).variable.at("health"); }
		return left;
	}
	using Left = std::map<std::string, float>;

	const std::string hurt = "<dec who=\"other\" variable=\"health\">10</dec>";
	const std::string inSight = "<seen><past class=\"wall\" /></seen>";

	std::string within(int pixels) { return "<distance><below>" + std::to_string(pixels) + "</below></distance>"; }
}

TEST_CASE("a condition in an action finds things, and its commands name each as other", "[which]")
{
	// Every enemy within a reach.
	CHECK(healthAfter("<condition class=\"enemy\">" + within(90) + hurt + "</condition>") == Left{ { "near", 90.0f }, { "hid", 90.0f }, { "far", 100.0f }, { "under", 90.0f } });
	// And not the one behind a wall.
	CHECK(healthAfter("<condition class=\"enemy\">" + within(90) + inSight + hurt + "</condition>") == Left{ { "near", 90.0f }, { "hid", 100.0f }, { "far", 100.0f }, { "under", 90.0f } });
	CHECK(healthAfter("<condition class=\"enemy\">" + within(90) + "<sees who=\"self\"><past class=\"wall\" /></sees>" + hurt + "</condition>") == Left{ { "near", 90.0f }, { "hid", 100.0f }, { "far", 100.0f }, { "under", 90.0f } });
	// The nearest, the nearest two, and the nearest of what the rest leave.
	CHECK(healthAfter("<condition class=\"enemy\"><nearest />" + hurt + "</condition>") == Left{ { "near", 100.0f }, { "hid", 100.0f }, { "far", 100.0f }, { "under", 90.0f } });
	CHECK(healthAfter("<condition class=\"enemy\"><nearest>2</nearest>" + hurt + "</condition>") == Left{ { "near", 90.0f }, { "hid", 100.0f }, { "far", 100.0f }, { "under", 90.0f } });
	CHECK(healthAfter("<condition class=\"enemy\"><distance><above>45</above></distance><nearest />" + hurt + "</condition>") == Left{ { "near", 90.0f }, { "hid", 100.0f }, { "far", 100.0f }, { "under", 100.0f } });
	// By a number of their own, and by one measured from something else.
	CHECK(healthAfter("<condition class=\"enemy\"><distance object=\"far\"><below>160</below></distance>" + hurt + "</condition>") == Left{ { "near", 90.0f }, { "hid", 90.0f }, { "far", 100.0f }, { "under", 100.0f } });
}

TEST_CASE("what names none of the things found runs once, and only when there are any", "[which]")
{
	const auto runs = [](int reach)
	{
		const played::Scratch file(bomb("<condition class=\"enemy\">" + within(reach) + hurt + "<inc who=\"self\" variable=\"n\" /></condition>") + field, press);
		Played play(file.path);
		play.tap(KeyCode::Space);
		return play.get("bomb").variable.at("n");
	};
	CHECK(runs(90) == 1.0f);
	CHECK(runs(20) == 0.0f);
}

TEST_CASE("a condition in one that finds things keeps those it holds for", "[which]")
{
	CHECK(healthAfter("<condition class=\"enemy\">" + within(90) + "<condition who=\"other\" variable=\"x\"><above>20</above>" + hurt + "</condition></condition>")
		== Left{ { "near", 90.0f }, { "hid", 90.0f }, { "far", 100.0f }, { "under", 100.0f } });
}

TEST_CASE("in a state's condition what is found is self", "[which]")
{
	const played::Scratch file(bomb("") + field, "<fullscreen />",
		"<conditions><condition class=\"enemy\" on=\"start\"><distance object=\"bomb\"><below>90</below></distance><seen object=\"bomb\"><past class=\"wall\" /></seen>"
		"<dec who=\"self\" variable=\"health\">10</dec></condition></conditions>");
	Played play(file.path);
	play.frames(3);
	CHECK(play.get("near").variable.at("health") == 90.0f);
	CHECK(play.get("under").variable.at("health") == 90.0f);
	CHECK(play.get("hid").variable.at("health") == 100.0f);
	CHECK(play.get("far").variable.at("health") == 100.0f);
}

TEST_CASE("<count> and <trigger class> take any place", "[which]")
{
	const played::Scratch file(bomb("<count who=\"self\" class=\"enemy\" into=\"n\">" + within(90) + "</count>"
		"<trigger class=\"enemy\" action=\"flee\">" + within(90) + inSight + "</trigger>") + field, press);
	Played play(file.path);
	play.tap(KeyCode::Space);
	CHECK(play.get("bomb").variable.at("n") == 3.0f);
	CHECK(play.get("near").variable.at("fled") == 1.0f);
	CHECK(play.get("under").variable.at("fled") == 1.0f);
	CHECK(play.get("hid").variable.at("fled") == 0.0f);

	// None there is 0, not the count before.
	for (const char* name : { "near", "hid", "under" }) { play.get(name).position.x = 500.0f; }
	play.tap(KeyCode::Space);
	CHECK(play.get("bomb").variable.at("n") == 0.0f);

	// In a key, measured from what it names.
	const played::Scratch key(bomb("") + field, "<count class=\"enemy\" into=\"bomb.n\"><distance object=\"far\"><below>160</below></distance></count>");
	Played keyed(key.path);
	keyed.tap(KeyCode::Space);
	CHECK(keyed.get("bomb").variable.at("n") == 2.0f);
}

TEST_CASE("<chase> and <aim> go for the nearest of those found", "[which]")
{
	const auto heading = [](const std::string& timer)
	{
		const played::Scratch file(bomb("", timer) + field, "<fullscreen />");
		Played play(file.path);
		play.frames(3);
		return play.get("bomb").velocity;
	};
	const Vector2f nearest = heading("<chase class=\"enemy\">60</chase>");
	CHECK_THAT(nearest.y, WithinAbs(60.0, 0.01));
	// The nearest past 45 is to the right.
	const Vector2f further = heading("<chase class=\"enemy\"><distance><above>45</above></distance>60</chase>");
	CHECK(further.x > 59.0f);
	// Nothing that far: it goes on as it was.
	const Vector2f none = heading("<chase class=\"enemy\"><distance><above>900</above></distance>60</chase>");
	CHECK(none.x == 0.0f);
	CHECK(none.y == 0.0f);
}

TEST_CASE("<count> and <distance> are numbers wherever a value goes", "[which]")
{
	const auto after = [](const std::string& value)
	{
		INFO(value);
		const played::Scratch file(bomb("<set who=\"self\" variable=\"n\">" + value + "</set>") + field, press);
		Played play(file.path);
		play.tap(KeyCode::Space);
		return play.get("bomb").variable.at("n");
	};
	CHECK(after("<count class=\"enemy\" />") == 4.0f);
	CHECK(after("<count class=\"enemy\">" + within(90) + inSight + "</count>") == 2.0f);
	CHECK(after("<distance object=\"far\" />") == 200.0f);
	CHECK(after("<distance class=\"enemy\" />") == 40.0f);
	CHECK(after("<distance class=\"enemy\"><distance><above>45</above></distance></distance>") == 50.0f);
	CHECK(after("<distance object=\"under\"><nearest object=\"wall\" /></distance>") > 31.0f);
	CHECK(after("<subtract><value>100</value><value><distance object=\"near\" /></value></subtract>") == 50.0f);

	// A hurt that is less further off.
	CHECK(healthAfter("<condition class=\"enemy\">" + within(55) + "<dec who=\"other\" variable=\"health\"><distance who=\"other\" /></dec></condition>")
		== Left{ { "near", 50.0f }, { "hid", 100.0f }, { "far", 100.0f }, { "under", 60.0f } });

	// One worked out every frame, and one compared with.
	const played::Scratch live(played::box("bomb", 0, 0, "<variables><variable name=\"left\" update=\"live\"><count class=\"enemy\" /></variable><variable name=\"n\">0</variable></variables>") + field,
		"<fullscreen />", "<conditions><condition object=\"bomb\" variable=\"left\"><below><count class=\"enemy\">"
		"<distance object=\"bomb\"><below>1000</below></distance></count></below><inc variable=\"bomb.n\" /></condition></conditions>");
	Played play(live.path);
	play.frames(2);
	CHECK(play.get("bomb").variable.at("left") == 4.0f);
	play.get("far").isVisible = false;
	play.frames(2);
	CHECK(play.get("bomb").variable.at("left") == 3.0f);
	CHECK(play.get("bomb").variable.at("n") == 0.0f);
}

TEST_CASE("a copy asks from where it is", "[which]")
{
	const std::string mine = "<object name=\"mine\"><sprite><rectangle><width>10</width><height>10</height></rectangle></sprite><position><x>0</x><y>0</y></position>"
		"<timers><timer><after>0.1</after><condition class=\"enemy\"><distance><below>30</below></distance>" + hurt + "</condition></timer></timers></object>";
	const played::Scratch file(field, "<spawn object=\"mine\"><position><x>200</x><y>10</y></position></spawn>", "", mine);
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(12);
	CHECK(play.get("far").variable.at("health") == 90.0f);
	CHECK(play.get("near").variable.at("health") == 100.0f);
}

TEST_CASE("mistakes in which things stop the load, saying where", "[which][errors]")
{
	const auto errorOf = [](const std::string& commands) -> std::string
	{
		INFO(commands);
		const played::Scratch file(bomb(commands) + field, press);
		try { const Game game(file.path); }
		catch (const std::exception& error) { return error.what(); }
		return "";
	};
	CHECK_THAT(errorOf("<condition class=\"enmy\">" + within(9) + hurt + "</condition>"), ContainsSubstring("nothing of class \"enmy\""));
	CHECK_THAT(errorOf("<condition class=\"enemy\"><distance object=\"bom\"><below>9</below></distance>" + hurt + "</condition>"), ContainsSubstring("object=\"bom\" names no object or group"));
	CHECK_THAT(errorOf("<condition class=\"enemy\"><seen><past class=\"wal\" /></seen>" + hurt + "</condition>"), ContainsSubstring("<past class=\"wal\">: no object has that class"));
	CHECK_THAT(errorOf("<trigger class=\"enemy\" action=\"fly\">" + within(9) + "</trigger>"), ContainsSubstring("no object of that class has an action of that name"));
	CHECK_THAT(errorOf("<set who=\"self\" variable=\"n\"><count class=\"enmy\" /></set>"), ContainsSubstring("class=\"enmy\": no object has that class"));
	CHECK_THAT(errorOf("<condition class=\"enemy\">" + within(9) + "<dec who=\"other\" variable=\"heath\">1</dec></condition>"), ContainsSubstring("heath"));

	const auto keyErrorOf = [](const std::string& commands) -> std::string
	{
		const played::Scratch file(bomb("") + field, commands);
		try { const Game game(file.path); }
		catch (const std::exception& error) { return error.what(); }
		return "";
	};
	CHECK_THAT(keyErrorOf("<count class=\"enemy\" into=\"bomb.n\">" + within(9) + "</count>"), ContainsSubstring("nothing to measure from"));
}
