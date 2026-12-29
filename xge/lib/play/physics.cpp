// physics.cpp
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#include "play/physics.h"

namespace xge
{
	namespace
	{
		Physics& usual() noexcept
		{
			static Physics physics;
			return physics;
		}
	}

	Physics usualPhysics() noexcept
	{
		return usual();
	}

	void setUsualPhysics(const Physics& physics) noexcept
	{
		usual() = physics;
	}
}
