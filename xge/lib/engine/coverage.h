// coverage.h
// XML Game Engine
// author: beefviper
// date: Dec 27, 2026

#pragma once

#include "game/event.h"
#include "game/game.h"

#include <cstddef>
#include <map>
#include <set>
#include <string>
#include <utility>
#include <vector>

namespace xge
{
	// Something a game file says that never came up as the game was played.
	struct NeverSeen
	{
		std::string kind; // state, scene, object, look, action, rule, condition, timer, key, sound
		int line{ 0 };    // where the file says it; 0 when not known
		std::string how;  // "playing never began", "met 12 times, but its tests never held"
	};

	// What came up of all a game file says, over a play or, added together,
	// over several.
	class Coverage : public Listener
	{
	public:
		Coverage() = default;
		~Coverage() override { letGo(); }
		Coverage(const Coverage&) = delete;
		Coverage& operator=(const Coverage&) = delete;

		// Hears this game until let go of.
		void follow(Game& game);
		void letGo();
		void add(const Coverage& other);

		// What never came up, by the game as it loads. What is inside
		// something that never came up is not said again.
		std::vector<NeverSeen> neverSeen(const Game& loaded) const;

		void stepBegan(float seconds) override;
		void hear(const Event& event) override;

	private:
		struct Tally
		{
			std::size_t yes{ 0 };
			std::size_t no{ 0 };
		};
		using Named = std::set<std::pair<int, Name>>;  // by the line of the object

		Game* game{ nullptr };
		std::set<Name> began;                  // states and scenes
		std::set<int> objects;                 // by their lines
		Named looks;
		Named actions;
		std::map<int, Tally> rules;            // by their lines, as are these
		std::map<int, Tally> conditions;
		std::set<int> timers;
		std::set<std::pair<Name, Name>> keys;  // a state's
		std::set<Name> sounds;
		// Each object as it was last looked at, to pass over one no different.
		std::vector<std::pair<Name, Name>> lookedAt;
		void lookAtObjects();
		std::vector<std::string> notPressed(const State& state) const;
		bool couldBeShown(const Object& object, const std::vector<State>& states) const;
	};
}
