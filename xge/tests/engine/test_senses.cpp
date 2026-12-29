// test_senses.cpp
// XML Game Engine
// author: beefviper
// date: Dec 28, 2026
//
// Catch2 tests for what a thing notices: its <sight> and the cone drawn of
// it, a <noise> and what <hears> it, and the place it remembers.

#include "played.h"
#include "window/picture.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <cstdint>
#include <string>

using namespace xge;
using Catch::Matchers::ContainsSubstring;
using Catch::Matchers::WithinAbs;
using played::Played;

namespace
{
	std::string thing(const std::string& name, const std::string& objClass, float x, float y, const std::string& rest = "")
	{
		return "<object name=\"" + name + "\" class=\"" + objClass + "\"><sprite><rectangle><width>10</width><height>10</height></rectangle></sprite>"
			"<position><x>" + std::to_string(x) + "</x><y>" + std::to_string(y) + "</y></position>" + rest + "</object>";
	}

	const std::string counts = "<variables><variable name=\"n\">0</variable></variables>";
	const std::string right90 = "<facing>right</facing><sight><angle>90</angle><reach>100</reach><past class=\"wall\" /></sight>";
	const std::string brick = thing("brick", "wall", 0, 0);

	// Whether a guard with that sight, its middle at 205, 205, sees a hero
	// whose middle is that far across and down from its own.
	bool seesAt(const std::string& eyes, float across, float down, const std::string& asks = "<seen object=\"guard\" />", const std::string& more = "")
	{
		INFO(eyes << " at " << across << ", " << down);
		const played::Scratch file(thing("guard", "guard", 200, 200, eyes) + thing("hero", "hero", 200 + across, 200 + down, counts) + brick + more, "<pop />",
			"<conditions><condition object=\"hero\">" + asks + "<set variable=\"hero.n\">1</set></condition></conditions>");
		Played play(file.path);
		play.frames(2);
		return play.get("hero").variable.at("n") == 1.0f;
	}

	std::string errorOf(const std::string& objects, const std::string& commands = "<pop />")
	{
		const played::Scratch file(objects, commands);
		try { Game game(file.path); }
		catch (const std::exception& error) { return error.what(); }
		return {};
	}
}

TEST_CASE("<sight>: seen only in the cone the watcher faces, within its reach and past no wall", "[senses]")
{
	CHECK(seesAt(right90, 60, 0));
	CHECK(seesAt(right90, 60, 50));          // just inside the half to that side
	CHECK_FALSE(seesAt(right90, 60, 70));    // and just out
	CHECK_FALSE(seesAt(right90, 60, -70));
	CHECK_FALSE(seesAt(right90, -60, 0));    // behind
	CHECK(seesAt(right90, 99, 0));
	CHECK_FALSE(seesAt(right90, 101, 0));    // past its reach
	CHECK_FALSE(seesAt(right90, 80, 0, "<seen object=\"guard\" />", thing("pane", "wall", 240, 200)));
	CHECK(seesAt(right90, 80, 0, "<seen object=\"guard\" />", thing("pane", "glass", 240, 200)));

	// The question's own <past> adds to it.
	CHECK_FALSE(seesAt(right90, 80, 0, "<seen object=\"guard\"><past class=\"glass\" /></seen>", thing("pane", "glass", 240, 200)));

	// Each part left out: all round, as far as the window, through anything.
	CHECK(seesAt("<sight><reach>100</reach></sight>", -60, 0));
	CHECK(seesAt("<facing>up</facing><sight><angle>10</angle></sight>", 0, -190));
	CHECK(seesAt("<sight><reach>100</reach></sight>", 80, 0, "<seen object=\"guard\" />", thing("pane", "wall", 240, 200)));

	// By its heading, where it has one: 0 is up.
	CHECK(seesAt("<heading>90</heading><sight><angle>60</angle></sight>", 60, 0));
	CHECK_FALSE(seesAt("<heading>90</heading><sight><angle>60</angle></sight>", 0, -60));

	// Asked the other way round, it is the one asking whose sight it is.
	CHECK_FALSE(seesAt(right90, -60, 0));
	CHECK(seesAt(right90, -60, 0, "<sees object=\"guard\" />"));

	// None at all: all round, as before there were any.
	CHECK(seesAt("", -190, 190));
}

