// nightwings.h
// XML Game Engine
// author: beefviper
// date: Dec 1, 2026
//
// What nightwings.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, the lantern rolling
// and its one steered beam, each wave's moths flapping, sweeping and turning
// round, shaking down spores, a hit, luna moths splitting into mothlings,
// hawk moths taking two hits, a lantern put out by a spore, a moth or a
// mothling, the waves one after another with a spare lantern each, winning,
// losing, a pause and a new game. It shares no code with the engine, so this
// checks what happens, not every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <cmath>
#include <utility>

template <typename NightWings>
void nightwings_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Matchers::WithinAbs;
	using Screen = decltype(std::declval<const NightWings&>().screen());
	using Sound = typename decltype(std::declval<NightWings&>().takeSounds())::value_type;
	using Moth = typename decltype(std::declval<NightWings&>().wave1Moths)::value_type;
	using Spore = typename decltype(std::declval<NightWings&>().spores)::value_type;
	using Look = decltype(std::declval<Moth&>().look);
	using MessageLook = decltype(std::declval<NightWings&>().message.look);

	constexpr float width = 640;
	constexpr float height = 480;
	constexpr float slide = 300;
	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](NightWings& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](NightWings& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto heard = [](NightWings& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	// The moths of a list still, high up, never turning or shaking down spores.
	const auto parked = [](std::vector<Moth>& moths)
	{
		for (Moth& moth : moths)
		{
			moth.position.y = 40;
			moth.velocity = {};
			moth.untilReverse = 100;
			moth.untilFire = 100;
		}
	};
	const auto playing = [&]()
	{
		NightWings game;
		tap(game, Key::Num1);
		parked(game.wave1Moths);
		game.takeSounds();
		return game;
	};
	const auto sporeAt = [](float x, float y)
	{
		Spore spore;
		spore.position = { x, y };
		spore.velocity = { 0, 240 };
		spore.size = { 4, 12 };
		return spore;
	};
	// A moth of a list where the lantern's beam goes up into it.
	const auto overLantern = [](NightWings& game, Moth& moth)
	{
		moth.position = { game.player.position.x + 18 - moth.size.x / 2, game.player.position.y - 80 };
	};

	SECTION("the title waits for 1, and the first wave starts with its sound")
	{
		NightWings game;
		CHECK(game.screen() == Screen::Title);
		frames(game, 30);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(heard(game, Sound::Wave));
	}

	SECTION("six fluttering moths in two rows, each at its own speed, the lantern at the bottom")
	{
		NightWings game;
		REQUIRE(game.wave1Moths.size() == 6);
		CHECK(game.wave2Moths.empty());
		CHECK(game.wave3Moths.empty());
		const float xs[] = { 70, 260, 450, 165, 355, 545 };
		const float speeds[] = { 120, -150, 90, -120, 150, -90 };
		for (std::size_t i = 0; i < 6; ++i)
		{
			const Moth& moth = game.wave1Moths[i];
			CHECK(moth.position.x == xs[i]);
			CHECK(moth.position.y == (i < 3 ? 70 : 130));
			CHECK_THAT(moth.velocity.x, WithinAbs(speeds[i], 0.01));
			CHECK(moth.velocity.y == 0);
			CHECK(moth.size.x == 33);
			CHECK(moth.size.y == 21);
			CHECK(moth.look == Look::Up);
			CHECK(moth.untilReverse >= 1);
			CHECK(moth.untilReverse <= 3);
			CHECK(moth.untilFire >= 2);
			CHECK(moth.untilFire <= 5);
		}
		CHECK(game.player.size.x == 39);
		CHECK(game.player.size.y == 21);
		CHECK_THAT(game.player.position.x, WithinAbs(width / 2 - 19.5f, 0.01));
		CHECK_THAT(game.player.position.y, WithinAbs(height - 21 - 30, 0.01));
		CHECK(game.player.lives == 3);
		CHECK(game.player.score == 0);
	}

	SECTION("A and D or the arrows roll the lantern, and the sides hold it")
	{
		NightWings game = playing();
		game.key(Key::A, true);
		frames(game, 30);
		CHECK_THAT(game.player.position.x, WithinAbs(width / 2 - 19.5f - slide / 2, 0.5));
		frames(game, 60);
		CHECK_THAT(game.player.position.x, WithinAbs(0, 0.01));
		game.key(Key::A, false);
		game.key(Key::Right, true);
		frames(game, 150);
		CHECK_THAT(game.player.position.x, WithinAbs(width - 39, 0.01));
	}

	SECTION("Space shines one beam at a time, up from the lantern, steered with it")
	{
		NightWings game = playing();
		tap(game, Key::Space);
		REQUIRE(game.beams.size() == 1);
		CHECK(heard(game, Sound::Fire));
		CHECK(game.beams[0].size.x == 3);
		CHECK(game.beams[0].size.y == 18);
		CHECK(game.beams[0].velocity.y == -540);
		tap(game, Key::Space);
		CHECK(game.beams.size() == 1);
		game.key(Key::D, true);
		frames(game, 20);
		REQUIRE(game.beams.size() == 1);
		CHECK_THAT(game.beams[0].position.x, WithinAbs(game.player.position.x + 18, 0.01));
		game.key(Key::D, false);
		frames(game, 60);
		CHECK(game.beams.empty());
		tap(game, Key::Space);
		CHECK(game.beams.size() == 1);
	}

	SECTION("the moths flap, a picture every quarter of a second, and turn round at the sides")
	{
		NightWings game = playing();
		CHECK(game.wave1Moths[0].look == Look::Up);
		frames(game, 16);
		for (const Moth& moth : game.wave1Moths) { CHECK(moth.look == Look::Down); }
		frames(game, 15);
		for (const Moth& moth : game.wave1Moths) { CHECK(moth.look == Look::Up); }

		Moth& moth = game.wave1Moths[0];
		moth.velocity = { 120, 0 };
		moth.position.x = width - 33;
		frames(game, 2);
		CHECK(moth.velocity.x == -120);
		moth.position.x = -1;
		frames(game, 1);
		CHECK(moth.velocity.x == 120);
	}

	SECTION("a moth turns round on its own timer, drawn again each time")
	{
		NightWings game = playing();
		Moth& moth = game.wave1Moths[0];
		moth.velocity = { 120, 0 };
		moth.position.x = 300;
		moth.untilReverse = 0.05f;
		frames(game, 4);
		CHECK(moth.velocity.x == -120);
		CHECK(moth.untilReverse >= 0.9f);
		CHECK(moth.untilReverse <= 3);
		CHECK(game.wave1Moths[1].velocity.x == 0);
	}

	SECTION("each moth shakes down a spore from under it, eight at most")
	{
		NightWings game = playing();
		Moth& moth = game.wave1Moths[0];
		moth.untilFire = 0.05f;
		frames(game, 4);
		REQUIRE(game.spores.size() == 1);
		const Spore& spore = game.spores[0];
		CHECK(spore.size.x == 4);
		CHECK(spore.size.y == 12);
		CHECK(spore.velocity.y == 240);
		CHECK_THAT(spore.position.x, WithinAbs(moth.position.x + 16.5f - 2, 0.01));
		CHECK(std::abs(spore.position.y - (moth.position.y + 21)) <= 10);
		CHECK(moth.untilFire >= 1.9f);

		for (Moth& each : game.wave1Moths) { each.untilFire = 0.1f; }
		for (int i = 0; i < 600; ++i)
		{
			game.frame(sixtieth);
			for (auto& each : game.spores) { each.position.y = 200; }
		}
		CHECK(game.spores.size() == 8);
	}

	SECTION("a beam meeting a moth scores 30 and leaves a puff")
	{
		NightWings game = playing();
		overLantern(game, game.wave1Moths[0]);
		tap(game, Key::Space);
		game.takeSounds();
		frames(game, 10);
		CHECK(game.wave1Moths.size() == 5);
		CHECK(game.beams.empty());
		CHECK(game.player.score == 30);
		CHECK(heard(game, Sound::Hit));
		CHECK(game.booms.size() == 1);
		frames(game, 30);
		CHECK(game.booms.empty());
	}

	SECTION("the second wave: a luna moth hit splits into two mothlings that drift down, swaying")
	{
		NightWings game = playing();
		game.wave1Moths.clear();
		frames(game, 1);
		REQUIRE(game.wave2Moths.size() == 4);
		const float speeds[] = { 150, -150, -120, 120 };
		for (std::size_t i = 0; i < 4; ++i)
		{
			CHECK_THAT(game.wave2Moths[i].velocity.x, WithinAbs(speeds[i], 0.01));
			CHECK(game.wave2Moths[i].look == Look::Moths1);
			CHECK(game.wave2Moths[i].size.x == 39);
		}
		frames(game, 16);
		CHECK(game.wave2Moths[0].look == Look::Moths2);

		parked(game.wave2Moths);
		overLantern(game, game.wave2Moths[0]);
		game.takeSounds();
		tap(game, Key::Space);
		frames(game, 10);
		CHECK(game.wave2Moths.size() == 3);
		CHECK(game.player.score == 50);
		CHECK(heard(game, Sound::Split));
		REQUIRE(game.mothlings.size() == 2);
		for (const auto& mothling : game.mothlings)
		{
			CHECK(mothling.velocity.y == 150);
			CHECK(std::abs(mothling.velocity.x) <= 120);
			CHECK(mothling.size.x == 21);
			CHECK(mothling.size.y == 15);
		}

		// the wave is not over while mothlings are about
		game.wave2Moths.clear();
		game.mothlings[0].position = { 20, 100 };
		game.mothlings[1].position = { 600, 100 };
		frames(game, 1);
		CHECK(game.wave3Moths.empty());
		// they bounce off the sides, and are gone at the ground
		game.mothlings[0].velocity.x = -120;
		game.mothlings[0].position.x = -1;
		frames(game, 1);
		CHECK(game.mothlings[0].velocity.x == 120);
		game.mothlings[0].position.y = height - 15;
		game.mothlings[1].position.y = height - 15;
		frames(game, 2);
		CHECK(game.mothlings.empty());
		frames(game, 1);
		CHECK(game.wave3Moths.size() == 3);
	}

	SECTION("a beam on a mothling scores 25, and a mothling on the lantern puts it out")
	{
		NightWings game = playing();
		game.wave1Moths.clear();
		frames(game, 1);
		parked(game.wave2Moths);
		overLantern(game, game.wave2Moths[0]);
		tap(game, Key::Space);
		frames(game, 10);
		REQUIRE(game.mothlings.size() == 2);
		for (auto& mothling : game.mothlings) { mothling.velocity = {}; }
		game.mothlings[0].position = { game.player.position.x + 18 - 10, game.player.position.y - 80 };
		game.mothlings[1].position = { game.player.position.x + 9, game.player.position.y + 6 };
		frames(game, 1);
		CHECK_FALSE(game.player.inPlay);
		CHECK(game.mothlings.size() == 1);
		frames(game, 80);
		REQUIRE(game.player.inPlay);
		tap(game, Key::Space);
		frames(game, 10);
		CHECK(game.mothlings.empty());
		CHECK(game.player.score == 50 + 25);
	}

	SECTION("the third wave: a hawk moth singed by the first hit, gone at the second")
	{
		NightWings game = playing();
		game.wave1Moths.clear();
		frames(game, 1);
		game.wave2Moths.clear();
		frames(game, 1);
		REQUIRE(game.wave3Moths.size() == 3);
		CHECK(game.wave3Moths[0].look == Look::Full);
		CHECK(game.wave3Moths[0].size.x == 45);
		CHECK(game.wave3Moths[0].size.y == 24);
		parked(game.wave3Moths);
		Moth& moth = game.wave3Moths[0];
		overLantern(game, moth);
		game.takeSounds();
		const int score = game.player.score;
		tap(game, Key::Space);
		frames(game, 10);
		REQUIRE(game.wave3Moths.size() == 3);
		CHECK(game.wave3Moths[0].look == Look::Singed);
		CHECK(game.player.score == score + 20);
		CHECK(heard(game, Sound::Hurt));
		tap(game, Key::Space);
		frames(game, 10);
		CHECK(game.wave3Moths.size() == 2);
		CHECK(game.player.score == score + 120);
		CHECK(heard(game, Sound::Hit));
	}

	SECTION("a spore on the lantern puts it out, and only then is a lantern gone")
	{
		NightWings game = playing();
		game.spores.push_back(sporeAt(game.player.position.x + 18, game.player.position.y));
		game.spores.push_back(sporeAt(100, 100));
		frames(game, 1);
		CHECK_FALSE(game.player.inPlay);
		CHECK(heard(game, Sound::Lost));
		CHECK(game.wrecks.size() == 1);
		CHECK(game.player.lives == 3);
		const float x = game.player.position.x;
		game.key(Key::A, true);
		tap(game, Key::Space);
		frames(game, 30);
		CHECK(game.beams.empty());
		CHECK(game.player.position.x == x);
		game.key(Key::A, false);
		frames(game, 50);
		CHECK(game.wrecks.empty());
		CHECK(game.player.inPlay);
		CHECK(game.player.lives == 2);
		CHECK(game.spores.empty());
		CHECK_THAT(game.player.position.x, WithinAbs(width / 2 - 19.5f, 0.01));
	}

	SECTION("a moth on the lantern puts it out too")
	{
		NightWings game = playing();
		game.wave1Moths[0].position = { game.player.position.x, game.player.position.y + 8 };
		frames(game, 1);
		CHECK_FALSE(game.player.inPlay);
		CHECK(game.wrecks.size() == 1);
	}

	SECTION("a wave cleared: a spare lantern, up to six, and the spores and beam gone")
	{
		NightWings game = playing();
		game.spores.push_back(sporeAt(100, 100));
		game.wave1Moths.clear();
		frames(game, 1);
		CHECK(game.player.lives == 4);
		CHECK(heard(game, Sound::Wave));
		CHECK(game.spores.empty());
		CHECK(game.wave2Moths.size() == 4);
		CHECK(game.wave().speed == 150);

		game.player.lives = 6;
		game.wave2Moths.clear();
		frames(game, 1);
		CHECK(game.player.lives == 6);
		CHECK(game.wave3Moths.size() == 3);
	}

	SECTION("clearing the third wave is dawn")
	{
		NightWings game = playing();
		game.wave1Moths.clear();
		frames(game, 1);
		game.wave2Moths.clear();
		frames(game, 1);
		CHECK(game.screen() == Screen::Playing);
		game.takeSounds();
		game.wave3Moths.clear();
		frames(game, 1);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == MessageLook::Won);
		CHECK(heard(game, Sound::Wave));
	}

	SECTION("out of lanterns, the game is over")
	{
		NightWings game = playing();
		game.player.lives = 1;
		game.spores.push_back(sporeAt(game.player.position.x + 18, game.player.position.y));
		frames(game, 100);
		CHECK(game.player.lives == 0);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == MessageLook::Lost);
	}

	SECTION("Pause stops the game until Pause again")
	{
		NightWings game;
		tap(game, Key::Num1);
		frames(game, 5);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const float x = game.wave1Moths[0].position.x;
		frames(game, 30);
		CHECK(game.wave1Moths[0].position.x == x);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);
		frames(game, 1);
		CHECK(game.wave1Moths[0].position.x != x);
	}

	SECTION("Space after the end is a new game, from the title")
	{
		NightWings game = playing();
		game.player.score = 300;
		game.wave1Moths.clear();
		frames(game, 1);
		game.player.lives = 0;
		frames(game, 1);
		REQUIRE(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.player.score == 0);
		CHECK(game.player.lives == 3);
		CHECK(game.wave().speed == 120);
		CHECK(game.wave1Moths.size() == 6);
		CHECK(game.wave2Moths.empty());
		CHECK(game.mothlings.empty());
	}
}
