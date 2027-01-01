// voice.h
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#pragma once

#include <cstddef>
#include <cstdint>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

namespace xge
{
	// A wave a game makes for itself: a <wave name="" method=""> of its
	// <sounds>, which notes then take by name.
	struct MadeWave
	{
		enum class Method
		{
			Bent,      // a sine pushed back and forth by another (FM)
			Drawn,     // one turn of it as a picture, read round and round (a wavetable)
			Register,  // the bits that fall out of a shift register, high or low
			Plucked    // a burst of noise in a loop one turn long, smoothed each time round (Karplus-Strong)
		};
		std::string name;
		Method method{ Method::Bent };
		float by{ 1.0f };          // bent: turns of the other sine in each of this one's
		float depth{ 0.0f };       // how far it pushes, in radians
		float fade{ 0.0f };        // seconds until it no longer does; 0, never
		std::vector<float> levels; // drawn: -1 to 1, evenly along the turn
		int bits{ 0 };             // register
		std::vector<int> taps;     // counted from 1, the bit heard
		float ring{ 0.0f };        // plucked: seconds until it has died away

		// The highest a plucked note may be: its loop is a few samples long.
		static constexpr float kMostPluckedHz = 10000.0f;
		// The longest a register may be, and what a drawing may be.
		static constexpr int kMostBits = 24;
		static constexpr std::size_t kMostColumns = 64;
		static constexpr std::size_t kMostRows = 32;
	};

	inline constexpr std::pair<std::string_view, MadeWave::Method> kMadeWaveNames[]{
		{ "bent", MadeWave::Method::Bent }, { "drawn", MadeWave::Method::Drawn },
		{ "register", MadeWave::Method::Register }, { "plucked", MadeWave::Method::Plucked } };

	// Everything that decides how it sounds, as text with its numbers exact.
	std::string madeWaveKey(const MadeWave& wave);

	// One note of a made wave, a sample at a time: the same every time.
	class MadeVoice
	{
	public:
		MadeVoice(const MadeWave& made, double hz, unsigned sampleRate);

		// Its next sample, about -1 to 1, at the pitch it has now (a plucked
		// one keeps the pitch it began with).
		double next(double hz);

		// The numbers it has to keep from one sample to the next.
		std::size_t kept() const noexcept;

	private:
		const MadeWave& wave;
		double rate;
		double turn{ 0.0 };         // how far through this one, 0 to 1
		double otherTurn{ 0.0 };    // and the sine that bends it
		double seconds{ 0.0 };
		std::uint32_t bits{ 1 };
		std::vector<double> loop;   // the plucked string
		std::size_t at{ 0 };
		double between{ 0.0 };      // the share of a sample its loop is longer than whole ones
		double before{ 0.0 };
		double keeps{ 1.0 };        // the share left each time round

		double bent(double hz);
		double drawn(double hz);
		double heardBit(double hz);
		double plucked();
	};
}
