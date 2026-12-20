// crumbs.h
// XML Game Engine
// author: beefviper
// date: Dec 7, 2026
//
// What crumbs.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title and GET READY, the
// maze's food and pieces on their tiles, the mouse walking its lanes and
// stopping at a wall, a turn wished early taken at the first gap, crumbs
// eaten as it goes, cheese scaring the cats and a scared cat chased off for
// its worth, doubling, a cat catching the mouse and a life lost, the cats
// let out of the basket by count and by idle time, the waves of scatter and
// chase, and a cleared maze starting a faster round. It shares no code with
// the engine, so this checks what happens, not every frame.

#pragma once

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <utility>

template <typename Crumbs>
void crumbs_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Approx;
	using Screen = decltype(std::declval<const Crumbs&>().screen());

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second
	constexpr float tileSize = 16;
	constexpr float top = 48;

	const auto tap = [](Crumbs& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](Crumbs& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	// The middle of a tile, column and row from 0.
	const auto tile = [](int column, int row)
	{
		return sf::Vector2f{ (static_cast<float>(column) + 0.5f) * tileSize, top + (static_cast<float>(row) + 0.5f) * tileSize };
	};
	const auto middleOf = [](const auto& thing) { return thing.position + thing.size / 2.0f; };
	// Past GET READY: the mouse set off left.
	const auto playing = [&]()
	{
		Crumbs game;
		tap(game, Key::Num1);
		frames(game, 260);
		return game;
	};

	SECTION("the title waits for 1, then GET READY sets the mouse off left")
	{
		Crumbs game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Ready);
		frames(game, 250);
		CHECK(game.screen() == Screen::Ready);
		frames(game, 10);
		CHECK(game.screen() == Screen::Playing);
		const float x = middleOf(game.mouse).x;
		frames(game, 10);
		CHECK(middleOf(game.mouse).x == Approx(x - 20).margin(0.5));
	}

	SECTION("the maze puts the food and every piece on its tile")
	{
		Crumbs game;
		CHECK(game.crumbs.size() == 280);
		CHECK(game.cheese.size() == 4);
		CHECK(middleOf(game.mouse).x == Approx((tile(13, 23).x + tile(14, 23).x) / 2));
		CHECK(middleOf(game.mouse).y == Approx(tile(14, 23).y));
		CHECK(middleOf(game.cheese[0]).x == Approx(tile(1, 3).x));
		CHECK(middleOf(game.cheese[0]).y == Approx(tile(1, 3).y));
		REQUIRE(game.cats.size() == 4);
		CHECK(middleOf(game.cats[0]).x == Approx(tile(14, 11).x).margin(8));
		CHECK(middleOf(game.cats[0]).y == Approx(tile(14, 11).y));
		CHECK(middleOf(game.cats[2]).x == Approx(tile(12, 14).x).margin(8));
		CHECK(middleOf(game.cats[3]).x == Approx(tile(16, 14).x).margin(8));
	}

	SECTION("the mouse runs its lane, eats the crumbs and stops at a wall; back at once")
	{
		Crumbs game = playing();
		game.cats.clear();
		frames(game, 70);
		// row 23 is open from column 6: seven crumbs on the way
		CHECK(middleOf(game.mouse).x == Approx(tile(6, 23).x));
		CHECK(middleOf(game.mouse).y == Approx(tile(6, 23).y));
		CHECK(game.mouse.velocity.x == Approx(0));
		CHECK(game.crumbs.size() == 273);
		CHECK(game.status.score == Approx(70));

		// up is open from column 6
		game.key(Key::Up, true);
		frames(game, 30);
		game.key(Key::Up, false);
		CHECK(middleOf(game.mouse).x == Approx(tile(6, 23).x));
		CHECK(middleOf(game.mouse).y < tile(6, 23).y);
		const float y = middleOf(game.mouse).y;
		game.key(Key::Down, true);
		frames(game, 1);
		game.key(Key::Down, false);
		CHECK(middleOf(game.mouse).y == Approx(y + 2).margin(0.01));
	}

	SECTION("a way wished that is not open waits for the first gap")
	{
		Crumbs game = playing();
		game.cats.clear();
		game.key(Key::Right, true);
		frames(game, 2);
		game.key(Key::Right, false);
		game.key(Key::Down, true);
		frames(game, 20);
		game.key(Key::Down, false);
		CHECK(middleOf(game.mouse).y == Approx(tile(14, 23).y));
		frames(game, 40);
		CHECK(middleOf(game.mouse).x == Approx(tile(18, 23).x));
		CHECK(middleOf(game.mouse).y > tile(18, 23).y);
	}

	SECTION("cheese scares the cats; a scared cat met is 200, the next 400, and goes home as eyes")
	{
		Crumbs game = playing();
		const auto atCheese = middleOf(game.cheese[0]);
		game.mouse.position = atCheese - game.mouse.size / 2.0f;
		game.mouse.going = {};
		frames(game, 1);
		CHECK(game.cheese.size() == 3);
		CHECK(game.status.score == Approx(50));
		for (const auto& cat : game.cats) { CHECK(cat.look == decltype(cat.look)::Scared); }

		const float before = game.status.score;
		game.cats[0].position = game.mouse.position + sf::Vector2f{ 1, 0 };
		frames(game, 1);
		CHECK(game.status.score == Approx(before + 200));
		CHECK(game.status.worth == 400);
		CHECK(game.cats[0].look == decltype(game.cats[0].look)::Eyes);
		CHECK(game.status.lives == 3);
		CHECK(game.screen() == Screen::Playing);

		// the fright ends after its seconds
		frames(game, 6 * 60);
		CHECK(game.cats[1].look == decltype(game.cats[1].look)::Normal);
	}

	SECTION("a cat met unscared catches the mouse: a life lost, and GET READY over everyone put back")
	{
		Crumbs game = playing();
		game.cats[0].position = game.mouse.position + sf::Vector2f{ 1, 0 };
		frames(game, 1);
		CHECK(game.screen() == Screen::Dying);
		CHECK(!game.mouse.inPlay);
		frames(game, 110);
		CHECK(game.status.lives == 2);
		CHECK(game.screen() == Screen::Caught);
		CHECK(game.mouse.inPlay);
		CHECK(middleOf(game.cats[0]).y == Approx(tile(14, 11).y));
		frames(game, 125);
		CHECK(game.screen() == Screen::Playing);
	}

	SECTION("Patch is let out after 30 crumbs and Socks after 90; four idle seconds count 30")
	{
		Crumbs game = playing();
		game.mouse.position = { 2000, 2000 };
		game.mouse.inPlay = false;
		CHECK(game.cats[2].path == nullptr);
		game.status.eaten = 30;
		frames(game, 1);
		CHECK(game.cats[2].path != nullptr);
		CHECK(game.cats[3].path == nullptr);
		game.status.eaten = 90;
		frames(game, 1);
		CHECK(game.cats[3].path != nullptr);
		CHECK(game.status.released == 3);

		Crumbs idle = playing();
		idle.mouse.inPlay = false;
		idle.status.eaten = 0;
		frames(idle, 4 * 60 - 20);
		CHECK(idle.status.eaten == 0);
		frames(idle, 25);
		CHECK(idle.status.eaten == 30);
	}

	SECTION("seven seconds of scatter, then twenty of chase")
	{
		Crumbs game = playing();
		CHECK(game.mode == decltype(game.mode)::Scatter);
		frames(game, 7 * 60 - 20);
		CHECK(game.mode == decltype(game.mode)::Scatter);
		frames(game, 25);
		CHECK(game.mode == decltype(game.mode)::Chase);
		frames(game, 20 * 60);
		CHECK(game.mode == decltype(game.mode)::Scatter);
	}

	SECTION("a cleared maze: a new round, the cats faster and scared for less")
	{
		Crumbs game = playing();
		const float pace = game.status.pace;
		game.crumbs.clear();
		game.cheese.clear();
		frames(game, 1);
		CHECK(game.crumbs.size() == 280);
		CHECK(game.cheese.size() == 4);
		CHECK(game.status.pace == Approx(pace + 3.75f));
		CHECK(game.status.fright == 5);
		CHECK(game.screen() == Screen::Caught);
	}

	SECTION("no lives left is the end; space starts again")
	{
		Crumbs game = playing();
		game.status.lives = 0;
		frames(game, 1);
		CHECK(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.status.lives == 3);
	}
}
