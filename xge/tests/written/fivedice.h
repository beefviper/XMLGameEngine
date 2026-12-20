// fivedice.h
// XML Game Engine
// author: beefviper
// date: Dec 11, 2026
//
// What fivedice.xml written out must do, whoever wrote it, run on the one
// windows-cpp-shape writes (test_written_games.cpp): the title's 1 and 2, a roll
// giving each die a face and the cup their sum, kept dice turning gold and
// staying, three rolls a turn, the boxes' offers from the patterns, two
// cards written in turn to the end, the computer's own turn, what it would
// keep and where a poor roll goes, and a box's looks. It shares no code
// with the engine, so this checks what happens, not every frame.

#pragma once

#include <catch2/catch_test_macros.hpp>

#include <SFML/Window/Keyboard.hpp>

#include <array>
#include <cstddef>
#include <type_traits>
#include <utility>

template <typename FiveDice>
void fivedice_plays()
{
	using Key = sf::Keyboard::Key;
	using Screen = decltype(std::declval<const FiveDice&>().screen());
	using Box = typename std::remove_cvref_t<decltype(std::declval<FiveDice&>().one)>::value_type;
	using Die = typename std::remove_cvref_t<decltype(std::declval<FiveDice&>().dice)>::value_type;

	constexpr float sixtieth = 1.0f / 60;

	const auto frames = [](FiveDice& game, int count)
	{
		for (int at = 0; at < count; ++at) { game.frame(sixtieth); }
	};
	const auto tap = [&](FiveDice& game, Key key)
	{
		game.key(key, true);
		game.key(key, false);
		frames(game, 2);
	};
	const auto playing = [&](Key players)
	{
		FiveDice game;
		tap(game, players);
		return game;
	};
	const auto showing = [&](FiveDice& game, std::array<int, 5> faces)
	{
		for (std::size_t at = 0; at < faces.size(); ++at) { game.dice[at].worth = faces[at]; }
		frames(game, 1);
	};
	const auto filled = [](const auto& column)
	{
		int count = 0;
		for (const Box& box : column) { count += box.filled; }
		return count;
	};

	SECTION("the title waits for 1 or 2")
	{
		FiveDice game;
		CHECK(game.screen() == Screen::Title);
		tap(game, Key::Space);
		CHECK(game.screen() == Screen::Title);
		CHECK(playing(Key::Num1).people == 1);
		CHECK(playing(Key::Num2).people == 2);
		CHECK(playing(Key::Num2).screen() == Screen::Playing);
	}

	SECTION("a roll gives each die a face and the cup their sum")
	{
		FiveDice game = playing(Key::Num2);
		CHECK(game.card.rolls == 0);
		tap(game, Key::Space);
		CHECK(game.card.rolls == 1);
		int sum = 0;
		for (const Die& die : game.dice)
		{
			CHECK(die.worth >= 1);
			CHECK(die.worth <= 6);
			sum += die.worth;
		}
		CHECK(game.cupWorth() == sum);
	}

	SECTION("a kept die turns gold and is not rolled, and a turn has three rolls")
	{
		FiveDice game = playing(Key::Num2);
		tap(game, Key::Num2);
		CHECK(game.dice[1].kept == 0); // nothing to keep before a roll

		tap(game, Key::Space);
		tap(game, Key::Num2);
		CHECK(game.dice[1].kept == 1);
		CHECK(game.dice[1].colors != game.dice[0].colors);

		const int kept = game.dice[1].worth;
		tap(game, Key::Space);
		tap(game, Key::Space);
		CHECK(game.card.rolls == 3);
		CHECK(game.dice[1].worth == kept);
		tap(game, Key::Space);
		CHECK(game.card.rolls == 3);

		tap(game, Key::Num2);
		CHECK(game.dice[1].kept == 0);
	}

	SECTION("the lower boxes offer what the patterns make")
	{
		FiveDice game = playing(Key::Num2);
		tap(game, Key::Space);

		showing(game, { 3, 5, 3, 5, 3 });
		CHECK(game.threePattern() == 1);
		CHECK(game.housePattern() == 1);
		CHECK(game.fourPattern() == 0);
		CHECK(game.offer(game.one[2]) == 9);
		CHECK(game.offer(game.one[4]) == 10);
		CHECK(game.offer(game.one[6]) == 19);
		CHECK(game.offer(game.one[7]) == 0);
		CHECK(game.offer(game.one[8]) == 25);
		CHECK(game.offer(game.one[12]) == 19);

		showing(game, { 6, 1, 3, 2, 4 });
		CHECK(game.offer(game.one[9]) == 30);
		CHECK(game.offer(game.one[10]) == 0);
		CHECK(game.offer(game.one[8]) == 0);

		showing(game, { 2, 6, 4, 5, 3 });
		CHECK(game.offer(game.one[9]) == 30);
		CHECK(game.offer(game.one[10]) == 40);

		showing(game, { 4, 4, 4, 4, 4 });
		CHECK(game.offer(game.one[7]) == 20);
		CHECK(game.offer(game.one[11]) == 50);
		CHECK(game.offer(game.one[3]) == 20);
		CHECK(game.housePattern() == 0); // five alike is not a house
	}

	SECTION("a written box ends the turn, the players take turns, and full cards end the game")
	{
		FiveDice game = playing(Key::Num2);
		tap(game, Key::E);
		CHECK(game.card.turn == 1); // nothing rolled yet
		CHECK(game.card.player == 1);

		for (int row = 1; row <= 13; ++row)
		{
			for (int side = 1; side <= 2; ++side)
			{
				tap(game, Key::Space);
				tap(game, Key::Num1);
				tap(game, Key::Num4);
				if (row <= 6) { showing(game, { row, row, row, row, 1 }); }
				else { showing(game, { 2, 3, 4, 5, 6 }); }
				const auto& own = side == 1 ? game.one : game.two;
				const auto& other = side == 1 ? game.two : game.one;
				CHECK(game.writable(other[static_cast<std::size_t>(row - 1)]) == 0); // only the player on turn writes
				tap(game, Key::E);
				CHECK(own[static_cast<std::size_t>(row - 1)].filled == 1);
				CHECK(game.card.rolls == 0);
				for (const Die& die : game.dice)
				{
					CHECK(die.kept == 0);
					CHECK(die.colors == game.dice[1].colors);
				}
			}
			if (row < 13)
			{
				CHECK(game.card.turn == row + 1);
				CHECK(game.card.player == 1);
				tap(game, Key::S);
			}
		}
		// Upper: five ones, then four of each other face: 5 + 4*(2+..+6) = 85.
		CHECK(game.onecardUpper() == 85);
		CHECK(game.onecardBonus() == 35);
		// Lower on 2 3 4 5 6: both runs 70 and chance 20, nothing else.
		CHECK(game.onecardTotal() == 85 + 35 + 70 + 20);
		CHECK(game.twocardTotal() == 85 + 35 + 70 + 20);
		CHECK(game.screen() == Screen::Over);
		CHECK(game.overResult() == 5); // two players, a draw
	}

	SECTION("the computer plays its turn, and a person's keys wait")
	{
		FiveDice game = playing(Key::Num1);
		tap(game, Key::Space);
		game.card.at = 13;
		tap(game, Key::E);
		CHECK(game.card.player == 2);
		frames(game, 2);

		tap(game, Key::Space); // a person's keys do nothing on its turn
		CHECK(game.card.rolls == 0);

		for (int at = 0; at < 2000 && game.card.player == 2; ++at) { frames(game, 1); }
		CHECK(game.card.player == 1);
		CHECK(game.card.turn == 2);
		CHECK(filled(game.two) == 1);
	}

	SECTION("what the computer would keep, and where a poor roll goes")
	{
		FiveDice game = playing(Key::Num2);
		tap(game, Key::Space);
		// What it would keep: the number most dice show, two or more.
		showing(game, { 4, 2, 4, 6, 1 });
		CHECK(game.want(game.dice[0]) == 1);
		CHECK(game.want(game.dice[1]) == 0);
		CHECK(game.want(game.dice[2]) == 1);
		// A run of four: one of each of its numbers, the second 3 let go.
		showing(game, { 3, 5, 3, 2, 4 });
		CHECK(game.cardRun() == 2);
		CHECK(game.want(game.dice[0]) == 1);
		CHECK(game.want(game.dice[1]) == 1);
		CHECK(game.want(game.dice[2]) == 0);
		CHECK(game.want(game.dice[3]) == 1);
		CHECK(game.want(game.dice[4]) == 1);
		// A poor last roll goes where it loses least: twos, not a run box at 0.
		showing(game, { 2, 2, 5, 5, 3 });
		CHECK(game.pick(game.two[1]) == -1);
		CHECK(game.pick(game.two[9]) == -26);
		CHECK(game.pick(game.two[0]) == -2);
		CHECK(game.cardBest() == -1);
	}

	SECTION("a whole game against the computer comes to its end")
	{
		FiveDice game = playing(Key::Num1);
		for (int at = 0; at < 16000 && game.screen() == Screen::Playing; ++at)
		{
			if (game.card.player == 1)
			{
				tap(game, Key::Space);
				game.card.at = game.card.turn;
				tap(game, Key::E);
			}
			frames(game, 1);
		}
		CHECK(game.screen() == Screen::Over);
		CHECK(filled(game.two) == 13);
		CHECK(game.twocardTotal() > 0);
	}

	SECTION("a box waits empty, is open while its player rolls, and written once written")
	{
		using Look = typename Box::Look;
		FiveDice game = playing(Key::Num2);
		CHECK(game.one[12].look == Look::Waiting);
		tap(game, Key::Space);
		showing(game, { 1, 2, 3, 4, 6 });
		CHECK(game.one[12].look == Look::Open);
		CHECK(game.offer(game.one[12]) == 16);
		CHECK(game.two[12].look == Look::Waiting);
		showing(game, { 6, 6, 6, 6, 6 });
		CHECK(game.offer(game.one[12]) == 30);
		game.card.at = 13;
		tap(game, Key::E);
		CHECK(game.one[12].look == Look::Written);
		CHECK(game.one[12].score == 30);
		CHECK(game.one[0].look == Look::Waiting); // off its turn the column waits again
	}
}
