// computer.h
// XML Game Engine
// author: beefviper
// date: Dec 18, 2026

#pragma once

#include <array>
#include <cstddef>
#include <optional>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

namespace xge
{
	// What a computer can measure: of a board, by the search, each the
	// computer's side less the other's (game/think.cpp); of cards; and of
	// any game, by looking ahead (engine/ahead.cpp).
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
		tricks,     // tricks taken, by a card player (game/holders.cpp): less than 0 keeps out of them
		lives,      // lives kept (game/goals.h says which numbers they are)
		score,      // points scored, less another player's
		roam,       // new ground covered by what its keys move
		race,       // steps the other side's route pieces have to go, less its own (game/routes.cpp)
		points,     // cells of its route holding two or more of its pieces, those in the last six twice
		risk,       // each lone piece by the other's rolls of 36 that hit it, times its steps + 8 (less is better)
		corners,    // pieces in the board's four corner cells
	};
	inline constexpr std::size_t kMeasures = 17;
	inline constexpr std::array<const char*, kMeasures> kMeasureNames{ "pieces", "mobility", "lines", "chain", "ways", "middle", "toward", "hindmost", "claims", "tricks", "lives", "score", "roam", "race", "points", "risk", "corners" };

	// How a computer looks ahead at a board (<lookahead method="...">).
	enum class Lookahead
	{
		AlphaBeta,  // every move that could matter: what cannot is left out
		Minimax,    // every move there is; it finds the same moves
		Playouts    // each move played out to the end by chance, many times
	};
	inline constexpr std::pair<std::string_view, Lookahead> kLookaheadNames[]{
		{ "alphabeta", Lookahead::AlphaBeta }, { "minimax", Lookahead::Minimax }, { "playouts", Lookahead::Playouts } };

	// What every computer that looks ahead at a board does in a game made
	// from now on, whatever its file says (xgecli --lookahead); none: as each
	// <lookahead> says.
	std::optional<Lookahead> givenLookahead() noexcept;
	void giveLookahead(std::optional<Lookahead> how) noexcept;

	// A hint in a <strategy>, for a computer looking ahead: what the game
	// would not say by itself. <toward> names what to near (object= or
	// class=), <lower> a number to bring down; each the less the better.
	struct Hint
	{
		std::string object;
		std::string objClass;
		std::string variable;
		float weight{ 1.0f };
	};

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
		std::vector<Hint> hints;
		// <lookahead>: how, and the moves, for a board's search, or how many
		// games each move is played out in; seconds, for one that plays any
		// game by trying its choices that far on.
		Lookahead lookahead{ Lookahead::AlphaBeta };
		int games{ 200 };
		std::optional<int> depth;
		std::optional<float> seconds;
		// <manner>: seconds before its first press of a turn, between the
		// picker's steps, between presses (on the last cell before one);
		// how often it takes a move a step worse than its best. Left out:
		// a searching computer's pace a person can follow (pauseOr...), and
		// none for one with <rules>.
		std::optional<float> pause;
		std::optional<float> pace;
		std::optional<float> beat;
		float slip{ 0.0f };
		// <knows>: <played />, every item laid on a trick since the items
		// were gathered, so it knows the highest left of each suit.
		bool knowsPlayed{ false };
		// <rules>: conditions holding keys, put where a <think> takes it
		// (load/merge withComputers).
		bool rules{ false };

		float pauseOr() const noexcept { return pause.value_or(rules ? 0.0f : 0.7f); }
		float paceOr() const noexcept { return pace.value_or(rules ? 0.0f : 0.15f); }
		float beatOr() const noexcept { return beat.value_or(rules ? 0.0f : 0.35f); }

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
