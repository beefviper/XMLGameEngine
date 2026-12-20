// snowhouse.h
// XML Game Engine
// author: beefviper
// date: Dec 2, 2026
//
// What snowhouse.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, the ice in four
// rows drifting, a hop that takes its time and touches nothing in the air,
// white ice turning blue a row at a time and adding a block, all four blue
// going white again, drowning and freezing each costing a life after what
// is left of the penguin plays out, a gull carrying it, the fish, the house
// done opening the door, home starting the next night faster, three nights
// won, the lives gone, a pause and a new game. It shares no code with the
// engine, so this checks what happens, not every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <cmath>
#include <utility>

template <typename SnowHouse>
void snowhouse_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Matchers::WithinAbs;
	using Screen = decltype(std::declval<const SnowHouse&>().screen());
	using Sound = typename decltype(std::declval<SnowHouse&>().takeSounds())::value_type;
	using Floe = typename decltype(std::declval<SnowHouse&>().ice)::value_type;
	using FloeLook = decltype(std::declval<Floe&>().look);
	using MessageLook = decltype(std::declval<SnowHouse&>().message.look);

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](SnowHouse& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](SnowHouse& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto heard = [](SnowHouse& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	const auto playing = [&]()
	{
		SnowHouse game;
		tap(game, Key::Num1);
		game.takeSounds();
		return game;
	};
	// the gulls and the fish out of the way, so only the ice meets the penguin
	const auto clear = [](SnowHouse& game)
	{
		for (auto* gull : { &game.gull1, &game.gull2 }) { gull->position.y = -100; }
		game.fish.position.y = -100;
	};
	// the penguin on the middle of the first floe of a row, landed
	const auto onRow = [](SnowHouse& game, std::size_t first)
	{
		const Floe& floe = game.ice[first];
		game.pim.position = { floe.position.x + floe.size.x / 2 - game.pim.size.x / 2, floe.position.y - game.pim.size.y + 6 };
	};

	SECTION("the title waits for 1; the ice drifts in four rows, the house not begun")
	{
		SnowHouse game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		REQUIRE(game.ice.size() == 12);
		CHECK(game.house.empty());
		CHECK_FALSE(game.door.inPlay);
		const float at = game.ice[0].position.x;
		frames(game, 30);
		CHECK_THAT(game.ice[0].position.x - at, WithinAbs(36, 0.5));
		for (const Floe& floe : game.ice) { CHECK(floe.look == FloeLook::White); }
	}

	SECTION("a hop takes its time, a row at a time, and touches nothing in the air")
	{
		SnowHouse game = playing();
		clear(game);
		const float startY = game.pim.position.y;
		tap(game, Key::S);
		CHECK(heard(game, Sound::Jump));
		frames(game, 10);
		CHECK(game.pim.position.y > startY);
		CHECK(game.pim.position.y < startY + 90);
		CHECK(game.house.empty());
		tap(game, Key::S); // no second hop in the air
		frames(game, 15);
		CHECK_THAT(game.pim.position.y - startY, WithinAbs(90, 0.5));
	}

	SECTION("landing on white ice turns the row blue, scores and adds a block; four blue go white")
	{
		SnowHouse game = playing();
		clear(game);
		onRow(game, 0);
		frames(game, 1);
		CHECK(heard(game, Sound::Block));
		CHECK(game.pim.score == 10);
		CHECK(game.house.size() == 1);
		for (std::size_t i = 0; i < game.ice.size(); ++i) { CHECK((game.ice[i].look == FloeLook::Blue) == (i < 3)); }
		frames(game, 5); // on blue ice nothing more
		CHECK(game.pim.score == 10);

		for (std::size_t row = 3; row < 12; row += 3)
		{
			onRow(game, row);
			frames(game, 1);
		}
		CHECK(game.pim.score == 40);
		CHECK(game.house.size() == 4);
		for (const Floe& floe : game.ice) { CHECK(floe.look == FloeLook::White); }
	}

	SECTION("in the water the penguin sinks, then a life goes and it is back on the shore")
	{
		SnowHouse game = playing();
		clear(game);
		game.pim.position = { 400, 520 };
		frames(game, 1);
		CHECK(heard(game, Sound::Splash));
		CHECK_FALSE(game.pim.inPlay);
		CHECK(game.sinkers.size() == 1);
		CHECK(game.pim.lives == 4);
		frames(game, 75);
		CHECK(game.sinkers.empty());
		CHECK(game.pim.inPlay);
		CHECK(game.pim.lives == 3);
		CHECK(game.pim.position == game.pim.start);
		CHECK(game.thermometer.degrees == 45);
	}

	SECTION("the cold counts down; at nothing the penguin freezes and a life goes")
	{
		SnowHouse game = playing();
		frames(game, 61);
		CHECK(game.thermometer.degrees == 44);
		game.thermometer.degrees = 1;
		frames(game, 60);
		CHECK(heard(game, Sound::Freeze));
		CHECK_FALSE(game.pim.inPlay);
		CHECK(game.shivers.size() == 1);
		frames(game, 85);
		CHECK(game.shivers.empty());
		CHECK(game.pim.lives == 3);
		CHECK(game.thermometer.degrees == 45);
	}

	SECTION("a gull carries the penguin; the fish is worth 200 and gone")
	{
		SnowHouse game = playing();
		clear(game);
		game.gull1.position = game.pim.position;
		const float at = game.pim.position.x;
		frames(game, 1);
		CHECK_THAT(game.pim.position.x - at, WithinAbs(game.gull1.velocity.x * sixtieth, 0.01));

		game.gull1.position.y = -100;
		game.fish.position = game.pim.position + sf::Vector2f{ 0, 20 };
		frames(game, 1);
		CHECK(heard(game, Sound::Bonus));
		CHECK(game.pim.score == 200);
		CHECK_FALSE(game.fish.inPlay);
	}

	SECTION("fifteen blocks open the door; home pays for the warmth and the next night drifts faster")
	{
		SnowHouse game = playing();
		clear(game);
		game.pim.blocks = 15;
		frames(game, 1);
		REQUIRE(game.door.inPlay);
		game.thermometer.degrees = 30;
		game.pim.position = game.door.position;
		frames(game, 1);
		CHECK(heard(game, Sound::Home));
		CHECK(game.pim.score == 300);
		CHECK(game.pim.nights == 1);
		CHECK(game.pim.blocks == 0);
		CHECK_FALSE(game.door.inPlay);
		CHECK(game.house.empty());
		CHECK(game.thermometer.degrees == 45);
		CHECK(game.pim.position == game.pim.start);
		CHECK_THAT(game.night().drift, WithinAbs(1.4, 0.001));
		CHECK_THAT(game.ice[0].velocity.x, WithinAbs(72 * 1.4, 0.01));

		onRow(game, 0);
		frames(game, 1);
		CHECK(game.pim.score == 320); // a night's own points
	}

	SECTION("three nights home is the win; no lives left is the end")
	{
		SnowHouse game = playing();
		game.pim.nights = 3;
		frames(game, 1);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == MessageLook::Won);

		SnowHouse lost = playing();
		lost.pim.lives = 0;
		frames(lost, 1);
		CHECK(lost.screen() == Screen::Over);
		CHECK(lost.message.look == MessageLook::Lost);
		CHECK(heard(lost, Sound::Gameover));
	}

	SECTION("pause stops the ice; space on the end screen starts again from the title")
	{
		SnowHouse game = playing();
		frames(game, 10);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const float at = game.ice[0].position.x;
		frames(game, 60);
		CHECK(game.ice[0].position.x == at);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);

		game.pim.score = 500;
		game.pim.lives = 0;
		frames(game, 1);
		REQUIRE(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.pim.score == 0);
		CHECK(game.pim.lives == 4);
		CHECK(game.house.empty());
		CHECK_THAT(game.night().drift, WithinAbs(1, 0.001));
	}
}
