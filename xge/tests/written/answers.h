// answers.h
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026
//
// A program windows-cpp wrote, played by the game's own tests: it does what
// xgecli --test --by tells it, a line at a time, and says what is asked
// (docs/reference/tests.md). What the game's things are called is in its answers.cpp.

#pragma once

#include "opened.h"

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

	Answers(void (*mapsOfIt)(Answers&), Named namesOfIt) : names(namesOfIt) { mapsOfIt(*this); }

	// What the game's file calls the parts of the program, said by answers.cpp.
	template <typename Screen>
	void state(const std::string& name, Screen screen) { states.push_back({ name, [this, screen] { return game->screen() == screen; } }); }

	// The only one there is.
	void state(const std::string& name) { states.push_back({ name, [] { return true; } }); }

	// Which scene of a state is the one now.
	void scene(const std::string& state, const std::string& name, std::function<bool()> isNow, std::function<void()> enter = {})
	{
		scenes[state].push_back({ state + "." + name, std::move(isNow) });
		if (enter) { ways[state + "." + name] = std::move(enter); }
	}

	// What is never seen has numbers only, or not even those.
	void thing(const std::string& name, const auto& one)
	{
		parts[name];
		if constexpr (requires { one.position; one.size; one.velocity; }) { seen(name, one); }
	}

	template <typename Number>
	void number(const std::string& name, const std::string& variable, Number& field)
	{
		if constexpr (std::is_invocable_v<Number>) { live(name, variable, [&field] { return static_cast<float>(field()); }); }
		else
		{
			parts[name].numbers[variable] = { [&field] { return static_cast<float>(field); }, [&field](float value) { field = static_cast<Number>(value); } };
		}
	}

	// Worked out from others, so it cannot be set.
	void live(const std::string& name, const std::string& variable, std::function<float()> worth) { parts[name].numbers[variable] = { std::move(worth), {} }; }

	template <typename Look>
	void look(const std::string& name, const std::string& called, const Look& field, Look look) { parts[name].looks.push_back({ called, [&field, look] { return field == look; } }); }

	// The only one it has.
	void look(const std::string& name, const std::string& called) { parts[name].looks.push_back({ called, [] { return true; } }); }

	template <typename Sound>
	void sound(const std::string& name, Sound sound)
	{
		sounds.push_back({ name, [this, sound] { return std::any_of(game->heard.begin(), game->heard.end(), [sound](const auto& one) { return soundOf(one) == sound; }); } });
	}

	// The rows the map of that name starts with.
	template <typename Map>
	void map(const std::string& name, const Map& its) { maps[name] = { &its.rows, its.rows }; }

	// How many of the cells of a map have that letter as the game starts.
	template <typename Map>
	static std::size_t startsWith(const Map& its, char letter)
	{
		std::size_t many = 0;
		for (const std::string_view row : its.rows) { many += static_cast<std::size_t>(std::count(row.begin(), row.end(), letter)); }
		return many;
	}

	// Those that come and go: `first` of them in the file, the others made from
	// these. `says` tells of one what is told of a thing.
	template <typename One>
	void list(const std::string& name, std::list<One>& there, std::type_identity_t<std::list<One>*> coming, std::size_t first, std::type_identity_t<void (*)(Answers&, const std::string&, One&)> says)
	{
		Several all;
		all.name = name;
		all.first = first;
		all.now = [&there, coming]
		{
			std::vector<void*> now;
			const auto add = [&](std::list<One>& these)
			{
				for (One& one : these)
				{
					if constexpr (requires { one.gone; }) { if (one.gone) { continue; } }
					now.push_back(&one);
				}
			};
			add(there);
			if (coming) { add(*coming); }
			return now;
		};
		all.says = [this, says](const std::string& called, void* one) { says(*this, called, *static_cast<One*>(one)); };
		lists.push_back(std::move(all));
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
			std::cout << (words[0] == "rows" ? startWith(words) : answer(words[0], words[1], words[2], words[3])) << '\n' << std::flush;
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
	struct Part
	{
		Thing* thing = nullptr; // none: it is never seen
		std::map<std::string, Number> numbers;
		std::vector<Called> looks;
		std::function<void()> leaves;
	};
	struct Rows
	{
		const std::vector<std::string_view>* now;
		std::vector<std::string_view> asWritten;
	};
	struct Several
	{
		std::string name;
		std::size_t first = 0;
		std::function<std::vector<void*>()> now;
		std::function<void(const std::string&, void*)> says;
		std::map<void*, std::string> called;
		std::size_t made = 0; // from which of the first the next is made
	};

	void seen(const std::string& name, const auto& one)
	{
		auto& own = const_cast<std::remove_cvref_t<decltype(one)>&>(one);
		parts[name].thing = &own;
		parts[name].leaves = [&own]
		{
			own.visible = false;
			if constexpr (requires { own.gone; }) { own.gone = true; }
		};
		number(name, "x", own.position.x);
		number(name, "y", own.position.y);
		number(name, "width", own.size.x);
		number(name, "height", own.size.y);
		number(name, "velocity.x", own.velocity.x);
		number(name, "velocity.y", own.velocity.y);
		live(name, "speed", [&own] { return std::hypot(own.velocity.x, own.velocity.y); });
		if constexpr (requires { own.heading; }) { number(name, "heading", own.heading); }
		if constexpr (requires { own.altitude; own.rise; }) { number(name, "altitude", own.altitude); number(name, "rise", own.rise); }
		if constexpr (requires { own.light; }) { number(name, "light", own.light); }
		if constexpr (requires { own.cell.column; own.cell.row; })
		{
			live(name, "column", [&own] { return static_cast<float>(own.cell.column); });
			live(name, "row", [&own] { return static_cast<float>(own.cell.row); });
		}
	}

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
		if (asked == "point") { return point({ std::stof(name), std::stof(second) }); }
		if (asked == "frame") { frame(std::stof(name)); return "yes"; }
		if (asked == "quiet") { if constexpr (requires { game->heard; }) { game->heard.clear(); } return "yes"; }
		if (asked == "state") { return calledSo(states); }
		if (asked == "scene") { return scenes.contains(name) ? calledSo(scenes[name]) : "?"; }
		if (asked == "enter")
		{
			if (!ways.contains(name)) { return "?"; }
			ways[name]();
			nameLists();
			return "yes";
		}
		if (asked == "sounds") { return allSo(sounds); }
		if (asked == "names") { return joined(parts); }
		if (asked == "copies") { return copies(); }
		Part* const part = partOf(name);
		if (asked == "shown") { return part ? yes(part->thing && isShown(*part->thing)) : isOfList(name) ? "no" : "?"; }
		if (!part) { return "?"; }
		if (asked == "number" || asked == "set")
		{
			const auto found = part->numbers.find(second);
			if (found == part->numbers.end() || (asked == "set" && !found->second.set)) { return "?"; }
			if (asked == "set") 
			{
				found->second.set(std::stof(third));
				if (second == "x" || second == "y") { moved.insert(name); }
				return "yes";
			}
			return numberOf(*part, second);
		}
		if (asked == "die")
		{
			if (!part->thing) { return "?"; }
			part->leaves();
			nameLists();
			return "yes";
		}
		if (asked == "cell") { return part->numbers.contains("column") ? numberOf(*part, "column") + " " + numberOf(*part, "row") : "?"; }
		if (asked == "colors") { return part->thing ? colorsOf(*part->thing) : "?"; }
		if (asked == "mirrored") { return part->thing ? mirrored(*part->thing) : "?"; }
		if (asked == "look") { return part->looks.empty() ? "" : calledSo(part->looks); }
		if (asked == "reads") { return part->thing ? textOf(*part->thing) : "?"; }
		return "?";
	}

	static std::string numberOf(const Part& part, const std::string& variable)
	{
		std::ostringstream text;
		text.precision(9);
		text << part.numbers.at(variable).get();
		return text.str();
	}

	// What a test put somewhere has moved there: it touches what is there,
	// though it stands still, as in the engine.
	void frame(float seconds)
	{
		const float stir = 1e-20f;
		for (const std::string& name : moved)
		{
			Part* const part = partOf(name);
			if (part && part->thing && part->thing->velocity == sf::Vector2f{}) { part->thing->velocity.x = stir; }
		}
		game->frame(seconds);
		for (const std::string& name : moved)
		{
			Part* const part = partOf(name);
			if (part && part->thing && part->thing->velocity == sf::Vector2f{ stir, 0 }) { part->thing->velocity = {}; }
		}
		moved.clear();
		nameLists();
	}

	// Every color it is drawn in, each its red, green and blue.
	template <typename One>
	static std::string colorsOf(const One& one)
	{
		std::string all;
		const auto add = [&](sf::Color color) { all += (all.empty() ? "" : "\t") + std::to_string(color.r) + " " + std::to_string(color.g) + " " + std::to_string(color.b); };
		if constexpr (requires { one.picture->colors; })
		{
			if (one.picture)
			{
				for (const auto& [letter, color] : one.picture->colors)
				{
					if (std::any_of(one.picture->rows.begin(), one.picture->rows.end(), [letter = letter](const auto& row) { return row.find(letter) != row.npos; })) { add(color); }
				}
				return all;
			}
		}
		add(one.color);
		return all;
	}

	template <typename One>
	static std::string mirrored(const One& one)
	{
		if constexpr (requires { one.mirrored; }) { return yes(one.mirrored); }
		else if constexpr (requires { one.flipped; }) { return yes(one.flipped); }
		else { return "no"; }
	}

	// The part of that name; one that comes and goes is told of when it is asked for.
	Part* partOf(const std::string& name)
	{
		if (const auto found = parts.find(name); found != parts.end()) { return &found->second; }
		for (const Several& all : lists)
		{
			if (name.compare(0, all.name.size() + 1, all.name + ".") != 0) { continue; }
			for (const auto& [one, called] : all.called)
			{
				if (called != name) { continue; }
				all.says(name, one);
				passing.push_back(name);
				return &parts[name];
			}
		}
		return nullptr;
	}

	bool isOfList(const std::string& name) const
	{
		return std::any_of(lists.begin(), lists.end(), [&](const Several& all) { return name == all.name || name.compare(0, all.name.size() + 1, all.name + ".") == 0; });
	}

	// Each that comes is called as the engine calls it: the file's own by their
	// number, one made from another after that one, by the first number free.
	void nameLists()
	{
		for (const std::string& name : passing) { parts.erase(name); }
		passing.clear();
		for (Several& all : lists)
		{
			const std::vector<void*> now = all.now();
			std::map<void*, std::string> called;
			std::set<std::string> taken;
			for (void* one : now)
			{
				if (const auto before = all.called.find(one); before != all.called.end())
				{
					called.insert(*before);
					taken.insert(before->second);
				}
			}
			const bool anew = called.empty() && now.size() >= all.first; // a new game
			if (anew) { all.made = 0; }
			std::size_t place = 0;
			for (void* one : now)
			{
				if (called.contains(one)) { continue; }
				std::string from = all.name;
				if (!anew && all.first > 0) { from += "." + std::to_string(all.made++ % all.first + 1); }
				else if (anew && place >= all.first && all.first > 0) { from += "." + std::to_string(all.made++ % all.first + 1); }
				++place;
				std::size_t number = 1;
				while (taken.contains(from + "." + std::to_string(number))) { ++number; }
				taken.insert(called[one] = from + "." + std::to_string(number));
			}
			all.called = std::move(called);
		}
	}

	static std::string joined(const std::map<std::string, Part>& all)
	{
		std::string names;
		for (const auto& [name, part] : all) { names += (names.empty() ? "" : "\t") + name; }
		return names;
	}

	std::string copies() const
	{
		std::string all;
		for (const Several& each : lists)
		{
			all += (all.empty() ? "" : "\t") + each.name;
			for (const auto& [one, called] : each.called) { all += " " + called.substr(each.name.size() + 1); }
		}
		return all;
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

	const std::vector<Thing*>& drawn() const
	{
		if constexpr (requires { game->things(); }) { return game->things(); }
		else { return game->things; }
	}

	template <typename One>
	static bool isHidden(const One& one)
	{
		bool so = false;
		if constexpr (requires { one.hidden; }) { so = so || one.hidden; }
		if constexpr (requires { one.dark; one.lit; }) { so = so || (one.dark != decltype(one.dark)::No && !one.lit); }
		return so;
	}

	bool isShown(const Thing& thing) const
	{
		return !isHidden(thing) && thing.visible && std::find(drawn().begin(), drawn().end(), &thing) != drawn().end();
	}

	std::string press(const std::string& button, bool pressed)
	{
		static const std::map<std::string, sf::Mouse::Button> clicks{ { "mouse.left", sf::Mouse::Button::Left }, { "mouse.right", sf::Mouse::Button::Right }, { "mouse.middle", sf::Mouse::Button::Middle } };
		if (const auto click = clicks.find(button); click != clicks.end())
		{
			if constexpr (requires { game->click(click->second, pressed); }) { game->click(click->second, pressed); }
			else { return "?"; }
		}
		else
		{
			const auto key = keysByName().find(button);
			if (key == keysByName().end()) { return "?"; }
			game->key(key->second, pressed);
		}
		nameLists();
		return "yes";
	}

	std::string point(sf::Vector2f at)
	{
		if constexpr (requires { game->mouse(at); }) { game->mouse(at); nameLists(); return "yes"; }
		else { return "?"; }
	}

	// Other rows for a map, for the next game begun only.
	std::string startWith(const std::vector<std::string>& words)
	{
		const auto found = maps.find(words[1]);
		if (found == maps.end()) { return "?"; }
		std::vector<std::string_view> now;
		for (std::size_t i = 2; i < words.size(); ++i) { if (!words[i].empty()) { now.push_back(rowsGiven.emplace_back(words[i])); } }
		if (now.size() != found->second.now->size()) { return "?"; }
		put(found->second, now);
		rowsAreOthers = true;
		return "yes";
	}

	static void put(const Rows& map, const std::vector<std::string_view>& rows)
	{
		for (std::size_t i = 0; i < rows.size(); ++i) { const_cast<std::string_view&>((*map.now)[i]) = rows[i]; }
	}

	void begin(unsigned seed)
	{
		if (!rowsAreOthers) { for (const auto& [name, map] : maps) { put(map, map.asWritten); } rowsGiven.clear(); }
		rowsAreOthers = false;
		if constexpr (std::is_constructible_v<Game, unsigned>) { game = std::make_unique<Game>(seed); }
		else { game = std::make_unique<Game>(); }
		states.clear();
		sounds.clear();
		scenes.clear();
		ways.clear();
		parts.clear();
		lists.clear();
		passing.clear();
		names(*this, *game);
		nameLists();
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
	std::map<std::string, std::vector<Called>> scenes; // by the state they are in
	std::map<std::string, std::function<void()>> ways; // to each of them
	std::map<std::string, Part> parts;
	std::vector<Several> lists;
	std::vector<std::string> passing; // of parts, those that come and go: until the next frame
	std::set<std::string> moved; // by a test, since the last frame
	std::map<std::string, Rows> maps;
	std::list<std::string> rowsGiven;
	bool rowsAreOthers = false;
};
