// menus.h
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#pragma once

#include "engine/keys.h"
#include "game/object.h"

#include <cstddef>
#include <optional>
#include <vector>

namespace xge
{
	class Game;

	// The way every <menu> is chosen from, in place of its own (--menu).
	std::optional<MenuWay> givenMenuWay() noexcept;
	void giveMenuWay(std::optional<MenuWay> way) noexcept;

	// <menu>: which choice is marked, and what its keys do. A menu listens
	// while one of its choices is in play; of several, the one last asked
	// (<ask object="choices" />), or else the first written.
	class Menus
	{
	public:
		explicit Menus(Game& owner) noexcept : game(owner) {}

		// The menu that listens now, if any.
		Object* listening();
		// False for an object that is no menu, or has no choice in play.
		bool ask(Object& menu);

		struct Took
		{
			bool key{ false };           // the key was the menu's, not the game's
			Object* chosen{ nullptr };   // whose <chosen> is to run
		};
		Took press(KeyCode key);

		// The keys that choose what is marked.
		static bool isYes(KeyCode key) noexcept { return key == KeyCode::Space || key == KeyCode::Enter || key == KeyCode::Pad1A || key == KeyCode::Pad2A; }

		// A way that is held goes on, and the mouse marks what it comes over.
		template <typename IsDown>
		void passed(float seconds, IsDown&& isDown)
		{
			Object* const menu = listening();
			if (!menu) { now.again.reset(); return; }
			markUnderPointer(*menu);
			if (now.again && !isDown(*now.again)) { now.again.reset(); }
			if (!now.again) { return; }
			for (now.untilAgain -= seconds; now.untilAgain <= 0.0f; now.untilAgain += kAgain) { go(*menu, *now.again); }
		}

		// How every choice looks by what is marked now, and where the pointer
		// is; once a frame.
		void show();

		// What a copy of the game keeps of it, beside the menus' own numbers.
		struct Now
		{
			ObjectId asked;
			std::optional<KeyCode> again;
			float untilAgain{};
			Vector2f pointedAt{ -1.0f, -1.0f };   // where the mouse was
		};
		const Now& kept() const noexcept { return now; }
		void goBackTo(const Now& then) noexcept { now = then; }

	private:
		static constexpr float kFirstAgain = 0.4f;   // seconds a key is held before it goes on
		static constexpr float kAgain = 0.12f;

		struct Listed
		{
			Object* object;
			Object::Choice* choice;
		};
		bool isThere(const Object& choice) const;
		// Its choices in the order written, and only those that are there.
		std::vector<Listed> choicesOf(const Object& menu, bool inPlay);
		std::optional<Listed> markedOf(Object& menu);
		std::optional<Listed> underPointer(const Object& menu);
		void markUnderPointer(Object& menu);
		void mark(Object& menu, const Listed& which);

		// One step a way; false when that way is nothing of the menu's.
		bool go(Object& menu, KeyCode key);
		void along(Object& menu, int by);
		void overCells(Object& menu, int across, int down);
		void step(const Object& menu, const Object::Choice::Dial& dial, float by, bool round);
		Took choose(Object& menu, const Listed& which);

		Game& game;
		Now now;
	};
}
