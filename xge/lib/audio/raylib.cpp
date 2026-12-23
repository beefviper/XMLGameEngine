// raylib.cpp
// XML Game Engine
// author: beefviper
// date: Oct 3, 2026

#include "audio/raylib.h"

#include <cstring>
#include <iostream>
#include <stdexcept>

namespace xge
{
	namespace
	{
		// The samples as a WAV file: a RIFF header, then 16-bit stereo PCM.
		std::vector<unsigned char> wavOf(const std::vector<std::int16_t>& samples)
		{
			const std::uint32_t dataBytes = static_cast<std::uint32_t>(samples.size() * sizeof(std::int16_t));
			std::vector<unsigned char> wav;
			wav.reserve(44 + dataBytes);

			const auto text = [&](const char* four) { wav.insert(wav.end(), four, four + 4); };
			const auto u32 = [&](std::uint32_t value) { for (int i = 0; i < 4; ++i) { wav.push_back(static_cast<unsigned char>(value >> (8 * i))); } };
			const auto u16 = [&](std::uint16_t value) { wav.push_back(static_cast<unsigned char>(value)); wav.push_back(static_cast<unsigned char>(value >> 8)); };

			text("RIFF"); u32(36 + dataBytes); text("WAVE");
			text("fmt "); u32(16); u16(1); u16(2); u32(kSoundSampleRate); u32(kSoundSampleRate * 4); u16(4); u16(16);
			text("data"); u32(dataBytes);

			const std::size_t at = wav.size();
			wav.resize(at + dataBytes);
			std::memcpy(wav.data() + at, samples.data(), dataBytes);
			return wav;
		}
	}

	RaylibAudio::RaylibAudio()
	{
		// What device it opened (its backend, format, channels and rate)
		// is printed as it starts; after that, only warnings.
		SetTraceLogLevel(LOG_INFO);
		InitAudioDevice();
		SetTraceLogLevel(LOG_WARNING);

		if (!IsAudioDeviceReady())
		{
			CloseAudioDevice();
			throw std::runtime_error("raylib could not open a sound device");
		}
	}

	RaylibAudio::~RaylibAudio()
	{
		unloadAll();
		CloseAudioDevice();
	}

	void RaylibAudio::unloadAll()
	{
		for (auto& [name, sound] : sounds)
		{
			StopSound(sound);
			UnloadSound(sound);
		}
		sounds.clear();

		for (auto& [name, loop] : loops)
		{
			StopMusicStream(loop.music);
			UnloadMusicStream(loop.music);
		}
		loops.clear();
	}

	void RaylibAudio::load(const std::vector<SoundDesc>& descs, Resources& resources)
	{
		unloadAll();

		for (const SoundDesc& desc : descs)
		{
			const std::shared_ptr<const std::vector<std::int16_t>> held = resources.samples(desc);
			const std::vector<std::int16_t>& samples = *held;
			if (samples.empty())
			{
				continue;
			}

			// raylib copies the samples into a sound of its own, so the Wave is
			// only borrowed for the call.
			Wave wave{};
			wave.frameCount = static_cast<unsigned int>(samples.size() / 2);
			wave.sampleRate = kSoundSampleRate;
			wave.sampleSize = 16;
			wave.channels = 2;
			wave.data = const_cast<std::int16_t*>(samples.data());

			sounds[desc.name] = LoadSoundFromWave(wave);
			if (!IsSoundValid(sounds[desc.name]))
			{
				std::cerr << "warning: raylib could not make the sound '" << desc.name << "'\n";
				sounds.erase(desc.name);
				continue;
			}

			if (desc.loop)
			{
				Loop& loop = loops[desc.name];
				loop.wav = wavOf(samples);
				loop.music = LoadMusicStreamFromMemory(".wav", loop.wav.data(), static_cast<int>(loop.wav.size()));
				if (!IsMusicValid(loop.music))
				{
					std::cerr << "warning: raylib could not make the looping sound '" << desc.name << "'\n";
					loops.erase(desc.name);
					continue;
				}
				loop.music.looping = true;
			}
		}
	}

	void RaylibAudio::play(const std::string& name)
	{
		const auto found = sounds.find(name);
		if (found == sounds.end())
		{
			return;
		}

		// Not PlaySound: Windows' winmm has a function of that name too, and
		// the linker can take it in place of raylib's, which then plays
		// nothing. A Sound's stream plays it just the same.
		StopSound(found->second);
		PlayAudioStream(found->second.stream);
		if (!IsSoundPlaying(found->second) && warnedSilent.insert(name).second)
		{
			std::cerr << "warning: raylib was asked to play '" << name << "' and is not playing it (master volume "
				<< GetMasterVolume() << ")\n";
		}
	}

	void RaylibAudio::loop(const std::string& name)
	{
		const auto found = loops.find(name);
		if (found == loops.end() || IsMusicStreamPlaying(found->second.music))
		{
			return;
		}

		PlayMusicStream(found->second.music);
	}

	void RaylibAudio::stop(const std::string& name)
	{
		if (const auto sound = sounds.find(name); sound != sounds.end())
		{
			StopSound(sound->second);
		}
		if (const auto loop = loops.find(name); loop != loops.end())
		{
			StopMusicStream(loop->second.music);
		}
	}

	// From raylib 6, a pan is ours: -1 left to 1 right. Before, it was the
	// left side's share, 0.5 in the middle.
	void RaylibAudio::pan(const std::string& name, float where)
	{
#if RAYLIB_VERSION_MAJOR >= 6
		const float raylibPan = where;
#else
		const float raylibPan = (1.0f - where) / 2.0f;
#endif
		if (const auto sound = sounds.find(name); sound != sounds.end())
		{
			SetSoundPan(sound->second, raylibPan);
		}
		if (const auto loop = loops.find(name); loop != loops.end())
		{
			SetMusicPan(loop->second.music, raylibPan);
		}
	}

	void RaylibAudio::stopAll()
	{
		for (auto& [name, sound] : sounds)
		{
			StopSound(sound);
		}
		for (auto& [name, loop] : loops)
		{
			StopMusicStream(loop.music);
		}
	}

	void RaylibAudio::update()
	{
		for (auto& [name, loop] : loops)
		{
			UpdateMusicStream(loop.music);
		}
	}
}
