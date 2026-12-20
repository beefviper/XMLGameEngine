// pinball.h
// XML Game Engine
// author: beefviper
// date: Dec 7, 2026
//
// What pinball.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, the ball coming
// to rest on the plunger, Space pulling it back and letting go shooting the
// ball up the lane, the flippers swinging while held and striking the ball,
// a bumper lighting and kicking the ball off, the lanes lighting once each
// and all three giving the bonus and a flash, the drain taking a ball, the
// game over after three and a pause. It shares no code with the engine, so
// this checks what happens, not every frame.

#pragma once

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <utility>

template <typename Pinball>
void pinball_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Approx;
	using Screen = decltype(std::declval<const Pinball&>().screen());
	using BumperLook = decltype(std::declval<Pinball&>().bumper1.look);
	using LaneLook = decltype(std::declval<Pinball&>().lane1.look);
	using PlungerLook = decltype(std::declval<Pinball&>().plunger.look);

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](Pinball& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](Pinball& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto middleOf = [](const auto& thing) { return thing.position + thing.size / 2.0f; };
	// Playing, the ball put with its middle at `at`, going `velocity`.
	const auto ballAt = [&](sf::Vector2f at, sf::Vector2f velocity)
	{
		Pinball game;
		tap(game, Key::Num1);
		game.ball.position = at - game.ball.size / 2.0f;
		game.ball.velocity = velocity;
		return game;
	};

	SECTION("the title waits for 1; three balls, the ball settles on the plunger")
	{
		Pinball game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.table.balls == Approx(3));
		CHECK(game.table.score == 0);
		frames(game, 30);
		CHECK(game.plunger.look == PlungerLook::Loaded);
		CHECK(middleOf(game.ball).x == Approx(445).margin(1));
		CHECK(game.ball.velocity.y == Approx(0).margin(20));
	}

	SECTION("Space pulls the plunger back; letting go shoots the ball up the lane")
	{
		Pinball game;
		tap(game, Key::Num1);
		frames(game, 30);
		game.key(Key::Space, true);
		frames(game, 30);
		CHECK(game.plunger.power == Approx(60).margin(3));
		CHECK(game.plunger.position.y > 600);
		frames(game, 60);
		CHECK(game.plunger.power == Approx(100));
		game.takeSounds();
		game.key(Key::Space, false);
		CHECK(game.ball.velocity.y == Approx(-240 - 100 * 8.4f));
		CHECK(game.plunger.power == 0);
		CHECK(game.plunger.look == PlungerLook::Empty);
		const auto sounds = game.takeSounds();
		CHECK(sounds.size() == 1);
		frames(game, 20);
		CHECK(middleOf(game.ball).y < 400);
	}

	SECTION("a flipper swings up while held and back down when let go")
	{
		Pinball game;
		tap(game, Key::Num1);
		game.takeSounds();
		game.key(Key::A, true);
		CHECK(game.takeSounds().size() == 1);
		frames(game, 10);
		CHECK(game.leftflipper.heading == Approx(-30).margin(0.5));
		CHECK(game.rightflipper.heading == Approx(330).margin(0.5));
		game.key(Key::A, false);
		game.key(Key::Right, true);
		frames(game, 10);
		CHECK(game.leftflipper.heading == Approx(30).margin(0.5));
		CHECK(game.rightflipper.heading == Approx(390).margin(0.5));
	}

	SECTION("a flipper strikes the ball lying on it up the table")
	{
		Pinball game = ballAt({ 175, 548 }, {});
		frames(game, 2);
		game.key(Key::A, true);
		frames(game, 6);
		CHECK(game.ball.velocity.y < -300);
	}

	SECTION("a bumper lights, scores and kicks the ball off, then goes dark")
	{
		Pinball game = ballAt({ 160, 150 }, { 0, 200 });
		frames(game, 5);
		CHECK(game.bumper1.look == BumperLook::Lit);
		CHECK(game.table.score == 100);
		CHECK(game.ball.velocity.y < 0);
		frames(game, 12);
		CHECK(game.bumper1.look == BumperLook::Dark);
	}

	SECTION("a lane lights once; three lit give the bonus and flash dark again")
	{
		Pinball game = ballAt({ 185, 82 }, {});
		frames(game, 1);
		CHECK(game.lane1.look == LaneLook::Lit);
		CHECK(game.table.score == 50);
		game.ball.position = sf::Vector2f{ 185, 82 } - game.ball.size / 2.0f;
		game.ball.velocity = {};
		frames(game, 1);
		CHECK(game.table.score == 50);
		for (const float x : { 225.0f, 265.0f })
		{
			game.ball.position = sf::Vector2f{ x, 82 } - game.ball.size / 2.0f;
			game.ball.velocity = {};
			frames(game, 1);
		}
		CHECK(game.table.score == 1150);
		CHECK(game.table.lit == 0);
		CHECK(game.lane1.look == LaneLook::Flash);
		CHECK(game.lane3.look == LaneLook::Flash);
		game.ball.position = { 100, 300 };
		frames(game, 32);
		CHECK(game.lane1.look == LaneLook::Dark);
		CHECK(game.lane2.look == LaneLook::Dark);
	}

	SECTION("the drain takes a ball back to the plunger; three and the game is over")
	{
		Pinball game = ballAt({ 250, 630 }, { 0, 300 });
		frames(game, 3);
		CHECK(game.table.balls == Approx(2));
		CHECK(middleOf(game.ball).x == Approx(445).margin(1));
		CHECK(game.screen() == Screen::Playing);
		for (int i = 0; i < 2; ++i)
		{
			game.ball.position = { 250, 625 };
			game.ball.velocity = { 0, 300 };
			frames(game, 3);
		}
		CHECK(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.table.balls == Approx(3));
	}

	SECTION("pause holds the ball still")
	{
		Pinball game = ballAt({ 250, 300 }, {});
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const auto at = game.ball.position;
		frames(game, 30);
		CHECK(game.ball.position == at);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);
	}
}
