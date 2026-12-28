// crates.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What crates.xml written out by windows-cpp must do.

#include "crates.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>

using crates::Bestlabel;
using crates::Crate;
using crates::Game;
using crates::Screen;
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

	using Cells = std::vector<Cell>;

	Cells cells(const Game& game)
	{
		Cells found;
		for (const crates::Crate& crate : game.crates) { found.push_back(crate.cell); }
		return found;
	}

	// u d l r walk, < takes a move back, 0 starts the room again.
	void walk(Game& game, const std::string& moves)
	{
		for (const char move : moves)
		{
			switch (move)
			{
			case 'u': tap(game, Key::W); break;
			case 'd': tap(game, Key::Down); break;
			case 'l': tap(game, Key::A); break;
			case 'r': tap(game, Key::Right); break;
			case '<': tap(game, Key::U); break;
			case '0': tap(game, Key::R); break;
			default: tap(game, Key::Num1); break;
			}
			play(game, 1);
		}
	}
}

TEST_CASE("the written crates: a crate is pushed, one at a time, and never into a wall", "[written]")
{
	Game game;
	walk(game, "1ulllllrrrd");
	CHECK(game.worker.cell == Cell{ 5, 3 });
	CHECK(game.status.moves == 6);
	walk(game, "0urrdlllll");
	CHECK(cells(game) == Cells{ { 2, 3 } });
	CHECK(game.worker.cell == Cell{ 3, 3 });
	CHECK(game.status.moves == 6);
	CHECK(game.worker.position == sf::Vector2f{ 80 + 48 * 2 + 6, 96 + 48 * 2 + 6 });
}

TEST_CASE("the written crates: moves are taken back, the new start too, till none is left", "[written]")
{
	Game game;
	walk(game, "1urrdlllll<<");
	CHECK(cells(game) == Cells{ { 4, 3 } });
	CHECK(game.worker.cell == Cell{ 5, 3 });
	CHECK(game.status.moves == 4);
	walk(game, "0<");
	CHECK(game.worker.cell == Cell{ 5, 3 });
	CHECK(game.status.moves == 4);
	walk(game, std::string(40, '<'));
	CHECK(game.worker.cell == Cell{ 3, 3 });
	CHECK(game.status.moves == 0);
}

TEST_CASE("the written crates: every room's answer leads on, and its best is kept", "[written]")
{
	const std::vector<std::string> answers{ "rrr", "luuldduurrrrdd", "uuruldrrrurrdulldrrdru", "luulrddlluulurdrrrrrurd",
		"lluurulrrdrrrduurdddllruulldd", "ldlluuudddrruuululddddrrurrduuurrdru" };
	Game game;
	walk(game, "1");
	int room = 1;
	for (const std::string& answer : answers)
	{
		CHECK(game.roomlabel.text == "room " + std::to_string(room));
		CHECK(game.bestlabel.look == Bestlabel::Look::None);
		if (room == 2)
		{
			walk(game, "luuldd");
			CHECK(game.crates.front().look == Crate::Look::Home);
			CHECK(game.crates.back().look == Crate::Look::Crate);
			walk(game, "0");
			CHECK(game.crates.front().look == Crate::Look::Crate);
		}
		walk(game, answer);
		CHECK(static_cast<std::size_t>(game.bests.ofRoom(room)) == answer.size());
		++room;
	}
	CHECK(game.screen() == Screen::Over);
	CHECK(std::count(game.heard.begin(), game.heard.end(), crates::Sound::Done) == 6);

	// the next game shows them, and has nothing of the last to take back
	tap(game, Key::Space);
	walk(game, "1<");
	CHECK(game.roomlabel.text == "room 1");
	CHECK(game.worker.cell == Cell{ 3, 3 });
	CHECK(game.bestlabel.look == Bestlabel::Look::Shown);
	walk(game, "r0");
	CHECK(game.bestlabel.look == Bestlabel::Look::Shown);
	walk(game, "lrrrr");
	CHECK(game.bests.room1 == 3);
}
