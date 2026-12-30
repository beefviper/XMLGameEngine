// numbers.h
// XML Game Engine
// author: beefviper
// date: Nov 13, 2026

#pragma once

#include "play/sums.h"

#include <cmath>

namespace xge
{
	// The operations of one number a game's values are written with
	// (<sign>, <sine>, <cosine>, <tangent>), as load/expr works them out for a game
	// file.

	// <sign>: 1 above 0, -1 below, 0 at 0.
	inline float sign(float x) noexcept
	{
		return x > 0.0f ? 1.0f : x < 0.0f ? -1.0f : 0.0f;
	}

	// The degrees every angle in a game is in, as radians.
	inline float radiansOf(float degrees) noexcept
	{
		constexpr float kRadiansPerDegree = 3.14159265358979323846f / 180.0f;
		return degrees * kRadiansPerDegree;
	}

	// <sine> and <cosine> of an angle in degrees, or of the direction nearest
	// to it when the game has a table of them.
	inline float sine(float degrees) noexcept
	{
		const SumTable& sums = sumsInUse();
		return sums.facesAnyWay() ? std::sin(radiansOf(degrees)) : sums.sineOf(sums.nearest(degrees));
	}
	inline float cosine(float degrees) noexcept
	{
		const SumTable& sums = sumsInUse();
		return sums.facesAnyWay() ? std::cos(radiansOf(degrees)) : sums.cosineOf(sums.nearest(degrees));
	}

	// <tangent> of an angle in degrees: how far up for one across.
	inline float tangent(float degrees) noexcept { return std::tan(radiansOf(degrees)); }
}
