// sums.cpp
// XML Game Engine
// author: beefviper
// date: Dec 30, 2026

#include "play/sums.h"

#include "game/types.h"

#include <algorithm>
#include <cmath>
#include <cstddef>

namespace xge
{
	namespace
	{
		constexpr float kPi = 3.14159265358979323846f;

		const SumTable*& inUse() noexcept
		{
			static const SumTable exact;
			thread_local const SumTable* table = &exact;
			return table;
		}

		GivenSums& given() noexcept
		{
			static GivenSums sums;
			return sums;
		}
	}

	SumTable::SumTable(const Sums& sums) : wholeSpeeds(sums.wholeSpeeds), rough(sums.distances == Sums::Distances::Rough)
	{
		for (const auto& [ofClass, way] : sums.pulls)
		{
			if (ofClass.empty()) { usualPulls = way; }
			else { pullsByClass.emplace_back(Name::of(ofClass), way); }
		}
		if (sums.directions == 0) { return; }
		const std::size_t quarter = static_cast<std::size_t>(sums.directions) / 4;
		const float step = 0.5f * kPi / static_cast<float>(quarter);
		sines.resize(quarter * 4);
		for (std::size_t i = 0; i < quarter; ++i)
		{
			const float one = std::sin(step * static_cast<float>(i));
			const float other = std::cos(step * static_cast<float>(i));
			sines[i] = one;
			sines[quarter + i] = other;
			sines[2 * quarter + i] = -one;
			sines[3 * quarter + i] = -other;
			between.push_back(std::tan(step * (static_cast<float>(i) + 0.5f)));
		}
	}

	int SumTable::nearest(float degrees) const noexcept
	{
		const int count = static_cast<int>(sines.size());
		const int direction = static_cast<int>(std::lround(std::fmod(degrees, 360.0f) * static_cast<float>(count) / 360.0f)) % count;
		return direction < 0 ? direction + count : direction;
	}

	int SumTable::nearest(const Vector2f& way) const noexcept
	{
		const float across = std::abs(way.x);
		const float upDown = std::abs(way.y);
		const auto past = std::partition_point(between.begin(), between.end(), [&](float slope) { return across > upDown * slope; });
		const int fromUpright = static_cast<int>(past - between.begin());
		const int count = static_cast<int>(sines.size());
		const int fromUp = way.y > 0.0f ? count / 2 - fromUpright : fromUpright;
		return way.x < 0.0f && fromUp > 0 ? count - fromUp : fromUp;
	}

	float SumTable::wholePixels(float distance) const noexcept
	{
		// Exactly between two whole numbers it is the faster, whatever a
		// float makes of it.
		constexpr float kHair = 1e-3f;
		const float far = std::abs(distance);
		if (far >= 1.0f) { return std::copysign(std::round(far + kHair), distance); }
		constexpr float kNearlyStill = 1e-4f;
		if (far < kNearlyStill || steps % std::lround(1.0f / far - kHair) != 0) { return 0.0f; }
		return distance < 0.0f ? -1.0f : 1.0f;
	}

	Vector2f SumTable::wholePixels(const Vector2f& distance) const noexcept
	{
		return { wholePixels(distance.x), wholePixels(distance.y) };
	}

	UsingSums::UsingSums(const SumTable& table) noexcept : outer(inUse())
	{
		inUse() = &table;
	}

	UsingSums::~UsingSums()
	{
		inUse() = outer;
	}

	const SumTable& sumsInUse() noexcept
	{
		return *inUse();
	}

	float facingFor(float heading) noexcept
	{
		const SumTable& sums = sumsInUse();
		return sums.facesAnyWay() ? heading : sums.degreesOf(sums.nearest(heading));
	}

	float howFar(const Vector2f& apart) noexcept
	{
		if (!sumsInUse().isRough()) { return lengthOf(apart); }
		const float across = std::abs(apart.x);
		const float upDown = std::abs(apart.y);
		return std::max(across, upDown) + std::min(across, upDown) * 0.5f;
	}

	void giveSums(const GivenSums& sums) noexcept
	{
		given() = sums;
	}

	Sums sumsFor(const Sums& own) noexcept
	{
		Sums sums = own;
		sums.directions = given().directions.value_or(own.directions);
		sums.distances = given().distances.value_or(own.distances);
		if (given().pulls) { sums.pulls = { { std::string(), *given().pulls } }; }
		sums.wholeSpeeds = given().wholeSpeeds.value_or(own.wholeSpeeds);
		return sums;
	}
}
