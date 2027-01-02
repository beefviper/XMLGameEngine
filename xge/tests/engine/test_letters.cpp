// test_letters.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027
//
// Catch2 tests for lists of words, what a condition asks about a word, a word
// laid out as a row of letters and the looks they take, and what a game file
// cannot say of them. Whole games of it are in games/tests/letterlock.xml and
// thaw.xml.

#include "played.h"
#include "game/wordlist.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <string>
#include <vector>

using namespace xge;
using namespace played;
using Catch::Matchers::ContainsSubstring;

namespace
{
	std::string holder(const std::string& name, const std::string& word)
	{
		return "<object name=\"" + name + "\"><sprite><text><word /><size>16</size></text></sprite><position><x>0</x><y>0</y></position><words>" + (word.empty() ? "" : "<word>" + word + "</word>") + "</words></object>";
	}

	// Two rows of five letters.
	const std::string kRow = "<group name=\"row\"><columns>5</columns><rows>2</rows><padding><x>1</x><y>1</y></padding>"
		"<sprite name=\"plain\"><text><word /><size>16</size></text></sprite><sprite name=\"right\"><text><word /><size>16</size></text></sprite>"
		"<sprite name=\"elsewhere\"><text><word /><size>16</size></text></sprite><sprite name=\"nowhere\"><text><word /><size>16</size></text></sprite>"
		"<position><x>0</x><y>0</y></position><words /></group>";

	std::string spelled(const Game& game, const std::string& row)
	{
		std::string word;
		for (const Object& object : game.getCurrentObjects())
		{
			const Object::Word* const letter = game.parts().words.find(object.id);
			if (object.isVisible && letter && object.name.str().find("row.") != std::string::npos && object.name.str().ends_with("." + row)) { word += letter->word; }
		}
		return word;
	}

	// How the letters of a row did: r, e, n, or a dash for no mark.
	std::string marks(Game& game)
	{
		std::string all;
		for (int column = 1; column <= 5; ++column)
		{
			const std::string look = game.object("row." + std::to_string(column) + ".1").lookName().str();
			all += look == "plain" ? '-' : look.front();
		}
		return all;
	}
}

TEST_CASE("words compare without regard to capitals, and a list has each once", "[letters]")
{
	CHECK(isSameWord("Lamp", "LAMP"));
	CHECK_FALSE(isSameWord("LAMP", "LAMPS"));
	const SharedWords words = wordsOf({ "plum", "PEAR", "Plum" });
	CHECK(*words == std::vector<std::string>{ "PEAR", "PLUM" });
	CHECK(isAmong(words, "pear"));
	CHECK_FALSE(isAmong(words, "PEA"));
	CHECK_THROWS_WITH(wordsOf({ "it's" }), ContainsSubstring("it's"));
}

TEST_CASE("a word is spelled over a row, and the members past its end are out of play", "[letters]")
{
	const Scratch file(holder("you", "TEA") + kRow, "<spell object=\"you\" into=\"row\"><row>2</row></spell>");
	Played played(file.path);
	played.tap(KeyCode::Space);
	CHECK(spelled(played.game, "1").empty());
	CHECK(played.get("row.5.1").isVisible);
	CHECK(spelled(played.game, "2") == "TEA");
	CHECK_FALSE(played.get("row.4.2").isVisible);

	// A longer one brings them back, and what does not fit is left out.
	played.game.giveWord(played.get("you"), "TEAPOTS");
	played.tap(KeyCode::Space);
	CHECK(spelled(played.game, "2") == "TEAPO");
}

TEST_CASE("each letter is right, elsewhere or nowhere, a letter of the other counted once", "[letters]")
{
	struct Try { const char* tried; const char* hidden; const char* did; };
	const Scratch file(holder("you", "TEA") + holder("secret", "TEA") + kRow,
		"<spell object=\"you\" into=\"row\"><row>1</row></spell><match group=\"row\" with=\"secret\"><row>1</row><right sprite=\"right\" /><elsewhere sprite=\"elsewhere\" /><nowhere sprite=\"nowhere\" /></match>");
	Played played(file.path);
	for (const Try& each : { Try{ "EERIE", "LEVER", "erenn" }, Try{ "LEVER", "LEVER", "rrrrr" }, Try{ "ALLOW", "LOYAL", "eeeen" }, Try{ "SPEED", "ABIDE", "nnene" } })
	{
		INFO(each.tried << " for " << each.hidden);
		played.game.giveWord(played.get("you"), each.tried);
		played.game.giveWord(played.get("secret"), each.hidden);
		played.tap(KeyCode::Space);
		CHECK(marks(played.game) == each.did);
	}
}

TEST_CASE("how many letters match goes into a variable too", "[letters]")
{
	const Scratch file(holder("you", "STALE") + holder("secret", "LEAST") + box("tally", 0, 0, "<variables><variable name=\"right\">0</variable><variable name=\"shared\">0</variable></variables>"),
		"<match group=\"you\" with=\"secret\" into=\"tally.right\" /><match group=\"you\" with=\"secret\" into=\"tally.shared\"><anywhere /></match>");
	Played played(file.path);
	played.tap(KeyCode::Space);
	CHECK(played.get("tally").variable.at("right") == 1.0f);
	CHECK(played.get("tally").variable.at("shared") == 5.0f);
}

TEST_CASE("what a game file cannot say of lists and letters", "[letters]")
{
	const auto refused = [](const std::string& objects, const std::string& commands, const std::string& why)
	{
		INFO(objects << " " << commands);
		const auto load = [&] { const Scratch file(objects, commands.empty() ? "<fullscreen />" : commands); const Game game(file.path); };
		CHECK_THROWS_WITH(load(), ContainsSubstring(why));
	};
	refused(holder("you", "it's"), "", "it's");
	refused("<object name=\"you\"><sprite><text><word /><size>16</size></text></sprite><position><x>0</x><y>0</y></position><words list=\"fruit\" /></object>", "", "fruit");
	refused(holder("you", "TEA") + box("crate", 0, 0), "<spell object=\"you\" into=\"crate\" />", "to hold a letter");
	refused(box("crate", 0, 0) + kRow, "<spell object=\"crate\" into=\"row\" />", "to hold a word");
	refused(holder("you", "TEA") + kRow, "<match group=\"row\" with=\"you\" />", "changes nothing");
	refused(holder("you", "TEA") + kRow, "<match group=\"row\" with=\"you\"><right sprite=\"blue\" /></match>", "no look 'blue'");
	refused(kRow, "<type group=\"row\" />", "sprite=");
}
