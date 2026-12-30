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
		// Whole: a place has so many bits for its part of a pixel (0: none).
		int fraction{ kMostFraction };
		static constexpr int kMostFraction = 16;
	};

	inline constexpr std::pair<std::string_view, Physics::Method> kPhysicsNames[]{
		{ "swept", Physics::Method::Swept }, { "stepped", Physics::Method::Stepped }, { "whole", Physics::Method::Whole } };

	// How the pairs near enough to meet are found, before any is looked at
	// closely: a <physics>'s <nearby>. It changes what a frame costs, and
	// nothing else.
	struct NearWay
	{
		enum class Method
		{
			Pairs,     // each that could touch looked at
			Grid,      // those that share a cell of the window
			Sorted,    // those that overlap in a list by their left sides
			Tiles,     // for each that moves, what stands on the tiles under it
			Rows       // those on the same strip across the window
		};
		Method method{ Method::Sorted };
		// The grid: how wide and high a cell is; the rows: how high one is.
		// 0: by how big the things are.
		float cell{ 0.0f };
	};

	inline constexpr std::pair<std::string_view, NearWay::Method> kNearNames[]{
		{ "pairs", NearWay::Method::Pairs }, { "grid", NearWay::Method::Grid }, { "sorted", NearWay::Method::Sorted },
		{ "tiles", NearWay::Method::Tiles }, { "rows", NearWay::Method::Rows } };

	// What every game made from now on is played by, whatever its file says
	// (xgecli --physics); none: as each file says.
	std::optional<Physics> givenPhysics() noexcept;
	void givePhysics(const std::optional<Physics>& physics) noexcept;

	// The same for how its near pairs are found (xgecli --nearby).
	std::optional<NearWay> givenNearWay() noexcept;
	void giveNearWay(const std::optional<NearWay>& way) noexcept;
}
