// spades.cpp
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026
//
// What spades.xml written out by windows-cpp must do.

#include "spades.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <array>
#include <string>
#include <utility>
#include <vector>

using spades::Game;
using spades::Screen;
using spades::Card;
using spades::Pile;
using spades::Player;
using spades::Table;
using spades::Winner;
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

	std::vector<int> held(const Game& game)
	{
		return { game.mine.held(), game.westcards.held(), game.northcards.held(), game.eastcards.held() };
	}

	std::array<Player*, 4> playersOf(Game& game) { return { &game.you, &game.west, &game.north, &game.east }; }

	void bid(Game& game, const std::array<float, 4>& bids, const std::array<float, 4>& won)
	{
		const auto players = playersOf(game);
		for (std::size_t i = 0; i < 4; ++i)
		{
			players[i]->bid = bids[i];
			players[i]->won = won[i];
		}
	}

	// These hands, the rest in the stock, once a heart was laid: the turn is yours.
	void begin(Game& game, const std::array<Cards, 4>& hands)
	{
		press(game, Key::Num1);
		play(game, 30);
		const auto players = playersOf(game);
		for (Player* player : players) { player->own->has.clear(); }
		game.trick.has.clear();
		game.stock.has.clear();
		for (Card& each : game.cards) { game.stock.has.push_back(&each); }
		for (std::size_t i = 0; i < 4; ++i)
		{
			for (const auto& [rank, suit] : hands[i])
			{
				Card& dealt = card(game, rank, suit);
				std::erase(game.stock.has, &dealt);
				dealt.look = *players[i]->own->shows;
				players[i]->own->has.push_back(&dealt);
			}
		}
		game.trick.laid = { &card(game, 2, 3) };
		bid(game, { 3, 3, 3, 3 }, {});
		game.westplays.look = spades::Westplays::Look::Taker;
		game.northplays.look = spades::Northplays::Look::Taker;
		game.eastplays.look = spades::Eastplays::Look::Taker;
		game.table.tricks = 0;
		game.table.first = 1;
		game.table.look = Table::Look::Bid;
		press(game, Key::Space);
	}

	void playCard(Game& game, int rank, int suit)
	{
		game.you.on = &game.mine;
		game.you.at = static_cast<int>(std::ranges::find(game.mine.has, &card(game, rank, suit)) - game.mine.has.begin());
		play(game, 1);
		press(game, Key::Space);
	}

	void untilFull(Game& game)
	{
		for (int i = 0; i < 300 && game.table.look != Table::Look::Full; ++i) { play(game, 1); }
	}

	using Score = std::vector<float>;

	// What the sides have, and their bags, after a hand of these bids and tricks.
	Score score(Game& game, const std::array<float, 4>& bids, const std::array<float, 4>& won)
	{
		bid(game, bids, won);
		game.table.usbid = bids[0] + bids[2];
		game.table.thembid = bids[1] + bids[3];
		game.table.look = Table::Look::Playing;
		game.table.tricks = 13;
		play(game, 1);
		return { game.table.us, game.table.usbags, game.table.them, game.table.thembags };
	}
}

TEST_CASE("thirteen each, and each bids what its cards look good for")
{
	Game game(3);
	press(game, Key::Num1);
	play(game, 30);
	CHECK(game.table.look == Table::Look::Bid);
	CHECK(held(game) == std::vector{ 13, 13, 13, 13 });
	CHECK(std::ranges::all_of(game.mine.has, [](const Card* each) { return each->look == Card::Look::Face; }));
	CHECK(std::ranges::all_of(game.northcards.has, [](const Card* each) { return each->look == Card::Look::Back; }));
	CHECK(card(game, 1, 4).worth == 14);
	CHECK(game.west.bid == game.westcards.tricks());
	CHECK(game.you.bid == std::max(game.mine.tricks(), 1.0f));
	CHECK(game.seat() == 0);
}

TEST_CASE("what a hand is good for")
{
	const auto tricks = [](const Cards& hand)
	{
		Game game(3);
		begin(game, { hand, Cards{}, Cards{}, Cards{} });
		return game.mine.tricks();
	};
	CHECK(tricks({ { 2, 2 }, { 3, 2 }, { 4, 3 }, { 5, 3 }, { 6, 4 }, { 7, 4 } }) == 0);
	CHECK(tricks({ { 1, 2 }, { 13, 2 }, { 12, 2 }, { 4, 3 }, { 5, 3 }, { 6, 4 }, { 7, 4 } }) == 3);
	CHECK(tricks({ { 1, 1 }, { 13, 1 }, { 4, 1 }, { 5, 1 }, { 6, 1 }, { 4, 3 }, { 5, 3 }, { 6, 4 }, { 7, 4 } }) == 5);
}

TEST_CASE("your bid is from none to thirteen, and then the sides' are added")
{
	Game game(3);
	press(game, Key::Num1);
	play(game, 30);
	for (int i = 0; i < 15; ++i) { press(game, Key::S); }
	play(game, 1);
	CHECK(game.you.bid == 0);
	for (int i = 0; i < 15; ++i) { press(game, Key::Up); }
	play(game, 1);
	CHECK(game.you.bid == 13);
	press(game, Key::Space);
	CHECK(game.table.look == Table::Look::Playing);
	CHECK(game.table.usbid == 13 + game.north.bid);
	CHECK(game.table.thembid == game.west.bid + game.east.bid);
	CHECK(game.seat() == 1);
	press(game, Key::Up);
	CHECK(game.you.bid == 13);
}

