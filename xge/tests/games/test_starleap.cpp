// test_starleap.cpp
// XML Game Engine
// author: beefviper
// date: Dec 18, 2026
//
// The mouse on the star of starleap.xml, whose gaps are no cell.
// How the game is played is tested in games/tests/starleap.xml.

#include "played.h"

#include <catch2/catch_test_macros.hpp>

#include <cmath>

using namespace xge;
using played::Played;

namespace
{
	int cell(float number) { return static_cast<int>(std::lround(number)); }

	struct Star : Played
	{
		// Two players at the keyboard.
		Star() : Played("descriptions/starleap.xml")
		{
			tap(KeyCode::Num2);
			frames(2);
		}

		Object& cursor() { return get("cursor"); }
		int column(const Object& object) { return cell(game.place(object).column); }
		int row(const Object& object) { return cell(game.place(object).row); }
	};
}

TEST_CASE("starleap.xml: the mouse takes the cursor to the cell under it, never a gap", "[starleap][mouse]")
{
	Star star;
	const auto mouse = [&](float x, float y)
	{
		Controls controls;
		controls.pointerInside = true;
		controls.pointerX = x;
		controls.pointerY = y;
		star.engine.handleControls(controls);
		star.frames(1);
	};
	const Object::MapPlace& map = star.game.mapOf(star.cursor());
	const Vector2f inside = map.middleOf(11, 6);
	mouse(inside.x + 3.0f, inside.y - 2.0f);
	CHECK(star.column(star.cursor()) == 11);
	CHECK(star.row(star.cursor()) == 6);
	const Vector2f gap = map.middleOf(2, 2);
	mouse(gap.x, gap.y);
	CHECK(star.column(star.cursor()) == 11);
	CHECK(star.row(star.cursor()) == 6);
}
