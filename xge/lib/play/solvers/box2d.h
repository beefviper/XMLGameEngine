// box2d.h
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#pragma once

#include "play/solver.h"

#include <cstdint>
#include <memory>
#include <vector>

namespace xge
{
	// Box2D in the place of our own solver, as it comes: 60 steps a second of
	// four small ones each. To see what ours ought to do and to cost; no game
	// is written out with it.
	class Box2dSolver final : public Solver
	{
	public:
		Box2dSolver();
		~Box2dSolver() override;

		void play(std::vector<Solid>& solids, std::vector<Bond>& bonds, double seconds) override;
		const std::vector<Strike>& strikes() const noexcept override { return struck; }
		bool stands(std::uint64_t id) const noexcept override;
		void forget() noexcept override;

	private:
		struct World;
		std::unique_ptr<World> world;
		std::vector<Strike> struck;
	};
}
