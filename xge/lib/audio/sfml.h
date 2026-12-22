// sfml.h
// XML Game Engine
// author: beefviper
// date: Oct 3, 2026

#pragma once

#include "audio/audio.h"

#include <SFML/Audio.hpp>

#include <memory>
#include <string>
#include <unordered_map>
#include <vector>

namespace xge
{
	// Each sound is an sf::SoundBuffer of the engine's samples and one
	// sf::Sound, its voice.
	class SFMLAudio : public Audio
	{
	public:
		void load(const std::vector<SoundDesc>& sounds, Resources& resources) override;
		void play(const std::string& name) override;
		void loop(const std::string& name) override;
		void stop(const std::string& name) override;
		void stopAll() override;
		void pan(const std::string& name, float where) override;

	private:
		// An sf::Sound refers to its buffer for its whole life, so the two are
		// kept together, and the pair is never moved once made.
		struct Voice
		{
			sf::SoundBuffer buffer;
			std::unique_ptr<sf::Sound> sound;
		};

		std::unordered_map<std::string, std::unique_ptr<Voice>> voices;
	};
}
