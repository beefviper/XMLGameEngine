// computer.h
// XML Game Engine
// author: beefviper
// date: Dec 18, 2026

#pragma once

#include <array>
#include <cstddef>
#include <optional>
#include <string>
#include <utility>
#include <vector>

namespace xge
{
	// What a board's search can measure of a board: each the computer's side
	// less the other's (game/think.cpp).
	enum class Measure : std::size_t
	{
		pieces,     // pieces held, each by its look's <worth> (1 for any other)
		mobility,   // moves there are
		lines,      // runs of cells a line could still be made in, the fuller the more
		chain,      // moves short of a chain, with the other side answering (fewer is better)
		ways,       // free cells that would bring the chain that near
		middle,     // pieces' nearness to the middle of the board
		toward,     // steps the pieces have to go (fewer is better)
		hindmost,   // steps the furthest-back piece has to go (fewer is better)
		claims,     // cells or boxes claimed
	};
	inline constexpr std::size_t kMeasures = 9;
	inline constexpr std::array<const char*, kMeasures> kMeasureNames{ "pieces", "mobility", "lines", "chain", "ways", "middle", "toward", "hindmost", "claims" };

	// <computers> > <computer name="..." from="...">: how a computer player
	// plays, taken by a <think computer="...">. The rules and what wins
	// come from the game; this is what it values (<strategy>), how far it
	// looks (<lookahead>) and how it feels to play against (<manner>).
	// What it leaves out is worked out from the board (as when there is
	// no computer=), and the pacing everyone has.
	struct Computer
	{
		std::string name;
		// <strategy>: each measure's weight; none written: worked out from the board.
		std::array<std::optional<float>, kMeasures> weights{};
		std::vector<std::pair<std::string, float>> worths;
		// <lookahead>
		std::optional<int> depth;
		// <manner>: seconds before a move, between the picker's steps, on
		// the last cell before the press; how often it takes a move a step
		// worse than its best.
		float pause{ 0.7f };
		float pace{ 0.15f };
		float beat{ 0.35f };
		float slip{ 0.0f };

		bool hasStrategy() const noexcept
		{
			for (const auto& weight : weights)
			{
				if (weight) { return true; }
			}
			return false;
		}
	};
}
