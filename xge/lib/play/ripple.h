// ripple.h
// XML Game Engine
// author: beefviper
// date: Dec 30, 2026

#pragma once

#include "game/types.h"

#include <cstddef>
#include <vector>

namespace xge
{
	class FrameRules;
	struct Object;

	// A <lockstep method="ripple"> formation: one of it moves a tick (a
	// sixtieth of a second), the last first, by as far as all of them would
	// have gone in a tick each. So with all there it goes at its velocity,
	// and with half of them left twice as fast.
	struct Ripple
	{
		std::size_t next{ 0 };   // one past the member whose turn it is; 0: a new round
		Vector2f step;           // how far each goes this round
		Vector2f asked;          // what a rule's <move> adds to the next
		float owed{ 0.0f };      // of a tick, not yet played
	};

	// Whether it moves in its turn, not by its velocity.
	bool ripples(const Object& object) noexcept;
	// The members whose turn comes in these seconds go their step.
	void moveRipples(std::vector<Object>& objects, FrameRules& rules, float seconds);
}
