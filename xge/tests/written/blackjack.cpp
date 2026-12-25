// blackjack.cpp
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026
//
// What blackjack.xml written out by windows-cpp must do.

#include "blackjack.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <algorithm>
#include <cstddef>
#include <vector>

using blackjack::Game;
using blackjack::Screen;
using blackjack::Card;
using blackjack::Table;
using blackjack::Result;
using blackjack::Result2;
using blackjack::Sound;
using Key = sf::Keyboard::Key;
using Catch::Matchers::WithinAbs;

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

	void begin(Game& game)
	{
		press(game, Key::Num1);
		play(game, 1);
		REQUIRE(game.table.look == Table::Look::Betting);
	}

	// The next cards of the stock: these ranks, the first dealt first.
	void deal(Game& game, const std::vector<int>& ranks)
	{
		if (game.table.look == Table::Look::Done) { press(game, Key::Space); }
		auto& stock = game.stock.has;
		for (std::size_t i = 0; i < ranks.size(); ++i)
		{
			const auto left = stock.end() - static_cast<std::ptrdiff_t>(i);
			const auto found = std::find_if(stock.begin(), left, [&](const Card* card) { return card->rank == ranks[i]; });
			REQUIRE(found != left);
			std::iter_swap(found, left - 1);
		}
		press(game, Key::Space);
		play(game, 2);
	}

	Result::Look settled(Game& game)
	{
		for (int i = 0; i < 600 && game.table.look != Table::Look::Done; ++i) { play(game, 1); }
		return game.result.look;
	}
}

TEST_CASE("the bet is ten to a hundred")
{
	Game game(3);
	begin(game);
	CHECK(game.stock.held() == 52);
	CHECK(game.stock.has.back()->look == Card::Look::Back);
	press(game, Key::A);
	play(game, 1);
	CHECK(game.table.bet == 10);
	for (int i = 0; i < 12; ++i) { press(game, Key::D); }
	play(game, 1);
	CHECK(game.table.bet == 100);
}

TEST_CASE("the dealer's second card is hidden, and it draws to seventeen")
{
	Game game(3);
	begin(game);
	press(game, Key::D);
	deal(game, { 5, 6, 9, 10, 4, 1 });
	CHECK(game.table.look == Table::Look::Playing);
	CHECK(game.table.bank == 180);
	CHECK(game.player.worth() == 14);
	CHECK(game.dealer.worth() == 6);
	CHECK(game.dealer.top().look == Card::Look::Back);
	CHECK(game.player.has[1]->position.x == game.player.position.x + 48);
	press(game, Key::W);
	CHECK(game.player.worth() == 18);
	press(game, Key::S);
	CHECK(settled(game) == Result::Look::Win);
	CHECK(game.dealer.worth() == 17);
	CHECK(game.dealer.held() == 3);
	CHECK(game.table.bank == 220);
}

TEST_CASE("an ace is eleven, or one where that is too many")
{
	Game game(3);
	begin(game);
	deal(game, { 1, 7, 5, 10, 13 });
	CHECK(game.player.worth() == 16);
	press(game, Key::W);
	CHECK(game.player.held() == 3);
	CHECK(game.player.worth() == 16);
}

TEST_CASE("over twenty-one loses the bet, the dealer drawing nothing")
{
	Game game(3);
	begin(game);
	deal(game, { 10, 7, 6, 10, 12 });
	press(game, Key::W);
	CHECK(settled(game) == Result::Look::Bust);
	CHECK(game.table.bank == 190);
	CHECK(game.dealer.held() == 2);
}

TEST_CASE("blackjack is paid three to two, and insurance two to one")
{
	Game game(3);
	begin(game);
	press(game, Key::D);
	deal(game, { 1, 7, 13, 10 });
	CHECK(settled(game) == Result::Look::Blackjack);
	CHECK(game.table.bank == 230);
	CHECK(game.heard.back() == Sound::Blackjack);

	deal(game, { 10, 1, 9, 12 });
	CHECK(game.table.look == Table::Look::Insurance);
	press(game, Key::W);
	CHECK(settled(game) == Result::Look::Dealerjack);
	CHECK(game.table.bank == 230);
}

TEST_CASE("doubled down, one card more for twice the bet")
{
	Game game(3);
	begin(game);
	deal(game, { 6, 10, 5, 8, 10 });
	press(game, Key::D);
	CHECK(settled(game) == Result::Look::Win);
	CHECK(game.table.bank == 220);
}

TEST_CASE("a pair is split into two hands, each with its own bet")
{
	Game game(3);
	begin(game);
	deal(game, { 8, 10, 8, 9, 10, 13 });
	press(game, Key::A);
	CHECK(game.player.worth() == 18);
	CHECK(game.split.worth() == 18);
	CHECK(game.table.stake2 == 10);
	CHECK(game.splitpoints.text == "split 18");
	press(game, Key::S);
	CHECK(game.table.look == Table::Look::Playing2);
	press(game, Key::S);
	CHECK(settled(game) == Result::Look::Lose);
	CHECK(game.result2.look == Result2::Look::Lose);
	CHECK(game.table.bank == 180);
}

TEST_CASE("a wide hand lies closer together")
{
	Game game(3);
	begin(game);
	deal(game, { 1, 7, 1, 10, 2, 2, 2, 2, 3, 3 });
	for (int i = 0; i < 6; ++i) { press(game, Key::W); }
	REQUIRE(game.player.held() == 8);
	CHECK_THAT(game.player.top().position.x + 96, WithinAbs(game.player.position.x + 300, 0.01));
}

TEST_CASE("out of chips is the end")
{
	Game game(3);
	begin(game);
	game.table.bank = 5;
	play(game, 1);
	CHECK(game.screen() == Screen::Over);
	press(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
	CHECK(game.table.bank == 200);
}
