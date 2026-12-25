// crazyeights.cpp
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026
//
// What crazyeights.xml written out by windows-cpp must do.

#include "crazyeights.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <string>
#include <utility>
#include <vector>

using crazyeights::Game;
using crazyeights::Screen;
using crazyeights::Card;
using crazyeights::Pile;
using crazyeights::Player;
using crazyeights::Winner;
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

	using Cards = std::vector<std::pair<int, int>>;

	Card& card(Game& game, int rank, int suit)
	{
		return *std::ranges::find_if(game.cards, [&](const Card& each) { return each.rank == rank && each.suit == suit; });
	}

	std::string names(const Pile& pile)
	{
		std::string all;
		for (const Card* each : pile.has) { all += (all.empty() ? "" : " ") + std::to_string(each->rank) + "." + std::to_string(each->suit); }
		return all;
	}

	void press(Game& game, Key key)
	{
		tap(game, key);
		play(game, 1);
	}

	// Onto a pile, as its cards lie there.
	void put(Card& card, Pile& pile)
	{
		card.look = *pile.shows;
		pile.has.push_back(&card);
	}

	// A game with these cards, each a rank and a suit: the rest are the stock.
	void begin(Game& game, const Cards& yours, const Cards& others, const std::pair<int, int>& top)
	{
		press(game, Key::Num1);
		for (Pile* pile : { &game.mine, &game.theirs, &game.discard, &game.stock }) { pile->has.clear(); }
		for (const auto& [rank, suit] : yours) { put(card(game, rank, suit), game.mine); }
		for (const auto& [rank, suit] : others) { put(card(game, rank, suit), game.theirs); }
		put(card(game, top.first, top.second), game.discard);
		for (Card& each : game.cards)
		{
			const auto has = [&each](const Pile& pile) { return std::ranges::find(pile.has, &each) != pile.has.end(); };
			if (!has(game.mine) && !has(game.theirs) && !has(game.discard)) { put(each, game.stock); }
		}
		play(game, 1);
	}

	void pointTo(Game& game, int rank, int suit)
	{
		game.you.on = &game.mine;
		game.you.at = static_cast<int>(std::ranges::find(game.mine.has, &card(game, rank, suit)) - game.mine.has.begin());
		play(game, 1);
	}
}

TEST_CASE("seven each and one turned up, yours by suit, then by rank")
{
	Game game(3);
	press(game, Key::Num1);
	CHECK(game.mine.held() == 7);
	CHECK(game.theirs.held() == 7);
	CHECK(game.discard.held() == 1);
	CHECK(game.stock.held() == 37);
	CHECK(std::ranges::all_of(game.mine.has, [](const Card* each) { return each->look == Card::Look::Face; }));
	CHECK(std::ranges::all_of(game.theirs.has, [](const Card* each) { return each->look == Card::Look::Back; }));
	CHECK(std::ranges::is_sorted(game.mine.has, {}, [](const Card* each) { return each->suit * 13 + each->rank; }));
	CHECK(game.seat() == 1);
	CHECK(game.computer.look == Player::Look::Waiting);
}

TEST_CASE("a card goes on by its rank or suit, and your keys are off on the other's turn")
{
	Game game(3);
	begin(game, { { 5, 1 }, { 9, 2 }, { 13, 3 } }, { { 3, 3 }, { 4, 3 } }, { 5, 2 });
	pointTo(game, 5, 1);
	CHECK(card(game, 5, 1).position.y == game.mine.position.y - 16);
	press(game, Key::Space);
	CHECK(names(game.discard) == "5.2 5.1");
	CHECK(game.seat() == 2);
	CHECK(game.you.look == Player::Look::Waiting);
	press(game, Key::Up);
	press(game, Key::Space);
	CHECK(game.you.on == &game.mine);
	CHECK(names(game.mine) == "9.2 13.3");

	// it has none that goes: a moment later it is at the stock, and then draws until one does
	play(game, 36);
	CHECK(game.computer.on == &game.stock);
	CHECK(game.theirs.held() == 2);
	std::iter_swap(std::ranges::find(game.stock.has, &card(game, 7, 1)), game.stock.has.end() - 1);
	play(game, 30);
	CHECK(names(game.theirs) == "7.1 3.3 4.3");
	CHECK(card(game, 7, 1).look == Card::Look::Back);
	play(game, 66);
	CHECK(names(game.discard) == "5.2 5.1 7.1");
	CHECK(card(game, 7, 1).look == Card::Look::Face);
	CHECK(game.seat() == 1);
}

