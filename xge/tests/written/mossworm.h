// mossworm.h
// XML Game Engine
// author: beefviper
// date: Dec 1, 2026
//
// What mossworm.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, the bed as its map
// draws it, the worm off to the right at once, turned round and a row down
// by a stone or the side, rising from the bottom and sent back down by the
// line over the patch, a seed wearing a stone away, a seed cutting a worm in
// two (a stone where it hit, the part behind a worm of its own), the
// gardener held back by the stones, caught by the worm (a life gone and the
// worm started again), a new worm when all are shot, the end, a pause and a
// new game. It shares no code with the engine, so this checks what happens,
// not every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <cstddef>
#include <utility>
#include <vector>

template <typename Mossworm>
void mossworm_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Matchers::WithinAbs;
	using Screen = decltype(std::declval<const Mossworm&>().screen());
	using Sound = typename decltype(std::declval<Mossworm&>().takeSounds())::value_type;
	using Worm = typename decltype(std::declval<Mossworm&>().worms)::value_type;
	using Stone = typename decltype(std::declval<Mossworm&>().stones)::value_type;
	using Spot = std::remove_cvref_t<decltype(std::declval<Worm&>().way)>;

	constexpr float sixtieth = 1.0f / 60;

	const auto tap = [](Mossworm& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto heard = [](Mossworm& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	// One step's time of the first worm: its head a cell on.
	const auto step = [](Mossworm& game, int count = 1)
	{
		for (int i = 0; i < count; ++i) { game.frame(game.worms.front().every); }
	};
	// Playing, the worm set off on the first frame.
	const auto playing = [&]()
	{
		Mossworm game;
		tap(game, Key::Num1);
		game.frame(sixtieth);
		game.takeSounds();
		return game;
	};
	// A worm of these segments, the head first, going that way.
	const auto worm = [](const Mossworm& game, std::vector<Spot> segments, Spot way)
	{
		Worm made = game.worms.front();
		made.segments = std::move(segments);
		made.way = way;
		return made;
	};
	const auto stoneAt = [](const Mossworm& game, Spot spot)
	{
		return std::find_if(game.stones.begin(), game.stones.end(), [&](const Stone& stone) { return stone.spot == spot; });
	};
	// Frames until the seed in flight is gone, or a second.
	const auto throwSeed = [&](Mossworm& game)
	{
		tap(game, Key::Space);
		REQUIRE(game.seeds.size() == 1);
		for (int i = 0; i < 60 && !game.seeds.empty(); ++i) { game.frame(sixtieth); }
		CHECK(game.seeds.empty());
	};

	SECTION("the title waits for 1")
	{
		Mossworm game;
		CHECK(game.screen() == Screen::Title);
		game.frame(1);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
	}

	SECTION("the bed as its map draws it: stones, the line over the patch, one worm of twelve")
	{
		Mossworm game;
		CHECK(game.stones.size() == 59);
		CHECK(game.line.size() == 30);
		REQUIRE(game.worms.size() == 1);
		const Worm& first = game.worms.front();
		REQUIRE(first.segments.size() == 12);
		CHECK(first.segments.front() == Spot{ 12, 0 });
		CHECK(first.segments[1] == Spot{ 11, 0 });
		CHECK(first.segments.back() == Spot{ 1, 0 });
		CHECK(game.status.score == 0);
		CHECK(game.status.lives == 3);
	}

	SECTION("off to the right at once, twelve cells a second, the body after it")
	{
		Mossworm game = playing();
		const Worm& first = game.worms.front();
		CHECK(first.going);
		CHECK_THAT(first.every, WithinAbs(1.0 / 12, 0.0001));
		step(game, 3);
		CHECK(first.segments.front() == Spot{ 15, 0 });
		CHECK(first.segments[1] == Spot{ 14, 0 });
		CHECK(first.segments.size() == 12);
	}

	SECTION("a stone turns it round and a row down; so does the side")
	{
		Mossworm game = playing();
		game.stones.push_back({ Spot{ 14, 0 } });
		step(game);
		CHECK(game.worms.front().segments.front() == Spot{ 13, 0 });
		step(game);
		CHECK(game.worms.front().segments.front() == Spot{ 13, 1 });
		CHECK(game.worms.front().segments[1] == Spot{ 13, 0 });
		CHECK(game.worms.front().way == Spot{ -1, 0 });
		step(game, 13);
		CHECK(game.worms.front().segments.front() == Spot{ 0, 1 });
		step(game);
		CHECK(game.worms.front().segments.front() == Spot{ 0, 2 });
		CHECK(game.worms.front().way == Spot{ 1, 0 });
	}

	SECTION("at the bottom it rises, and the line over the patch sends it back down")
	{
		Mossworm game = playing();
		game.stones.clear();
		game.worms.front() = worm(game, { Spot{ 29, 31 }, Spot{ 28, 31 }, Spot{ 27, 31 } }, Spot{ 1, 0 });
		step(game);
		const Worm& first = game.worms.front();
		CHECK(first.segments.front() == Spot{ 29, 30 });
		CHECK(first.way == Spot{ -1, 0 });
		CHECK(first.look != game.worms.front().lookAt(1));

		// rising, a stone across sends it up into the line, and back down
		const auto rising = first.look;
		game.worms.front() = worm(game, { Spot{ 3, 26 }, Spot{ 4, 26 } }, Spot{ -1, 0 });
		game.worms.front().look = rising;
		game.stones.push_back({ Spot{ 2, 26 } });
		const auto falling = Mossworm{}.worms.front().look;
		step(game);
		CHECK(first.segments.front() == Spot{ 3, 27 });
		CHECK(first.look == falling);
		CHECK(first.way == Spot{ 1, 0 });
	}

	SECTION("a seed wears a stone away, four seeds to a stone, a point for the last")
	{
		Mossworm game = playing();
		game.worms.front().going = false;
		const Spot above{ 14, 26 };
		REQUIRE(stoneAt(game, above) != game.stones.end());
		const auto whole = stoneAt(game, above)->look;
		throwSeed(game);
		CHECK(heard(game, Sound::Throw));
		REQUIRE(stoneAt(game, above) != game.stones.end());
		CHECK(stoneAt(game, above)->look != whole);
		throwSeed(game);
		throwSeed(game);
		REQUIRE(stoneAt(game, above) != game.stones.end());
		CHECK(game.status.score == 0);
		throwSeed(game);
		CHECK(stoneAt(game, above) == game.stones.end());
		CHECK(game.status.score == 1);
	}

	SECTION("a seed cuts a worm in two: a stone where it hit, the part behind a worm of its own")
	{
		Mossworm game = playing();
		game.stones.clear();
		std::vector<Spot> segments;
		for (int column = 20; column >= 9; --column) { segments.push_back(Spot{ column, 10 }); }
		game.worms.front() = worm(game, segments, Spot{ 1, 0 });
		game.worms.front().going = false;
		throwSeed(game);
		CHECK(heard(game, Sound::Pop));
		CHECK(game.status.score == 10);
		REQUIRE(game.worms.size() == 2);
		CHECK(game.worms[0].segments.size() == 6);
		CHECK(game.worms[0].segments.front() == Spot{ 20, 10 });
		REQUIRE(game.worms[1].segments.size() == 5);
		CHECK(game.worms[1].segments.front() == Spot{ 13, 10 });
		CHECK(game.worms[1].way == Spot{ 1, 0 });
		CHECK(game.worms[1].look == game.worms[0].look);
		CHECK(stoneAt(game, Spot{ 14, 10 }) != game.stones.end());

		// a head is worth a hundred
		game.stones.clear();
		game.worms[1].segments = { Spot{ 14, 12 }, Spot{ 13, 12 } };
		throwSeed(game);
		CHECK(game.status.score == 110);
		REQUIRE(game.worms.size() == 2);
		CHECK(game.worms[1].segments == std::vector<Spot>{ Spot{ 13, 12 } });
	}

	SECTION("the gardener is held back by the stones, and the edges")
	{
		Mossworm game = playing();
		game.worms.front().going = false;
		const float startY = game.gardener.position.y;
		game.key(Key::W, true);
		for (int i = 0; i < 60; ++i) { game.frame(sixtieth); }
		game.key(Key::W, false);
		CHECK(game.gardener.position.y < startY);
		CHECK(game.gardener.position.y > 40 + 27 * 16 - 5);

		game.key(Key::D, true);
		for (int i = 0; i < 120; ++i) { game.frame(sixtieth); }
		game.key(Key::D, false);
		CHECK(game.gardener.position.x <= 480 - game.gardener.size.x);
	}

	SECTION("caught by a worm: a burst, then a life gone and the worm started again")
	{
		Mossworm game = playing();
		game.worms.front() = worm(game, { Spot{ 14, 31 }, Spot{ 13, 31 } }, Spot{ 1, 0 });
		game.worms.front().going = false;
		game.frame(sixtieth);
		CHECK(heard(game, Sound::Hit));
		CHECK_FALSE(game.gardener.inPlay);
		game.frame(sixtieth);
		CHECK(game.screen() == Screen::Caught);
		CHECK(game.status.lives == 3);
		for (int i = 0; i < 90; ++i) { game.frame(sixtieth); }
		CHECK(game.screen() == Screen::Playing);
		CHECK(game.status.lives == 2);
		CHECK(game.gardener.inPlay);
		REQUIRE(game.worms.size() == 1);
		CHECK(game.worms.front().segments.size() == 12);
		CHECK(game.worms.front().segments.front().row == 0);
		CHECK(game.worms.front().going);
	}

	SECTION("all shot, another worm comes")
	{
		Mossworm game = playing();
		game.worms.clear();
		game.frame(sixtieth);
		REQUIRE(game.worms.size() == 1);
		CHECK(game.worms.front().segments.size() == 12);
		CHECK(game.worms.front().going);
	}

	SECTION("no lives left is the end; Space is a new game, from the title")
	{
		Mossworm game = playing();
		game.status.lives = 0;
		game.status.score = 40;
		game.frame(sixtieth);
		CHECK(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.status.score == 0);
		CHECK(game.status.lives == 3);
		CHECK_FALSE(game.worms.front().going);
	}

	SECTION("Pause stops it, and again goes on")
	{
		Mossworm game = playing();
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const Spot at = game.worms.front().segments.front();
		for (int i = 0; i < 60; ++i) { game.frame(sixtieth); }
		CHECK(game.worms.front().segments.front() == at);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);
		step(game);
		CHECK(game.worms.front().segments.front() == Spot{ at.column + 1, at.row });
	}
}