TEST_CASE("the suit led is followed, and spades lead only once one was laid")
{
	Game game(3);
	begin(game, { Cards{ { 5, 1 }, { 9, 3 }, { 5, 4 } }, { { 3, 3 }, { 6, 1 } }, { { 4, 3 }, { 7, 1 } }, { { 5, 3 }, { 8, 1 } } });
	playCard(game, 5, 1);
	CHECK(game.trick.held() == 0);
	playCard(game, 9, 3);
	untilFull(game);
	CHECK(names(game.trick) == "9.3 3.3 4.3 5.3");
	CHECK(game.taker.text == "the trick: yours");
	play(game, 84);
	CHECK(game.table.tricks == 1);
	CHECK(game.you.won == 1);
	CHECK(game.stock.held() == 47);
	CHECK(game.seat() == 1);

	game.trick.laid.push_back(&card(game, 9, 1));
	playCard(game, 5, 1);
	CHECK(names(game.trick) == "5.1");
}

TEST_CASE("spades lead when nothing else is held")
{
	Game game(3);
	begin(game, { Cards{ { 5, 1 }, { 6, 1 } }, { { 9, 1 } }, { { 7, 1 } }, { { 8, 1 } } });
	playCard(game, 5, 1);
	CHECK(names(game.trick) == "5.1");
}

TEST_CASE("the computer trumps what it cannot follow, but leaves its partner's trick alone")
{
	Game game(3);
	SECTION("a spade takes it")
	{
		begin(game, { Cards{ { 2, 4 }, { 10, 4 } }, { { 3, 1 }, { 9, 2 } }, { { 6, 1 }, { 8, 2 } }, { { 11, 4 }, { 13, 4 } } });
		playCard(game, 10, 4);
		untilFull(game);
		CHECK(names(game.trick) == "10.4 3.1 6.1 11.4");
		play(game, 90);
		CHECK(game.north.won == 1);
		CHECK(game.west.won == 0);
	}
	SECTION("it is yours already")
	{
		begin(game, { Cards{ { 2, 4 }, { 1, 4 } }, { { 3, 4 }, { 9, 2 } }, { { 6, 1 }, { 8, 2 } }, { { 11, 4 }, { 13, 4 } } });
		playCard(game, 1, 4);
		untilFull(game);
		CHECK(names(game.trick) == "1.4 3.4 8.2 11.4");
	}
}

TEST_CASE("one that bid none keeps out of the trick")
{
	Game game(3);
	begin(game, { Cards{ { 2, 4 }, { 10, 4 } }, { { 3, 4 }, { 9, 4 }, { 13, 4 } }, { { 4, 4 } }, { { 5, 4 } } });
	game.westplays.look = spades::Westplays::Look::Ducker;
	playCard(game, 10, 4);
	play(game, 66);
	CHECK(names(game.trick).starts_with("10.4 9.4"));
}

TEST_CASE("a click on a card plays it")
{
	Game game(3);
	begin(game, { Cards{ { 2, 4 }, { 10, 4 } }, { { 3, 4 } }, { { 4, 4 } }, { { 5, 4 } } });
	game.mouse(game.mine.position + sf::Vector2f{ 10, 30 });
	play(game, 1);
	game.click(sf::Mouse::Button::Left, true);
	game.click(sf::Mouse::Button::Left, false);
	CHECK(names(game.trick) == "2.4");
}

TEST_CASE("a hand is scored by what each bid and took")
{
	Game game(3);
	press(game, Key::Num1);
	play(game, 30);
	SECTION("ten a trick bid, and one more each bag")
	{
		CHECK(score(game, { 3, 4, 2, 3 }, { 4, 4, 2, 3 }) == Score{ 51, 1, 70, 0 });
		CHECK(game.table.look == Table::Look::Done);
		press(game, Key::Space);
		play(game, 30);
		CHECK(game.table.look == Table::Look::Bid);
		CHECK(game.table.first == 2);
		CHECK(held(game) == std::vector{ 13, 13, 13, 13 });
		press(game, Key::Space);
		CHECK(game.seat() == 2);
	}
	SECTION("ten lost for each when it is not made")
	{
		CHECK(score(game, { 5, 4, 2, 3 }, { 4, 4, 2, 3 }) == Score{ -70, 0, 70, 0 });
	}
	SECTION("a hundred for a bid of none, kept or lost")
	{
		CHECK(score(game, { 0, 4, 4, 0 }, { 0, 4, 7, 2 }) == Score{ 143, 3, -58, 2 });
	}
	SECTION("ten bags cost a hundred")
	{
		game.table.usbags = 9;
		score(game, { 3, 4, 2, 3 }, { 4, 4, 2, 3 });
		play(game, 1);
		CHECK(game.table.us == -49);
		CHECK(game.table.usbags == 0);
	}
	SECTION("at 500 the same goes on")
	{
		game.table.us = 500;
		game.table.them = 481;
		CHECK(score(game, { 3, 4, 2, 3 }, { 3, 4, 3, 3 }) == Score{ 551, 1, 551, 0 });
		play(game, 1);
		CHECK(game.screen() == Screen::Playing);
	}
	SECTION("and the higher wins")
	{
		game.table.us = 400;
		game.table.them = 431;
		score(game, { 3, 4, 2, 3 }, { 3, 3, 3, 4 });
		play(game, 1);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.winner.look == Winner::Look::Them);
	}
}

TEST_CASE("with nobody playing the computer bids and plays for you")
{
	Game game(3);
	press(game, Key::Num0);
	play(game, 4800);
	CHECK(game.table.first >= 2);
	CHECK(game.table.us != 0);
	CHECK(game.table.them != 0);
}
