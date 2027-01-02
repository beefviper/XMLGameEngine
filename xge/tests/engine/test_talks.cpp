// test_talks.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027
//
// Catch2 tests for <talks>: the mouse in one, a talk that leads to another or
// round to itself, one whose state is left, and what a game file cannot say of
// one. How a game goes with them is in xge/tests/written/tests/tollgate.xml.

#include "played.h"
#include "game/talks.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <optional>
#include <string>

using namespace xge;
using namespace played;
using Catch::Matchers::ContainsSubstring;

namespace
{
	const std::string kTold = "<object name=\"told\"><variables><variable name=\"much\">0</variable></variables></object>";
	const std::string kKeeper = "<object name=\"keeper\"><sprite><rectangle><width>10</width><height>10</height></rectangle></sprite>"
		"<position><x>1</x><y>1</y></position><called><word>keeper</word><content>The keeper</content></called></object>";
	const std::string kBox = "<object name=\"words\"><sprite><text><page><width>300</width></page><size>20</size></text></sprite><position><x>10</x><y>300</y></position></object>";
	// Two rows, a hundred by twenty, at 100 across and 100 and 130 down.
	const std::string kReplies = "<group name=\"replies\"><position><x>100</x></position><menu />"
		"<member><sprite><rectangle><width>100</width><height>20</height></rectangle></sprite><position><y>100</y></position></member>"
		"<member><sprite><rectangle><width>100</width><height>20</height></rectangle></sprite><position><y>130</y></position></member></group>";
	const std::string kAll = kTold + kKeeper + kBox + kReplies;

	std::string talk(const std::string& name, const std::string& held) { return "<talk name=\"" + name + "\">" + held + "</talk>"; }
	std::string talks(const std::string& held) { return "<talks in=\"words\" answers=\"replies\">" + held + "</talks>"; }
	std::string answer(const std::string& words, const std::string& then = "") { return "<answer><content>" + words + "</content>" + then + "</answer>"; }
	const std::string kMore = "<inc variable=\"told.much\" />";

	struct Talked
	{
		Scratch file;
		Played played;
		explicit Talked(const std::string& held, const std::string& first = "<talk name=\"one\" />") : file(kAll, first, talks(held)), played(file.path) { played.frames(1); }

		void press(KeyCode key = KeyCode::Space)
		{
			played.tap(key);
			played.frames(1);
		}
		float number(const std::string& variable) { return played.game.numberNow(variable).value(); }
		const std::string& speaker() { return played.game.talks().speaker(); }
	};
}

TEST_CASE("a click reads on, and chooses an answer", "[talks]")
{
	Talked game(talk("one", "<say who=\"keeper\">Well?</say><answers>" + answer("Yes") + answer("No", kMore) + "</answers><say>So be it.</say>"));
	CHECK(game.speaker().empty());
	game.press();
	CHECK(game.speaker() == "The keeper");
	CHECK(game.number("words.talking") == 1.0f);
	game.played.frames(2);

	game.played.game.pointerOnScreen = { 150.0f / 800.0f, 140.0f / 600.0f };
	game.played.frames(1);
	game.press(KeyCode::MouseLeft);
	CHECK(game.number("told.much") == 1.0f);
	CHECK(game.speaker().empty());
	CHECK(game.number("words.talking") == 1.0f);

	game.press(KeyCode::MouseLeft);
	CHECK(game.number("words.talking") == 0.0f);
}

TEST_CASE("answers of which none can be given are passed over", "[talks]")
{
	const std::string never = "<condition object=\"told\" variable=\"much\"><above>5</above>" + answer("Yes") + "</condition>";
	Talked game(talk("one", "<answers>" + never + "</answers>" + kMore + "<say>So be it.</say>"));
	game.press();
	CHECK(game.number("told.much") == 1.0f);
	CHECK(game.number("words.talking") == 1.0f);
}

TEST_CASE("a talk may lead to another, and one that only leads to itself ends", "[talks]")
{
	Talked leading(talk("one", kMore + "<talk name=\"two\" />" + kMore) + talk("two", "<say who=\"keeper\">Two.</say>"));
	leading.press();
	CHECK(leading.number("told.much") == 1.0f);
	CHECK(leading.speaker() == "The keeper");

	Talked round(talk("one", "<talk name=\"one\" />"));
	round.press();
	CHECK(round.number("words.talking") == 0.0f);
}

TEST_CASE("a new game begins with nobody talking", "[talks]")
{
	Talked game(talk("one", "<say who=\"keeper\">Well?</say><reset /><say>Never said.</say>"));
	game.press();
	game.press();
	game.played.frames(2);
	CHECK(game.speaker().empty());
	CHECK(game.number("words.talking") == 0.0f);
}

TEST_CASE("mistakes in a talk are named as the game loads", "[talks]")
{
	const auto refusesIn = [](const std::string& objects, const std::string& held, const std::string& first, const std::string& message)
	{
		const Scratch file(objects, first, held);
		CHECK_THROWS_WITH(Game(file.path), ContainsSubstring(message));
	};
	const auto refuses = [&](const std::string& held, const std::string& message) { refusesIn(kAll, talks(held), "<talk name=\"one\" />", message); };

	refuses(talk("two", "<say>Hm.</say>"), "no state's <talks> has one of that name");
	refuses(talk("one", "<say>Hm.</say>") + talk("one", "<say>Hm.</say>"), "is there twice");
	refuses(talk("one", "<say>Hm.</say><again />"), "this is in no <answer>");
	refuses(talk("one", "<say who=\"keepr\">Hm.</say>"), "keepr");
	refuses(talk("one", "<say who=\"told\">Hm.</say>"), "has no name to be shown by");
	refuses(talk("one", "<answers>" + answer("A") + answer("B") + answer("C") + "</answers>"), "there can be 3 at once, and 'playing.replies' has room for 2");
	refuses(talk("one", "<answers><answer><content>A</content><say who=\"nobody\">Hm.</say></answer></answers>"), "nobody");
	const std::string one = talk("one", "<say>Hm.</say>");
	refusesIn(kAll, "<talks in=\"keeper\">" + one + "</talks>", kMore, "is no text with a <page>");
	refusesIn(kAll, "<talks in=\"wrods\">" + one + "</talks>", kMore, "wrods");
	refusesIn(kAll, "<talks in=\"words\" answers=\"keeper\">" + one + "</talks>", kMore, "answers=\"playing.keeper\" is no group");
	refusesIn(kAll, "<talks in=\"words\">" + talk("one", "<answers>" + answer("A") + "</answers>") + "</talks>", kMore, "names no answers=");
}
