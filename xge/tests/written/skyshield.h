// skyshield.h
// XML Game Engine
// author: beefviper
// date: Dec 2, 2026
//
// What skyshield.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title, six hamlets and
// a shower of four, the meteors making for the nearest hamlet at the
// shower's speed and pointing the way they go, the sight steered, a flare
// sent straight at it that opens into a shield, a meteor burnt up in a
// shield scoring and starting again above the sky, a hamlet lost, the
// showers one after another, more and faster, the two endings, a pause and
// a new game. It shares no code with the engine, so this checks what
// happens, not every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <algorithm>
#include <cmath>
#include <utility>

template <typename SkyShield>
void skyshield_plays()
{
	using Key = sf::Keyboard::Key;
	using Catch::Matchers::WithinAbs;
	using Screen = decltype(std::declval<const SkyShield&>().screen());
	using Sound = typename decltype(std::declval<SkyShield&>().takeSounds())::value_type;
	using Meteor = typename decltype(std::declval<SkyShield&>().meteors)::value_type;
	using Shield = typename decltype(std::declval<SkyShield&>().shields)::value_type;
	using MeteorLook = decltype(std::declval<Meteor&>().look);
	using MessageLook = decltype(std::declval<SkyShield&>().message.look);

	constexpr float sixtieth = 1.0f / 60; // a step at 60 frames a second

	const auto tap = [](SkyShield& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
	};
	const auto frames = [](SkyShield& game, int count)
	{
		for (int i = 0; i < count; ++i) { game.frame(sixtieth); }
	};
	const auto heard = [](SkyShield& game, Sound sound)
	{
		const auto sounds = game.takeSounds();
		return std::find(sounds.begin(), sounds.end(), sound) != sounds.end();
	};
	const auto playing = [&]()
	{
		SkyShield game;
		tap(game, Key::Num1);
		game.takeSounds();
		return game;
	};
	const auto speed = [](const auto& thing) { return std::hypot(thing.velocity.x, thing.velocity.y); };
	const auto middle = [](const auto& thing) { return thing.position + thing.size / 2.0f; };

	SECTION("the title waits for 1; six hamlets stand and a shower of four starts above the sky")
	{
		SkyShield game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Num1);
		CHECK(game.screen() == Screen::Playing);
		CHECK(heard(game, Sound::Wave));
		CHECK(game.hamlets.size() == 6);
		REQUIRE(game.meteors.size() == 4);
		for (const Meteor& meteor : game.meteors)
		{
			CHECK(meteor.position.y < 0);
			CHECK(meteor.velocity.y == 48);
			CHECK(meteor.look == MeteorLook::Meteor);
		}
		CHECK(game.status.wave == 1);
	}

	SECTION("a meteor makes for the nearest hamlet at the shower's speed, pointing the way it goes")
	{
		SkyShield game = playing();
		frames(game, 20);
		for (const Meteor& meteor : game.meteors)
		{
			CHECK_THAT(speed(meteor), WithinAbs(48, 0.01));
			const auto nearest = std::min_element(game.hamlets.begin(), game.hamlets.end(), [&](const auto& a, const auto& b)
			{
				return std::hypot(middle(a).x - middle(meteor).x, middle(a).y - middle(meteor).y) < std::hypot(middle(b).x - middle(meteor).x, middle(b).y - middle(meteor).y);
			});
			const float across = middle(*nearest).x - middle(meteor).x;
			CHECK((across == 0 || (across > 0) == (meteor.velocity.x > 0)));
			const float pointing = std::atan2(meteor.velocity.x, -meteor.velocity.y) * 180 / 3.14159265f;
			CHECK_THAT(meteor.heading, WithinAbs(pointing, 0.5));
		}
	}

	SECTION("the sight moves with the keys and stays on the window; a flare flies straight at it")
	{
		SkyShield game = playing();
		const float startX = game.sight.position.x;
		game.key(Key::D, true);
		frames(game, 30);
		game.key(Key::D, false);
		CHECK_THAT(game.sight.position.x - startX, WithinAbs(150, 1));
		game.key(Key::W, true);
		frames(game, 120);
		game.key(Key::W, false);
		CHECK(game.sight.position.y == 0);

		frames(game, 4);
		tap(game, Key::Space);
		CHECK(heard(game, Sound::Launch));
		REQUIRE(game.flares.size() == 1);
		CHECK_THAT(speed(game.flares[0]), WithinAbs(420, 0.05));
		const sf::Vector2f apart = middle(game.sight) - middle(game.tower);
		const float distance = std::hypot(apart.x, apart.y);
		CHECK_THAT(game.flares[0].velocity.x, WithinAbs(apart.x / distance * 420, 0.5));
		CHECK_THAT(game.flares[0].velocity.y, WithinAbs(apart.y / distance * 420, 0.5));

		// three at most in the air
		tap(game, Key::Space);
		tap(game, Key::Space);
		tap(game, Key::Space);
		CHECK(game.flares.size() == 3);
	}

	SECTION("a flare that meets the sight opens into a shield, which swells, fades and is gone")
	{
		SkyShield game = playing();
		frames(game, 4);
		tap(game, Key::Space);
		game.takeSounds();
		bool bloomed = false;
		for (int i = 0; i < 90 && !bloomed; ++i)
		{
			frames(game, 1);
			bloomed = heard(game, Sound::Bloom);
		}
		CHECK(bloomed);
		CHECK(game.flares.empty());
		REQUIRE(game.shields.size() == 1);
		CHECK(std::abs(middle(game.shields[0]).x - middle(game.sight).x) < 10);
		frames(game, 50);
		CHECK(game.shields.empty());
	}

	SECTION("a meteor burnt up in a shield scores and starts again above the sky")
	{
		SkyShield game = playing();
		Shield shield;
		shield.position = { 300, 200 };
		shield.size = { 54, 54 };
		game.shields.push_back(shield);
		Meteor& meteor = game.meteors.front();
		meteor.position = { 320, 210 };
		frames(game, 1);
		CHECK(game.status.score == 25);
		CHECK(game.status.spent == 1);
		CHECK(meteor.position.y < 0);
	}

	SECTION("a meteor that lands on a hamlet destroys it; one that reaches the ground is counted")
	{
		SkyShield game = playing();
		Meteor& meteor = game.meteors.front();
		meteor.position = game.hamlets.front().position + sf::Vector2f{ 6, -8 };
		frames(game, 1);
		CHECK(heard(game, Sound::Crash));
		CHECK(game.hamlets.size() == 5);
		CHECK(game.status.spent == 1);
		CHECK(meteor.position.y < 0);

		Meteor& other = game.meteors.back();
		other.position = { 320, 470 };
		other.velocity = { 0, 48 };
		frames(game, 1);
		CHECK(game.status.spent == 2);
		CHECK(other.position.y < 0);
	}

	SECTION("enough meteors done with brings the next shower, more and faster; the third won is daybreak")
	{
		SkyShield game = playing();
		game.status.spent = 12;
		frames(game, 1);
		CHECK(heard(game, Sound::Wave));
		CHECK(game.status.spent == 0);
		CHECK(game.status.wave == 2);
		REQUIRE(game.meteors.size() == 6);
		CHECK(game.meteors[0].look == MeteorLook::Meteor2);
		CHECK(game.meteors[0].velocity.y == 66);

		game.status.spent = 18;
		frames(game, 1);
		CHECK(game.status.wave == 3);
		REQUIRE(game.meteors.size() == 8);
		CHECK(game.meteors[0].look == MeteorLook::Meteor3);
		CHECK(game.meteors[0].velocity.y == 84);

		game.takeSounds();
		game.status.spent = 24;
		frames(game, 1);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == MessageLook::Won);
		CHECK(heard(game, Sound::Wave));
	}

	SECTION("every hamlet gone, it is the end")
	{
		SkyShield game = playing();
		game.hamlets.clear();
		frames(game, 1);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.message.look == MessageLook::Lost);
		CHECK(heard(game, Sound::Theend));
	}

	SECTION("pause stops the sky; space on the end screen starts again from the title")
	{
		SkyShield game = playing();
		frames(game, 10);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Paused);
		const float at = game.meteors.front().position.y;
		frames(game, 60);
		CHECK(game.meteors.front().position.y == at);
		tap(game, Key::Pause);
		CHECK(game.screen() == Screen::Playing);

		game.status.score = 500;
		game.hamlets.clear();
		frames(game, 1);
		REQUIRE(game.screen() == Screen::Over);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(game.hamlets.size() == 6);
		CHECK(game.meteors.size() == 4);
		CHECK(game.status.score == 0);
		CHECK(game.status.wave == 1);
	}
}
