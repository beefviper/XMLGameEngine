// pyramid.cpp
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026
//
// What pyramid.xml written out by windows-cpp must do.

#include "pyramid.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <utility>
#include <vector>

using pyramid::Game;
using pyramid::Screen;
using pyramid::Card;
using pyramid::Pile;
using pyramid::Hand;
using pyramid::Sound;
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

	void press(Game& game, Key key)
	{
		tap(game, key);
		play(game, 1);
	}

	void click(Game& game, const Thing& thing)
	{
		game.mouse(thing.position + thing.size / 2.0f);
		game.click(sf::Mouse::Button::Left, true);
		game.click(sf::Mouse::Button::Left, false);
		play(game, 1);
	}

	// A card of that rank on top of this pile, and what was there where that one was.
	void put(Game& game, Pile& pile, int rank)
	{
		const auto isIt = [rank](const Card* card) { return card->rank == rank; };
		std::vector<Pile*> others{ &game.stock, &game.waste };
		for (Pile& one : game.row1) { others.push_back(&one); }
		for (Pile& one : game.row2) { others.push_back(&one); }
		for (Pile& one : game.row3) { others.push_back(&one); }
		for (Pile* other : others)
		{
			const auto found = std::ranges::find_if(other->has, isIt);
			if (found == other->has.end()) { continue; }
			std::swap((*found)->position, pile.has.back()->position);
			std::swap((*found)->look, pile.has.back()->look);
			std::swap(*found, pile.has.back());
			return;
		}
		FAIL("no such card left");
	}

	void begin(Game& game)
	{
		press(game, Key::Num1);
		REQUIRE(game.screen() == Screen::Playing);
	}
}

TEST_CASE("a pyramid is dealt from the stock, and what is covered stays")
{
	Game game(3);
	begin(game);
	CHECK(game.stock.held() == 24);
	CHECK(game.waste.held() == 0);
	for (const Pile& pile : game.row7) { CHECK(pile.held() == 1); }
	CHECK(game.row1[0].has.back()->look == Card::Look::Face);
	CHECK(game.stock.has.back()->look == Card::Look::Back);
	CHECK(game.hand.on == &game.row1[0]);
	CHECK(game.hand.position.x == game.row1[0].position.x - 4);

	press(game, Key::Space);
	CHECK(game.hand.look == Hand::Look::Free);
	CHECK(game.hand.held.empty());
}

TEST_CASE("a king goes alone, and other cards by twos that make thirteen")
{
	Game game(3);
	begin(game);
	auto& row = game.row7;
	for (int i = 0; i < 6; ++i) { press(game, Key::S); }
	Pile& under = *game.hand.on;
	REQUIRE(&under >= &row.front());
	REQUIRE(&under <= &row.back());
	put(game, under, 13);
	press(game, Key::Space);
	CHECK(game.hand.look == Hand::Look::Free);
	CHECK(game.pairs.held() == 1);
	CHECK(under.held() == 0);
	CHECK(game.hand.on == &game.pairs);
	CHECK(game.heard == std::vector{ Sound::Card, Sound::Pair });

	std::vector<Pile*> left;
	for (Pile& pile : row) { if (pile.held() > 0) { left.push_back(&pile); } }
	put(game, *left[0], 6);
	put(game, *left[1], 7);
	click(game, *left[0]);
	CHECK(game.hand.look == Hand::Look::Held);
	game.mouse({ 300, 300 });
	play(game, 1);
	CHECK(game.hand.held[0]->position == sf::Vector2f{ 252, 230 });
	click(game, *left[1]);
	CHECK(game.hand.look == Hand::Look::Free);
	CHECK(game.pairs.held() == 3);

	// these make five: both go back
	put(game, *left[2], 2);
	put(game, *left[3], 3);
	click(game, *left[2]);
	click(game, *left[3]);
	CHECK(game.hand.look == Hand::Look::Free);
	CHECK(game.pairs.held() == 3);
	CHECK(left[2]->has.back()->rank == 2);
	CHECK(left[3]->has.back()->rank == 3);
	CHECK(left[3]->has.back()->position == left[3]->position);
	CHECK(game.heard.back() == Sound::No);
}

TEST_CASE("the stock turns one, and the waste over again when it is out")
{
	Game game(3);
	begin(game);
	const std::vector<Card*> order = game.stock.has;
	click(game, game.stock);
	REQUIRE(game.waste.held() == 1);
	CHECK(game.waste.has[0] == order.back());
	CHECK(game.waste.has[0]->look == Card::Look::Face);
	for (int i = 1; i < 24; ++i) { click(game, game.stock); }
	CHECK(game.waste.held() == 24);
	click(game, game.stock);
	CHECK(game.stock.has == order);
	CHECK(game.stock.has.back()->look == Card::Look::Back);
}

TEST_CASE("the pyramid cleared is the end")
{
	Game game(3);
	begin(game);
	const auto clear = [](auto& row) { for (Pile& pile : row) { pile.has.clear(); } };
	clear(game.row1);
	clear(game.row2);
	clear(game.row3);
	clear(game.row4);
	clear(game.row5);
	clear(game.row6);
	play(game, 1);
	CHECK(game.screen() == Screen::Playing);
	clear(game.row7);
	play(game, 1);
	CHECK(game.screen() == Screen::Over);
	press(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
}
