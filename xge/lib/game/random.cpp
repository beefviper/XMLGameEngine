// random.cpp
// XML Game Engine
// author: beefviper
// date: Oct 12, 2026

#include "game/random.h"

#include <random>
#include <utility>

namespace xge
{
	namespace
	{
		// A thread's own: a computer's tries on other threads (engine/
		// ahead.cpp) draw from theirs, not the game's.
		std::mt19937& generator()
		{
			thread_local std::mt19937 numbers;
			return numbers;
		}

		std::optional<unsigned int>& fixedSeed()
		{
			static std::optional<unsigned int> seed;
			return seed;
		}
	}

	void seedRandom()
	{
		static std::random_device device;
		generator().seed(fixedSeed() ? *fixedSeed() : device());
	}

	void fixRandomSeed(std::optional<unsigned int> value) noexcept
	{
		fixedSeed() = value;
	}

	std::optional<unsigned int> fixedRandomSeed() noexcept
	{
		return fixedSeed();
	}

	float randomBetween(float min, float max)
	{
		if (min > max) { std::swap(min, max); }
		std::uniform_real_distribution<float> distribution(min, max);
		return distribution(generator());
	}

	std::mt19937 randomState()
	{
		return generator();
	}

	void setRandomState(const std::mt19937& state)
	{
		generator() = state;
	}
}
