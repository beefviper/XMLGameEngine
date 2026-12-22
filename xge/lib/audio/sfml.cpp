// sfml.cpp
// XML Game Engine
// author: beefviper
// date: Oct 3, 2026

#include "audio/sfml.h"

#include <iostream>

namespace xge
{
	void SFMLAudio::load(const std::vector<SoundDesc>& sounds, Resources& resources)
	{
		stopAll();
		voices.clear();

		for (const SoundDesc& sound : sounds)
		{
			const std::vector<std::int16_t>& samples = *resources.samples(sound);
			if (samples.empty())
			{
				continue;
			}

			auto voice = std::make_unique<Voice>();
			if (!voice->buffer.loadFromSamples(samples.data(), samples.size(), 2, kSoundSampleRate, { sf::SoundChannel::FrontLeft, sf::SoundChannel::FrontRight }))
			{
				std::cerr << "warning: SFML could not load the sound '" << sound.name << "'\n";
				continue;
			}

			voice->sound = std::make_unique<sf::Sound>(voice->buffer);
			voices[sound.name] = std::move(voice);
		}
	}

	void SFMLAudio::play(const std::string& name)
	{
		const auto found = voices.find(name);
		if (found == voices.end())
		{
			return;
		}

		// play() on a sound that is playing starts it again from the beginning.
		found->second->sound->stop();
		found->second->sound->setLooping(false);
		found->second->sound->play();
	}

	void SFMLAudio::loop(const std::string& name)
	{
		const auto found = voices.find(name);
		if (found == voices.end())
		{
			return;
		}

		sf::Sound& sound = *found->second->sound;
		if (sound.isLooping() && sound.getStatus() == sf::Sound::Status::Playing)
		{
			return;
		}

		sound.setLooping(true);
		sound.play();
	}

	void SFMLAudio::stop(const std::string& name)
	{
		const auto found = voices.find(name);
		if (found != voices.end())
		{
			found->second->sound->stop();
		}
	}

	void SFMLAudio::pan(const std::string& name, float where)
	{
		const auto found = voices.find(name);
		if (found != voices.end())
		{
			found->second->sound->setPan(where);
		}
	}

	void SFMLAudio::stopAll()
	{
		for (auto& [name, voice] : voices)
		{
			voice->sound->stop();
		}
	}
}