TEST_CASE("<sight>: angle and reach are live numbers, and a reset puts them back", "[senses]")
{
	const played::Scratch file(thing("guard", "guard", 200, 200, right90) + thing("hero", "hero", 380, 200, counts) + brick,
		"<set variable=\"guard.reach\">200</set>",
		"<conditions><condition object=\"hero\"><seen object=\"guard\" /><inc variable=\"hero.n\" /></condition></conditions>");
	Played play(file.path);
	play.frames(3);
	CHECK(play.get("hero").variable.at("n") == 0.0f);
	play.tap(KeyCode::Space);
	play.frames(3);
	CHECK(play.get("hero").variable.at("n") > 0.0f);
	play.game.resetObject("guard");
	const float seen = play.get("hero").variable.at("n");
	play.frames(3);
	CHECK(play.get("hero").variable.at("n") == seen);
}

TEST_CASE("<sight>: its cone is drawn beneath it, as far as it sees and no further", "[senses][picture]")
{
	const std::string eyes = "<facing>right</facing><sight><angle>90</angle><reach>100</reach><past class=\"wall\" /><color>yellow</color></sight>";
	const played::Scratch file(thing("guard", "guard", 200, 200, eyes) + thing("pane", "wall", 260, 190, "") + brick, "<pop />");
	Played play(file.path);
	const auto litAt = [&](int x, int y)
	{
		const Bitmap picture = pictureNow(play.game);
		const std::uint8_t* pixel = picture.rgba.data() + (static_cast<std::size_t>(y) * static_cast<std::size_t>(picture.width) + static_cast<std::size_t>(x)) * 4;
		return pixel[0] > 40 && pixel[0] < 120 && pixel[2] < 20;
	};
	play.frames(1);
	CHECK(litAt(240, 205));
	CHECK(litAt(240, 235));
	CHECK_FALSE(litAt(240, 250));   // outside the cone
	CHECK_FALSE(litAt(180, 205));   // behind
	CHECK_FALSE(litAt(285, 196));   // behind the pane
	CHECK(litAt(280, 230));         // beside it
	CHECK_FALSE(litAt(312, 205));   // past its reach
	// It goes where the guard goes, and with it.
	play.get("guard").position = { 100.0f, 300.0f };
	play.get("guard").facing = Direction::Left;
	play.frames(1);
	CHECK(litAt(60, 305));
	CHECK_FALSE(litAt(240, 235));
	play.get("guard").isVisible = false;
	play.game.settle();
	play.frames(1);
	CHECK_FALSE(litAt(60, 305));
}

TEST_CASE("<sight>: what it says wrong stops the load", "[senses]")
{
	const auto wrong = [](const std::string& eyes) { return errorOf(thing("guard", "guard", 0, 0, eyes)); };
	CHECK_THAT(wrong("<sight><angle>70</angle></sight>"), ContainsSubstring("needs a <facing> or a <heading>"));
	CHECK_THAT(wrong("<facing>up</facing><sight><angle>400</angle></sight>"), ContainsSubstring("expected 0 up to 360"));
	CHECK_THAT(wrong("<sight><reach>-4</reach></sight>"), ContainsSubstring("expected 0 or more"));
	CHECK_THAT(wrong("<sight><past class=\"wal\" /></sight>"), ContainsSubstring("<past class=\"wal\""));
}

namespace
{
	// The maker's middle is at 205, 205; space makes the noise, and those
	// that hear it count it.
	std::string hearer(const std::string& name, float x, float y, const std::string& rule = "class=\"hero\"", const std::string& commands = "<inc who=\"self\" variable=\"n\" />")
	{
		return thing(name, "guard", x, y, "<hears " + rule + ">" + commands + "</hears>" + counts);
	}
	std::string maker(const std::string& noise) { return thing("hero", "hero", 200, 200, "<actions><action name=\"stamp\">" + noise + "</action></actions>" + counts); }
	const std::string stamp = "<trigger object=\"hero\" action=\"stamp\" />";
}

TEST_CASE("<noise>: heard once by what is near enough with nothing between, and not by its maker", "[senses]")
{
	const played::Scratch file(
		maker("<noise>120<past class=\"wall\" /></noise>") + hearer("near", 260, 200) + hearer("far", 340, 200) + hearer("hid", 120, 200)
		+ hearer("deaf", 200, 260, "class=\"guard\"") + hearer("any", 200, 140, "") + thing("pane", "wall", 160, 200), stamp);
	Played play(file.path);
	const auto heard = [&](const char* name) { return play.get(name).variable.at("n"); };
	play.frames(3);
	CHECK(heard("near") == 0.0f);
	play.tap(KeyCode::Space);
	play.frames(5);
	CHECK(heard("near") == 1.0f);
	CHECK(heard("far") == 0.0f);
	CHECK(heard("hid") == 0.0f);
	CHECK(heard("deaf") == 0.0f);
	CHECK(heard("any") == 1.0f);
	CHECK(heard("hero") == 0.0f);
	play.tap(KeyCode::Space);
	play.frames(5);
	CHECK(heard("near") == 2.0f);
}

