// minefield.h
// XML Game Engine
// author: beefviper
// date: Nov 29, 2026
//
// What minefield.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, ten mines laid in
// different cells, the cursor moved by keys and pointed by the mouse, a
// square opened showing how many mines touch it, a clear square opening its
// whole patch and winning, a flag on and off again, a mine ending the game
// and showing the rest, the mouse's buttons, a pause and a new game. It
// shares no code with the engine, so this checks what happens, not every
// frame.

#pragma once

#include <catch2/catch_test_macros.hpp>

#include <SFML/System/Vector2.hpp>
#include <SFML/Window/Keyboard.hpp>
#include <SFML/Window/Mouse.hpp>

#include <algorithm>
#include <type_traits>
#include <utility>
#include <vector>

template <typename Minefield>
void minefield_plays()
{
	using Key = sf::Keyboard::Key;
	using Screen = decltype(std::declval<const Minefield&>().screen());
	using Sound = typename decltype(std::declval<Minefield&>().takeSounds())::value_type;
	using Spot = std::remove_cvref_t<decltype(std::declval<Minefield&>().cursor)>;
	using Square = typename std::remove_cvref_t<decltype(std::declval<Minefield&>().squares)>::value_type;
	using Shows = typename Square::Look;
	using Look = typename std::remove_cvref_t<decltype(std::declval<Minefield&>().message)>::Look;

	constexpr float sixtieth = 1.0f / 60;

	const auto tap = [](Minefield& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
		game.frame(sixtieth);
	};
	const auto heard = [](Minefield& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	const auto squareAt = [](const Minefield& game, Spot spot) -> const Square&
	{
		return *std::find_if(game.squares.begin(), game.squares.end(), [&](const Square& square) { return square.spot == spot; });
	};
	// Playing, the ten mines laid along the top row and one under its
	// corner, the cursor at the given cell.
	const auto playing = [&](Spot cursor)
	{
		Minefield game(7);
		tap(game, Key::Num1);
		std::vector<Spot> mines{ { 0, 1 } };
		for (int column = 0; column < 9; ++column) { mines.push_back({ column, 0 }); }
		game.mines = mines;
		game.cursor = cursor;
		game.takeSounds();
		return game;
	};

	SECTION("the title waits for 1, and ten mines are laid, each in its own cell")
	{
		Minefield game(7);
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		for (int frame = 0; frame < 20; ++frame) { game.frame(sixtieth); }
		REQUIRE(game.mines.size() == 10);
		for (const Spot& mine : game.mines) { CHECK(std::count(game.mines.begin(), game.mines.end(), mine) == 1); }
		CHECK(game.squares.size() == 81);
		CHECK(std::all_of(game.squares.begin(), game.squares.end(), [](const Square& square) { return square.look == Shows::Closed; }));
		CHECK(game.cursor == Spot{ 4, 4 });
	}

	SECTION("the keys move the cursor a cell, not off the field; the mouse points it")
	{
		Minefield game = playing({ 4, 4 });
		tap(game, Key::W);
		tap(game, Key::Left);
		CHECK(game.cursor == Spot{ 3, 3 });
		for (int step = 0; step < 6; ++step) { tap(game, Key::Up); }
		CHECK(game.cursor == Spot{ 3, 0 });

		game.mouse({ 24 + 48 * 2 + 5, 104 + 48 * 7 + 5 });
		CHECK(game.cursor == Spot{ 2, 7 });
		game.mouse({ 2, 104 + 5 });
		CHECK(game.cursor == Spot{ 2, 0 });
	}

	SECTION("an opened square shows how many mines touch it")
	{
		Minefield game = playing({ 4, 1 });
		tap(game, Key::Space);
		CHECK(squareAt(game, { 4, 1 }).look == Shows::N3);
		CHECK(squareAt(game, { 4, 2 }).look == Shows::Closed);
		CHECK(game.status.opened == 1);
		CHECK(heard(game, Sound::Open));
		CHECK(game.screen() == Screen::Playing);
	}

	SECTION("a square with no mine round it opens its whole patch, and every safe square open wins")
	{
		Minefield game = playing({ 8, 8 });
		tap(game, Key::Space);
		CHECK(squareAt(game, { 8, 8 }).look == Shows::N0);
		CHECK(squareAt(game, { 1, 2 }).look == Shows::N1);
		CHECK(squareAt(game, { 0, 2 }).look == Shows::N1);
		CHECK(squareAt(game, { 1, 1 }).look == Shows::N4);
		CHECK(squareAt(game, { 0, 0 }).look == Shows::Closed);
		CHECK(game.status.opened == 71);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == Look::Won);
		CHECK(heard(game, Sound::Won));
	}

	SECTION("F flags a closed square and takes the flag off again; a flag is not opened")
	{
		Minefield game = playing({ 5, 5 });
		tap(game, Key::F);
		CHECK(squareAt(game, { 5, 5 }).look == Shows::Flag);
		CHECK(game.status.flags == 1);
		CHECK(heard(game, Sound::Flag));
		tap(game, Key::Space);
		CHECK(squareAt(game, { 5, 5 }).look == Shows::Flag);
		CHECK(game.status.opened == 0);
		tap(game, Key::F);
		CHECK(squareAt(game, { 5, 5 }).look == Shows::Closed);
		CHECK(game.status.flags == 0);

		game.cursor = { 4, 1 };
		tap(game, Key::Space);
		tap(game, Key::F);
		CHECK(squareAt(game, { 4, 1 }).look == Shows::N3);
		CHECK(game.status.flags == 0);
	}

	SECTION("a mine opened ends the game and shows where the rest were")
	{
		Minefield game = playing({ 0, 0 });
		tap(game, Key::Space);
		CHECK(squareAt(game, { 0, 0 }).look == Shows::Boom);
		CHECK(squareAt(game, { 8, 0 }).look == Shows::Mine);
		CHECK(squareAt(game, { 0, 1 }).look == Shows::Mine);
		CHECK(squareAt(game, { 5, 5 }).look == Shows::Closed);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == Look::Lost);
		CHECK(heard(game, Sound::Boom));
	}

	SECTION("the mouse's left button opens and its right flags")
	{
		Minefield game = playing({ 4, 4 });
		game.mouse({ 24 + 48 * 6 + 5, 104 + 48 * 5 + 5 });
		game.click(sf::Mouse::Button::Right, true);
		game.click(sf::Mouse::Button::Right, false);
		CHECK(squareAt(game, { 6, 5 }).look == Shows::Flag);
		game.mouse({ 24 + 48 * 4 + 5, 104 + 48 * 1 + 5 });
		game.click(sf::Mouse::Button::Left, true);
		game.click(sf::Mouse::Button::Left, false);
		CHECK(squareAt(game, { 4, 1 }).look == Shows::N3);
	}

	SECTION("Pause stops it, and Space after the end is a new game from the title")
	{
		Minefield game = playing({ 4, 1 });
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		tap(game, Key::Space);
		CHECK(squareAt(game, { 4, 1 }).look == Shows::Closed);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);

		game.cursor = { 0, 0 };
		tap(game, Key::Space);
		REQUIRE(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.mines.empty());
		CHECK(game.status.flags == 0);
		CHECK(std::all_of(game.squares.begin(), game.squares.end(), [](const Square& square) { return square.look == Shows::Closed; }));
	}
}
