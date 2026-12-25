// crumbs.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What crumbs.xml written out by windows-cpp must do.

#include "crumbs.h"

#include <catch2/catch_test_macros.hpp>

using crumbs::Game;
using crumbs::Screen;
using crumbs::Cat;
using crumbs::Mode;
using crumbs::Treat;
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

	void begin(Game& game)
	{
		tap(game, Key::Num1);
		play(game, 260);
	}

	void put(Thing& thing, const Thing& at)
	{
		thing.position = at.position + at.size / 2.0f - thing.size / 2.0f;
		thing.velocity = {};
		thing.walk = {};
	}

	bool near(const Thing& one, const Thing& other, float far)
	{
		return (one.position + one.size / 2.0f - other.position - other.size / 2.0f).length() < far;
	}
}

TEST_CASE("a game of crumbs begins behind GET READY", "[crumbs]")
{
	Game game(1);
	tap(game, Key::Num1);
	CHECK(game.screen() == Screen::Ready);
	CHECK(game.crumbs.size() == 280);
	CHECK(game.cheese.size() == 4);
	play(game, 260);
	CHECK(game.screen() == Screen::Playing);
	CHECK(game.mouse_.velocity.x == -120);
	CHECK(game.livesvalue.text == "LIVES 3");
}

TEST_CASE("a key held through GET READY counts", "[crumbs]")
{
	Game game(1);
	tap(game, Key::Num1);
	game.key(Key::Right, true);
	begin(game);
	play(game, 2);
	CHECK(game.mouse_.velocity.x == 120);
}

TEST_CASE("a crumb eaten counts ten, and the cats come out by the crumbs", "[crumbs]")
{
	Game game(1);
	begin(game);
	put(game.mouse_, game.crumbs.front());
	play(game, 1);
	CHECK(game.status.score == 10);
	CHECK(game.status.eaten == 1);
	CHECK_FALSE(game.crumbs.front().visible);
	CHECK(game.status.released == 1);
	CHECK_FALSE(game.patch.path);
	game.status.eaten = 30;
	play(game, 1);
	CHECK(game.status.released == 2);
	CHECK(game.patch.path);
	CHECK_FALSE(game.socks.path);
}

TEST_CASE("the waves say how long the cats scatter and chase", "[crumbs]")
{
	Game game(1);
	begin(game);
	CHECK(game.schedule.held() == 7);
	CHECK(game.schedule.top().seconds == 7);
	game.mouse_.visible = false; // nothing for them to catch
	play(game, 7 * 60 - 10);
	CHECK(game.mode.look == Mode::Look::Scatter);
	play(game, 20);
	CHECK(game.mode.look == Mode::Look::Chase);
	CHECK(game.schedule.held() == 6);
	CHECK(game.schedule.top().seconds == 20);
	play(game, 20 * 60);
	CHECK(game.mode.look == Mode::Look::Scatter);
}

TEST_CASE("cheese frightens the cats, and one chased off goes home as its eyes", "[crumbs]")
{
	Game game(1);
	begin(game);
	put(game.mouse_, game.cheese.front());
	play(game, 1);
	CHECK(game.status.score == 50);
	CHECK(game.ginger.look == Cat::Look::Scared);
	CHECK(game.socks.look == Cat::Look::Scared);
	put(game.mouse_, game.ginger);
	play(game, 1);
	CHECK(game.status.score == 250);
	CHECK(game.status.worth == 400);
	CHECK(game.ginger.look == Cat::Look::Eyes);
	game.mouse_.visible = false;
	bool home = false;
	for (int i = 0; i < 300 && !home; ++i)
	{
		play(game, 1);
		home = game.ginger.look == Cat::Look::Normal;
	}
	CHECK(home);
	CHECK(near(game.ginger, game.basket, 32));
	CHECK(game.ginger.path);
	play(game, 360);
	CHECK(game.smoke.look == Cat::Look::Normal);
}

TEST_CASE("a cat goes at half its pace in the tunnel", "[crumbs]")
{
	Game game(1);
	begin(game);
	game.mouse_.visible = false;
	const auto hunting = game.ginger.walk;
	put(game.ginger, game.tunnel.at(2));
	game.ginger.walk = hunting;
	play(game, 3);
	CHECK(std::abs(game.ginger.velocity.x) == 112.5f / 2);
}

TEST_CASE("a cat catches the mouse, and at the last life the game is over", "[crumbs]")
{
	Game game(1);
	begin(game);
	put(game.mouse_, game.ginger);
	play(game, 2);
	CHECK(game.screen() == Screen::Dying);
	CHECK_FALSE(game.mouse_.visible);
	play(game, 120);
	CHECK(game.status.lives == 2);
	CHECK(game.screen() == Screen::Caught);
	CHECK(game.mouse_.visible);
	CHECK(game.schedule.held() == 7);
	play(game, 130);
	CHECK(game.screen() == Screen::Playing);
	game.status.lives = 1;
	put(game.mouse_, game.ginger);
	play(game, 130);
	CHECK(game.screen() == Screen::Over);
	tap(game, Key::Space);
	CHECK(game.screen() == Screen::Title);
}

TEST_CASE("a clear maze begins a faster round of shorter waves", "[crumbs]")
{
	Game game(1);
	begin(game);
	for (Thing& crumb : game.crumbs) { crumb.visible = false; }
	for (Thing& wedge : game.cheese) { wedge.visible = false; }
	play(game, 3); // the treats begin first
	CHECK(game.status.round_ == 2);
	CHECK(game.status.pace == 116.25f);
	CHECK(game.status.fright == 5);
	CHECK(game.schedule.held() == 5);
	CHECK(game.schedule.top().seconds == 5);
	CHECK(game.crumbs.front().visible);
	CHECK(game.screen() == Screen::Caught);
}

TEST_CASE("the treat shows when 80 are eaten", "[crumbs]")
{
	Game game(1);
	begin(game);
	CHECK(game.treat.look == Treat::Look::None);
	for (std::size_t i = 0; i < 80; ++i) { game.crumbs[i].visible = false; }
	play(game, 1);
	CHECK(game.treat.look == Treat::Look::Cookie);
	put(game.mouse_, game.treat);
	const int before = game.status.score;
	play(game, 1);
	CHECK(game.status.score == before + 100);
	CHECK(game.treat.look == Treat::Look::None);
}
