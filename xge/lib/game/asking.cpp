// asking.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#include "game/asking.h"

#include "game/game.h"
#include "picture/font.h"
#include "window/window.h"

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <utility>

namespace xge
{
	namespace
	{
		std::optional<EntryWay> given;

		bool isLetterKey(KeyCode key) noexcept { return key >= KeyCode::A && key <= KeyCode::Z; }

		// A way a key goes, by the arrows or a pad.
		std::optional<Direction> wayOfKey(KeyCode key) noexcept
		{
			switch (key)
			{
			case KeyCode::Up: case KeyCode::Pad1Up: case KeyCode::Pad2Up: return Direction::Up;
			case KeyCode::Down: case KeyCode::Pad1Down: case KeyCode::Pad2Down: return Direction::Down;
			case KeyCode::Left: case KeyCode::Pad1Left: case KeyCode::Pad2Left: return Direction::Left;
			case KeyCode::Right: case KeyCode::Pad1Right: case KeyCode::Pad2Right: return Direction::Right;
			default: return std::nullopt;
			}
		}

		// Where letters are turned none is typed, so W, A, S and D go the
		// four ways as in any game.
		std::optional<Direction> wayOfLetter(KeyCode key) noexcept
		{
			switch (key)
			{
			case KeyCode::W: return Direction::Up;
			case KeyCode::S: return Direction::Down;
			case KeyCode::A: return Direction::Left;
			case KeyCode::D: return Direction::Right;
			default: return std::nullopt;
			}
		}

		bool isYes(KeyCode key) noexcept { return key == KeyCode::Pad1A || key == KeyCode::Pad2A; }
		bool isNo(KeyCode key) noexcept { return key == KeyCode::Pad1B || key == KeyCode::Pad2B; }
		bool isStart(KeyCode key) noexcept { return key == KeyCode::Pad1Start || key == KeyCode::Pad2Start; }
		bool isMouse(KeyCode key) noexcept { return key >= KeyCode::MouseLeft && key <= KeyCode::MouseMiddle; }
		bool isPad(KeyCode key) noexcept { return key >= KeyCode::Pad1A && key < KeyCode::Count; }

		bool isPunctuation(KeyCode key) noexcept
		{
			switch (key)
			{
			case KeyCode::LBracket: case KeyCode::RBracket: case KeyCode::Semicolon: case KeyCode::Comma: case KeyCode::Period:
			case KeyCode::Apostrophe: case KeyCode::Slash: case KeyCode::Backslash: case KeyCode::Grave: case KeyCode::Equal:
			case KeyCode::Hyphen: case KeyCode::Add: case KeyCode::Subtract: case KeyCode::Multiply: case KeyCode::Divide: return true;
			default: return false;
			}
		}

		// The letters an entry's are turned through, in this order.
		std::string lettersOf(const Object::Entry& entry)
		{
			std::string all;
			if (entry.letters || entry.capitals) { all += "ABCDEFGHIJKLMNOPQRSTUVWXYZ"; }
			if (entry.letters) { all += "abcdefghijklmnopqrstuvwxyz"; }
			if (entry.digits) { all += "0123456789"; }
			if (entry.spaces) { all += ' '; }
			return all;
		}

		Object overTheGame(const char* name, ShapeKind kind, const std::string& color, Vector2f place, Vector2f size)
		{
			Object object;
			object.name = Name::of(name);
			object.position = place;
			object.size = size;
			object.isDrawn = true;
			Picture& picture = object.drawn.picture.edit();
			picture.kind = kind;
			picture.color = color;
			picture.size = size;
			object.drawn.visualDirty = true;
			return object;
		}

		constexpr std::size_t kAcross = 10;   // keys in a row
		constexpr std::uint32_t kKeyIds = 0xffff0000;
	}

	std::optional<EntryWay> givenEntryWay() noexcept { return given; }
	void giveEntryWay(std::optional<EntryWay> way) noexcept { given = way; }

