// capsules.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What capsules.xml written out by windows-cpp must do.

#include "capsules.h"

#include <catch2/catch_test_macros.hpp>

using capsules::Capsule;
using capsules::Doctor;
using capsules::Game;
using capsules::Germ;
using capsules::Half;
using capsules::Screen;
using capsules::bottle;
using Key = sf::Keyboard::Key;

// Every letter half as wide as it is high: the font is main.cpp's.
sf::Vector2f measured(const std::string& text, unsigned size)
{
	return { static_cast<float>(text.size()) * static_cast<float>(size) / 2, static_cast<float>(size) };
}

namespace
{
	void tap(Game& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	}

	void play(Game& game, int frames)
	{
		for (int i = 0; i < frames; ++i) { game.frame(1.0f / 60); }
	}

	Capsule& falling(Game& game)
	{
		for (Capsule& capsule : game.capsules)
		{
			if (capsule.map == &bottle && !capsule.gone) { return capsule; }
		}
		throw std::runtime_error("nothing falls");
	}

	// The level begun, its germs in the bottle, and then taken out.
	void begin(Game& game)
	{
		tap(game, Key::Num1);
		play(game, 12);
		REQUIRE(game.status.place == 0);
	}
	void emptied(Game& game)
	{
		begin(game);
		game.germs.clear();
		game.status.germs = 0;
		game.status.place = -1; // or the next level would begin
	}

	// A half of that hue, of the capsule of that number.
	Half& lie(Game& game, int column, int row, int hue, int capsule)
	{
		Half& half = game.halves.emplace_back();
		half.look = static_cast<Half::Look>((hue - 1) * 5);
		half.hue = hue;
		half.capsule = capsule;
		putInCell(half, bottle, { column, row });
		return half;
	}

	// Dropped until it lies.
	void land(Game& game)
	{
		const std::size_t lying = game.halves.size();
		game.key(Key::S, true);
		for (int i = 0; i < 200 && game.screen() == Screen::Playing && (game.halves.size() == lying); ++i) { play(game, 1); }
		game.key(Key::S, false);
	}
}

TEST_CASE("capsules: the germs come in one a frame, low in the bottle", "[capsules]")
{
	Game game(1);
	begin(game);
	CHECK(game.germs.size() == 8);
	CHECK(game.status.germs == 8);
	for (const Germ& germ : game.germs)
	{
		CHECK(germ.cell.row > 6);
		CHECK(static_cast<int>(germ.look) + 1 == germ.hue);
	}
}

TEST_CASE("capsules: the halves of one look at each other, and turn", "[capsules]")
{
	Game game(1);
	begin(game);
	Capsule& capsule = falling(game);
	const auto side = [](const Half& half) { return static_cast<int>(half.look) % 5; };
	CHECK(side(capsule.parts.front()) == 2); // the other to the right
	CHECK(side(capsule.parts.back()) == 1);
	tap(game, Key::W);
	play(game, 1);
	CHECK(side(capsule.parts.front()) + side(capsule.parts.back()) == 7); // above and below
	for (const Half& half : capsule.parts) { CHECK(static_cast<int>(half.look) / 5 + 1 == half.hue); }
}

TEST_CASE("capsules: landed, they stay joined", "[capsules]")
{
	Game game(1);
	emptied(game);
	land(game);
	REQUIRE(game.halves.size() == 2);
	const Half& one = game.halves.front();
	const Half& other = game.halves.back();
	CHECK(one.capsule == other.capsule);
	CHECK(one.cell == Cell{ 4, 16 });
	CHECK(other.cell == Cell{ 5, 16 });
	CHECK(static_cast<int>(one.look) % 5 == 2);
	CHECK(game.doctor.look == Doctor::Look::Throw);
}

TEST_CASE("capsules: four of a hue go, germs and all, and what was on them falls", "[capsules]")
{
	Game game(1);
	emptied(game);
	for (int column = 1; column <= 3; ++column)
	{
		Germ& germ = game.germs.emplace_back();
		germ.hue = 2;
		putInCell(germ, bottle, { column, 16 });
	}
	game.status.germs = 3;
	lie(game, 4, 16, 2, 101);
	const Half& left = lie(game, 5, 16, 1, 101);
	const Half& upper = lie(game, 3, 15, 3, 102);
	const Half& right = lie(game, 4, 15, 1, 102);
	game.key(Key::D, true);
	land(game);
	play(game, 4);
	CHECK(game.germs.empty());
	CHECK(game.status.germs == 0);
	CHECK(game.status.score == 300);
	CHECK(left.cell == Cell{ 5, 16 });
	CHECK(static_cast<int>(left.look) == 0); // alone now: a round one
	CHECK(upper.cell == Cell{ 3, 16 });
	CHECK(right.cell == Cell{ 4, 16 });
}

TEST_CASE("capsules: one half held up holds the other", "[capsules]")
{
	Game game(1);
	emptied(game);
	for (int column = 1; column <= 4; ++column) { lie(game, column, 16, 3, 100 + column); }
	const Half& held = lie(game, 4, 15, 1, 110);
	const Half& other = lie(game, 5, 15, 2, 110);
	lie(game, 5, 16, 1, 111);
	game.key(Key::D, true);
	land(game);
	CHECK(game.status.score == 0);
	CHECK(held.cell == Cell{ 4, 15 });
	CHECK(other.cell == Cell{ 5, 15 });
}

TEST_CASE("capsules: every germ gone is the next level", "[capsules]")
{
	Game game(1);
	begin(game);
	for (Germ& germ : game.germs) { germ.gone = true; }
	play(game, 9);
	CHECK(game.status.level == 2);
	CHECK(game.status.score == 800);
	play(game, 13);
	CHECK(game.germs.size() == 12);
	CHECK(game.capsules.size() == 2);
}

TEST_CASE("capsules: no room at the neck ends it", "[capsules]")
{
	Game game(1);
	emptied(game);
	for (int row = 2; row <= 16; ++row) { lie(game, 4, row, 1 + row % 3, 100 + row); }
	land(game);
	play(game, 60);
	CHECK(game.screen() == Screen::Over);
	tap(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
	CHECK(game.halves.empty());
}