TEST_CASE("one that does not go stays yours, and the turn with it")
{
	Game game(3);
	begin(game, { { 9, 2 }, { 13, 3 } }, { { 3, 3 } }, { 5, 1 });
	pointTo(game, 9, 2);
	press(game, Key::Space);
	CHECK(names(game.mine) == "9.2 13.3");
	CHECK(game.seat() == 1);
	CHECK(game.count.passes == 0);

	press(game, Key::Right);
	CHECK(game.you.at == 1);
	press(game, Key::Up);
	CHECK(game.you.on == &game.stock);
	press(game, Key::Space);
	CHECK(game.mine.held() == 3);
	CHECK(game.you.on == &game.stock);
	CHECK(game.seat() == 1);
}

TEST_CASE("a click on a card plays it")
{
	Game game(3);
	begin(game, { { 9, 1 }, { 5, 3 } }, { { 3, 3 } }, { 5, 1 });
	game.mouse(game.mine.position + sf::Vector2f{ 20, 30 });
	play(game, 1);
	game.click(sf::Mouse::Button::Left, true);
	game.click(sf::Mouse::Button::Left, false);
	CHECK(names(game.discard) == "5.1 9.1");
}

TEST_CASE("an eight goes on anything, and its player names the suit to follow")
{
	Game game(3);
	begin(game, { { 6, 1 }, { 8, 3 }, { 2, 4 } }, { { 3, 1 }, { 4, 4 } }, { 5, 1 });
	pointTo(game, 8, 3);
	press(game, Key::Space);
	CHECK(names(game.discard) == "5.1 8.3");
	CHECK(game.seat() == 1);
	CHECK(game.you.look == Player::Look::Calling);
	pointTo(game, 2, 4);
	press(game, Key::Space);
	CHECK(game.discard.called == 4);
	CHECK(game.called_.text == "diamonds");
	CHECK(game.seat() == 2);
	play(game, 66);
	CHECK(names(game.discard) == "5.1 8.3 4.4");
	CHECK(game.discard.called == 0);
}

TEST_CASE("the computer keeps its eights for last, and names the suit it holds most of")
{
	Game game(3);
	SECTION("a card of the suit it has more of")
	{
		begin(game, { { 5, 3 }, { 2, 4 }, { 3, 4 } }, { { 9, 1 }, { 3, 2 }, { 5, 2 }, { 8, 4 } }, { 5, 1 });
		pointTo(game, 5, 3);
		press(game, Key::Space);
		play(game, 66);
		CHECK(names(game.discard) == "5.1 5.3 5.2");
	}
	SECTION("an eight when no other goes")
	{
		begin(game, { { 5, 3 }, { 2, 4 }, { 3, 4 } }, { { 9, 1 }, { 3, 2 }, { 7, 2 }, { 8, 4 } }, { 5, 1 });
		pointTo(game, 5, 3);
		press(game, Key::Space);
		play(game, 66);
		CHECK(names(game.discard) == "5.1 5.3 8.4");
		CHECK(game.computer.look == Player::Look::Calling);
		play(game, 66);
		CHECK(game.discard.called == 2);
		CHECK(game.seat() == 1);
	}
}

TEST_CASE("an empty stock takes back what was laid, and with nothing left a player passes")
{
	Game game(3);
	begin(game, { { 13, 3 } }, { { 3, 3 } }, { 5, 1 });
	Card* const top = &card(game, 5, 1);
	game.discard.has.insert(game.discard.has.begin(), game.stock.has.begin(), game.stock.has.end());
	game.stock.has.clear();
	game.you.on = &game.stock;
	press(game, Key::Space);
	CHECK(game.discard.has == std::vector{ top });
	CHECK(game.stock.held() == 49);

	game.theirs.has.insert(game.theirs.has.end(), game.stock.has.begin(), game.stock.has.end());
	game.stock.has.clear();
	pointTo(game, 13, 3);
	press(game, Key::Space);
	CHECK(game.mine.held() == 1);
	CHECK(game.count.passes == 1);
	CHECK(game.seat() == 2);
}

TEST_CASE("the first out wins")
{
	Game game(3);
	begin(game, { { 5, 3 } }, { { 3, 3 } }, { 5, 1 });
	pointTo(game, 5, 3);
	press(game, Key::Space);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.winner.look == Winner::Look::You);
	press(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
}

TEST_CASE("0 lets the computer play for you too, to the end")
{
	Game game(3);
	press(game, Key::Num0);
	for (int i = 0; i < 36000 && game.screen() == Screen::Playing; ++i) { play(game, 1); }
	CHECK(game.screen() == Screen::Over);
	CHECK(game.mine.held() + game.theirs.held() + game.discard.held() + game.stock.held() == 52);
}