	char characterOf(KeyCode key, bool shifted) noexcept
	{
		const auto from = [&](KeyCode first, char character) { return static_cast<char>(character + (static_cast<int>(key) - static_cast<int>(first))); };
		if (isLetterKey(key)) { return from(KeyCode::A, shifted ? 'A' : 'a'); }
		if (key >= KeyCode::Num0 && key <= KeyCode::Num9) { return from(KeyCode::Num0, '0'); }
		if (key >= KeyCode::Numpad0 && key <= KeyCode::Numpad9) { return from(KeyCode::Numpad0, '0'); }
		return key == KeyCode::Space ? ' ' : '\0';
	}

	std::optional<KeyCode> keyTyping(char character) noexcept
	{
		const auto from = [&](KeyCode first, char of) { return static_cast<KeyCode>(static_cast<int>(first) + (character - of)); };
		if (character >= 'a' && character <= 'z') { return from(KeyCode::A, 'a'); }
		if (character >= 'A' && character <= 'Z') { return from(KeyCode::A, 'A'); }
		if (character >= '0' && character <= '9') { return from(KeyCode::Num0, '0'); }
		if (character == ' ') { return KeyCode::Space; }
		return std::nullopt;
	}

	EntryWay Asking::wayOf(const Object::Entry& entry) const noexcept { return given.value_or(entry.way); }

	bool Asking::ask(Object& object)
	{
		const Object::Entry* const entry = game.parts().entries.find(object.id);
		if (!entry) { return false; }
		// An order can have left the state it was typed in.
		if (!object.ownerState.empty() && object.ownerState != game.getCurrentState().name) { return false; }
		const bool byButtons = now.byButtons;
		now = {};
		now.byButtons = byButtons;
		now.who = object.id;
		now.depth = game.stateDepth();
		now.state = game.getCurrentState().name;
		now.keyboard = wayOf(*entry) == EntryWay::Panel || (wayOf(*entry) == EntryWay::Typed && byButtons);
		write(object, wayOf(*entry) == EntryWay::Turned ? std::string(entry->most, lettersOf(*entry).front()) : std::string{});
		return true;
	}

	Object* Asking::asked()
	{
		if (!now.who) { return nullptr; }
		const std::size_t depth = game.stateDepth();
		if (depth > now.depth) { return nullptr; }   // another state is over it
		Object* const object = game.find(now.who);
		if (depth < now.depth || game.getCurrentState().name != now.state || !object || !game.parts().entries.has(now.who))
		{
			now.who = {};
			return nullptr;
		}
		return object;
	}

	const std::string& Asking::wordOf(const Object& object) const
	{
		static const std::string none;
		const Object::Word* const word = game.parts().words.find(object.id);
		return word ? word->word : none;
	}

	void Asking::write(Object& object, const std::string& word)
	{
		game.giveWord(object, word);
		now.blink = 0.0f;
	}

	bool Asking::takes(const Object::Entry& entry, char character) const noexcept
	{
		if (character >= 'a' && character <= 'z') { return entry.letters; }
		if (character >= 'A' && character <= 'Z') { return entry.letters || entry.capitals; }
		if (character >= '0' && character <= '9') { return entry.digits; }
		return character == ' ' && entry.spaces;
	}

	void Asking::type(char character)
	{
		Object* const object = asked();
		if (!object) { return; }
		const Object::Entry& entry = *game.parts().entries.find(object->id);
		if (wayOf(entry) == EntryWay::Turned) { return; }
		if (!entry.letters && character >= 'a' && character <= 'z') { character = static_cast<char>(character - 'a' + 'A'); }
		if (!takes(entry, character) || wordOf(*object).size() >= entry.most) { return; }
		now.steered = false;
		write(*object, wordOf(*object) + character);
	}

	bool Asking::turning()
	{
		const Object* const object = asked();
		return object && wayOf(*game.parts().entries.find(object->id)) == EntryWay::Turned;
	}

	void Asking::playedBy(KeyCode key) noexcept { now.byButtons = isMouse(key) || isPad(key); }

	Asking::Took Asking::done()
	{
		now.who = {};
		now.again.reset();
		return Took::Done;
	}

	void Asking::turn(Object& object, const Object::Entry& entry, int by)
	{
		const std::string all = lettersOf(entry);
		std::string word = wordOf(object);
		if (now.at >= word.size()) { return; }
		const auto here = all.find(word[now.at]);
		const auto count = static_cast<int>(all.size());
		const int next = (static_cast<int>(here == std::string::npos ? 0 : here) + by + count) % count;
		word[now.at] = all[static_cast<std::size_t>(next)];
		write(object, word);
	}

