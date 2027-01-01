// bodies.h
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#pragma once

#include "game/object.h"
#include "game/types.h"
#include "play/solver.h"

#include <cstdint>
#include <vector>

namespace xge
{
	class FrameRules;

	// What stacks, topples and hangs, as the objects with a <body>: each frame
	// they are handed to the Solver, and go through the frame's move by what
	// came of it, so they meet all else on their way as any object does.
	class Bodies
	{
	public:
		// Works out where every body in play goes this frame, before the move.
		void play(std::vector<Object>& objects, FrameRules& rules, float seconds);

		// After the move: each exactly where that was, unless a rule put it
		// elsewhere, and the rules of those that struck each other.
		void settle(std::vector<Object>& objects, FrameRules& rules);

	private:
		// An object as the last frame left it, to know whether anything but the
		// solver moved it since.
		struct Left
		{
			std::uint64_t id{};
			Vector2f position;
			Vector2f velocity;
			float heading{};
			float spin{};
		};

		Solver solver;
		std::vector<Solid> solids;
		std::vector<Solid> earlier;
		std::vector<Bond> bonds;
		std::vector<Left> left;
		std::vector<std::size_t> objectOf;   // by solid
		bool playing{ false };
	};
}
