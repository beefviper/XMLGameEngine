// physics.cpp
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#include "play/physics.h"

#include <optional>

namespace xge
{
	namespace
	{
		std::optional<Physics>& given() noexcept
		{
			static std::optional<Physics> physics;
			return physics;
		}
	}

	std::optional<Physics> givenPhysics() noexcept
	{
		return given();
	}

	void givePhysics(const std::optional<Physics>& physics) noexcept
	{
		given() = physics;
	}
}
