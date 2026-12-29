// physics.h
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#pragma once

#include <optional>
#include <string_view>
#include <utility>

namespace xge
{
	// How a game's things are moved and their touches found: a game's <physics>.
	// What a touch does is the same under each.
	struct Physics
	{
		enum class Method
		{
			Swept,     // one step of the time that passed, each touch found at its moment
			Stepped,   // many small steps, each moving everything a little and looking for what overlaps
			Whole      // the same in whole numbers: adds, shifts and compares
		};
		Method method{ Method::Swept };
		// Stepped and whole: at least so many steps a second. A frame is cut into equal
		// ones, however long it is.
		float rate{ 200.0f };
	};

	inline constexpr std::pair<std::string_view, Physics::Method> kPhysicsNames[]{
		{ "swept", Physics::Method::Swept }, { "stepped", Physics::Method::Stepped }, { "whole", Physics::Method::Whole } };

	// What every game made from now on is played by, whatever its file says
	// (xgecli --physics); none: as each file says.
	std::optional<Physics> givenPhysics() noexcept;
	void givePhysics(const std::optional<Physics>& physics) noexcept;
}
