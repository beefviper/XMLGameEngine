// steps.h
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#pragma once

#include "play/moves.h"

#include <cstddef>
#include <optional>
#include <vector>

namespace xge
{
	// One frame's move in small steps, all of a length: what moveStepped and
	// moveWhole share. Everything goes a step, and what then overlaps meets,
	// the first to have touched first.
	class Steps
	{
	public:
		Steps(FrameMoves& moves, int steps);
		virtual ~Steps() = default;
		Steps(const Steps&) = delete;
		Steps& operator=(const Steps&) = delete;

		void play();

	protected:
		FrameMoves& frame;
		std::vector<Object>& all;
		const std::vector<MovePair>& pairs;
		StepLists& lists;
		int count;
		float share;           // of the frame, that a step is
		float played{ 0.0f };  // of the frame, once this step is taken

		// How far one goes in a step, as the frame begins and when a touch
		// has changed it.
		virtual void paceOf(std::size_t i) = 0;
		// Everything a step on; the last one ends the frame exactly.
		virtual void goOn(bool last) = 0;
		// Whether the two touch where they now are.
		virtual std::optional<StepLists::Met> hitOf(std::size_t pair) = 0;
		// Each back to where it was when they touched, and their rules run
		// there. One they leave as it was goes on from where the step took
		// it; one they changed goes the rest of the step its new way.
		virtual void react(const StepLists::Met& met, std::vector<std::size_t>& changed) = 0;
		virtual void finish() {}

		bool turns(const MovePair& pair) const { return frame.spinning(pair.i) || (pair.second && frame.spinning(pair.j)); }

	private:
		bool isNear(const MovePair& pair);
		void meet();
	};

	// So many steps of `rate` a second that the frame is covered.
	int stepsIn(float seconds, float rate);
}