	void Asking::back(Object& object, const Object::Entry& entry)
	{
		now.blink = 0.0f;
		if (wayOf(entry) == EntryWay::Turned)
		{
			if (now.at > 0) { --now.at; }
			return;
		}
		std::string word = wordOf(object);
		if (word.empty()) { return; }
		word.pop_back();
		write(object, word);
	}

	// The next letter to turn, and after the last one it is done.
	Asking::Took Asking::onward(const Object::Entry& entry)
	{
		now.blink = 0.0f;
		if (++now.at < entry.most) { return Took::Key; }
		return done();
	}

	Asking::Took Asking::pick(Object& object, const Object::Entry& entry, std::size_t which)
	{
		const std::vector<Key> keys = keysOf(entry);
		if (which >= keys.size()) { return Took::Key; }
		now.key = which;
		switch (keys[which].does)
		{
		case Key::Does::Letter: type(keys[which].shown.front()); break;
		case Key::Does::Space: type(' '); break;
		case Key::Does::Case: now.capitals = !now.capitals; break;
		case Key::Does::Back: back(object, entry); break;
		case Key::Does::Done: return done();
		}
		now.steered = true;
		return Took::Key;
	}

	// One step of a key that goes on while it is held.
	void Asking::move(KeyCode key)
	{
		Object* const object = asked();
		if (!object) { return; }
		const Object::Entry& entry = *game.parts().entries.find(object->id);
		const bool turned = wayOf(entry) == EntryWay::Turned;
		std::optional<Direction> way = wayOfKey(key);
		if (!way && turned) { way = wayOfLetter(key); }
		if (!way) { back(*object, entry); return; }
		if (turned)
		{
			if (*way == Direction::Up) { turn(*object, entry, 1); }
			else if (*way == Direction::Down) { turn(*object, entry, -1); }
			else if (*way == Direction::Left) { back(*object, entry); }
			return;
		}

		// To the next key that way, round from one side to the other.
		const std::vector<Key> keys = keysOf(entry);
		now.key = std::min(now.key, keys.size() - 1);
		now.steered = true;
		const Key& here = keys[now.key];
		const auto rows = keys.back().row + 1;
		const auto wideOf = [&](std::size_t row) { return static_cast<std::size_t>(std::count_if(keys.begin(), keys.end(), [&](const Key& each) { return each.row == row; })); };
		std::size_t row = here.row;
		std::size_t column = here.column;
		if (*way == Direction::Up) { row = (row + rows - 1) % rows; }
		if (*way == Direction::Down) { row = (row + 1) % rows; }
		const std::size_t wide = wideOf(row);
		if (*way == Direction::Left) { column = (column + wide - 1) % wide; }
		if (*way == Direction::Right) { column = (column + 1) % wide; }
		column = std::min(column, wide - 1);
		now.key = static_cast<std::size_t>(std::find_if(keys.begin(), keys.end(), [&](const Key& each) { return each.row == row && each.column == column; }) - keys.begin());
	}

	Asking::Took Asking::press(KeyCode key, bool types, bool shifted)
	{
		Object* const object = asked();
		if (!object) { return Took::Nothing; }
		const Object::Entry& entry = *game.parts().entries.find(object->id);
		const bool turned = wayOf(entry) == EntryWay::Turned;
		now.again.reset();
		now.typing = false;

		if (isMouse(key))
		{
			if (turned) { return Took::Nothing; }
			if (!now.keyboard) { now.keyboard = true; return Took::Key; }
			const auto under = key == KeyCode::MouseLeft ? keyUnderPointer(entry) : std::nullopt;
			return under ? pick(*object, entry, *under) : Took::Nothing;
		}
		if (isPad(key) && !turned && !now.keyboard)
		{
			now.keyboard = true;
			return Took::Key;
		}
		if (key == KeyCode::Enter && !(now.keyboard && now.steered)) { return done(); }
		if (isStart(key)) { return done(); }

		const bool goesAWay = wayOfKey(key).has_value() || (turned && wayOfLetter(key).has_value());
		if (turned && (wayOfKey(key) == Direction::Right || wayOfLetter(key) == Direction::Right || key == KeyCode::Space || isYes(key))) { return onward(entry); }
		if (goesAWay || key == KeyCode::Backspace || isNo(key))
		{
			if (!goesAWay || turned || now.keyboard)
			{
				move(key);
				now.again = key;
				now.untilAgain = kFirstAgain;
			}
			return Took::Key;
		}
		const bool spaceIsTyped = entry.spaces && !now.steered;
		if (now.keyboard && (isYes(key) || key == KeyCode::Enter || (key == KeyCode::Space && !spaceIsTyped))) { return pick(*object, entry, now.key); }

		now.typing = true;
		if (const char character = characterOf(key, shifted))
		{
			if (types) { type(character); }
			return Took::Key;
		}
		return isPunctuation(key) ? Took::Key : Took::Nothing;
	}

