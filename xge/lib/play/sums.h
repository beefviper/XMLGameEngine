// sums.h
// XML Game Engine
// author: beefviper
// date: Dec 30, 2026

#pragma once

#include "game/types.h"

#include <cstddef>
#include <optional>
#include <string_view>
#include <utility>
#include <vector>

namespace xge
{
	// How a game's hard sums are done: its <sums>. Without them all are exact.
	struct Sums
	{
		enum class Distances
		{
			Exact,   // the square root
			Rough    // the longer side and half the shorter
		};
		// So many ways to face, their sines looked up in a table; 0: any way,
		// each sine worked out.
		int directions{ 0 };
		Distances distances{ Distances::Exact };

		static constexpr int kUsualDirections = 32;
		static constexpr int kMostDirections = 256;
	};

	inline constexpr std::pair<std::string_view, Sums::Distances> kDistanceNames[]{
		{ "exact", Sums::Distances::Exact }, { "rough", Sums::Distances::Rough } };

	// Whether there may be so many ways to face: straight up, down and to
	// both sides are among them.
	constexpr bool canFace(int directions) noexcept { return directions >= 4 && directions <= Sums::kMostDirections && directions % 4 == 0; }

	// A game's <sums> with its table filled in.
	class SumTable
	{
	public:
		SumTable() = default;
		explicit SumTable(const Sums& sums);

		bool facesAnyWay() const noexcept { return sines.empty(); }
		bool isRough() const noexcept { return rough; }
		// The direction nearest to an angle, counted clockwise from straight up.
		int nearest(float degrees) const noexcept;
		// The one a way across the screen is nearest to, found by comparing.
		int nearest(const Vector2f& way) const noexcept;
		float degreesOf(int direction) const noexcept { return static_cast<float>(direction) * 360.0f / static_cast<float>(sines.size()); }
		float sineOf(int direction) const noexcept { return sines[static_cast<std::size_t>(direction)]; }
		float cosineOf(int direction) const noexcept { return sines[(static_cast<std::size_t>(direction) + sines.size() / 4) % sines.size()]; }

	private:
		std::vector<float> sines;    // of each direction
		std::vector<float> between;  // how far across for one up, halfway from each to the next, to a quarter round
		bool rough{ false };
	};

	// The sums done from here to the end of the scope, on this thread, are
	// done as a game's own are.
	class UsingSums
	{
	public:
		explicit UsingSums(const SumTable& table) noexcept;
		~UsingSums();
		UsingSums(const UsingSums&) = delete;
		UsingSums& operator=(const UsingSums&) = delete;

	private:
		const SumTable* outer;
	};
	const SumTable& sumsInUse() noexcept;

	// The heading a thing with this one is seen to face, and goes.
	float facingFor(float heading) noexcept;
	// How far apart two places are, by the game's way of telling.
	float howFar(const Vector2f& apart) noexcept;

	// What every game made from now on does its sums by, whatever its file
	// says (xgecli --directions, --distances); none: as each file says.
	struct GivenSums
	{
		std::optional<int> directions;
		std::optional<Sums::Distances> distances;
	};
	void giveSums(const GivenSums& given) noexcept;
	Sums sumsFor(const Sums& own) noexcept;
}
