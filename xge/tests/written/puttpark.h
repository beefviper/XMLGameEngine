// puttpark.h
// XML Game Engine
// author: beefviper
// date: Dec 5, 2026
//
// What puttpark.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, the ball on the
// first tee with the arrow on it, the arrow turned, Space held building the
// power and let go putting along the arrow, nothing while the ball rolls,
// the green slowing it to a stop, a wall turning it at its slope, a post
// kicking it off faster and a cushion deadening it, the window's edge, the
// cup counting the strokes and going on to the next hole, the round over
// after the sixth, a pause and a new game. It shares no code with the
// engine, so this checks what happens, not every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <utility>

template <typename PuttPark>
void puttpark_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Matchers::WithinAbs;
	using Screen = decltype(std::declval<const PuttPark&>().screen());
	using Sound = typename decltype(std::declval<PuttPark&>().takeSounds())::value_type;
	using ArrowLook = decltype(std::declval<PuttPark&>().arrow.look);

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](PuttPark& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](PuttPark& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto hold = [&](PuttPark& game, Key key, int count)
	{
		game.key(key, true);
		frames(game, count);
		game.key(key, false);
	};
	const auto heard = [](PuttPark& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	const auto middleX = [](const auto& thing) { return thing.position.x + thing.size.x / 2; };
	const auto middleY = [](const auto& thing) { return thing.position.y + thing.size.y / 2; };
	// a few frames: the ball on its tee, then the arrow on the ball, ready
	const auto settle = [&](PuttPark& game) { frames(game, 3); };
	const auto playing = [&]()
	{
		PuttPark game;
		tap(game, Key::Num1);
		settle(game);
		game.takeSounds();
		return game;
	};
	// the ball's middle at x, y, going at vx, vy
	const auto put = [](PuttPark& game, float x, float y, float vx, float vy)
	{
		game.ball.position = { x - game.ball.size.x / 2, y - game.ball.size.y / 2 };
		game.ball.velocity = { vx, vy };
	};
	// the ball dropped in the cup, and the next hole set up
	const auto sink = [&](PuttPark& game)
	{
		put(game, middleX(game.cup), middleY(game.cup), 0, 0);
		frames(game, 1);
		settle(game);
	};

	SECTION("the title waits for 1; the ball on the first tee, the arrow on it, ready")
	{
		PuttPark game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		settle(game);
		CHECK_THAT(middleX(game.ball), WithinAbs(150, 0.01));
		CHECK_THAT(middleY(game.ball), WithinAbs(300, 0.01));
		CHECK(game.arrow.look == ArrowLook::Ready);
		CHECK_THAT(middleX(game.arrow), WithinAbs(150, 0.01));
		CHECK_THAT(middleY(game.arrow), WithinAbs(300, 0.01));
		CHECK(game.card.hole == 1);
		CHECK(game.hole().par == 2);
		CHECK(game.course.size() == 8);
		CHECK(game.posts.empty());
		CHECK(game.cushions.empty());
	}

	SECTION("the arrow turns; Space held builds the power, up to its most; let go putts along the arrow")
	{
		PuttPark game = playing();
		hold(game, Key::A, 30);
		CHECK_THAT(game.arrow.heading, WithinAbs(30, 0.5));
		hold(game, Key::Right, 30);
		CHECK_THAT(game.arrow.heading, WithinAbs(90, 0.5));

		game.key(Key::Space, true);
		frames(game, 30);
		CHECK_THAT(game.arrow.power, WithinAbs(60, 0.5));
		frames(game, 60);
		CHECK(game.arrow.power == 100);
		game.key(Key::Space, false);
		CHECK_THAT(game.ball.velocity.x, WithinAbs(600, 0.5));
		CHECK_THAT(game.ball.velocity.y, WithinAbs(0, 0.5));
		CHECK(game.arrow.power == 0);
		CHECK(game.arrow.look == ArrowLook::Waiting);
		CHECK(game.card.strokes == 1);
		CHECK(heard(game, Sound::Putt));
	}

	SECTION("while the ball rolls nothing aims or putts; the green stops it and the arrow comes back on it")
	{
		PuttPark game = playing();
		game.key(Key::Space, true);
		frames(game, 20);
		game.key(Key::Space, false);
		const float heading = game.arrow.heading;
		hold(game, Key::D, 20);
		CHECK(game.arrow.heading == heading);
		hold(game, Key::Space, 20);
		CHECK(game.card.strokes == 1);
		CHECK(game.arrow.power == 0);

		frames(game, 6 * 60);
		CHECK(game.ball.velocity.x == 0);
		CHECK(game.ball.velocity.y == 0);
		CHECK(game.arrow.look == ArrowLook::Ready);
		CHECK_THAT(middleX(game.arrow), WithinAbs(middleX(game.ball), 0.01));
		CHECK_THAT(middleY(game.arrow), WithinAbs(middleY(game.ball), 0.01));
		CHECK(middleX(game.ball) > 250);
	}

	SECTION("a wall turns the ball back, or off at its slope, keeping most of its speed; so does the window's edge")
	{
		PuttPark game = playing();
		put(game, 300, 210, 0, -200); // under the top wall
		frames(game, 1);
		CHECK(heard(game, Sound::Wall));
		CHECK(game.ball.velocity.y > 140);
		CHECK(game.ball.velocity.y < 170);

		put(game, 694, 224, 200, 0); // at the bank down to the right
		frames(game, 1);
		CHECK(heard(game, Sound::Wall));
		CHECK(game.ball.velocity.y > 150);
		CHECK(game.ball.velocity.x < 50);

		put(game, 3, 500, -200, 0); // past the window's left
		frames(game, 1);
		CHECK(game.ball.velocity.x > 140);
		CHECK(game.ball.velocity.x < 170);
	}

	SECTION("the cup counts the strokes and goes on to the next hole")
	{
		PuttPark game = playing();
		game.key(Key::Space, true);
		frames(game, 10);
		game.key(Key::Space, false);
		put(game, middleX(game.cup), middleY(game.cup), 0, 0);
		frames(game, 1);
		CHECK(heard(game, Sound::Cup));
		CHECK(game.card.total == 1);
		CHECK(game.card.strokes == 0);
		CHECK(game.card.sunk == 1);
		settle(game);
		CHECK(game.card.hole == 2);
		CHECK_THAT(middleX(game.ball), WithinAbs(150, 0.01));
		CHECK_THAT(middleY(game.ball), WithinAbs(180, 0.01));
		CHECK(game.arrow.look == ArrowLook::Ready);
		CHECK_THAT(middleX(game.cup), WithinAbs(640, 0.01));
		CHECK_THAT(middleY(game.cup), WithinAbs(510, 0.01));
	}

	SECTION("a post kicks the ball off faster than it came; a cushion takes the pace off")
	{
		PuttPark game = playing();
		sink(game);
		sink(game);
		REQUIRE(game.card.hole == 3);
		CHECK(game.posts.size() == 5);
		put(game, 378, 330, 200, 0); // left of the first post
		frames(game, 1);
		CHECK(heard(game, Sound::Post));
		CHECK(game.ball.velocity.x < -220);

		sink(game);
		sink(game);
		sink(game);
		REQUIRE(game.card.hole == 6);
		CHECK(game.posts.empty());
		CHECK(game.cushions.size() == 3);
		put(game, 500, 268, 0, 200); // over the first cushion
		frames(game, 1);
		CHECK(heard(game, Sound::Cushion));
		CHECK(game.ball.velocity.y < 0);
		CHECK(game.ball.velocity.y > -100);
	}

	SECTION("the round is over after the sixth hole; pause holds it; Space starts again from the title")
	{
		PuttPark game = playing();
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		put(game, 300, 300, 200, 0);
		frames(game, 10);
		CHECK_THAT(middleX(game.ball), WithinAbs(300, 0.01));
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);

		for (int hole = 0; hole < 6; ++hole) { sink(game); }
		CHECK(game.screen() == Screen::Over);
		CHECK(game.card.sunk == 6);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.card.sunk == 0);
		CHECK(game.card.hole == 1);
	}
}
