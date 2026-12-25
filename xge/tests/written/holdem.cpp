// holdem.cpp
// XML Game Enholdeme
// author: beefviper
// date: Dec 25, 2026
//
// What holdem.xml written out by windows-cpp must do.

#include "holdem.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <initializer_list>
#include <string>
#include <utility>
#include <vector>

using holdem::Game;
using holdem::Screen;
using holdem::Card;
using holdem::Pile;
using holdem::Player;
using holdem::Hand;
using holdem::Result;
using holdem::Street;
using holdem::Winner;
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

	void press(Game& game, Key key)
	{
		tap(game, key);
		play(game, 1);
	}

	bool same(const std::vector<float>& numbers, const std::vector<float>& others) { return numbers == others; }

	std::vector<float> chips(const Game& game) { return { game.you.chips, game.cpu.chips, game.table.pot }; }

	// These cards for each, and these on the board as they come.
	void deal(Game& game, const Cards& yours, const Cards& theirs, const Cards& coming)
	{
		game.yours.has.clear();
		game.theirs.has.clear();
		game.stock.has.clear();
		for (Card& each : game.cards) { game.stock.has.push_back(&each); }
		const auto take = [&game](const std::pair<int, int>& which)
		{
			Card& each = card(game, which.first, which.second);
			REQUIRE(std::erase(game.stock.has, &each) == 1);
			return &each;
		};
		for (const auto& each : yours) { game.yours.has.push_back(take(each)); }
		for (const auto& each : theirs) { game.theirs.has.push_back(take(each)); }
		std::vector<Card*> next;
		for (const auto& each : coming) { next.push_back(take(each)); }
		game.stock.has.insert(game.stock.has.end(), next.rbegin(), next.rend());
		for (Card* each : game.yours.has) { each->look = Card::Look::Face; }
		for (Card* each : game.theirs.has) { each->look = Card::Look::Back; }
	}

	// The first hand: you have the button.
	void begin(Game& game, Key key = Key::Num1)
	{
		press(game, key);
		press(game, Key::Space);
		play(game, 30);
	}

	holdem::Best best(Game& game, const Cards& cards)
	{
		const Pile none;
		Pile pile;
		pile.with = &none;
		for (const auto& [rank, suit] : cards) { pile.has.push_back(&card(game, rank, suit)); }
		return pile.best();
	}

	bool allLook(const Pile& pile, Card::Look look)
	{
		return std::ranges::all_of(pile.has, [look](const Card* each) { return each->look == look; });
	}
}

TEST_CASE("holdem: the best five of seven make a hand, and the better one wins")
{
	Game game(1);
	const std::vector<Cards> kinds{
		{ { 1, 2 }, { 13, 3 }, { 2, 1 }, { 7, 4 }, { 9, 3 }, { 11, 2 }, { 4, 1 } },
		{ { 1, 2 }, { 1, 3 }, { 2, 1 }, { 7, 4 }, { 9, 3 }, { 11, 2 }, { 4, 1 } },
		{ { 1, 2 }, { 1, 3 }, { 2, 1 }, { 7, 4 }, { 9, 3 }, { 2, 2 }, { 4, 1 } },
		{ { 1, 2 }, { 1, 3 }, { 1, 1 }, { 7, 4 }, { 9, 3 }, { 11, 2 }, { 4, 1 } },
		{ { 1, 2 }, { 2, 3 }, { 3, 1 }, { 4, 4 }, { 5, 3 }, { 11, 2 }, { 11, 1 } },
		{ { 1, 2 }, { 2, 2 }, { 9, 2 }, { 4, 2 }, { 5, 3 }, { 11, 2 }, { 11, 1 } },
		{ { 1, 2 }, { 1, 3 }, { 11, 4 }, { 4, 4 }, { 5, 3 }, { 11, 2 }, { 11, 1 } },
		{ { 11, 3 }, { 1, 3 }, { 11, 4 }, { 4, 4 }, { 5, 3 }, { 11, 2 }, { 11, 1 } },
		{ { 10, 2 }, { 13, 2 }, { 12, 2 }, { 11, 2 }, { 1, 2 }, { 2, 3 }, { 3, 1 } },
	};
	for (std::size_t i = 0; i < kinds.size(); ++i)
	{
		CHECK(best(game, kinds[i]).pattern == static_cast<int>(i));
		if (i > 0) { CHECK(best(game, kinds[i]) > best(game, kinds[i - 1])); }
	}
	// five in a row from the ace are the lowest, and no row goes round
	CHECK(best(game, { { 2, 1 }, { 3, 2 }, { 4, 3 }, { 5, 4 }, { 6, 1 }, { 13, 1 }, { 13, 2 } }) > best(game, { { 1, 1 }, { 2, 2 }, { 3, 3 }, { 4, 4 }, { 5, 1 }, { 13, 3 }, { 13, 4 } }));
	CHECK(best(game, { { 12, 1 }, { 13, 1 }, { 1, 1 }, { 2, 1 }, { 3, 2 }, { 7, 2 }, { 8, 3 } }).pattern == 0);
	// the ace beside the pair
	CHECK(best(game, { { 9, 1 }, { 9, 2 }, { 1, 3 }, { 5, 4 }, { 3, 1 }, { 2, 1 }, { 7, 2 } }) > best(game, { { 9, 3 }, { 9, 4 }, { 13, 3 }, { 12, 4 }, { 3, 1 }, { 2, 1 }, { 7, 2 } }));
	// a row and a suit that are not the same five
	CHECK(best(game, { { 2, 1 }, { 3, 1 }, { 4, 1 }, { 5, 1 }, { 9, 1 }, { 6, 2 }, { 13, 3 } }).pattern == 5);
	// of three pairs the best two, then the highest of the rest
	CHECK(best(game, { { 4, 1 }, { 4, 2 }, { 9, 1 }, { 9, 2 }, { 6, 1 }, { 6, 2 }, { 12, 1 } }).worths == std::vector{ 9, 9, 6, 6, 12 });
	CHECK(best(game, { { 4, 1 }, { 4, 2 }, { 4, 3 }, { 9, 1 }, { 9, 2 }, { 9, 3 }, { 12, 1 } }).worths == std::vector{ 9, 9, 9, 4, 4 });
}

