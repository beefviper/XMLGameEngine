// bodies.h
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#pragma once

#include "game/object.h"
#include "game/types.h"
#include "play/solver.h"

#include <cstddef>
#include <cstdint>
#include <memory>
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

		// A <tie> as the solver has it, or what a body carries, pinned to it.
		struct Laid
		{
			ObjectId by;
			std::uint64_t first{};
			std::uint64_t second{};
			Spot onFirst;      // from each one's centre, as it lies unturned
			Spot onSecond;
			float length{};
			std::vector<Solid> links;
			std::vector<Bond> bonds;
			bool used{ false };
		};

		void tieThem(std::vector<Object>& objects, FrameRules& rules, double seconds);
		void lay(Laid& laid, const Object::Tie& tie, const Object& object, const std::vector<Object>& objects, int thickness, std::size_t from, std::size_t to);
		void pinCarried(const std::vector<Object>& objects, FrameRules& rules);
		void part(Laid& laid, Object::Tie& tie);
		void stir(const Laid& laid);
		void readTies(FrameRules& rules, std::size_t bodies);
		std::size_t solidOf(std::uint64_t id) const noexcept;
		Spot placeOn(const Solid& solid, Spot way) const noexcept;

		static constexpr std::size_t kNone = static_cast<std::size_t>(-1);

		std::unique_ptr<Solver> solver;      // made for the first body
		std::vector<Solid> solids;
		std::vector<Solid> earlier;
		std::vector<Bond> bonds;
		std::vector<Laid> ties;
		std::vector<Laid> carried;
		std::vector<ObjectId> tiesInPlay;  // in the order of their bonds
		std::vector<Left> left;
		std::vector<Spot> centres;         // by solid: from its picture's middle
		std::vector<std::size_t> objectOf;   // by solid; a link's is its rope
		bool playing{ false };
	};
}
