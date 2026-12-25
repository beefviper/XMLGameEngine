// answers.h
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026
//
// A program windows-cpp wrote, played by the game's own tests: it does what
// xgecli --test --by tells it, a line at a time, and says what is asked
// (docs/reference/tests.md). What the game's things are called is in its answers.cpp.

#pragma once

#include <SFML/Graphics.hpp>

#include <algorithm>
#include <cmath>
#include <functional>
#include <iostream>
#include <map>
#include <memory>
#include <optional>
#include <set>
#include <sstream>
#include <string>
#include <type_traits>
#include <vector>

// Every letter half as wide as it is high: the font is main.cpp's.
inline sf::Vector2f lettersOf(const std::string& text, unsigned size) { return { static_cast<float>(text.size() * size) / 2, static_cast<float>(size) }; }

inline const std::map<std::string, sf::Keyboard::Key>& keysByName()
{
	using Key = sf::Keyboard::Key;
	static const std::map<std::string, Key> keys = []
	{
		std::map<std::string, Key> all{
			{ "escape", Key::Escape }, { "lcontrol", Key::LControl }, { "lshift", Key::LShift }, { "lalt", Key::LAlt }, { "rcontrol", Key::RControl }, { "rshift", Key::RShift }, { "ralt", Key::RAlt },
			{ ",", Key::Comma }, { ".", Key::Period }, { "/", Key::Slash }, { "=", Key::Equal }, { "-", Key::Hyphen }, { "space", Key::Space }, { "enter", Key::Enter }, { "backspace", Key::Backspace }, { "tab", Key::Tab },
			{ "pageup", Key::PageUp }, { "pagedown", Key::PageDown }, { "end", Key::End }, { "home", Key::Home }, { "insert", Key::Insert }, { "delete", Key::Delete },
			{ "add", Key::Add }, { "subtract", Key::Subtract }, { "multiply", Key::Multiply }, { "divide", Key::Divide }, { "left", Key::Left }, { "right", Key::Right }, { "up", Key::Up }, { "down", Key::Down }, { "pause", Key::Pause } };
		const auto row = [&](const std::string& before, char first, int count, Key from) { for (int i = 0; i < count; ++i) { all[before + static_cast<char>(first + i)] = static_cast<Key>(static_cast<int>(from) + i); } };
		row("", 'a', 26, Key::A);
		row("num", '0', 10, Key::Num0);
		row("numpad", '0', 10, Key::Numpad0);
		row("f", '1', 9, Key::F1);
		row("f1", '0', 6, Key::F10);
		return all;
	}();
	return keys;
}

template <typename Game>
class Answers
{
public:
	using Named = void (*)(Answers&, Game&);

	explicit Answers(Named namesOfIt) : names(namesOfIt) { begin(1); }

	// What the game's file calls the parts of the program, said by answers.cpp.
	template <typename Screen>
	void state(const std::string& name, Screen screen) { states.push_back({ name, [this, screen] { return game->screen() == screen; } }); }

	// The only one there is.
	void state(const std::string& name) { states.push_back({ name, [] { return true; } }); }

	// What is never seen has numbers only, or not even those.
	void thing(const std::string& name, const auto& one)
	{
		records.insert(name);
		if constexpr (requires { one.position; one.size; one.velocity; }) { seen(name, one); }
	}

	void seen(const std::string& name, const auto& one)
	{
		auto& own = const_cast<std::remove_cvref_t<decltype(one)>&>(one);
		things[name] = &own;
		number(name, "x", own.position.x);
		number(name, "y", own.position.y);
		number(name, "width", own.size.x);
		number(name, "height", own.size.y);
		number(name, "velocity.x", own.velocity.x);
		number(name, "velocity.y", own.velocity.y);
		numbers[name + "\tspeed"].get = [&own] { return std::hypot(own.velocity.x, own.velocity.y); };
	}

	template <typename Number>
	void number(const std::string& name, const std::string& variable, Number& field)
	{
		if constexpr (std::is_invocable_v<Number>) { numbers[name + "\t" + variable].get = [&field] { return static_cast<float>(field()); }; }
		else
		{
			numbers[name + "\t" + variable] = { [&field] { return static_cast<float>(field); }, [&field](float value) { field = static_cast<Number>(value); } };
		}
	}

	template <typename Look>
	void look(const std::string& name, const std::string& called, const Look& field, Look look) { looks[name].push_back({ called, [&field, look] { return field == look; } }); }

	// The only one it has.
	void look(const std::string& name, const std::string& called) { looks[name].push_back({ called, [] { return true; } }); }

