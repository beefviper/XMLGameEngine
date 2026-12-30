// random.h
// XML Game Engine
// author: beefviper
// date: Oct 12, 2026

#pragma once

#include <cstddef>
#include <cstdint>
#include <memory>
#include <optional>
#include <random>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

namespace xge
{
	// One way to make random numbers, as a game's <random name="" method="">
	// says, each with numbers of its own.
	struct RandomWay
	{
		enum class Method
		{
			Twister,       // a Mersenne Twister: the best, and 2.5 KB
			Register,      // a shift register: its taps make the bit pushed in
			Congruential,  // multiplied, added to, and what is left over kept
			Table,         // a list read in order, then again
			Bag            // each number once before any comes again
		};
		std::string name;  // none: the game's usual one
		Method method{ Method::Twister };
		std::optional<unsigned int> seed; // the same numbers in every game
		int bits{ 0 };
		std::vector<int> taps;    // counted from 1, the lowest
		std::uint64_t multiply{ 0 };
		std::uint64_t add{ 0 };
		std::uint64_t modulo{ 1 };
		std::vector<int> table;
		int low{ 0 };             // a bag's, both ends in it
		int high{ 0 };

		// A register's widest, and the largest whole number a game's
		// numbers all hold.
		static constexpr int kMostBits = 24;
		static constexpr std::uint64_t kMostExact = 1ull << kMostBits;
		// Whether what it drew is a number of its own, to be read by its name.
		bool hasNumber() const noexcept { return method != Method::Twister && !(method == Method::Congruential && modulo > kMostExact); }
		// Whether it can go back to the number before.
		bool goesBack() const noexcept { return method == Method::Register || method == Method::Table; }
	};

	inline constexpr std::pair<std::string_view, RandomWay::Method> kRandomNames[]{
		{ "twister", RandomWay::Method::Twister }, { "register", RandomWay::Method::Register }, { "congruential", RandomWay::Method::Congruential },
		{ "table", RandomWay::Method::Table }, { "bag", RandomWay::Method::Bag } };

	// Random numbers being drawn one of those ways.
	class RandomNumbers
	{
	public:
		RandomNumbers() = default; // a twister
		explicit RandomNumbers(RandomWay how) : way(std::make_shared<const RandomWay>(std::move(how))) {}

		const RandomWay& how() const noexcept { return *way; }

		// From its own seed when it has one, else from this.
		void start(unsigned int seed) { startFrom(way->seed.value_or(seed)); }
		void startFrom(unsigned int seed);

		// On to its next number, or back to the one before.
		void next();
		void back();

		// The number it is at (RandomWay::hasNumber); a bag's is 0 until the first is dealt.
		float number() const noexcept { return static_cast<float>(at); }
		// The next one, as a number from low up to high (either order).
		float between(float low, float high);

		bool operator==(const RandomNumbers& other) const { return at == other.at && place == other.place && left == other.left && twister == other.twister; }

	private:
		std::shared_ptr<const RandomWay> way{ usualWay() };
		std::mt19937 twister;
		std::int64_t at{ 0 };        // the number now
		std::uint32_t place{ 0 };    // in the table; what a bag deals by
		std::vector<int> left;       // in the bag

		static const std::shared_ptr<const RandomWay>& usualWay();
		void fill();
		// How far the number now is through all it could be: from 0, below 1.
		double share() const noexcept;
	};

	// A game's usual random numbers: what everything draws from that names
	// no others. A thread has its own, and so a game on it.

	// A seed to start a game's from: the one fixRandomSeed gave, or, with
	// none, a new one each time.
	unsigned int newRandomSeed();

	// Every newRandomSeed() after this starts from `value`, the same way each
	// time, so two copies of a game play alike (a demo and its recording);
	// nullopt goes back to a new start each time.
	void fixRandomSeed(std::optional<unsigned int> value) noexcept;

	// The seed fixRandomSeed last gave, so a caller can put it back.
	std::optional<unsigned int> fixedRandomSeed() noexcept;

	// A number from min to max (either order).
	float randomBetween(float min, float max);

	// Where the numbers are, and putting them back there: a number drawn
	// only to check it (a timer's <random> when the game loads) is then not
	// used up, and the game draws the same numbers as a program that never
	// checked it.
	RandomNumbers randomState();
	void setRandomState(const RandomNumbers& state);
}
