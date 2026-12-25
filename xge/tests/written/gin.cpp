// gin.cpp
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026
//
// What gin.xml written out by windows-cpp must do.

#include "gin.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <initializer_list>
#include <string>
#include <utility>
#include <vector>

using gin::Game;
using gin::Screen;
using gin::Card;
using gin::Pile;
using gin::Player;
using gin::Table;
using gin::Message;
using gin::Winner;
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

	// These hands and this turned up, the rest in the stock: your turn, to draw.
	void begin(Game& game, const Cards& yours, const Cards& norths, std::pair<int, int> up)
	{
		press(game, Key::Num1);
		play(game, 30);
		for (Pile* pile : { &game.mine, &game.northcards, &game.discard, &game.stock }) { pile->has.clear(); }
		for (Card& each : game.cards)
		{
			each.position = game.stock.position;
			game.stock.has.push_back(&each);
		}
		const std::initializer_list<std::pair<Pile&, Cards>> dealt{ { game.mine, yours }, { game.northcards, norths }, { game.discard, { up } } };
		for (const auto& [pile, cards] : dealt)
		{
			for (const auto& [rank, suit] : cards)
			{
				Card& each = card(game, rank, suit);
				REQUIRE(std::erase(game.stock.has, &each) == 1);
				each.look = *pile.shows;
				each.position = pile.position;
				pile.has.push_back(&each);
			}
		}
		play(game, 1);
	}

	void point(Game& game, Pile& pile, int at)
	{
		game.you.on = &pile;
		game.you.at = at;
		game.you.byMouse = false;
		play(game, 1);
	}

	void draw(Game& game, Pile& pile)
	{
		point(game, pile, pile.held() - 1);
		press(game, Key::Space);
	}

	void letGo(Game& game, int rank, int suit, Key key = Key::Space)
	{
		point(game, game.mine, static_cast<int>(std::ranges::find(game.mine.has, &card(game, rank, suit)) - game.mine.has.begin()));
		press(game, key);
		play(game, 1);
	}

	bool has(Game& game, const Pile& pile, int rank, int suit)
	{
		return std::ranges::find(pile.has, &card(game, rank, suit)) != pile.has.end();
	}

	bool allLook(const Pile& pile, Card::Look look)
	{
		return std::ranges::all_of(pile.has, [look](const Card* each) { return each->look == look; });
	}

	const Cards nine{ { 3, 2 }, { 4, 2 }, { 5, 2 }, { 7, 1 }, { 7, 2 }, { 7, 4 }, { 9, 3 }, { 10, 3 }, { 11, 3 } };
	const Cards high{ { 1, 1 }, { 3, 1 }, { 5, 1 }, { 9, 4 }, { 11, 4 }, { 13, 3 }, { 2, 4 }, { 4, 3 }, { 6, 3 }, { 8, 2 } };

	Cards nineAnd(int rank, int suit)
	{
		Cards all = nine;
		all.emplace_back(rank, suit);
		return all;
	}
}

TEST_CASE("gin: ten each, yours face up, and one turned up")
{
	Game game(1);
	press(game, Key::Num1);
	play(game, 30);
	CHECK(game.mine.held() == 10);
	CHECK(game.northcards.held() == 10);
	CHECK(game.discard.held() == 1);
	CHECK(game.stock.held() == 31);
	CHECK(allLook(game.mine, Card::Look::Face));
	CHECK(allLook(game.northcards, Card::Look::Back));
	CHECK(game.seat() == 1);
	CHECK(game.you.look == Player::Look::Draw);
	CHECK(game.north.look == Player::Look::Waiting);
}

