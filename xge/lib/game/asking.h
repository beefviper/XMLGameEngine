// asking.h
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#pragma once

#include "engine/keys.h"
#include "game/object.h"

#include <cstddef>
#include <optional>
#include <string>
#include <vector>

namespace xge
{
	class Game;
	class Window;

	// The way every <entry> is entered, in place of its own (--entry).
	std::optional<EntryWay> givenEntryWay() noexcept;
	void giveEntryWay(std::optional<EntryWay> way) noexcept;

	// The character a key types, for what presses keys and types none (a
	// test, a recording): '\0' for a key that types nothing.
	char characterOf(KeyCode key, bool shifted) noexcept;
	// And the key that types it, if one does.
	std::optional<KeyCode> keyTyping(char character) noexcept;

	// <ask object="you" />: who is asked, and what its keys do until its word
	// is done. Keys are its own while the state it was asked in is the
	// current one; that state left, or the object gone, it is asked no more.
	class Asking
	{
	public:
		explicit Asking(Game& owner) noexcept : game(owner) {}

		// Starts a new word. False for an object with no <entry>.
		bool ask(Object& object);

		// Who is asked now, if anyone.
		Object* asked();

		enum class Took
		{
			Nothing,   // the key is the game's
			Key,
			Done       // and the word is done: its <done> is to run
		};
		// A key pressed while someone is asked. `types`: it types its
		// character too, as no other word of that comes.
		Took press(KeyCode key, bool types, bool shifted);
		// A character typed.
		void type(char character);
		// Whether the key that typed it was not already used to pick one.
		bool isTyping() const noexcept { return now.typing; }
		// Whether its letters are turned, not typed.
		bool turning();
		// A key was pressed for the game: how the person plays.
		void playedBy(KeyCode key) noexcept;

		// A key that is held goes on: Backspace, and the ways.
		template <typename IsDown>
		void passed(float seconds, IsDown&& isDown)
		{
			if (!asked()) { return; }
			now.blink += seconds;
			if (now.again && !isDown(*now.again)) { now.again.reset(); }
			if (!now.again) { return; }
			for (now.untilAgain -= seconds; now.untilAgain <= 0.0f; now.untilAgain += kAgain) { move(*now.again); }
		}

		// The cursor and the engine's own keyboard, over the picture.
		void draw(Window& window);

		// What a copy of the game keeps of it.
		struct Now
		{
			ObjectId who;
			std::size_t depth{};          // how many states there were
			Name state;
			std::size_t at{};             // the letter being turned
			bool keyboard{ false };       // the engine's own is open
			std::size_t key{};            // where its cursor is
			bool capitals{ true };        // which letters it shows
			bool steered{ false };        // its cursor moved since a letter was typed
			bool typing{ true };          // what the last key types is the word's
			bool byButtons{ false };      // the last press was a pad's or the mouse's
			std::optional<KeyCode> again;
			float untilAgain{};
			float blink{};
		};
		const Now& kept() const noexcept { return now; }
		void goBackTo(const Now& then) { now = then; drawnFor.clear(); }

	private:
		static constexpr float kFirstAgain = 0.4f;   // seconds a key is held before it goes on
		static constexpr float kAgain = 0.08f;

		// A key of the engine's own keyboard.
		struct Key
		{
			enum class Does { Letter, Case, Space, Back, Done };
			Does does{ Does::Letter };
			std::string shown;
			std::size_t column{};
			std::size_t row{};
		};
		std::vector<Key> keysOf(const Object::Entry& entry) const;
		struct Place { Vector2f corner; Vector2f cell; Vector2f size; };
		Place placeOf(const Object::Entry& entry, const std::vector<Key>& keys) const;
		std::optional<std::size_t> keyUnderPointer(const Object::Entry& entry) const;

		EntryWay wayOf(const Object::Entry& entry) const noexcept;
		bool takes(const Object::Entry& entry, char character) const noexcept;
		void move(KeyCode key);
		void turn(Object& object, const Object::Entry& entry, int by);
		void back(Object& object, const Object::Entry& entry);
		Took pick(Object& object, const Object::Entry& entry, std::size_t which);
		Took onward(const Object::Entry& entry);
		void write(Object& object, const std::string& word);
		Took done();
		const std::string& wordOf(const Object& object) const;
		void drawCursor(Window& window, const Object& object, const Object::Entry& entry);
		void drawKeyboard(Window& window, const Object::Entry& entry);

		Game& game;
		Now now;
		// The keyboard as last drawn, and all it was drawn from.
		std::vector<Object> drawing;
		std::string drawnFor;
		Object cursor;
	};
}
