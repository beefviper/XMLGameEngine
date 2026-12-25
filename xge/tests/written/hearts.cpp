// hearts.cpp
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026
//
// What hearts.xml written out by windows-cpp must do.

#include "hearts.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <array>
#include <functional>
#include <string>
#include <utility>
#include <vector>

using hearts::Game;
using hearts::Screen;
using hearts::Card;
using hearts::Pile;
using hearts::Player;
using hearts::Table;
using hearts::Winner;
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

	// These hands, the rest in the stock, and what was laid before: the turn is yours.
	void begin(Game& game, const std::array<Cards, 4>& hands, const Cards& laid = { { 2, 3 } })
	{
		press(game, Key::Num1);
		const auto players = playersOf(game);
		for (Player* player : players)
		{
			player->own->has.clear();
			player->own->selecting = false;
		}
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
		game.trick.laid.clear();
		for (const auto& [rank, suit] : laid) { game.trick.laid.push_back(&card(game, rank, suit)); }
		game.table.look = Table::Look::Playing;
		play(game, 1);
	}

	void point(Game& game, int at)
	{
		game.you.on = &game.mine;
		game.you.at = at;
		game.you.byMouse = false;
		play(game, 1);
	}

	void playCard(Game& game, int rank, int suit)
	{
		point(game, static_cast<int>(std::ranges::find(game.mine.has, &card(game, rank, suit)) - game.mine.has.begin()));
		press(game, Key::Space);
	}

	void untilFull(Game& game)
	{
		for (int i = 0; i < 300 && game.table.look != Table::Look::Full; ++i) { play(game, 1); }
	}

	using Numbers = std::vector<float>;

	Numbers scores(const Game& game) { return { game.you.score, game.west.score, game.north.score, game.east.score }; }

	// The hand is over, with that many points to each.
	void over(Game& game, const std::array<float, 4>& got)
	{
		const auto players = playersOf(game);
		for (std::size_t i = 0; i < 4; ++i) { players[i]->got = got[i]; }
		game.table.look = Table::Look::Playing;
		game.table.tricks = 13;
		play(game, 1);
	}

	float harm(const Card* card) { return card->points * 100 + static_cast<float>(card->worth); }
}

TEST_CASE("thirteen each, yours by suit, then by rank with the ace high")
{
	Game game(3);
	press(game, Key::Num1);
	CHECK(held(game) == std::vector{ 13, 13, 13, 13 });
	CHECK(std::ranges::all_of(game.mine.has, [](const Card* each) { return each->look == Card::Look::Face; }));
	CHECK(std::ranges::all_of(game.northcards.has, [](const Card* each) { return each->look == Card::Look::Back; }));
	CHECK(std::ranges::is_sorted(game.mine.has, {}, [](const Card* each) { return each->suit * 20 + each->worth; }));
	CHECK(card(game, 1, 4).worth == 14);
	CHECK(card(game, 12, 1).points == 13);
	CHECK(card(game, 3, 2).points == 1);
	CHECK(card(game, 3, 1).points == 0);
}

TEST_CASE("three are chosen to give away, and all go on together")
{
	Game game(3);
	press(game, Key::Num1);
	point(game, 0);
	press(game, Key::Space);
	CHECK(game.mine.has[0]->selected);
	point(game, 5);
	CHECK(game.mine.has[0]->position.y == game.mine.position.y - 24);
	point(game, 0);
	press(game, Key::Space);
	CHECK_FALSE(game.mine.has[0]->selected);

	// a click on nothing
	game.mouse({ 20, 660 });
	game.click(sf::Mouse::Button::Left, true);
	game.click(sf::Mouse::Button::Left, false);
	play(game, 1);
	CHECK(game.mine.selected() == 0);

	const std::vector given{ game.mine.has[2], game.mine.has[4], game.mine.has[6] };
	for (const int at : { 2, 4, 6 })
	{
		point(game, at);
		press(game, Key::Space);
	}
	CHECK(game.mine.selected() == 3);
	CHECK(game.seat() == 2);

	// your keys are off on another's turn; it gives its points away first, then its highest
	press(game, Key::Space);
	CHECK(game.mine.selected() == 3);
	std::vector<Card*> worst = game.westcards.has;
	std::ranges::sort(worst, std::ranges::greater{}, harm);
	play(game, 222);
	CHECK(game.westcards.selected() == 3);
	CHECK(std::ranges::all_of(worst.begin(), worst.begin() + 3, &Card::selected));

	play(game, 480);
	const auto has = [](const std::vector<Card*>& some, const Card* one) { return std::ranges::find(some, one) != some.end(); };
	CHECK(std::ranges::all_of(given, [&](const Card* each) { return has(game.westcards.has, each) || std::ranges::find(game.trick.laid, each) != game.trick.laid.end(); }));
	CHECK(std::ranges::none_of(game.cards, &Card::selected));
	const Card* const first = &card(game, 2, 3);
	CHECK((game.trick.laid.empty() ? has(game.mine.has, first) : game.trick.laid.front() == first));
}

