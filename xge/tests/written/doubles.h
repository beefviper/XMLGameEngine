// doubles.h
// XML Game Engine
// author: beefviper
// date: Nov 29, 2026
//
// What doubles.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, two numbers to
// begin, a slide taking every number as far as it goes, equal numbers that
// meet adding up once a slide and scoring, a new 2 only after a slide that
// moved something, 2048 winning, a full board with no equal neighbours
// ending it, a pause and a new game. It shares no code with the engine, so
// this checks what happens, not every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <initializer_list>
#include <type_traits>
#include <utility>
#include <vector>

template <typename Doubles>
void doubles_plays()
{
	using Key = sf::Keyboard::Key;
	using Screen = decltype(std::declval<const Doubles&>().screen());
	using Sound = typename decltype(std::declval<Doubles&>().takeSounds())::value_type;
	using Tile = typename std::remove_cvref_t<decltype(std::declval<Doubles&>().tiles)>::value_type;
	using Spot = std::remove_cvref_t<decltype(std::declval<Tile&>().spot)>;
	using Look = typename std::remove_cvref_t<decltype(std::declval<Doubles&>().message)>::Look;

	constexpr float sixtieth = 1.0f / 60;

	const auto tap = [](Doubles& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
		game.frame(sixtieth);
	};
	const auto heard = [](Doubles& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	// The number in that cell, 0 for none.
	const auto at = [](const Doubles& game, Spot spot)
	{
		const auto found = std::find_if(game.tiles.begin(), game.tiles.end(), [&](const Tile& tile) { return tile.spot == spot; });
		return found == game.tiles.end() ? 0 : found->value;
	};
	// Playing, its two first numbers come and gone, the board set as given.
	const auto playing = [&](std::initializer_list<Tile> tiles)
	{
		Doubles game(7);
		tap(game, Key::Num1);
		game.tiles = tiles;
		game.takeSounds();
		return game;
	};

	SECTION("the title waits for 1, and the game begins with two 2s in different cells")
	{
		Doubles game(7);
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::D);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.tiles.empty());
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		game.frame(sixtieth);
		REQUIRE(game.tiles.size() == 2);
		CHECK(game.tiles[0].value == 2);
		CHECK(game.tiles[1].value == 2);
		CHECK_FALSE(game.tiles[0].spot == game.tiles[1].spot);
		CHECK(game.status.score == 0);
	}

	SECTION("a slide takes every number as far as it goes, and a new 2 comes in a free cell")
	{
		Doubles game = playing({ Tile{ { 1, 0 }, 2 }, Tile{ { 3, 2 }, 4 } });
		tap(game, Key::A);
		CHECK(at(game, { 0, 0 }) == 2);
		CHECK(at(game, { 0, 2 }) == 4);
		CHECK(game.tiles.size() == 3);
		tap(game, Key::Down);
		CHECK(at(game, { 0, 3 }) >= 2);
		CHECK(game.tiles.size() == 4);
		CHECK(game.status.score == 0);
	}

	SECTION("a slide that moves nothing brings no new number")
	{
		Doubles game = playing({ Tile{ { 0, 0 }, 2 }, Tile{ { 0, 1 }, 4 } });
		tap(game, Key::A);
		tap(game, Key::W);
		CHECK(game.tiles.size() == 2);
		CHECK(at(game, { 0, 0 }) == 2);
		CHECK(at(game, { 0, 1 }) == 4);
	}

	SECTION("equal numbers that meet add up, each once a slide, and the sum is scored")
	{
		Doubles game = playing({ Tile{ { 0, 0 }, 2 }, Tile{ { 1, 0 }, 2 }, Tile{ { 2, 0 }, 2 }, Tile{ { 3, 0 }, 2 } });
		tap(game, Key::Left);
		CHECK(at(game, { 0, 0 }) == 4);
		CHECK(at(game, { 1, 0 }) == 4);
		CHECK(game.status.score == 8);
		CHECK(heard(game, Sound::Merge));
		CHECK(std::none_of(game.tiles.begin(), game.tiles.end(), [](const Tile& tile) { return tile.value == 8; }));
	}

	SECTION("a sum made takes nothing more that slide, and unequal numbers only close up")
	{
		Doubles game = playing({ Tile{ { 0, 1 }, 4 }, Tile{ { 1, 1 }, 2 }, Tile{ { 3, 1 }, 2 }, Tile{ { 3, 3 }, 8 }, Tile{ { 1, 3 }, 2 } });
		tap(game, Key::A);
		CHECK(at(game, { 0, 1 }) == 4);
		CHECK(at(game, { 1, 1 }) == 4);
		CHECK(at(game, { 0, 3 }) == 2);
		CHECK(at(game, { 1, 3 }) == 8);
		CHECK(game.status.score == 4);
	}

	SECTION("2048 wins")
	{
		Doubles game = playing({ Tile{ { 2, 2 }, 1024 }, Tile{ { 2, 3 }, 1024 } });
		tap(game, Key::S);
		CHECK(at(game, { 2, 3 }) == 2048);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == Look::Won);
		CHECK(heard(game, Sound::Won));
	}

	SECTION("a full board with no equal neighbours is the end; one pair left plays on")
	{
		std::vector<Tile> board;
		for (int row = 0; row < 4; ++row)
		{
			for (int column = 0; column < 4; ++column) { board.push_back(Tile{ { column, row }, (column + row) % 2 == 0 ? 2 : 4 }); }
		}
		Doubles game = playing({});
		game.tiles = board;
		game.tiles[15].value = 4;
		game.tiles[15].pairs = 1;
		game.tiles[14].pairs = 1;
		game.frame(sixtieth);
		CHECK(game.screen() == Screen::Playing);

		game.tiles = board;
		game.frame(sixtieth);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == Look::Lost);
		CHECK(heard(game, Sound::Over));
	}

	SECTION("a slide counts each number's equal neighbours again")
	{
		Doubles game = playing({ Tile{ { 0, 0 }, 4 }, Tile{ { 3, 1 }, 4 } });
		tap(game, Key::A);
		const auto pairsAt = [&](Spot spot)
		{
			return std::find_if(game.tiles.begin(), game.tiles.end(), [&](const Tile& tile) { return tile.spot == spot; })->pairs;
		};
		REQUIRE(at(game, { 0, 1 }) == 4);
		CHECK(pairsAt({ 0, 0 }) == 1);
		CHECK(pairsAt({ 0, 1 }) == 1);
	}

	SECTION("Pause stops it, and Space after the end is a new game from the title")
	{
		Doubles game = playing({ Tile{ { 3, 0 }, 2 } });
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		tap(game, Key::A);
		CHECK(at(game, { 3, 0 }) == 2);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);

		game.tiles = { Tile{ { 0, 0 }, 1024 }, Tile{ { 1, 0 }, 1024 } };
		tap(game, Key::A);
		REQUIRE(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.tiles.empty());
		CHECK(game.status.score == 0);
	}
}
