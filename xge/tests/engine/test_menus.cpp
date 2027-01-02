// test_menus.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027
//
// Catch2 tests for <menu>: the mouse, the pointer, what each way shows, every
// menu chosen from another way than its own, and what a game file cannot say of
// one. How a game goes with them is in xge/tests/written/tests/tearoom.xml.

#include "played.h"
#include "game/menus.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <cstddef>
#include <optional>
#include <string>

using namespace xge;
using namespace played;
using Catch::Matchers::ContainsSubstring;

namespace
{
	const std::string kPicked = "<object name=\"order\"><variables><variable name=\"picked\">0</variable><variable name=\"cups\">1</variable></variables></object>";

	std::string line(const std::string& words, const std::string& more)
	{
		return "<member><sprite><rectangle><width>100</width><height>20</height></rectangle></sprite><position><y>" + words + "</y></position>" + more + "</member>";
	}

	std::string picks(const std::string& number) { return "<chosen><set variable=\"order.picked\">" + number + "</set></chosen>"; }

	// Three lines, a hundred by twenty, at 100 across and 100, 130 and 160
	// down; the last turns the cups.
	std::string menu(const std::string& how, const std::string& more = "")
	{
		return kPicked + box("hand", 0, 0) + "<group name=\"lines\"><position><x>100</x></position>" + more + how
			+ line("100", picks("1")) + line("130", picks("2")) + line("160", "<dial variable=\"order.cups\"><min>1</min><max>3</max></dial>") + "</group>";
	}

	struct Chosen
	{
		Scratch file;
		Played played;
		explicit Chosen(const std::string& objects) : file(objects, "<set variable=\"order.picked\">99</set>"), played(file.path) { played.frames(1); }

		void point(float x, float y)
		{
			played.game.pointerOnScreen = { x / 800.0f, y / 600.0f };
			played.frames(1);
		}
		float number(const std::string& variable) { return *played.game.variableOf(VariableName::of("order." + variable)); }
		float marked()
		{
			const auto* const menu = played.game.parts().menus.find(played.get("lines").id);
			return menu ? menu->marked : 0;
		}
		bool isDrawn(const std::string& name) { return played.get(name).isDrawn; }
	};

	// --menu, as long as it lasts.
	struct Given
	{
		explicit Given(MenuWay way) { giveMenuWay(way); }
		~Given() { giveMenuWay(std::nullopt); }
		Given(const Given&) = delete;
		Given& operator=(const Given&) = delete;
	};
}

TEST_CASE("the mouse marks what it comes over, and its click chooses", "[menus]")
{
	Chosen game(menu("<menu />"));
	game.point(150, 140);
	CHECK(game.marked() == 2.0f);

	// A mouse that lies still leaves the mark to the keys.
	game.played.tap(KeyCode::Up);
	game.played.frames(2);
	CHECK(game.marked() == 1.0f);

	game.played.tap(KeyCode::MouseLeft);
	CHECK(game.number("picked") == 2.0f);
	game.point(150, 170);
	game.played.tap(KeyCode::MouseLeft);
	CHECK(game.number("cups") == 2.0f);
	game.point(400, 400);
	game.played.tap(KeyCode::MouseLeft);
	CHECK(game.number("cups") == 2.0f);
}

TEST_CASE("a menu's keys are not the game's, and a pointer goes with the mark", "[menus]")
{
	Chosen game(menu("<menu><pointer object=\"hand\" /></menu>"));
	CHECK(game.played.get("hand").position.y == 105.0f);
	game.played.tap(KeyCode::Pad1Down);
	game.played.frames(1);
	CHECK(game.played.get("hand").position.y == 135.0f);
	CHECK(game.played.get("hand").position.x == 85.0f);
	game.played.tap(KeyCode::Space);
	CHECK(game.number("picked") == 2.0f);
}

TEST_CASE("turned to, one choice shows at a time in the place of the first", "[menus]")
{
	Chosen game(menu("<menu method=\"turned\" />"));
	CHECK(game.isDrawn("lines.1"));
	CHECK_FALSE(game.isDrawn("lines.2"));
	game.played.tap(KeyCode::Right);
	game.played.frames(1);
	CHECK_FALSE(game.isDrawn("lines.1"));
	CHECK(game.isDrawn("lines.2"));
	CHECK(game.played.get("lines.2").position.y == 100.0f);
	game.played.tap(KeyCode::Right);
	game.played.tap(KeyCode::Up);
	CHECK(game.number("cups") == 2.0f);
}

TEST_CASE("every menu can be chosen from another way than its own", "[menus]")
{
	const auto after = [](MenuWay way, KeyCode first, KeyCode second)
	{
		const Given given(way);
		Chosen game(menu("<menu />"));
		game.played.tap(first);
		game.played.tap(second);
		return game.number("picked");
	};
	CHECK(after(MenuWay::Numbered, KeyCode::S, KeyCode::Num2) == 2.0f);
	CHECK(after(MenuWay::Numbered, KeyCode::S, KeyCode::Space) == 99.0f);
	CHECK(after(MenuWay::Turned, KeyCode::D, KeyCode::Enter) == 2.0f);
	CHECK(after(MenuWay::Marked, KeyCode::S, KeyCode::Space) == 2.0f);
}

TEST_CASE("mistakes in a menu are named as the game loads", "[menus]")
{
	const auto refuses = [](const std::string& objects, const std::string& message)
	{
		const Scratch file(objects, "<set variable=\"order.picked\">1</set>");
		CHECK_THROWS_WITH(Game(file.path), ContainsSubstring(message));
	};
	refuses(menu(""), "it is in no menu");
	refuses(menu("<menu><marked sound=\"tikc\" /></menu>"), "tikc");
	refuses(menu("<menu><marked sprite=\"lit\" /></menu>"), "has no look of that name");
	refuses(menu("<menu><marked style=\"lit\" sprite=\"lit\" /></menu>"), "one of them says how");
	refuses(menu("<menu><pointer object=\"hadn\" /></menu>"), "hadn");
	refuses(menu("<menu method=\"spun\" />"), "spun");
	refuses(kPicked + "<group name=\"lines\"><position><x>1</x></position><menu />" + line("1", "<dial variable=\"order.cusp\"><min>1</min><max>3</max></dial>") + "</group>", "cusp");
	refuses(kPicked + "<group name=\"lines\"><position><x>1</x></position><menu />" + line("1", "<dial variable=\"order.cups\"><min>3</min><max>3</max></dial>") + "</group>", "is not below its <max>");
	refuses(kPicked + box("alone", 1, 1, picks("1")), "it is in no menu");
}