TEST_CASE("no fourth may be chosen")
{
	Game game(3);
	press(game, Key::Num1);
	for (const int at : { 2, 4, 6 }) { game.mine.has[static_cast<std::size_t>(at)]->selected = true; }
	point(game, 8);
	press(game, Key::Space);
	CHECK(game.mine.selected() == 3);
}

TEST_CASE("the two of clubs opens, and the suit led is followed")
{
	Game game(3);
	begin(game, { Cards{ { 5, 1 }, { 1, 2 }, { 2, 3 }, { 9, 3 } }, { { 3, 3 }, { 4, 4 } }, { { 4, 3 }, { 5, 4 } }, { { 5, 3 }, { 6, 4 } } }, {});
	playCard(game, 9, 3);
	CHECK(game.trick.held() == 0);
	playCard(game, 2, 3);
	CHECK(names(game.trick) == "2.3");
	untilFull(game);
	CHECK(names(game.trick) == "2.3 3.3 4.3 5.3");
	CHECK(game.taker.text == "the trick: east's");
	CHECK(game.seat() == 0);
	play(game, 84);
	CHECK(game.table.tricks == 1);
	CHECK(game.trick.held() == 0);
	CHECK(game.stock.held() == 46);
	CHECK(game.seat() == 4);
}

TEST_CASE("no points on the first trick while another card may go")
{
	Game game(3);
	begin(game, { Cards{ { 6, 1 }, { 3, 3 } }, { { 12, 1 }, { 5, 2 }, { 4, 4 } }, { { 4, 3 } }, { { 5, 3 } } }, {});
	playCard(game, 3, 3);
	play(game, 66);
	CHECK(names(game.trick).starts_with("3.3 4.4"));
}

TEST_CASE("hearts lead only once one was laid, or with nothing else")
{
	Game game(3);
	SECTION("not yet")
	{
		begin(game, { Cards{ { 5, 1 }, { 5, 2 } }, { { 6, 1 } }, { { 7, 1 } }, { { 8, 1 } } });
		playCard(game, 5, 2);
		CHECK(names(game.mine) == "5.1 5.2");
		CHECK(game.seat() == 1);
		game.trick.laid.push_back(&card(game, 9, 2));
		playCard(game, 5, 2);
		CHECK(names(game.trick) == "5.2");
	}
	SECTION("nothing else")
	{
		begin(game, { Cards{ { 5, 2 }, { 6, 2 } }, { { 6, 1 } }, { { 7, 1 } }, { { 8, 1 } } });
		playCard(game, 5, 2);
		CHECK(names(game.trick) == "5.2");
	}
}

TEST_CASE("the computer gets rid of its worst, and else lays the highest that loses")
{
	Game game(3);
	begin(game, { Cards{ { 2, 4 }, { 10, 4 } }, { { 12, 1 }, { 1, 3 }, { 9, 2 } }, { { 3, 4 }, { 9, 4 }, { 12, 4 } }, { { 11, 4 }, { 13, 4 } } });
	playCard(game, 10, 4);
	untilFull(game);
	CHECK(names(game.trick) == "10.4 12.1 9.4 13.4");
	play(game, 90);
	CHECK(game.east.got == 13);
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

TEST_CASE("each one's points join its score, or all 26 go to the others")
{
	Game game(3);
	press(game, Key::Num1);
	over(game, { 1, 5, 7, 13 });
	CHECK(scores(game) == Numbers{ 1, 5, 7, 13 });
	CHECK(game.table.look == Table::Look::Done);
	press(game, Key::Space);
	play(game, 30);
	CHECK(game.table.look == Table::Look::Passing);
	CHECK(game.table.way_ == 2);
	CHECK(held(game) == std::vector{ 13, 13, 13, 13 });

	over(game, { 0, 26, 0, 0 });
	CHECK(scores(game) == Numbers{ 27, 5, 33, 39 });
	CHECK(game.message.look == hearts::Message::Look::Moon);

	// someone at 100: the lowest wins
	game.east.score = 100;
	play(game, 1);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.winner.look == Winner::Look::West);
	press(game, Key::Space);
	CHECK(scores(game) == Numbers{ 0, 0, 0, 0 });
}

TEST_CASE("with nobody playing the computer deals the next hand too")
{
	Game game(3);
	press(game, Key::Num0);
	for (int i = 0; i < 7200 && game.table.look != Table::Look::Done; ++i) { play(game, 1); }
	CHECK(game.table.look == Table::Look::Done);
	for (int i = 0; i < 210 && game.table.look != Table::Look::Passing; ++i) { play(game, 1); }
	CHECK(game.table.look == Table::Look::Passing);
	CHECK(game.table.way_ == 2);
}
