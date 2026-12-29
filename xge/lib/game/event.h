// event.h
// XML Game Engine
// author: beefviper
// date: Dec 27, 2026

#pragma once

#include "game/name.h"

#include <array>
#include <cstddef>
#include <optional>
#include <string>
#include <string_view>

namespace xge
{
	// What part of a playing game an Event is about.
	enum class Topic { State, Key, Touch, Condition, Timer, Action, Verb, Object, Number, Sound, Speed, Warning, Noise };
	inline constexpr std::array<const char*, 13> topicNames{ "state", "key", "touch", "condition", "timer", "action", "verb", "object", "number", "sound", "speed", "warning", "noise" };

	inline const char* nameOf(Topic topic) noexcept { return topicNames[static_cast<std::size_t>(topic)]; }
	inline std::optional<Topic> topicNamed(std::string_view name) noexcept
	{
		for (std::size_t i = 0; i < topicNames.size(); ++i)
		{
			if (name == topicNames[i]) { return static_cast<Topic>(i); }
		}
		return std::nullopt;
	}

	// What happened.
	enum class Did
	{
		Began,      // a new game; a state, a scene
		Pressed, Released,
		Ran,        // a rule, an action, a verb
		PassedOver, // a rule about something met, its tests not holding
		Refused,    // an action, a verb
		Held, NotHeld,
		WentOff,
		Spawned, Gone, Became,
		Changed,
		Played, Looped, Stopped,
		Slow,
		Warned
	};
	inline constexpr std::array<const char*, 18> didWords{ "began", "pressed", "released", "ran", "passed over", "refused", "held", "did not hold",
		"went off", "spawned", "gone", "became", "changed", "played", "looped", "stopped", "slow", "warned" };
	inline const char* wordFor(Did did) noexcept { return didWords[static_cast<std::size_t>(did)]; }

	// Where the time of a slow frame went, in milliseconds.
	struct SlowFrame
	{
		double playing{ 0 };  // the keys and the game
		double window{ 0 };   // the window itself: moved, resized, made full screen
		double drawing{ 0 };  // and waiting for the screen
		std::size_t newPictures{ 0 }; // drawn for the first time, or again
	};

	// One thing that happened in a game as it played: small, and made only
	// while someone listens (Game::isHeard).
	struct Event
	{
		Topic topic;
		Did did;
		Name who{};    // the object, state, key or sound it is about
		Name other{};  // what it touched, the look, action or variable; for a key, who pressed it
		int line{ 0 }; // of what did it in the game file; 0 when not known
		float before{ 0.0f }; // Number: what it was and is
		float now{ 0.0f };
		const std::string* text{ nullptr }; // Warning: what it says, good only while it is heard
		const SlowFrame* slow{ nullptr };   // Speed: the frame, good only while it is heard
	};

	// Told of what happens in a game (Game::listen): the log (engine/log.h),
	// what came up while it played (engine/coverage.h).
	class Listener
	{
	public:
		virtual ~Listener() = default;
		// A step of the game begins, `seconds` long.
		virtual void stepBegan(float seconds) { (void)seconds; }
		virtual void hear(const Event& event) = 0;
	};
}