	std::vector<Asking::Key> Asking::keysOf(const Object::Entry& entry) const
	{
		std::vector<Key> keys;
		std::size_t column = 0;
		std::size_t row = 0;
		const auto add = [&](Key::Does does, const std::string& shown)
		{
			if (column == kAcross) { column = 0; ++row; }
			keys.push_back({ does, shown, column++, row });
		};
		if (entry.digits)
		{
			for (const char digit : std::string("1234567890")) { add(Key::Does::Letter, std::string(1, digit)); }
		}
		if (entry.letters || entry.capitals)
		{
			for (char letter = 'A'; letter <= 'Z'; ++letter) { add(Key::Does::Letter, std::string(1, now.capitals || !entry.letters ? letter : static_cast<char>(letter - 'A' + 'a'))); }
		}
		if (entry.letters) { add(Key::Does::Case, "aA"); }
		if (entry.spaces) { add(Key::Does::Space, "_"); }
		add(Key::Does::Back, "<");
		add(Key::Does::Done, "OK");
		return keys;
	}

	// A cell is room for "OK", and the keyboard goes along the bottom, in
	// the middle, unless it was given a place.
	Asking::Place Asking::placeOf(const Object::Entry& entry, const std::vector<Key>& keys) const
	{
		const Object::Entry::Letters& letters = entry.keys;
		const auto tall = static_cast<float>(letters.size);
		Place place;
		place.cell = { std::ceil(measureAcross("OK", letters.size, letters.font) + tall * 0.5f), std::ceil(tall * 1.75f) };
		const auto across = static_cast<float>(std::min(keys.size(), kAcross));
		place.size = { place.cell.x * across, place.cell.y * static_cast<float>(keys.back().row + 1) };
		const WindowDesc& window = game.getWindowDesc();
		place.corner = { entry.x.value_or(std::round((window.width - place.size.x) * 0.5f)), entry.y.value_or(std::round(window.height - place.size.y - tall)) };
		return place;
	}

	std::optional<std::size_t> Asking::keyUnderPointer(const Object::Entry& entry) const
	{
		const std::vector<Key> keys = keysOf(entry);
		const Place place = placeOf(entry, keys);
		const Vector2f pointed{ game.pointerOnScreen.x * game.getWindowDesc().width, game.pointerOnScreen.y * game.getWindowDesc().height };
		const Vector2f in = pointed - place.corner;
		if (in.x < 0.0f || in.y < 0.0f) { return std::nullopt; }
		const auto column = static_cast<std::size_t>(in.x / place.cell.x);
		const auto row = static_cast<std::size_t>(in.y / place.cell.y);
		const auto under = std::find_if(keys.begin(), keys.end(), [&](const Key& each) { return each.row == row && each.column == column; });
		if (under == keys.end()) { return std::nullopt; }
		return static_cast<std::size_t>(under - keys.begin());
	}

	void Asking::draw(Window& window)
	{
		Object* const object = asked();
		if (!object || !game.isShown(*object)) { return; }
		const Object::Entry& entry = *game.parts().entries.find(object->id);
		drawCursor(window, *object, entry);
		if (now.keyboard && wayOf(entry) != EntryWay::Turned) { drawKeyboard(window, entry); }
	}

