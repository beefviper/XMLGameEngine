// rockfall.h
// XML Game Engine
// author: beefviper
// date: Dec 1, 2026
//
// What rockfall.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, the stones and burrs
// each falling from a height and at a slant drawn for it, the cart sliding and
// slinging, a boulder breaking into chips, a pebble, a chip and a burr shot,
// a stone landing, the cart wrecked and the canyon cleared, the burrs' pictures
// in turn, a spare cart, the last cart lost, a pause and a new game. It shares
// no code with the engine, so this checks what happens, not every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <cmath>
#include <utility>

template <typename Rockfall>
void rockfall_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Matchers::WithinAbs;
	using Screen = decltype(std::declval<const Rockfall&>().screen());
	using Sound = typename decltype(std::declval<Rockfall&>().takeSounds())::value_type;
	using Rock = typename decltype(std::declval<Rockfall&>().rocks)::value_type;
	using Burr = typename decltype(std::declval<Rockfall&>().burrs)::value_type;
	using RockLook = decltype(std::declval<Rock&>().look);
	using BurrLook = decltype(std::declval<Burr&>().look);

	constexpr float width = 800;
	constexpr float height = 600;
	constexpr float ground = 40;
	constexpr float roll = 420;
	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](Rockfall& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](Rockfall& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto heard = [](Rockfall& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	// Every stone and burr held still, out of the way above the screen.
	const auto parked = [](Rockfall& game)
	{
		for (auto& rock : game.rocks)
		{
			rock.velocity = {};
			rock.position.y = -400;
		}
		for (auto& burr : game.burrs)
		{
			burr.velocity = {};
			burr.position.y = -400;
		}
	};
	const auto playing = [&]()
	{
		Rockfall game;
		tap(game, Key::Num1);
		parked(game);
		game.takeSounds();
		return game;
	};
	// Slings a shot, then puts the stone in the middle of the screen with
	// the shot just under it, heading up into it.
	const auto shootAt = [&](Rockfall& game, auto& target)
	{
		tap(game, Key::Space);
		target.position.y = 200;
		auto& shot = game.shots.front();
		shot.position = { target.position.x + target.size.x / 2, target.position.y + target.size.y + 4 };
	};
	// Above the screen, falling from its own start drawn anew.
	const auto startedOver = [](const auto& rock) { return rock.position.y + rock.size.y <= 0 && rock.velocity.y > 0; };

	SECTION("the title waits for 1, then the canyon plays")
	{
		Rockfall game;
		CHECK(game.screen() == Screen::Title);
		frames(game, 30);
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(heard(game, Sound::Start));
	}

	SECTION("four boulders, four pebbles and two burrs, each above the screen falling at a slant drawn for it")
	{
		for (int load = 0; load < 20; ++load)
		{
			Rockfall game;
			REQUIRE(game.rocks.size() == 8);
			REQUIRE(game.burrs.size() == 2);
			int boulders = 0;
			for (const auto& rock : game.rocks)
			{
				const bool boulder = rock.look == RockLook::Boulders;
				boulders += boulder ? 1 : 0;
				CHECK(rock.worth == (boulder ? 10 : 20));
				CHECK(rock.position.y + rock.size.y <= 0);
				CHECK(rock.position.y >= (boulder ? -600 : -800));
				CHECK(std::abs(rock.velocity.x) <= 60);
				CHECK(rock.velocity.y >= (boulder ? 60 : 120));
				CHECK(rock.velocity.y <= (boulder ? 150 : 210));
			}
			CHECK(boulders == 4);
			for (const auto& burr : game.burrs)
			{
				CHECK(burr.position.y >= -2400);
				CHECK(burr.position.y <= -900);
				CHECK(burr.velocity.x == 0);
				CHECK(burr.velocity.y >= 90);
				CHECK(burr.velocity.y <= 150);
			}
		}

		// in their columns: the boulders 140 apart from 50, the pebbles 160 from 140, the burrs 320 from 200
		Rockfall game;
		CHECK(game.rocks[0].position.x == 50);
		CHECK(game.rocks[1].position.x == 50 + 40 + 140);
		CHECK(game.rocks[4].position.x == 140);
		CHECK(game.rocks[5].position.x == 140 + 20 + 160);
		CHECK(game.burrs[0].position.x == 200);
		CHECK(game.burrs[1].position.x == 200 + 20 + 320);

		// not all the same fall
		bool differ = false;
		for (const auto& rock : game.rocks) { differ = differ || rock.velocity.y != game.rocks[0].velocity.y; }
		CHECK(differ);

		// the cart centred on the ground
		CHECK(game.cart.position.x + game.cart.size.x / 2 == width / 2);
		CHECK(game.cart.position.y + game.cart.size.y == height - ground);
		CHECK(game.cart.lives == 4);
		CHECK(game.cart.score == 0);
	}

	SECTION("the stones fall by their way and turn at the window's sides")
	{
		Rockfall game = playing();
		auto& rock = game.rocks[2];
		rock.position = { 300, 100 };
		rock.velocity = { 60, 120 };
		frames(game, 60);
		CHECK_THAT(rock.position.x, WithinAbs(360, 0.1));
		CHECK_THAT(rock.position.y, WithinAbs(220, 0.1));

		rock.position.x = width - rock.size.x - 0.5f;
		frames(game, 2);
		CHECK(rock.velocity.x < 0);
		rock.position.x = 0.5f;
		frames(game, 2);
		CHECK(rock.velocity.x > 0);
	}

	SECTION("held keys slide the cart, and it stops at the sides")
	{
		Rockfall game = playing();
		const float startX = game.cart.position.x;
		game.key(Key::D, true);
		frames(game, 10);
		CHECK_THAT(game.cart.position.x, WithinAbs(startX + roll / 6, 0.01));
		game.key(Key::D, false);
		frames(game, 10);
		CHECK_THAT(game.cart.position.x, WithinAbs(startX + roll / 6, 0.01));
		game.key(Key::Left, true);
		frames(game, 200);
		CHECK(game.cart.position.x == 0);
		game.key(Key::Left, false);
		game.key(Key::Right, true);
		frames(game, 200);
		CHECK(game.cart.position.x + game.cart.size.x == width);
	}

	SECTION("space slings one shot at a time from the cart's middle, gone at the top")
	{
		Rockfall game = playing();
		tap(game, Key::Space);
		REQUIRE(game.shots.size() == 1);
		CHECK(heard(game, Sound::Shoot));
		CHECK(game.shots[0].position.x + game.shots[0].size.x / 2 == game.cart.position.x + game.cart.size.x / 2);
		CHECK(game.shots[0].position.y == game.cart.position.y);
		CHECK(game.shots[0].velocity.y == -660);
		frames(game, 5);
		tap(game, Key::Space);
		CHECK(game.shots.size() == 1);

		game.shots[0].position.y = 6;
		frames(game, 2);
		CHECK(game.shots.empty());
		tap(game, Key::Space);
		CHECK(game.shots.size() == 1);
	}

	SECTION("a boulder shot scores 10, starts over and breaks into two chips; a chip shot scores 20")
	{
		Rockfall game = playing();
		auto& boulder = game.rocks[1];
		REQUIRE(boulder.look == RockLook::Boulders);
		shootAt(game, boulder);
		frames(game, 1);
		CHECK(game.cart.score == 10);
		CHECK(game.cart.peak == 10);
		CHECK(game.shots.empty());
		CHECK(startedOver(boulder));
		CHECK(boulder.position.x == boulder.start.x);
		CHECK(heard(game, Sound::Pop));
		REQUIRE(game.chips.size() == 2);
		CHECK(game.chips[0].velocity.y > 0);
		CHECK(game.booms.size() == 1);

		auto& other = game.chips[1];
		other.velocity = {};
		other.position = { 20, 20 };
		shootAt(game, game.chips[0]);
		game.chips[0].velocity = {};
		frames(game, 1);
		CHECK(game.cart.score == 30);
		CHECK(game.chips.size() == 1);
	}

	SECTION("a pebble shot scores 20 and breaks into nothing; the dust settles")
	{
		Rockfall game = playing();
		auto& pebble = game.rocks[6];
		REQUIRE(pebble.look == RockLook::Pebbles);
		shootAt(game, pebble);
		frames(game, 1);
		CHECK(game.cart.score == 20);
		CHECK(startedOver(pebble));
		CHECK(game.chips.empty());
		REQUIRE(game.booms.size() == 1);
		frames(game, 20);
		CHECK(game.booms.empty());
	}

	SECTION("a stone that lands takes half its worth off the score, never below nought, and starts over")
	{
		Rockfall game = playing();
		game.cart.position.x = 700; // away from the stone
		game.cart.score = 100;
		auto& pebble = game.rocks[4];
		pebble.velocity = { 0, 120 };
		pebble.position.y = height - ground - pebble.size.y - 1;
		frames(game, 3);
		CHECK(game.cart.score == 90);
		CHECK(heard(game, Sound::Thud));
		CHECK(startedOver(pebble));
		CHECK(game.cart.lives == 4);

		game.cart.score = 2;
		pebble.velocity = { 0, 120 };
		pebble.position.y = height - ground - pebble.size.y - 1;
		frames(game, 3);
		CHECK(game.cart.score == 0);
		CHECK(game.screen() == Screen::Playing);
	}

	SECTION("a stone on the cart wrecks it; once the dust settles a cart is gone and the canyon clears")
	{
		Rockfall game = playing();
		auto& pebble = game.rocks[4];
		pebble.velocity = { 0, 180 };
		pebble.position = { game.cart.position.x + 10, game.cart.position.y - pebble.size.y + 6 };
		auto& other = game.rocks[1];
		other.position.y = 300;
		frames(game, 1);
		CHECK_FALSE(game.cart.inPlay);
		CHECK(heard(game, Sound::Boom));
		CHECK(game.cart.lives == 4);
		REQUIRE(game.wrecks.size() == 1);

		// out of play, it neither slides nor slings
		const float x = game.cart.position.x;
		game.key(Key::D, true);
		frames(game, 10);
		game.key(Key::D, false);
		CHECK(game.cart.position.x == x);
		tap(game, Key::Space);
		CHECK(game.shots.empty());

		frames(game, 60);
		CHECK(game.cart.inPlay);
		CHECK(game.wrecks.empty());
		CHECK(game.cart.lives == 3);
		CHECK(game.cart.position.x + game.cart.size.x / 2 == width / 2);
		for (const auto& rock : game.rocks) { CHECK(rock.position.y < 0); }
	}

	SECTION("a burr that lands wrecks the cart; one shot scores 40")
	{
		Rockfall game = playing();
		game.cart.position.x = 0;
		auto& burr = game.burrs[1];
		burr.velocity = { 0, 120 };
		burr.position.y = height - ground - burr.size.y - 1;
		frames(game, 73);
		CHECK(game.cart.lives == 3);
		CHECK(burr.position.y < 0);

		parked(game);
		shootAt(game, game.burrs[0]);
		frames(game, 1);
		CHECK(game.cart.score == 40);
		CHECK(startedOver(game.burrs[0]));
	}

	SECTION("the burrs spin: their two pictures in turn, every tenth of a second")
	{
		Rockfall game = playing();
		const BurrLook first = game.burrs[0].look;
		frames(game, 7);
		CHECK(game.burrs[0].look != first);
		CHECK(game.burrs[1].look == game.burrs[0].look);
		frames(game, 6);
		CHECK(game.burrs[0].look == first);
	}

	SECTION("every 1,000 points is a spare cart; the peak stays when the score falls")
	{
		Rockfall game = playing();
		game.cart.score = 990;
		shootAt(game, game.rocks[1]);
		frames(game, 2);
		CHECK(game.cart.lives == 5);
		CHECK(game.cart.spare == 2000);
		CHECK(heard(game, Sound::Spare));
		CHECK(game.cart.peak == 1000);

		game.cart.position.x = 700;
		auto& boulder = game.rocks[0];
		boulder.velocity = { 0, 120 };
		boulder.position.y = height - ground - boulder.size.y - 1;
		frames(game, 3);
		CHECK(game.cart.score == 995);
		CHECK(game.cart.peak == 1000);
	}

	SECTION("the last cart ends the game; space plays again with everything back")
	{
		Rockfall game = playing();
		game.cart.lives = 1;
		auto& burr = game.burrs[0];
		burr.velocity = { 0, 120 };
		burr.position.y = height - ground - burr.size.y - 1;
		frames(game, 80);
		CHECK(game.screen() == Screen::Over);
		CHECK(heard(game, Sound::Gameover));
		frames(game, 30);
		CHECK(game.screen() == Screen::Over);

		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.cart.lives == 4);
		CHECK(game.cart.score == 0);
		CHECK(game.cart.inPlay);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
	}

	SECTION("pause holds everything still until pressed again")
	{
		Rockfall game = playing();
		auto& rock = game.rocks[0];
		rock.position.y = 100;
		rock.velocity = { 0, 120 };
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		frames(game, 30);
		CHECK(rock.position.y == 100);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);
		frames(game, 30);
		CHECK_THAT(rock.position.y, WithinAbs(160, 0.1));
	}
}
