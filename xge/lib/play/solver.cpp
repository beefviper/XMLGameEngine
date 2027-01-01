// solver.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#include "play/solver.h"
#include "play/solvers/own.h"
#ifdef XGE_WITH_BOX2D
#include "play/solvers/box2d.h"
#endif
#ifdef XGE_WITH_CHIPMUNK
#include "play/solvers/chipmunk.h"
#endif

#include <iterator>

namespace xge
{
	namespace
	{
		std::optional<BodyMethod> given;
	}

	std::optional<BodyMethod> givenBodies() noexcept { return given; }
	void giveBodies(std::optional<BodyMethod> method) noexcept { given = method; }

	std::vector<std::pair<std::string_view, BodyMethod>> bodyMethods()
	{
		std::vector<std::pair<std::string_view, BodyMethod>> all(std::begin(kBodyNames), std::end(kBodyNames));
#ifdef XGE_WITH_BOX2D
		all.emplace_back("box2d", BodyMethod::Box2D);
#endif
#ifdef XGE_WITH_CHIPMUNK
		all.emplace_back("chipmunk", BodyMethod::Chipmunk);
#endif
		return all;
	}

	std::unique_ptr<Solver> makeSolver(const BodyWay& way)
	{
#ifdef XGE_WITH_BOX2D
		if (way.method == BodyMethod::Box2D) { return std::make_unique<Box2dSolver>(); }
#endif
#ifdef XGE_WITH_CHIPMUNK
		if (way.method == BodyMethod::Chipmunk) { return std::make_unique<ChipmunkSolver>(); }
#endif
		return std::make_unique<OwnSolver>(way);
	}
}
