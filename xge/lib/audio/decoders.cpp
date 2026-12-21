// decoders.cpp
// XML Game Engine
// author: beefviper
// date: Dec 20, 2026

// The bodies of the two single-file decoders audio/file.cpp reads recordings
// with: dr_mp3 (MP3) and stb_vorbis (Ogg Vorbis), both public domain. Their
// code is theirs, so this file alone is compiled with no warnings
// (CMakeLists.txt). dr_mp3 is kept to this file (static): SFML's audio
// library carries its own copy, and two would clash when linked.

#include "audio/decoders.h"

#define DRMP3_API static
#define DR_MP3_IMPLEMENTATION
#include <dr_mp3.h>

#include <stb_vorbis.c>

#include <cstdlib>

namespace xge
{
	Decoded decodeMp3(const std::vector<unsigned char>& bytes)
	{
		Decoded decoded;
		drmp3_config config{};
		drmp3_uint64 frames = 0;
		drmp3_int16* samples = drmp3_open_memory_and_read_pcm_frames_s16(bytes.data(), bytes.size(), &config, &frames, nullptr);
		if (samples)
		{
			decoded.samples.assign(samples, samples + static_cast<std::size_t>(frames) * config.channels);
			decoded.channels = config.channels;
			decoded.rate = config.sampleRate;
			drmp3_free(samples, nullptr);
		}
		return decoded;
	}

	Decoded decodeOgg(const std::vector<unsigned char>& bytes)
	{
		Decoded decoded;
		int channels = 0;
		int rate = 0;
		short* samples = nullptr;
		const int frames = stb_vorbis_decode_memory(bytes.data(), static_cast<int>(bytes.size()), &channels, &rate, &samples);
		if (frames > 0 && samples && channels > 0)
		{
			decoded.samples.assign(samples, samples + static_cast<std::size_t>(frames) * static_cast<std::size_t>(channels));
			decoded.channels = static_cast<unsigned>(channels);
			decoded.rate = static_cast<unsigned>(rate);
		}
		std::free(samples);
		return decoded;
	}
}
