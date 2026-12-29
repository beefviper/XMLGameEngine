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

		std::optional<NearWay>& givenWay() noexcept
		{
			static std::optional<NearWay> way;
			return way;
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

	std::optional<NearWay> givenNearWay() noexcept
	{
		return givenWay();
	}

	void giveNearWay(const std::optional<NearWay>& way) noexcept
	{
		givenWay() = way;
	}
}
