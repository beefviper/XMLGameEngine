// sums.h
// XML Game Engine
// author: beefviper
// date: Dec 30, 2026

#pragma once

#include "game/name.h"
#include "game/types.h"

#include <cstddef>
#include <optional>
#include <string>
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

		// How a pull is added up over a step: what it gains a speed, and how
		// far that speed carries.
		enum class Pulls
		{
			Verlet,      // on by the mean speed; one toward a thing by the mean of the pull before and after
			Exact,       // on by the mean speed, all pulls as they were at the start
			Euler,       // moved, then pulled
			Symplectic   // pulled, then moved
		};
		// Of the things of a class, or ("") of all that no class= names.
		std::vector<std::pair<std::string, Pulls>> pulls{};
		// A step moves things by whole pixels, rounded, with nothing kept.
		bool wholeSpeeds{ false };

		static constexpr int kUsualDirections = 32;
		static constexpr int kMostDirections = 256;
	};

	inline constexpr std::pair<std::string_view, Sums::Distances> kDistanceNames[]{
		{ "exact", Sums::Distances::Exact }, { "rough", Sums::Distances::Rough } };

	inline constexpr std::pair<std::string_view, Sums::Pulls> kPullNames[]{
		{ "verlet", Sums::Pulls::Verlet }, { "exact", Sums::Pulls::Exact }, { "euler", Sums::Pulls::Euler }, { "symplectic", Sums::Pulls::Symplectic } };

	inline constexpr std::pair<std::string_view, bool> kSpeedNames[]{ { "exact", false }, { "pixels", true } };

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

		Sums::Pulls pullsOf(Name objClass) const noexcept
		{
			for (const auto& [ofClass, way] : pullsByClass) { if (ofClass == objClass) { return way; } }
			return usualPulls;
		}

		bool inWholePixels() const noexcept { return wholeSpeeds; }
		// So many steps have been played: what goes slower than a pixel a
		// step goes one every so many.
		void countStep() noexcept { ++steps; }
		// How far a step takes what would go `distance`: whole pixels.
		Vector2f wholePixels(const Vector2f& distance) const noexcept;

	private:
		float wholePixels(float distance) const noexcept;

		std::vector<std::pair<Name, Sums::Pulls>> pullsByClass;
		Sums::Pulls usualPulls{ Sums::Pulls::Verlet };
		bool wholeSpeeds{ false };
		long steps{ 0 };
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
	// says (xgecli --directions, --distances, --pulls, --speeds); none: as each file says.
	struct GivenSums
	{
		std::optional<int> directions;
		std::optional<Sums::Distances> distances;
		std::optional<Sums::Pulls> pulls{};
		std::optional<bool> wholeSpeeds{};
	};
	void giveSums(const GivenSums& given) noexcept;
	Sums sumsFor(const Sums& own) noexcept;
}
