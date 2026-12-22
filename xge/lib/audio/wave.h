// wave.h
// XML Game Engine
// author: beefviper
// date: Nov 13, 2026

#pragma once

#include <cstddef>
#include <cstdint>
#include <filesystem>
#include <vector>

namespace xge
{
	// The longest a recorded sound may be, so that a wrong file (a whole song
	// or an hour of silence) is a load error instead of memory filled.
	constexpr double kMaxSoundFileSeconds = 60.0;

	// The samples of a WAV file, made like every other sound's (audio/sound.h):
	// signed 16 bit, one channel, kSoundSampleRate a second. It reads
	// uncompressed PCM, 8 or 16 bit, one or two channels, at any rate; two
	// channels are averaged into one, and another rate is resampled by a
	// straight line between neighbouring samples. Throws std::runtime_error,
	// naming the file, when it is missing, not a WAV, compressed, of another
	// size of sample or more channels, or longer than kMaxSoundFileSeconds.
	// With `stereo`, two channels instead, left then right (one channel read
	// is on both).
	std::vector<std::int16_t> readWave(const std::filesystem::path& file, bool stereo = false);

	// One channel of samples at `rate` a second (as signed 16-bit numbers),
	// made the engine's: resampled to kSoundSampleRate by a straight line
	// between neighbouring samples. Every kind of recording ends here.
	std::vector<std::int16_t> atEngineRate(const std::vector<double>& mono, std::uint32_t rate);

	// Interleaved samples (`channels` of them a frame, one or two) at
	// `rate`, made the engine's: one channel (averaged), or with `stereo`
	// two, left then right, each resampled by atEngineRate.
	std::vector<std::int16_t> channelsAtEngineRate(const std::vector<double>& samples, std::size_t channels, std::uint32_t rate, bool stereo);
}
