// klondike.cpp
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026
//
// What klondike.xml written out by windows-cpp must do.

#include "klondike.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <vector>

using klondike::Game;
using klondike::Screen;
using klondike::Card;
using klondike::Pile;
using klondike::Hand;
using klondike::Sound;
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

	Card& card(Game& game, int rank, int suit) { return game.cards[static_cast<std::size_t>((suit - 1) * 13 + rank - 1)]; }

	// Every card on a pile taken away, and these laid on it face up, the last on top.
	void lay(Game& game, Pile& pile, const std::vector<Card*>& laid)
	{
		const auto takeOut = [&laid](Pile& from) { std::erase_if(from.has, [&laid](Card* one) { return std::ranges::find(laid, one) != laid.end(); }); };
		takeOut(game.stock);
		takeOut(game.waste);
		for (Pile& one : game.foundations) { takeOut(one); }
		for (Pile& one : game.columns) { takeOut(one); }
		pile.has = laid;
		for (std::size_t i = 0; i < laid.size(); ++i)
		{
			laid[i]->look = Card::Look::Face;
			laid[i]->position = pile.position + pile.spread * static_cast<float>(i);
		}
	}

	void point(Game& game, const Thing& thing, float down = 5)
	{
		game.mouse(thing.position + sf::Vector2f{ 48, down });
		play(game, 1);
	}

	void press(Game& game, Key key)
	{
		tap(game, key);
		play(game, 1);
	}

	void click(Game& game, sf::Mouse::Button button, bool pressed)
	{
		game.click(button, pressed);
		play(game, 1);
	}

	int along(const Card* card, const Pile& pile) { return static_cast<int>(card->position.x - pile.position.x); }
}

TEST_CASE("a new deal has a staircase, only the last of each up")
{
	Game game(3);
	press(game, Key::D);
	press(game, Key::Num1);
	REQUIRE(game.screen() == Screen::Playing);
	CHECK(game.stock.held() == 24);
	for (std::size_t i = 0; i < game.columns.size(); ++i)
	{
		const Pile& column = game.columns[i];
		CHECK(column.held() == static_cast<int>(i) + 1);
		CHECK(column.hidden() == static_cast<int>(i));
		CHECK(column.has.back()->look == Card::Look::Face);
	}
	CHECK(game.columns[6].has[6]->position.y == game.columns[6].position.y + 6 * 9);

	// three at a time, those three spread; taken back, and turned again
	press(game, Key::Space);
	press(game, Key::Space);
	CHECK(game.stock.held() == 18);
	std::vector<int> spread;
	for (const Card* one : game.waste.has) { spread.push_back(along(one, game.waste)); }
	CHECK(spread == std::vector{ 0, 0, 0, 0, 24, 48 });
	press(game, Key::U);
	CHECK(game.stock.held() == 21);
	CHECK(game.waste.held() == 3);
	CHECK(game.stock.has.back()->look == Card::Look::Back);

	// the stock used up, the waste is turned over again
	for (int i = 0; i < 7; ++i) { press(game, Key::Space); }
	CHECK(game.stock.held() == 0);
	const Card* last = game.waste.has.front();
	press(game, Key::Space);
	CHECK(game.stock.held() == 24);
	CHECK(game.stock.has.back() == last);
}

TEST_CASE("a run is dragged onto what takes it, and what lay under it turns up")
{
	Game game(3);
	press(game, Key::Num1);
	Card& queen = card(game, 12, 2);
	Card& jack = card(game, 11, 3);
	Card& five = card(game, 5, 1);
	auto& columns = game.columns;
	lay(game, columns[0], { &card(game, 13, 1) });
	lay(game, columns[1], { &five, &queen, &jack });
	five.look = Card::Look::Back;

	point(game, queen);
	click(game, sf::Mouse::Button::Left, true);
	CHECK(game.hand.held == std::vector{ &queen, &jack });
	point(game, columns[0], 60);
	CHECK(jack.position.y == queen.position.y + 32);
	click(game, sf::Mouse::Button::Left, false);
	CHECK(columns[0].has == std::vector{ &card(game, 13, 1), &queen, &jack });
	CHECK(game.hand.look == Hand::Look::Free);
	CHECK(five.look == Card::Look::Face);
	CHECK(jack.position.y == columns[0].position.y + 64);
	CHECK(game.heard == std::vector{ Sound::Card, Sound::Card });

	press(game, Key::U);
	CHECK(columns[0].held() == 1);
	CHECK(columns[1].held() == 3);
	CHECK(five.look == Card::Look::Back);

	// let go where it is not taken, it goes back; an empty column takes a king only
	point(game, jack);
	click(game, sf::Mouse::Button::Left, true);
	point(game, columns[0], 60);
	click(game, sf::Mouse::Button::Left, false);
	CHECK(columns[1].has.back() == &jack);
	CHECK(game.hand.look == Hand::Look::Free);
	lay(game, columns[2], {});
	point(game, jack);
	press(game, Key::Space);
	point(game, columns[2]);
	press(game, Key::Space);
	CHECK(game.hand.look == Hand::Look::Held);
	press(game, Key::U);
	CHECK(columns[1].has.back() == &jack);
	CHECK(game.hand.look == Hand::Look::Free);
	CHECK(game.hand.held.empty());
}

TEST_CASE("the right button sends an ace home, then its two, and no three")
{
	Game game(3);
	press(game, Key::Num1);
	Pile& column = game.columns[3];
	lay(game, column, { &card(game, 4, 4), &card(game, 2, 4), &card(game, 1, 4) });
	for (const int left : { 2, 1, 1 })
	{
		point(game, *column.has.back());
		click(game, sf::Mouse::Button::Right, true);
		click(game, sf::Mouse::Button::Right, false);
		CHECK(column.held() == left);
	}
	CHECK(game.foundations[0].has == std::vector{ &card(game, 1, 4), &card(game, 2, 4) });
}

TEST_CASE("all turned up, the rest goes home by itself")
{
	Game game(3);
	press(game, Key::Num1);
	for (int suit = 1; suit <= 4; ++suit)
	{
		const auto at = static_cast<std::size_t>(suit);
		std::vector<Card*> home;
		for (int rank = 1; rank <= 11; ++rank) { home.push_back(&card(game, rank, suit)); }
		lay(game, game.foundations[at - 1], home);
		lay(game, game.columns[at], { &card(game, 13, suit), &card(game, 12, suit) });
	}
	play(game, 100);
	CHECK(game.screen() == Screen::Over);
	CHECK(game.heard.back() == Sound::Win);
	press(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
}