	template <typename Sound>
	void sound(const std::string& name, Sound sound)
	{
		sounds.push_back({ name, [this, sound] { return std::any_of(game->heard.begin(), game->heard.end(), [sound](const auto& one) { return soundOf(one) == sound; }); } });
	}

	// Answers until there is nothing more asked.
	void run()
	{
		for (std::string line; std::getline(std::cin, line);)
		{
			if (!line.empty() && line.back() == '\r') { line.pop_back(); }
			std::vector<std::string> words;
			std::istringstream all(line);
			for (std::string word; std::getline(all, word, '\t');) { words.push_back(word); }
			words.resize(std::max<std::size_t>(words.size(), 4));
			std::cout << answer(words[0], words[1], words[2], words[3]) << '\n' << std::flush;
		}
	}

private:
	struct Number
	{
		std::function<float()> get;
		std::function<void(float)> set; // none: it is worked out
	};
	struct Called
	{
		std::string name;
		std::function<bool()> isSo;
	};

	template <typename Heard>
	static auto soundOf(const Heard& one)
	{
		if constexpr (requires { one.sound; }) { return one.sound; }
		else { return one; }
	}

	template <typename One>
	static std::string textOf(const One& one)
	{
		if constexpr (requires { one.text; one.textSize; }) { return one.textSize == 0 ? "?" : one.text; }
		else { return "?"; }
	}

	static std::string yes(bool so) { return so ? "yes" : "no"; }

	std::string answer(const std::string& asked, const std::string& name, const std::string& second, const std::string& third)
	{
		if (asked == "begin") { begin(static_cast<unsigned>(std::stoul(name))); return "yes"; }
		if (asked == "restart") { restart(); return "yes"; }
		if (asked == "press" || asked == "release") { return press(name, asked == "press"); }
		if (asked == "frame") { game->frame(std::stof(name)); return "yes"; }
		if (asked == "quiet") { if constexpr (requires { game->heard; }) { game->heard.clear(); } return "yes"; }
		if (asked == "state") { return calledSo(states); }
		if (asked == "sounds") { return allSo(sounds); }
		if (asked == "number" || asked == "set")
		{
			const auto found = numbers.find(name + "\t" + second);
			if (found == numbers.end() || (asked == "set" && !found->second.set)) { return "?"; }
			if (asked == "set") { found->second.set(std::stof(third)); return "yes"; }
			std::ostringstream text;
			text.precision(9);
			text << found->second.get();
			return text.str();
		}
		if (asked == "look")
		{
			const auto its = looks.find(name);
			return its == looks.end() ? "" : calledSo(its->second);
		}
		const auto found = things.find(name);
		if (found == things.end()) { return asked == "shown" && records.contains(name) ? "no" : "?"; }
		if (asked == "shown") { return yes(isShown(*found->second)); }
		if (asked == "reads") { return textOf(*found->second); }
		return "?";
	}

	static std::string calledSo(const std::vector<Called>& all)
	{
		const auto found = std::find_if(all.begin(), all.end(), [](const Called& each) { return each.isSo(); });
		return found == all.end() ? "?" : found->name;
	}

	static std::string allSo(const std::vector<Called>& all)
	{
		std::string so;
		for (const Called& each : all) { if (each.isSo()) { so += (so.empty() ? "" : "\t") + each.name; } }
		return so;
	}

	bool isShown(const Thing& thing) const { return thing.visible && std::find(game->things().begin(), game->things().end(), &thing) != game->things().end(); }

	std::string press(const std::string& button, bool pressed)
	{
		const auto key = keysByName().find(button);
		if (key == keysByName().end()) { return "?"; }
		game->key(key->second, pressed);
		return "yes";
	}

	void begin(unsigned seed)
	{
		if constexpr (std::is_constructible_v<Game, unsigned>) { game = std::make_unique<Game>(seed); }
		else { game = std::make_unique<Game>(); }
		states.clear();
		sounds.clear();
		looks.clear();
		numbers.clear();
		things.clear();
		records.clear();
		names(*this, *game);
	}

	void restart()
	{
		std::stringstream kept;
		if constexpr (requires { game->keep(kept); }) { game->keep(kept); }
		begin(1);
		if constexpr (requires { game->recall(kept); }) { game->recall(kept); }
	}

	Named names;
	std::unique_ptr<Game> game;
	std::vector<Called> states;
	std::vector<Called> sounds;
	std::map<std::string, std::vector<Called>> looks;
	std::map<std::string, Number> numbers; // by the object, a tab and the number
	std::map<std::string, Thing*> things;
	std::set<std::string> records;
};
