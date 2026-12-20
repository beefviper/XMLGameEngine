// file.cpp
// XML Game Engine
// author: beefviper
// date: Dec 20, 2026

#include "audio/file.h"

#include "audio/wave.h"

#include <dr_mp3.h>
#define STB_VORBIS_HEADER_ONLY
#include <stb_vorbis.c>

#include <algorithm>
#include <cctype>
#include <cstdlib>
#include <fstream>
#include <iterator>
#include <memory>
#include <stdexcept>
#include <string>

namespace xge
{
	namespace
	{
		std::runtime_error failure(const std::filesystem::path& file, const std::string& why)
		{
			return std::runtime_error("the sound file '" + file.generic_string() + "' " + why);
		}

		std::vector<unsigned char> bytesOf(const std::filesystem::path& file)
		{
			std::ifstream in(file, std::ios::binary);
			if (!in) { throw failure(file, "cannot be opened"); }
			return { std::istreambuf_iterator<char>(in), std::istreambuf_iterator<char>() };
		}

		// Interleaved samples of one or two channels at `rate`, checked for
		// length and made one channel at the engine's rate.
		std::vector<std::int16_t> fromInterleaved(const std::filesystem::path& file, const std::int16_t* samples, std::size_t frames, unsigned channels, unsigned rate)
		{
			if (channels != 1 && channels != 2) { throw failure(file, "has " + std::to_string(channels) + " channels; only one or two are read"); }
			if (rate == 0) { throw failure(file, "has a sample rate of 0"); }
			if (static_cast<double>(frames) / rate > kMaxSoundFileSeconds)
			{
				throw failure(file, "is longer than " + std::to_string(static_cast<int>(kMaxSoundFileSeconds)) + " seconds");
			}
			std::vector<double> mono(frames);
			for (std::size_t frame = 0; frame < frames; ++frame)
			{
				double sum = 0.0;
				for (std::size_t channel = 0; channel < channels; ++channel) { sum += samples[frame * channels + channel]; }
				mono[frame] = sum / channels;
			}
			return atEngineRate(mono, rate);
		}

		std::vector<std::int16_t> readMp3(const std::filesystem::path& file)
		{
			const std::vector<unsigned char> bytes = bytesOf(file);
			drmp3_config config{};
			drmp3_uint64 frames = 0;
			const std::unique_ptr<drmp3_int16, void (*)(drmp3_int16*)> samples(
				drmp3_open_memory_and_read_pcm_frames_s16(bytes.data(), bytes.size(), &config, &frames, nullptr),
				[](drmp3_int16* decoded) { drmp3_free(decoded, nullptr); });
			if (!samples || frames == 0) { throw failure(file, "is not an MP3 file the engine can decode"); }
			return fromInterleaved(file, samples.get(), static_cast<std::size_t>(frames), config.channels, config.sampleRate);
		}

		std::vector<std::int16_t> readOgg(const std::filesystem::path& file)
		{
			const std::vector<unsigned char> bytes = bytesOf(file);
			int channels = 0;
			int rate = 0;
			short* decoded = nullptr;
			const int frames = stb_vorbis_decode_memory(bytes.data(), static_cast<int>(bytes.size()), &channels, &rate, &decoded);
			const std::unique_ptr<short, void (*)(short*)> samples(decoded, [](short* made) { std::free(made); });
			if (frames <= 0 || !samples) { throw failure(file, "is not an Ogg Vorbis file the engine can decode"); }
			return fromInterleaved(file, samples.get(), static_cast<std::size_t>(frames), static_cast<unsigned>(channels), static_cast<unsigned>(rate));
		}
	}

	std::vector<std::int16_t> readSoundFile(const std::filesystem::path& file)
	{
		std::string ending = file.extension().string();
		std::transform(ending.begin(), ending.end(), ending.begin(), [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
		if (ending == ".wav") { return readWave(file); }
		if (ending == ".mp3") { return readMp3(file); }
		if (ending == ".ogg") { return readOgg(file); }
		throw failure(file, "is not a .wav, .mp3 or .ogg file");
	}
}
