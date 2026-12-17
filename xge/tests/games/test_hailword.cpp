// test_hailword.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026
//
// Catch2 tests for games/descriptions/hailword.xml, the typing game:
// stones that each hold one of their <words>, every letter key bound by
// <letters />, and <type> knocking the letter pressed off a word.

#include "played.h"
#include "game/parts.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <string>
#include <vector>

using namespace xge;
using played::Played;
using Catch::Approx;

namespace
{
	struct Hailword : Played
	{
		Hailword() : Played("descriptions/hailword.xml")
		{
			tap(KeyCode::Num1);
			REQUIRE(state() == "playing");
			frames(1);
		}

		float status(const std::string& name) { return get("status").variable.at(name); }

		std::vector<Object*> stones()
		{
			std::vector<Object*> found;
			for (Object& object : game.getCurrentObjects())
			{
				if (object.objClass == Name::of("stone") && object.isVisible && object.exists) { found.push_back(&object); }
			}
			return found;
		}

		Object::Word& wordOf(const Object& stone)
		{
			Object::Word* word = game.parts().words.find(stone.id);
			REQUIRE(word != nullptr);
			return *word;
		}

		// The first stone, once one has fallen in.
		Object& firstStone()
		{
			for (int i = 0; i < 4 * 60 && stones().empty(); ++i) { frames(1); }
			REQUIRE_FALSE(stones().empty());
			return *stones().front();
		}

		// A stone made to hold that word.
		void give(Object& stone, const std::string& word)
		{
			wordOf(stone).word = word;
			wordOf(stone).left = static_cast<float>(word.size());
		}

		void type(char letter)
		{
			tap(static_cast<KeyCode>(static_cast<int>(KeyCode::A) + (letter - 'A')));
		}
	};
}

TEST_CASE("hailword: a stone falls holding one of its words", "[hailword]")
{
	Hailword play;
	Object& stone = play.firstStone();
	const Object::Word& word = play.wordOf(stone);
	CHECK(word.word.size() >= 3);
	CHECK(word.left == Approx(static_cast<float>(word.word.size())));
	CHECK(stone.velocity.y > 0.0f);
	CHECK(play.status("panes") == Approx(5.0f));
}

TEST_CASE("hailword: a letter typed right is knocked off the front, the rest staying where it was", "[hailword]")
{
	Hailword play;
	Object& stone = play.firstStone();
	play.give(stone, "BASIL");
	play.frames(1);
	const float right = stone.position.x + stone.size.x;
	play.type('B');
	CHECK(play.wordOf(stone).rest() == "ASIL");
	CHECK(play.status("score") == Approx(10.0f));
	CHECK(stone.position.x + stone.size.x == Approx(right).margin(1.0f));

	// A wrong letter takes nothing.
	play.type('Q');
	CHECK(play.wordOf(stone).rest() == "ASIL");
	CHECK(play.status("score") == Approx(10.0f));
}

TEST_CASE("hailword: a word begun takes the keys until it is gone, and then melts", "[hailword]")
{
	Hailword play;
	Object& first = play.firstStone();
	play.give(first, "MINT");
	for (int i = 0; i < 4 * 60 && play.stones().size() < 2; ++i) { play.frames(1); }
	REQUIRE(play.stones().size() == 2);
	Object& second = *play.stones()[1];
	play.give(second, "SAGE");

	play.type('M');
	// S starts the other word, but MINT is under way.
	play.type('S');
	CHECK(play.wordOf(second).rest() == "SAGE");
	play.type('I');
	play.type('N');
	play.type('T');
	CHECK(play.wordOf(first).left == Approx(0.0f));
	play.frames(5);
	CHECK(play.status("score") == Approx(40.0f + 50.0f));
	CHECK(play.status("melted") == Approx(1.0f));
	CHECK(play.stones().size() == 1);
}

TEST_CASE("hailword: a fresh letter goes to the lowest stone starting with it", "[hailword]")
{
	Hailword play;
	Object& first = play.firstStone();
	play.give(first, "LEEK");
	for (int i = 0; i < 4 * 60 && play.stones().size() < 2; ++i) { play.frames(1); }
	REQUIRE(play.stones().size() == 2);
	Object& second = *play.stones()[1];
	play.give(second, "LILY");
	REQUIRE(first.position.y > second.position.y);
	play.type('L');
	CHECK(play.wordOf(first).rest() == "EEK");
	CHECK(play.wordOf(second).rest() == "LILY");
}

TEST_CASE("hailword: a stone on the roof breaks a pane", "[hailword]")
{
	Hailword play;
	Object& stone = play.firstStone();
	stone.position.y = 400.0f;
	play.frames(30);
	CHECK(play.status("panes") == Approx(4.0f));
	int broken = 0;
	for (Object& object : play.game.getCurrentObjects())
	{
		if (object.objClass == Name::of("pane") && object.lookName() == "broken") { ++broken; }
	}
	CHECK(broken == 1);
}

TEST_CASE("hailword: ten stones melted make the storm heavier", "[hailword]")
{
	Hailword play;
	play.get("status").variable.at("melted") = 9.0f;
	Object& stone = play.firstStone();
	play.give(stone, "FIG");
	play.type('F');
	play.type('I');
	play.type('G');
	play.frames(5);
	CHECK(play.status("storm") == Approx(2.0f));
	CHECK(play.status("pace") == Approx(36.0f));
	CHECK(play.status("gap") == Approx(2.4f));
}