TEST_CASE("<hears>: a look and checks narrow it, other is the maker, and it is no touch", "[senses]")
{
	const std::string only = "<condition variable=\"n\"><below>1</below></condition><inc who=\"self\" variable=\"n\" /><inc who=\"other\" variable=\"n\" />";
	// On top of the maker, it still has no <collisions> to touch it with.
	const played::Scratch file(maker("<noise>50</noise>") + hearer("once", 200, 200, "class=\"hero\"", only), stamp);
	Played play(file.path);
	play.frames(3);
	CHECK(play.get("hero").variable.at("n") == 0.0f);
	for (int i = 0; i < 3; ++i)
	{
		play.tap(KeyCode::Space);
		play.frames(2);
	}
	CHECK(play.get("once").variable.at("n") == 1.0f);
	CHECK(play.get("hero").variable.at("n") == 1.0f);

	CHECK_THAT(errorOf(maker("<noise>50</noise>") + hearer("a", 0, 0, "class=\"hero\"", "<bounce />"), stamp), ContainsSubstring("element 'bounce'"));
	CHECK_THAT(errorOf(maker("<noise>50</noise>") + hearer("a", 0, 0, "class=\"heroo\""), stamp), ContainsSubstring("<hears class=\"heroo\""));
	CHECK_THAT(errorOf(maker("<noise>50<past class=\"wal\" /></noise>"), stamp), ContainsSubstring("no object has that class"));
	CHECK_THAT(errorOf(maker("<noise>-5</noise>"), stamp), ContainsSubstring("expected 0 or more"));
}

TEST_CASE("<remember>: a chase goes for where it was, and the distance to there is asked", "[senses]")
{
	const std::string guard = thing("guard", "guard", 200, 200, "<velocity><x>0</x><y>0</y></velocity><actions>"
		"<action name=\"note\"><remember object=\"hero\" /></action><action name=\"drop\"><forget /></action></actions>"
		+ counts + "<timers><timer><every>0.01</every><chase><remembered />100</chase>"
		"<condition><distance><remembered /><below>2</below></distance><set who=\"self\" variable=\"n\">1</set></condition></timer></timers>");
	const played::Scratch file(guard + thing("hero", "hero", 300, 200), "<trigger object=\"guard\" action=\"note\" />");
	Played play(file.path);
	// Nothing in mind: nowhere to go.
	play.frames(30);
	CHECK(play.get("guard").position.x == 200.0f);
	CHECK(play.get("guard").variable.at("n") == 0.0f);

	play.tap(KeyCode::Space);
	play.get("hero").position = { 100.0f, 500.0f };
	play.frames(30);
	CHECK_THAT(play.get("guard").position.x, WithinAbs(250.0f, 3.0f));
	CHECK(play.get("guard").position.y == 200.0f);
	play.frames(60);
	CHECK_THAT(play.get("guard").position.x, WithinAbs(300.0f, 1.0f));
	CHECK(play.get("guard").variable.at("n") == 1.0f);
}

TEST_CASE("<remember who=\"other\">: of a noise, the place it was made", "[senses]")
{
	// The maker is gone as soon as it has made it.
	const played::Scratch file(maker("<noise>200</noise><die />")
		+ thing("guard", "guard", 300, 200, "<velocity><x>0</x><y>0</y></velocity><hears class=\"hero\"><remember who=\"other\" /></hears>" + counts
			+ "<timers><timer><every>0.01</every><chase><remembered />200</chase></timer></timers>"), stamp);
	Played play(file.path);
	play.tap(KeyCode::Space);
	play.frames(60);
	CHECK_THAT(play.get("guard").position.x, WithinAbs(200.0f, 1.0f));

	CHECK_THAT(errorOf(thing("a", "b", 0, 0, "<actions><action name=\"go\"><chase object=\"a\"><remembered />20</chase></action></actions>")), ContainsSubstring("one or the other"));
	CHECK_THAT(errorOf(thing("a", "b", 0, 0, "<actions><action name=\"go\"><remember object=\"c\" /></action></actions>")), ContainsSubstring("<remember> names 'c'"));
}
