// test_entry.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027
//
// Catch2 tests for a word a person types: what a window says was typed beside
// what its keys are, each way to enter a word, a recording of one typed, the
// names a game keeps, and what a game file cannot say of an <entry>. How a game
// goes with one is in xge/tests/written/tests/logbook.xml.

#include "played.h"
#include "game/asking.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <memory>
#include <sstream>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using namespace played;
using Catch::Matchers::ContainsSubstring;

namespace
{
	const std::string kTake = "<letters /><digits /><spaces />";

	std::string entryObject(const std::string& takes, const std::string& method = "", const std::string& more = "")
	{
		return "<object name=\"you\"><sprite><text><word /><size>16</size><font><pixel /></font></text></sprite><position><x>0</x><y>0</y></position>"
			"<entry" + method + "><most>5</most>" + takes + more + "</entry></object>";
	}
	const std::string kAsk = "<ask object=\"you\" />";

	class TypingWindow : public NullWindow
	{
	public:
		std::vector<KeyChange> pollEvents() override { return std::exchange(queued, {}); }
		std::vector<KeyChange> queued;
	};

	// A game whose space asks for a word, and a window to type it in.
	struct Typed
	{
		explicit Typed(const Scratch& file, std::unique_ptr<TypingWindow> shown = std::make_unique<TypingWindow>()) : game(file.path), window(*shown), engine(game, std::move(shown)) {}

		void reads(std::vector<KeyChange> changes)
		{
			window.queued = std::move(changes);
			engine.input();
		}
		void key(KeyCode code, char character = '\0')
		{
			std::vector<KeyChange> changes{ { code, true } };
			if (character != '\0') { changes.emplace_back(character); }
			changes.emplace_back(code, false);
			reads(std::move(changes));
		}
		const std::string& word() { return game.parts().words.find(game.object("you").id)->word; }

		Game game;
		TypingWindow& window;
		Engine engine;
	};
}

TEST_CASE("what a window types is its character, not its key, and the key that asked types nothing", "[entry]")
{
	const Scratch file(entryObject(kTake), kAsk);
	Typed played(file);
	played.key(KeyCode::Space, ' ');
	CHECK(played.game.asking().asked() == &played.game.object("you"));
	CHECK(played.word().empty());

	// Q on a French keyboard is where A is here.
	played.key(KeyCode::A, 'q');
	played.key(KeyCode::Num2, '2');
	played.key(KeyCode::Num2, '@');
	played.key(KeyCode::Space, ' ');
	played.key(KeyCode::Q, 'A');
	CHECK(played.word() == "q2 A");

	// Held, the window says it again and again.
	played.reads({ { KeyCode::B, true }, KeyChange{ 'b' }, KeyChange{ 'b' } });
	CHECK(played.word() == "q2 Ab");
	played.key(KeyCode::Enter);
	CHECK(played.game.asking().asked() == nullptr);
	CHECK(played.word() == "q2 Ab");
}

TEST_CASE("the mouse opens the engine's own keyboard and picks its keys", "[entry]")
{
	const Scratch file(entryObject("<capitals />", "", "<keyboard><position><x>100</x><y>100</y></position></keyboard>"), kAsk);
	Typed played(file);
	played.key(KeyCode::Space, ' ');
	CHECK_FALSE(played.game.asking().kept().keyboard);

	const auto click = [&](float x, float y)
	{
		const WindowDesc& window = played.game.getWindowDesc();
		played.game.pointerOnScreen = { x / window.width, y / window.height };
		played.key(KeyCode::MouseLeft);
	};
	click(5.0f, 5.0f);
	CHECK(played.game.asking().kept().keyboard);
	// Cells are 40 by 28: OK, two square letters of 16, and half of one more.
	click(141.0f, 101.0f);
	click(101.0f, 129.0f);
	CHECK(played.word() == "BK");
	click(5.0f, 5.0f);
	CHECK(played.word() == "BK");
	// Back, and OK, after Z.
	click(100.0f + 40.0f * 6.5f, 170.0f);
	CHECK(played.word() == "B");
	click(100.0f + 40.0f * 7.5f, 170.0f);
	CHECK(played.game.asking().asked() == nullptr);
}

