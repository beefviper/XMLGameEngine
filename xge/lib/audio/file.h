// file.h
// XML Game Engine
// author: beefviper
// date: Dec 20, 2026

#pragma once

#include <cstdint>
#include <filesystem>
#include <vector>

namespace xge
{
	// The samples of a recording (a <sound>'s <path>), made like every other
	// sound's (audio/sound.h): signed 16 bit, one channel, kSoundSampleRate a
	// second, two channels averaged into one. Picked by the file's ending:
	// .wav (readWave, audio/wave.h), .mp3 (dr_mp3) or .ogg (Ogg Vorbis, by
	// stb_vorbis), in any case of letters. Throws std::runtime_error, naming
	// the file, when it is missing, of another kind, cannot be decoded, has
	// more than two channels, or is longer than kMaxSoundFileSeconds.
	// With `stereo`, two channels, left then right (one recorded is on both).
	std::vector<std::int16_t> readSoundFile(const std::filesystem::path& file, bool stereo = false);
}