TEST_CASE("holdem: the blinds are paid and two cards each dealt")
{
	Game game(1);
	press(game, Key::Num1);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.hand.look == Hand::Look::Done);
	CHECK(game.stock.held() == 52);
	press(game, Key::Space);
	play(game, 30);
	CHECK(same(chips(game), { 495, 490, 15 }));
	CHECK(game.table.owed == 5);
	CHECK(game.yours.held() == 2);
	CHECK(game.theirs.held() == 2);
	CHECK(game.board.held() == 0);
	CHECK(game.stock.held() == 48);
	CHECK(allLook(game.yours, Card::Look::Face));
	CHECK(allLook(game.theirs, Card::Look::Back));
	CHECK(game.seat() == 1);
	CHECK(game.you.look == Player::Look::Act);
	CHECK(game.street.look == Street::Look::Preflop);
}

TEST_CASE("holdem: with aces the computer bets, and raises until only a call is left")
{
	Game game(1);
	begin(game);
	deal(game, { { 2, 1 }, { 7, 2 } }, { { 1, 1 }, { 1, 2 } }, { { 1, 3 }, { 1, 4 }, { 9, 1 }, { 5, 3 }, { 12, 4 } });
	CHECK(game.theirs.odds() > 75);
	CHECK(game.yours.odds() < 50);

	// a call; the computer takes a moment, and what you press meanwhile does nothing
	press(game, Key::Space);
	CHECK(same(chips(game), { 490, 490, 20 }));
	CHECK(game.seat() == 2);
	for (const Key key : { Key::Space, Key::W, Key::X }) { press(game, key); }
	play(game, 36);
	CHECK(same(chips(game), { 490, 490, 20 }));
	CHECK(game.hand.look == Hand::Look::Betting);
	play(game, 24);
	CHECK(same(chips(game), { 490, 480, 30 }));
	CHECK(game.table.owed == 10);
	CHECK(game.table.raises == 1);
	CHECK(game.seat() == 1);

	// the flop, where the other is first
	press(game, Key::Space);
	play(game, 6);
	CHECK(game.board.held() == 3);
	CHECK(game.street.look == Street::Look::Flop);
	CHECK(game.seat() == 2);
	CHECK(game.theirs.odds() == 100);
	play(game, 54);
	CHECK(same(chips(game), { 480, 470, 50 }));

	press(game, Key::W);
	play(game, 60);
	CHECK(game.table.raises == 3);
	CHECK(game.table.owed == 10);
	CHECK(game.you.look == Player::Look::Callonly);
	press(game, Key::W);
	CHECK(game.seat() == 1);
	press(game, Key::Space);
	play(game, 6);
	CHECK(same(chips(game), { 450, 450, 100 }));
	CHECK(game.table.bet == 20);
	CHECK(game.street.look == Street::Look::Turn);
	CHECK(game.board.held() == 4);

	// a fold gives it the pot, its cards unseen
	play(game, 60);
	press(game, Key::X);
	CHECK(same(chips(game), { 450, 550, 0 }));
	CHECK(game.hand.look == Hand::Look::Done);
	CHECK(game.result.look == Result::Look::Youfold);
	CHECK(allLook(game.theirs, Card::Look::Back));

	// the next hand it has the button; with little it does not pay a bet
	press(game, Key::Space);
	play(game, 30);
	CHECK(same(chips(game), { 440, 545, 15 }));
	CHECK(game.seat() == 2);
	deal(game, { { 1, 1 }, { 1, 2 } }, { { 2, 1 }, { 3, 2 } }, { { 1, 3 }, { 1, 4 }, { 9, 1 }, { 5, 3 }, { 12, 4 } });
	game.table.owed = 15;
	play(game, 54);
	CHECK(game.result.look == Result::Look::Cpufolds);
	CHECK(game.table.pot == 0);
	CHECK(game.you.chips + game.cpu.chips == 1000);
}

