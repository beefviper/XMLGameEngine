// random.cpp
// XML Game Engine
// author: beefviper
// date: Oct 12, 2026

#include "game/random.h"

#include <algorithm>
#include <cmath>
#include <limits>
#include <numeric>
#include <random>
#include <utility>

namespace xge
{
	namespace
	{
		// A thread's own: a computer's tries on other threads (engine/
		// ahead.cpp) draw from theirs, not the game's.
		RandomNumbers& usual()
		{
			thread_local RandomNumbers numbers;
			return numbers;
		}

		std::optional<unsigned int>& fixedSeed()
		{
			static std::optional<unsigned int> seed;
			return seed;
		}
	}

	const std::shared_ptr<const RandomWay>& RandomNumbers::usualWay()
	{
		static const auto twister = std::make_shared<const RandomWay>();
		return twister;
	}

	void RandomNumbers::startFrom(unsigned int seed)
	{
		switch (way->method)
		{
		case RandomWay::Method::Twister:
			twister.seed(seed);
			break;
		case RandomWay::Method::Register:
		{
			// All of its bits 0 would stay so.
			const std::int64_t most = (std::int64_t{ 1 } << way->bits) - 1;
			at = seed >= 1 && seed <= most ? seed : 1 + seed % most;
			break;
		}
		case RandomWay::Method::Congruential:
			// With nothing added, 0 would stay so.
			at = static_cast<std::int64_t>(seed % way->modulo);
			if (at == 0 && way->add == 0) { at = 1; }
			break;
		case RandomWay::Method::Table:
			place = static_cast<std::uint32_t>((seed + way->table.size() - 1) % way->table.size());
			at = way->table[place];
			break;
		case RandomWay::Method::Bag:
			place = seed;
			at = 0;
			fill();
			break;
		}
	}

	void RandomNumbers::fill()
	{
		left.resize(static_cast<std::size_t>(way->high - way->low) + 1);
		std::iota(left.begin(), left.end(), way->low);
	}

	void RandomNumbers::next()
	{
		switch (way->method)
		{
		case RandomWay::Method::Twister:
			twister.discard(1);
			break;
		case RandomWay::Method::Register:
		{
			std::int64_t in = 0;
			for (const int tap : way->taps) { in ^= (at >> (tap - 1)) & 1; }
			at = ((at << 1) | in) & ((std::int64_t{ 1 } << way->bits) - 1);
			break;
		}
		case RandomWay::Method::Congruential:
			at = static_cast<std::int64_t>((static_cast<std::uint64_t>(at) * way->multiply + way->add) % way->modulo);
			break;
		case RandomWay::Method::Table:
			place = static_cast<std::uint32_t>((place + 1) % way->table.size());
			at = way->table[place];
			break;
		case RandomWay::Method::Bag:
		{
			if (left.empty()) { fill(); }
			place = place * 1664525u + 1013904223u;
			const std::uint64_t pick = (std::uint64_t{ place } * left.size()) >> 32;
			at = left[pick];
			left.erase(left.begin() + static_cast<std::ptrdiff_t>(pick));
			break;
		}
		}
	}

	void RandomNumbers::back()
	{
		if (way->method == RandomWay::Method::Table)
		{
			place = static_cast<std::uint32_t>((place + way->table.size() - 1) % way->table.size());
			at = way->table[place];
			return;
		}
		if (way->method != RandomWay::Method::Register) { return; }
		// The bit pushed out was its last, which is a tap: what makes the
		// others come to the bit pushed in.
		std::int64_t out = at & 1;
		const std::int64_t before = at >> 1;
		for (const int tap : way->taps) { if (tap != way->bits) { out ^= (before >> (tap - 1)) & 1; } }
		at = before | (out << (way->bits - 1));
	}

	double RandomNumbers::share() const noexcept
	{
		const auto now = static_cast<double>(at);
		switch (way->method)
		{
		case RandomWay::Method::Register: return (now - 1.0) / static_cast<double>((std::int64_t{ 1 } << way->bits) - 1);
		case RandomWay::Method::Congruential: return now / static_cast<double>(way->modulo);
		case RandomWay::Method::Table:
		{
			const auto [least, most] = std::minmax_element(way->table.begin(), way->table.end());
			return (now - *least) / (static_cast<double>(*most) - *least + 1.0);
		}
		case RandomWay::Method::Bag: return (now - way->low) / (static_cast<double>(way->high) - way->low + 1.0);
		case RandomWay::Method::Twister: break;
		}
		return 0.0;
	}

	float RandomNumbers::between(float low, float high)
	{
		if (low > high) { std::swap(low, high); }
		if (way->method == RandomWay::Method::Twister)
		{
			std::uniform_real_distribution<float> distribution(low, high);
			return distribution(twister);
		}
		next();
		const float most = high > low ? std::nextafter(high, low) : high;
		return std::min(most, static_cast<float>(static_cast<double>(low) + (static_cast<double>(high) - static_cast<double>(low)) * share()));
	}

	unsigned int newRandomSeed()
	{
		static std::random_device device;
		return fixedSeed() ? *fixedSeed() : device();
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
		return usual().between(min, max);
	}

	RandomNumbers randomState()
	{
		return usual();
	}

	void setRandomState(const RandomNumbers& state)
	{
		usual() = state;
	}
}
