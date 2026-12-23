// sounds.cpp
// XML Game Engine
// author: beefviper
// date: Nov 20, 2026

#include "game/sounds.h"
#include "game/game.h"

#include <algorithm>
#include <utility>

namespace xge
{
	void Sounds::request(Name name)
	{
		// Within a frame the last word wins: a loop silenced and asked for
		// again (one of two keys let go, the other still down) plays on.
		if (loops(name))
		{
			looped.insert(name);
			silenced.erase(std::remove(silenced.begin(), silenced.end(), name), silenced.end());
			return;
		}

		if (std::find(requested.begin(), requested.end(), name) == requested.end())
		{
			requested.push_back(name);
		}
	}

	void Sounds::request(Name name, Name by)
	{
		request(name);
		const std::vector<SoundDesc>& sounds = game.getSounds();
		if (std::any_of(sounds.begin(), sounds.end(), [&](const SoundDesc& sound) { return sound.follow && sound.name == name; }))
		{
			followedBy[name] = by;
		}
	}

	std::vector<std::pair<std::string, float>> Game::soundPans()
	{
		std::vector<std::pair<std::string, float>> pans;
		const float width = getWindowDesc().width;
		if (width <= 0.0f) { return pans; }
		for (const auto& [sound, name] : soundBoard.followers())
		{
			const Object* by = find(Name{ name });
			if (!by) { continue; }
			const float middle = by->position.x + by->size.x / 2.0f;
			pans.emplace_back(sound, std::clamp(middle / width * 2.0f - 1.0f, -1.0f, 1.0f));
		}
		return pans;
	}

	std::vector<std::string> Sounds::takeRequests(void)
	{
		return std::exchange(requested, {});
	}

	const std::set<std::string>& Sounds::looping(void) const noexcept
	{
		return looped;
	}

	const std::string* Sounds::music(void) const
	{
		if (!game.hasState()) { return nullptr; }
		const std::string& name = game.getCurrentState().music;
		return !name.empty() && loops(name) ? &name : nullptr;
	}

	bool Sounds::playing(const std::string& name) const
	{
		const std::string* const tune = music();
		return looped.contains(name) || (tune && *tune == name);
	}

	void Sounds::silence(Name name)
	{
		looped.erase(name);
		requested.erase(std::remove(requested.begin(), requested.end(), name), requested.end());
		if (std::find(silenced.begin(), silenced.end(), name) == silenced.end())
		{
			silenced.push_back(name);
		}
	}

	std::vector<std::string> Sounds::takeSilenced(void)
	{
		return std::exchange(silenced, {});
	}

	bool Sounds::loops(Name name) const noexcept
	{
		const std::vector<SoundDesc>& sounds = game.getSounds();
		return std::any_of(sounds.begin(), sounds.end(), [&](const SoundDesc& sound) { return sound.loop && sound.name == name; });
	}
}