	// A bar under the letter that is turned, or where the next one comes:
	// half a second there, half a second not. In a text of one line only.
	void Asking::drawCursor(Window& window, const Object& object, const Object::Entry& entry)
	{
		const Picture& picture = object.drawn.picture;
		const Object::BoundText* const bound = game.parts().boundTexts.find(object.id);
		if (!object.isDrawn || std::fmod(now.blink, 1.0f) >= 0.5f || picture.kind != ShapeKind::Text || picture.page || !bound) { return; }
		const auto shown = std::find_if(bound->pieces.begin(), bound->pieces.end(), [](const TextPiece& piece) { return piece.kind == WrittenTextPiece::Kind::Word; });
		if (shown == bound->pieces.end()) { return; }
		const bool turned = wayOf(entry) == EntryWay::Turned;
		std::vector<TextPiece> before(bound->pieces.begin(), shown + 1);
		const std::string& word = shown->shown;
		before.back().shown = turned ? word.substr(0, now.at) : word;
		std::string text = joinText(before);
		if (before.back().shown.empty() && before.size() > 1 && (text.empty() || text.back() != ' ')) { text += ' '; }
		const std::string under = turned && now.at < word.size() && word[now.at] != ' ' ? std::string(1, word[now.at]) : "A";
		const float thick = std::max(1.0f, std::round(static_cast<float>(picture.textSize) / 8.0f));
		cursor = overTheGame("the cursor", ShapeKind::Rectangle, picture.color.str(),
			{ std::round(object.position.x + measureAcross(text, picture.textSize, picture.font.str())), std::round(object.position.y + static_cast<float>(picture.textSize) + thick) },
			{ std::round(measureAcross(under, picture.textSize, picture.font.str())), thick });
		window.draw(cursor);
	}

	void Asking::drawKeyboard(Window& window, const Object::Entry& entry)
	{
		const std::vector<Key> keys = keysOf(entry);
		const Place place = placeOf(entry, keys);
		const std::string drawnNow = std::to_string(now.who.index) + "|" + std::to_string(now.key) + "|" + std::to_string(now.capitals);
		if (drawnFor != drawnNow)
		{
			drawnFor = drawnNow;
			drawing.clear();
			const Object::Entry::Letters& letters = entry.keys;
			const std::string ground = letters.color == "black" ? "white" : "black";
			constexpr float edge = 2.0f;
			const auto around = [&](float by, const std::string& color)
			{
				drawing.push_back(overTheGame(color == ground ? "the keyboard" : "the keyboard's edge", ShapeKind::Rectangle, color, place.corner - Vector2f{ by, by }, place.size + Vector2f{ by, by } * 2.0f));
			};
			around(edge * 2.0f, letters.color);
			around(edge, ground);
			for (std::size_t i = 0; i < keys.size(); ++i)
			{
				const Key& key = keys[i];
				const Vector2f corner = place.corner + Vector2f{ place.cell.x * static_cast<float>(key.column), place.cell.y * static_cast<float>(key.row) };
				const bool here = i == now.key;
				if (here) { drawing.push_back(overTheGame("the key", ShapeKind::Rectangle, letters.color, corner, place.cell)); }
				if (key.does == Key::Does::Space)
				{
					const float thick = std::max(1.0f, std::round(static_cast<float>(letters.size) / 8.0f));
					const Vector2f bar{ std::round(place.cell.x * 0.5f), thick };
					drawing.push_back(overTheGame("the space", ShapeKind::Rectangle, here ? ground : letters.color, { std::round(corner.x + (place.cell.x - bar.x) * 0.5f), std::round(corner.y + place.cell.y * 0.65f) }, bar));
					continue;
				}
				const Vector2f wide{ measureAcross(key.shown, letters.size, letters.font), static_cast<float>(letters.size) };
				const Vector2f free = place.cell - wide;
				Object shown = overTheGame(("the key " + std::to_string(i)).c_str(), ShapeKind::Text, here ? ground : letters.color, { std::round(corner.x + free.x * 0.5f), std::round(corner.y + free.y * 0.5f) }, wide);
				Picture& picture = shown.drawn.picture.edit();
				picture.text = key.shown;
				picture.textSize = letters.size;
				picture.font = Name::of(letters.font);
				shown.size = shown.pictureSize();
				// A window keeps a text's picture by its object, which these are not.
				shown.id.index = kKeyIds + static_cast<std::uint32_t>(i);
				drawing.push_back(std::move(shown));
			}
		}
		for (Object& each : drawing) { window.draw(each); }
	}
}