TEST_CASE("gin: the cards lie in the melds that leave the least")
{
	Game game(1);
	// the sevens or a run with one of them, and the run of hearts with the ace over
	begin(game, { { 5, 2 }, { 6, 2 }, { 7, 2 }, { 7, 1 }, { 7, 4 }, { 11, 1 }, { 12, 1 }, { 13, 1 }, { 1, 4 }, { 2, 1 } }, high, { 13, 4 });
	draw(game, game.discard);
	CHECK(game.mine.deadwood == 14);
	letGo(game, 13, 4);
	CHECK(game.mine.deadwood == 14);
	const std::string all = names(game.mine);
	CHECK(all.substr(all.size() - 15) == "2.1 5.2 6.2 1.4");
}

TEST_CASE("gin: the ace is below the two, not above the king, and a run is of one suit")
{
	Game game(1);
	begin(game, { { 12, 1 }, { 13, 1 }, { 1, 1 }, { 4, 2 }, { 5, 2 }, { 6, 4 }, { 9, 2 }, { 10, 3 }, { 2, 3 }, { 8, 1 } }, { { 3, 1 }, { 5, 1 } }, { 10, 2 });
	draw(game, game.discard);
	letGo(game, 10, 2);
	CHECK(game.mine.deadwood == 65);
}

TEST_CASE("gin: a card is drawn, then one is let go of")
{
	Game game(1);
	begin(game, nineAnd(13, 4), high, { 2, 1 });
	letGo(game, 13, 4); // not before a draw
	CHECK(game.mine.held() == 10);
	CHECK(game.you.look == Player::Look::Draw);

	draw(game, game.discard);
	CHECK(game.mine.held() == 11);
	CHECK(game.mine.deadwood == 2); // of the best ten
	CHECK(game.you.look == Player::Look::Discard);
	CHECK(game.table.look == Table::Look::Discarding);

	letGo(game, 13, 4);
	CHECK(names(game.discard) == "13.4");
	CHECK(game.seat() == 2);
	CHECK(game.north.look == Player::Look::Draw);
}

TEST_CASE("gin: north draws the discard when that melds")
{
	Game game(1);
	begin(game, nineAnd(6, 4), { { 4, 4 }, { 5, 4 }, { 1, 1 }, { 3, 1 }, { 9, 1 }, { 11, 1 }, { 13, 3 }, { 2, 3 }, { 4, 3 }, { 8, 2 } }, { 12, 2 });
	draw(game, game.discard);
	letGo(game, 6, 4);
	play(game, 180);
	CHECK(has(game, game.northcards, 6, 4));
	CHECK(game.northcards.held() == 10);
	CHECK(game.northcards.deadwood == 37);
	CHECK(names(game.discard) == "11.1"); // it leaves the least without it
	CHECK(game.seat() == 1);

	letGo(game, 7, 1); // you draw first again
	CHECK(game.mine.held() == 10);
	CHECK(game.you.look == Player::Look::Draw);
}

TEST_CASE("gin: north draws from the stock when the discard is of no use")
{
	Game game(1);
	begin(game, nineAnd(13, 4), { { 1, 1 }, { 2, 2 }, { 3, 3 }, { 1, 4 }, { 2, 4 }, { 3, 4 }, { 4, 1 }, { 5, 3 }, { 6, 3 }, { 7, 3 } }, { 2, 1 });
	draw(game, game.discard);
	letGo(game, 13, 4);
	play(game, 72);
	CHECK(names(game.discard) == "13.4");
	CHECK(game.northcards.held() == 11);
	CHECK(game.stock.held() == 30);
}

