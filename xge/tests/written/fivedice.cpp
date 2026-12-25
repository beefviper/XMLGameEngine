// fivedice.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What fivedice.xml written out by windows-cpp must do.

#include "fivedice.h"

#include <catch2/catch_test_macros.hpp>

using fivedice::Game;
using fivedice::Screen;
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

	void show(Game& game, const std::vector<int>& numbers)
	{
		for (std::size_t i = 0; i < numbers.size(); ++i) { game.cup.has[i]->worth = static_cast<float>(numbers[i]); }
		play(game, 1);
	}
}

TEST_CASE("fivedice: a kept die wears gold and keeps its number", "[fivedice]")
{
	Game game(1);
	tap(game, Key::Num2);
	tap(game, Key::Num3);
	CHECK(game.dice3.kept == 0);
	tap(game, Key::Space);
	const auto worth = game.dice3.worth;
	tap(game, Key::Num3);
	CHECK(game.dice3.wears == &fivedice::keptPalette);
	CHECK(game.dice1.wears == &fivedice::freePalette);
	for (int i = 0; i < 4; ++i) { tap(game, Key::Space); }
	CHECK(game.dice3.worth == worth);
	CHECK(game.card.rolls == 3);
}

TEST_CASE("fivedice: each box offers what the dice make of it", "[fivedice]")
{
	Game game(1);
	tap(game, Key::Num2);
	tap(game, Key::Space);
	play(game, 1);
	const auto offered = [&](std::size_t row) { return static_cast<int>(game.one[row - 1].offer); };
	show(game, { 4, 2, 4, 2, 4 });
	CHECK(offered(4) == 12);
	CHECK(offered(7) == 16);
	CHECK(offered(8) == 0);
	CHECK(offered(9) == 25);
	CHECK(offered(10) == 0);
	show(game, { 3, 6, 5, 3, 4 });
	CHECK(offered(9) == 0);
	CHECK(offered(10) == 30);
	CHECK(offered(11) == 0);
	CHECK(offered(13) == 21);
	show(game, { 1, 5, 2, 4, 3 });
	CHECK(offered(11) == 40);
	show(game, { 6, 6, 6, 6, 6 });
	CHECK(offered(8) == 30);
	CHECK(offered(9) == 0);
	CHECK(offered(12) == 50);
}

TEST_CASE("fivedice: a box written stays so, and it is the other's turn", "[fivedice]")
{
	Game game(1);
	tap(game, Key::Num2);
	play(game, 1);
	tap(game, Key::E);
	CHECK(game.seat() == 1);
	tap(game, Key::Space);
	show(game, { 1, 1, 1, 5, 2 });
	tap(game, Key::E);
	play(game, 1);
	CHECK(game.one[0].score == 3);
	CHECK(game.one[0].text == "3");
	CHECK(game.one[1].blank);
	CHECK(game.onecard.total == 3);
	CHECK(game.seat() == 2);
	CHECK(game.card.rolls == 0);
}

TEST_CASE("fivedice: the lower boxes stand further down, under the bonus", "[fivedice]")
{
	const Game game(1);
	CHECK(game.labels[5].position.y == 450);
	CHECK(game.labels[6].position.y == 574);
	CHECK(game.labels[12].position.y == 766);
	CHECK(game.labels[9].text == "small run");
	CHECK(game.two[12].position == sf::Vector2f{ 640, 766 });
}

TEST_CASE("fivedice: the computer plays both seats to the end when nobody has one", "[fivedice]")
{
	Game game(1);
	tap(game, Key::Num0);
	int frames = 0;
	while (game.screen() != Screen::Over && frames < 60000)
	{
		play(game, 1);
		++frames;
	}
	CHECK(game.screen() == Screen::Over);
	CHECK(game.onecard.total > 60);
	CHECK(game.twocard.total > 60);
	CHECK(std::ranges::all_of(game.one, [](const auto& box) { return box.filled == 1; }));
}