TEST_CASE("a space that picks a key of the engine's own keyboard is not typed as well", "[entry]")
{
	const Scratch file(entryObject(kTake, " method=\"panel\""), kAsk);
	Typed played(file);
	played.key(KeyCode::Space, ' ');
	played.key(KeyCode::Right);
	played.key(KeyCode::Space, ' ');
	CHECK(played.word() == "2");
	played.key(KeyCode::B, 'b');
	played.key(KeyCode::Space, ' ');
	CHECK(played.word() == "2b ");
}

TEST_CASE("a keyboard given no style fits the window, however large its text", "[entry]")
{
	std::string large = entryObject("<capitals />", " method=\"panel\"");
	large.replace(large.find("<size>16"), 8, "<size>56");
	const Scratch file(large, kAsk);
	Game game(file.path);
	const Object::Entry& entry = *game.parts().entries.find(game.object("you").id);
	CHECK(entry.keys.size % 8 == 0);
	CHECK(static_cast<float>(entry.keys.size) * 25.0f <= game.getWindowDesc().width);
}

TEST_CASE("every word can be entered another way than its own", "[entry]")
{
	const Scratch file(entryObject("<digits />"), kAsk);
	const auto after = [&](EntryWay way, const std::vector<KeyCode>& keys)
	{
		giveEntryWay(way);
		Typed played(file);
		played.key(KeyCode::Space);
		for (const KeyCode key : keys) { played.key(key); }
		const std::string word = played.word();
		giveEntryWay(std::nullopt);
		return word;
	};
	CHECK(after(EntryWay::Turned, { KeyCode::Up, KeyCode::Right, KeyCode::Down }) == "19000");
	CHECK(after(EntryWay::Panel, { KeyCode::Right, KeyCode::Enter, KeyCode::Enter }) == "22");
	CHECK(after(EntryWay::Typed, { KeyCode::Up }).empty());
}

TEST_CASE("a word typed is recorded as the keys that type it, and plays back the same", "[entry][demo]")
{
	const Scratch file(entryObject(kTake), kAsk);
	WrittenDemo recording;
	{
		Typed played(file);
		played.engine.record();
		played.key(KeyCode::Space, ' ');
		played.engine.update(0.1f);
		played.key(KeyCode::A, 'q');
		played.key(KeyCode::Q, 'A');
		played.engine.update(0.1f);
		played.key(KeyCode::Enter);
		played.engine.update(0.1f);
		recording = played.engine.recorded();
	}
	Typed played(file);
	played.engine.replay(recording);
	for (int i = 0; i < 30; ++i) { played.engine.update(1.0f / 60.0f); }
	CHECK(played.word() == "qA");
	CHECK(played.game.asking().asked() == nullptr);
}

TEST_CASE("a word a game keeps is kept with its numbers", "[entry]")
{
	const Scratch file(entryObject(kTake), kAsk);
	std::ostringstream kept;
	{
		Typed played(file);
		played.game.object("you").kept = true;
		played.key(KeyCode::Space);
		played.key(KeyCode::A, 'A');
		played.key(KeyCode::Num7, '7');
		played.game.saveKept(kept);
	}
	Typed later(file);
	later.game.object("you").kept = true;
	std::istringstream in(kept.str());
	later.game.loadKept(in);
	CHECK(later.word() == "A7");
}

TEST_CASE("what a game cannot say of a word typed stops the load", "[entry]")
{
	const auto loading = [](const std::string& object, const std::string& onSpace = kAsk) { return [=]
	{
		const Scratch wrong(object, onSpace);
		const Game game(wrong.path);
	}; };
	CHECK_NOTHROW(loading(entryObject(kTake))());
	CHECK_THROWS_WITH(loading(entryObject("<spaces />"))(), ContainsSubstring("what may be typed"));
	CHECK_THROWS_WITH(loading(entryObject(kTake, "", "<keyboard style=\"loud\" />"))(), ContainsSubstring("loud"));
	CHECK_THROWS_WITH(loading(box("you", 0, 0))(), ContainsSubstring("no <entry>"));
	CHECK_THROWS_WITH(loading(entryObject(kTake) + box("best", 0, 0), "<copy word=\"you\" into=\"best\" />")(), ContainsSubstring("to hold a word"));
	CHECK_THROWS_WITH(loading("<object name=\"note\"><sprite><text><place /><size>8</size></text></sprite><position><x>0</x><y>0</y></position></object>", "")(), ContainsSubstring("no <group>"));
}