TEST_CASE("holdem: at the showdown the better hand takes the pot, and equals halve it")
{
	Game game(1);
	begin(game);
	const auto showdown = [&game](const Cards& yours, const Cards& theirs)
	{
		deal(game, yours, theirs, {});
		for (const auto& [rank, suit] : Cards{ { 2, 3 }, { 6, 4 }, { 7, 1 }, { 10, 2 }, { 12, 3 } })
		{
			std::erase(game.stock.has, &card(game, rank, suit));
			game.board.has.push_back(&card(game, rank, suit));
		}
		game.table.owed = 0;
		game.table.acted = 2;
		game.table.pot = 40;
		game.you.chips = 480;
		game.cpu.chips = 480;
		game.street.look = Street::Look::River;
		play(game, 6);
		CHECK(game.hand.look == Hand::Look::Done);
		CHECK(allLook(game.theirs, Card::Look::Face));
		CHECK(game.seat() == 1);
	};
	SECTION("yours")
	{
		showdown({ { 1, 1 }, { 1, 2 } }, { { 13, 2 }, { 13, 3 } });
		CHECK(same(chips(game), { 520, 480, 0 }));
		CHECK(game.result.look == Result::Look::Youwin);
		CHECK(game.yourchips.text == "you: 520 chips, a pair");
	}
	SECTION("the computer's")
	{
		showdown({ { 13, 2 }, { 13, 3 } }, { { 1, 1 }, { 1, 2 } });
		CHECK(same(chips(game), { 480, 520, 0 }));
		CHECK(game.result.look == Result::Look::Cpuwins);
	}
	SECTION("the same")
	{
		showdown({ { 1, 1 }, { 5, 2 } }, { { 1, 2 }, { 5, 3 } });
		CHECK(same(chips(game), { 500, 500, 0 }));
		CHECK(game.result.look == Result::Look::Split);
	}
}

TEST_CASE("holdem: short of what is owed you call with all you have, and the cards come")
{
	Game game(1);
	begin(game);
	deal(game, { { 1, 1 }, { 1, 2 } }, { { 13, 2 }, { 13, 3 } }, { { 2, 3 }, { 6, 4 }, { 7, 1 }, { 10, 2 }, { 12, 3 } });
	game.table.owed = 20;
	game.table.pot = 60;
	game.table.raises = 1;
	game.you.chips = 15;
	game.cpu.chips = 925;
	play(game, 1);
	CHECK(game.you.look == Player::Look::Allin);
	press(game, Key::Space);
	play(game, 12);
	CHECK(game.hand.look == Hand::Look::Done);
	CHECK(game.board.held() == 5);
	CHECK(same(chips(game), { 70, 930, 0 })); // what could not be matched went back
}

TEST_CASE("holdem: short of the big blind the match is lost, and a new one begins")
{
	Game game(1);
	begin(game);
	press(game, Key::X);
	game.you.chips = 5;
	game.cpu.chips = 995;
	play(game, 1);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.winner.look == Winner::Look::Computer);
	press(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
	CHECK(same(chips(game), { 500, 500, 0 }));
}

TEST_CASE("holdem: watched, the computer plays both, and no chip is lost")
{
	Game game(1);
	press(game, Key::Num0);
	int hands = 0;
	bool all = true;
	Hand::Look before = game.hand.look;
	for (int i = 0; i < 3600; ++i)
	{
		play(game, 1);
		all = all && game.you.chips + game.cpu.chips + game.table.pot == 1000;
		if (game.hand.look != before && game.hand.look == Hand::Look::Done) { ++hands; }
		before = game.hand.look;
	}
	CHECK(all);
	CHECK(hands > 2);
}