TEST_CASE("gin: a knock at ten or less scores the difference")
{
	Game game(1);
	SECTION("nothing to lay off")
	{
		begin(game, nineAnd(13, 4), high, { 2, 1 });
		draw(game, game.discard);
		letGo(game, 13, 4, Key::K);
		CHECK(game.you.score == 56);
		CHECK(game.table.look == Table::Look::Done);
		CHECK(game.message.look == Message::Look::Youknock);
		CHECK(allLook(game.northcards, Card::Look::Face));
		CHECK(game.seat() == 0);
	}
	SECTION("north lays off onto your melds")
	{
		begin(game, nineAnd(13, 4), { { 6, 2 }, { 7, 3 }, { 12, 3 }, { 13, 3 }, { 1, 1 }, { 3, 1 }, { 5, 1 }, { 9, 4 }, { 2, 4 }, { 4, 3 } }, { 2, 1 });
		draw(game, game.discard);
		letGo(game, 13, 4, Key::K);
		CHECK(game.northcards.laidOff(game.mine) == 24);
		CHECK(game.you.score == 22);
	}
	SECTION("gin")
	{
		begin(game, nineAnd(12, 3), high, { 6, 1 });
		draw(game, game.discard);
		game.northcards.deadwood = 58; // of those it was given above
		letGo(game, 6, 1, Key::K);
		CHECK(game.you.score == 83);
		CHECK(game.message.look == Message::Look::Yougin);
	}
	SECTION("an undercut")
	{
		begin(game, nineAnd(13, 4), { { 1, 1 }, { 1, 2 }, { 1, 3 }, { 2, 1 }, { 2, 2 }, { 2, 4 }, { 3, 1 }, { 3, 3 }, { 3, 4 }, { 4, 4 } }, { 9, 1 });
		draw(game, game.discard);
		letGo(game, 13, 4, Key::K);
		CHECK(game.you.score == 0);
		CHECK(game.north.score == 30);
		CHECK(game.message.look == Message::Look::Youcut);
	}
	SECTION("with too much left it is only a discard")
	{
		begin(game, high, nineAnd(13, 4), { 2, 1 });
		draw(game, game.discard);
		letGo(game, 13, 3, Key::K);
		CHECK(game.table.look == Table::Look::Drawing);
		CHECK(game.seat() == 2);
		CHECK(game.you.score == 0);
	}
}

TEST_CASE("gin: north knocks as soon as it can")
{
	Game game(1);
	begin(game, high, nineAnd(13, 4), { 2, 1 });
	draw(game, game.discard);
	letGo(game, 13, 3);
	play(game, 195);
	CHECK(game.table.look == Table::Look::Done);
	CHECK(game.north.score > 0);
}

TEST_CASE("gin: with two cards left in the stock nobody scores, and space deals the next hand")
{
	Game game(1);
	begin(game, nineAnd(13, 4), high, { 2, 1 });
	game.stock.has.resize(2);
	play(game, 1);
	CHECK(game.table.look == Table::Look::Done);
	CHECK(game.message.look == Message::Look::Void);
	CHECK(game.you.score + game.north.score == 0);

	press(game, Key::Space);
	play(game, 30);
	CHECK(game.table.look == Table::Look::Drawing);
	CHECK(game.mine.held() == 10);
	CHECK(game.stock.held() == 31);
	CHECK(game.seat() == 2); // the first goes in turns
}

TEST_CASE("gin: the mouse draws and lets go")
{
	Game game(1);
	begin(game, nineAnd(13, 4), high, { 2, 1 });
	const auto click = [&game](sf::Vector2f at)
	{
		game.mouse(at);
		game.click(sf::Mouse::Button::Left, true);
		game.click(sf::Mouse::Button::Left, false);
		play(game, 3);
	};
	click(game.discard.position + sf::Vector2f{ 20, 30 });
	CHECK(game.mine.held() == 11);
	click(card(game, 13, 4).position + sf::Vector2f{ 10, 60 });
	CHECK(names(game.discard) == "13.4");
}

TEST_CASE("gin: at 100 after a hand the higher score wins")
{
	Game game(1);
	begin(game, nineAnd(13, 4), high, { 2, 1 });
	game.you.score = 60;
	draw(game, game.discard);
	letGo(game, 13, 4, Key::K);
	play(game, 1);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.winner.look == Winner::Look::You);
}

TEST_CASE("gin: with nobody there the computer plays your cards too")
{
	Game game(1);
	press(game, Key::Num0);
	play(game, 1200);
	CHECK((game.discard.held() > 4 || game.you.score + game.north.score > 0));
}
