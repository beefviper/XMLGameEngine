// answers.h
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026
//
// A program windows-cpp wrote, played by the game's own tests: it does what
// xgecli --test --by tells it, a line at a time, and says what is asked
// (docs/reference/tests.md). What the game's things are called is in its answers.cpp.

#pragma once

#include "addresses.h"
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

	Game& program() { return *game; }

	// What the game's file calls the parts of the program, said by answers.cpp.
	template <typename Screen>
	void state(const std::string& name, Screen screen) { states.push_back({ name, [this, screen] { return game->screen() == screen; }, {} }); }

	// The only one there is.
	void state(const std::string& name) { states.push_back({ name, [] { return true; }, {} }); }

	// Which scene of a state is the one now.
	void scene(const std::string& state, const std::string& name, std::function<bool()> isNow, std::function<void()> enter = {})
	{
		scenes[state].push_back({ state + "." + name, std::move(isNow), std::move(enter) });
	}

	// What is never seen has numbers only, or not even those.
	void thing(const std::string& name, const auto& one)
	{
		auto& own = const_cast<std::remove_cvref_t<decltype(one)>&>(one);
		parts[name].itself = const_cast<void*>(static_cast<const void*>(&own));
		if constexpr (requires { own.position; own.size; own.velocity; }) { seen(name, own); }
		if constexpr (requires { own.word; }) { live(name, "length", [&own] { return static_cast<float>(own.word.size()); }); }
		if constexpr (requires { own.has; own.held(); }) { pile(name, own); }
		if constexpr (requires { own.held.back()->look; }) { hand(name, own.held); }
	}

	// One of those that take turns, the first at seat 1.
	void player(const std::string& name, int seat)
	{
		if constexpr (requires { game->people; }) { live(name, "person", [this, seat] { return game->people >= seat ? 1.0f : 0.0f; }); }
		if constexpr (requires { game->repeats(); }) { live(name, "repeats", [this] { return static_cast<float>(game->repeats()); }); }
		if constexpr (requires { game->boardNow().stillToGo(seat); }) { live(name, "pips", [this, seat] { return static_cast<float>(game->boardNow().stillToGo(seat)); }); }
		if constexpr (requires { game->quiet; }) { live(name, "quiet", [this] { return static_cast<float>(game->quiet); }); }
		if constexpr (requires { game->boardNow().supply; }) { live(name, "supply", [this, seat] { return static_cast<float>(game->boardNow().supply.at(static_cast<std::size_t>(seat - 1))); }); }
		if constexpr (requires { game->seat(); }) { live(name, "turn", [this, seat] { return game->seat() == seat ? 1.0f : 0.0f; }); }
	}

	// What is left of a timer that has a name, in whole seconds.
	void timer(const std::string& name, const std::string& called, float& left)
	{
		parts[name].numbers[called] = { [&left] { return std::ceil(left); }, [&left](float value) { left = value; } };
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
	void look(const std::string& name, const std::string& called, Look& field, Look look, std::type_identity_t<std::function<void(Look)>> become)
	{
		parts[name].looks.push_back({ called, [&field, look] { return field == look; }, [&field, look, become = std::move(become)] { if (become) { become(look); } else { field = look; } } });
	}

	// The program itself never takes a thing out of play, so it does not look
	// whether one is: what a test takes out is made too small to touch.
	void nothingLeaves() { shrinks = true; }

	// About its middle.
	static void resize(Thing& thing, sf::Vector2f size)
	{
		thing.position += (thing.size - size) / 2.0f;
		thing.size = size;
	}

	// So many of those out of play in it again, as the program does it.
	void reveals(const std::string& name, std::function<void(int)> does) { revealing[name] = std::move(does); }

	// The only one it has.
	void look(const std::string& name, const std::string& called) { parts[name].looks.push_back({ called, [] { return true; }, [] {} }); }

	template <typename Kind>
	void particle(const std::string& name, const Kind& kind)
	{
		particles[name] = [this, &kind] { return game->flying.howMany(kind); };
	}

	template <typename Sound>
	void sound(const std::string& name, Sound sound)
	{
		sounds.push_back({ name, [this, sound]
		{
			if constexpr (requires { game->goingRound(); }) { if (game->goingRound().contains(sound)) { return true; } }
			return std::any_of(game->heard.begin(), game->heard.end(), [sound](const auto& one) { return soundOf(one) == sound; });
		}, {} });
	}

	// How wide and high the window a stick is laid over is.
	void window(float width, float height) { size = { width, height }; }

	// The letters that stand for something on a map; any other is an empty cell.
	void letters(const std::string& all) { lettered.insert(all.begin(), all.end()); }

	// The rows the map of that name starts with.
	template <typename Map>
	void map(const std::string& name, const Map& its)
	{
		maps[name] = { &its, &its.rows, its.rows, [&its](Thing& thing, int column, int row) { putOn(its, thing, column, row); }, {}, {}, {} };
		if constexpr (requires { its.corner; its.tile; }) { maps[name].top = [&its](std::size_t row) { return its.corner.y + its.tile.y * static_cast<float>(row); }; }
	}

	// What a letter puts on a map that starts empty: one more of that kind.
	void lays(const std::string& name, char letter, const std::string& kind) { maps[name].kinds[letter] = kind; }

	// The same of a map each scene has rows of its own for: other rows are for all
	// of them. `comesAndGoes` is the letters of what is there in any number.
	template <typename Maps>
	void mapOfScenes(const std::string& name, const Maps& its, const std::string& comesAndGoes)
	{
		listed.insert(comesAndGoes.begin(), comesAndGoes.end());
		map(name, its.front());
		for (std::size_t scene = 1; scene < its.size(); ++scene) { maps[name].others.push_back({ &its[scene].rows, its[scene].rows }); }
	}

	// How many of the cells of a map have that letter as the game starts.
	template <typename Map>
	std::size_t startsWith(const Map& its, char letter)
	{
		listed.insert(letter);
		std::size_t many = 0;
		for (const std::string_view row : its.rows) { many += static_cast<std::size_t>(std::count(row.begin(), row.end(), letter)); }
		return many;
	}

	// What those of a list are called: `first` of them are in the file, the others
	// made from these. Where they are of several kinds, each looks so as it comes.
	struct Kind
	{
		std::string name;
		std::size_t first = 0;
		int look = -1; // any
		std::size_t made = 0; // from which of the first the next is made
	};

	// Those that come and go. `says` tells of one what is told of a thing; a kind
	// has several looks one after the other when they have so many `sides`.
	template <typename One>
	void list(std::vector<Kind> kinds, std::list<One>& there, std::type_identity_t<std::list<One>*> coming, std::type_identity_t<void (*)(Answers&, const std::string&, One&)> says, std::type_identity_t<std::function<One*(int)>> makes, int sides = 1)
	{
		Several all;
		all.kinds = std::move(kinds);
		all.lookOf = [sides](void* one) { return lookNumber(*static_cast<One*>(one), sides); };
		all.now = [this, &there, coming]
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
			for (const auto& shapes : inShapes)
			{
				if (auto* const through = std::any_cast<std::function<void(const std::function<void(std::list<One>&)>&)>>(&shapes)) { (*through)(add); }
			}
			return now;
		};
		if constexpr (!requires(One one) { one.gone; }) { all.takes = [&there](void* gone) { there.remove_if([gone](const One& one) { return &one == gone; }); }; }
		all.thingOf = [](void* one) -> const Thing*
		{
			if constexpr (std::is_convertible_v<One*, const Thing*>) { return static_cast<One*>(one); }
			else { return nullptr; }
		};
		all.makes = [makes = std::move(makes)](int kind) -> void* { return makes(kind); };
		all.says = [this, says](const std::string& called, void* one) { says(*this, called, *static_cast<One*>(one)); };
		lists.push_back(std::move(all));
	}

	// The parts of what goes over a map as one are of the list of their kind too.
	template <typename Shape>
	void shapes(std::list<Shape>& all)
	{
		using Parts = decltype(Shape::parts);
		shapesOn.push_back([&all](const std::function<void(void*, const void*)>& tell)
		{
			for (Shape& shape : all) { if (!shape.gone) { for (auto& part : shape.parts) { tell(&part, shape.map); } } }
		});
		inShapes.push_back(std::function<void(const std::function<void(Parts&)>&)>([&all](const std::function<void(Parts&)>& add) { for (Shape& shape : all) { if (!shape.gone) { add(shape.parts); } } }));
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
			std::cout << (words[0] == "rows" ? startWith(words) : answer(words)) << '\n' << std::flush;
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
		std::function<void()> make; // it so
	};
	struct Part
	{
		Thing* thing = nullptr; // none: it is never seen
		void* itself = nullptr;
		std::map<std::string, std::function<void()>> does;
		std::map<std::string, Number> numbers;
		std::vector<Called> looks;
		std::function<void()> leaves;
		std::function<void(const std::string&)> word; // gives it that one to type
	};
	struct Rows
	{
		const void* map;
		const std::vector<std::string_view>* now;
		std::vector<std::string_view> asWritten;
		std::function<void(Thing&, int, int)> putIn;
		std::function<float(std::size_t)> top; // of a row
		std::vector<std::pair<const std::vector<std::string_view>*, std::vector<std::string_view>>> others; // the later scenes' rows, now and as written
		std::map<char, std::string> kinds; // by their letters, where the program lays none itself
	};
	struct Several
	{
		std::vector<Kind> kinds;
		std::function<std::vector<void*>()> now;
		std::function<int(void*)> lookOf;
		std::function<const Thing*(void*)> thingOf; // none: it is nothing seen
		std::function<void(void*)> takes; // out of the game; none: what has gone says so itself
		std::function<void*(int)> makes; // one more, of that kind, counted from 1
		std::function<void(const std::string&, void*)> says;
		std::map<void*, std::string> called;
		std::set<std::string> dead; // taken out of play by a test: their numbers are not free
	};

	struct Holds
	{
		std::string name;
		std::function<bool(const void*)> has;
		std::function<void*()> top; // nullptr for none
		std::function<void(void*)> take;
		std::function<void(void*, const std::string&)> lay;
	};

	// What its cards make, with those of the board they count as theirs too.
	template <typename Pile>
	void hand(const std::string& name, Pile& own)
	{
		if constexpr (requires { own.with; }) { if (!own.with) { return; } } // the stock is no hand
		if constexpr (requires { own.odds(); }) { live(name, "odds", [&own] { return own.odds(); }); }
		live(name, "pattern", [&own] { return static_cast<float>(own.best().pattern); });
		live(name, "strength", [&own]
		{
			const auto best = own.best();
			int all = best.pattern;
			for (std::size_t i = 0; i < 5; ++i) { all = all * 15 + (i < best.worths.size() ? best.worths[i] : 0); }
			return static_cast<float>(all);
		});
	}

	// What holds others: cards, dice, the shapes to come.
	template <typename Pile>
	void pile(const std::string& name, Pile& own)
	{
		using Item = std::remove_const_t<std::remove_pointer_t<typename decltype(own.has)::value_type>>;
		live(name, "held", [&own] { return static_cast<float>(own.held()); });
		live(name, "cards", [&own] { return static_cast<float>(own.held()); });
		if constexpr (requires { own.hidden(); }) { live(name, "hidden", [&own] { return static_cast<float>(own.hidden()); }); }
		else if constexpr (requires(Item item) { isUp(item); })
		{
			live(name, "hidden", [&own] { return static_cast<float>(std::count_if(own.has.begin(), own.has.end(), [](const Item* item) { return !isUp(*item); })); });
		}
		else if constexpr (requires(Item item) { item.look == Item::Look::Back; })
		{
			live(name, "hidden", [&own] { return static_cast<float>(std::count_if(own.has.begin(), own.has.end(), [](const Item* item) { return item->look == Item::Look::Back; })); });
		}
		if constexpr (requires { own.calling(); }) { live(name, "calling", [&own] { return own.calling() ? 1.0f : 0.0f; }); }
		if constexpr (requires { own.called; }) { live(name, "called", [&own] { return static_cast<float>(own.called); }); }
		if constexpr (requires { own.winner(); own.has.front()->suit; })
		{
			live(name, "winner", [&own] { return static_cast<float>(own.winner()); });
			live(name, "lead", [&own] { return own.has.empty() ? 0.0f : static_cast<float>(own.has.front()->suit); });
		}
		if constexpr (requires { own.best().worths; }) { hand(name, own); }
		if constexpr (requires { own.worth(); }) { live(name, "worth", [&own] { return static_cast<float>(own.worth()); }); }
		if constexpr (requires { own.points(); }) { live(name, "points", [&own] { return static_cast<float>(own.points()); }); }
		if constexpr (requires(Item item) { item.selected; }) { live(name, "selected", [&own] { return static_cast<float>(std::count_if(own.has.begin(), own.has.end(), [](const Item* item) { return item->selected; })); }); }
		if constexpr (requires { own.tricks(); }) { live(name, "tricks", [&own] { return static_cast<float>(own.tricks()); }); }
		if constexpr (requires { own.deadwood; }) { live(name, "deadwood", [&own] { return static_cast<float>(own.deadwood); }); }
		piles.push_back({ name,
			[&own](const void* item) { return std::any_of(own.has.begin(), own.has.end(), [item](const Item* each) { return each == item; }); },
			[&own]() -> void* { return own.has.empty() ? nullptr : const_cast<void*>(static_cast<const void*>(own.has.back())); },
			[this, &own](void* item)
			{
				std::erase(own.has, static_cast<Item*>(item));
				if constexpr (requires { game->layOut(own); }) { game->layOut(own); }
			},
			[this, &own](void* item, const std::string& look)
			{
				const std::vector<Item*> one{ static_cast<Item*>(item) };
				if constexpr (requires { game->lay(one, own); }) { game->lay(one, own); }
				else { own.has.push_back(one.front()); }
				if (!look.empty()) { makeSo(partOf(nameOf(item))->looks, look); }
			} });
	}

	// A hand that has taken some up.
	template <typename Item>
	void hand(const std::string& name, std::vector<Item*>& held)
	{
		piles.push_back({ name,
			[&held](const void* item) { return std::any_of(held.begin(), held.end(), [item](const Item* each) { return each == item; }); },
			[&held]() -> void* { return held.empty() ? nullptr : held.back(); },
			[&held](void* item) { std::erase(held, static_cast<Item*>(item)); },
			{} });
	}

	// A number of the one on top of what it holds.
	template <typename Pile, typename Worth>
	void top(const std::string& name, const std::string& variable, const Pile& own, Worth worth)
	{
		live(name, "top." + variable, [&own, worth] { return own.has.empty() ? 0.0f : static_cast<float>(worth(*own.has.back())); });
	}

	// What it does when it is told to, where the program has it apart.
	template <typename Does>
	void action(const std::string& name, const std::string& called, Does does)
	{
		if constexpr (std::is_invocable_v<Does, Game&>) { parts[name].does[called] = [this, does] { does(*game); }; }
	}

	// "" for what has none.
	std::string nameOf(const void* itself) const
	{
		const auto found = std::find_if(parts.begin(), parts.end(), [&](const auto& each) { return each.second.itself == itself; });
		return found == parts.end() ? std::string{} : found->first;
	}

	std::string lay(const std::string& item, const std::string& into, const std::string& look)
	{
		Part* const laid = partOf(item);
		const auto pile = std::find_if(piles.begin(), piles.end(), [&](const Holds& each) { return each.name == into; });
		if (!laid || pile == piles.end() || !pile->lay) { return "?"; }
		for (const Holds& each : piles) { if (each.has(laid->itself)) { each.take(laid->itself); } }
		pile->lay(laid->itself, look);
		return "yes";
	}

	// One at a time from the top, or all that lie there.
	std::string send(const std::string& from, const std::string& into, const std::string& count, const std::string& look)
	{
		const auto pile = std::find_if(piles.begin(), piles.end(), [&](const Holds& each) { return each.name == from; });
		if (pile == piles.end()) { return "?"; }
		for (int left = count == "all" ? 1000 : static_cast<int>(std::stof(count)); left > 0 && pile->top(); --left)
		{
			if (lay(nameOf(pile->top()), into, look) != "yes") { return "?"; }
		}
		return "yes";
	}

	void seen(const std::string& name, auto& own)
	{
		if constexpr (requires { own.word; })
		{
			parts[name].word = [&own](const std::string& word)
			{
				own.word = word;
				if constexpr (!requires { own.begun; }) { return; }
				own.text = word;
				if constexpr (requires { own.font; }) { own.size = measured(word, own.textSize, own.font); }
				else { own.size = measured(word, own.textSize); }
			};
		}
		if constexpr (requires { own.word; own.begun; }) { live(name, "untyped", [&own] { return static_cast<float>(own.word.size()); }); }
		if constexpr (requires { own.blink; }) { parts[name].numbers["blink"] = { [&own] { return own.blink; }, [&own](float value) { own.blink = value; } }; }
		parts[name].thing = &own;
		parts[name].leaves = [this, &own]
		{
			own.visible = false;
			if (shrinks)
			{
				const sf::Vector2f nothing{ -4000, -4000 };
				sizes.try_emplace(&own, own.size);
				resize(own, nothing);
			}
			if constexpr (requires { own.gone; }) { own.gone = true; }
		};
		parts[name].numbers["x"] = { [&own] { return leftOf(own); }, [&own](float value) { own.position.x = value; } };
		parts[name].numbers["y"] = { [&own] { return topOf(own); }, [&own](float value) { own.position.y = value; } };
		parts[name].numbers["width"] = { [&own] { return std::abs(own.size.x); }, [&own](float value) { own.size.x = value; } };
		parts[name].numbers["height"] = { [&own] { return std::abs(own.size.y); }, [&own](float value) { own.size.y = value; } };
		number(name, "velocity.x", own.velocity.x);
		number(name, "velocity.y", own.velocity.y);
		live(name, "speed", [&own] { return std::hypot(own.velocity.x, own.velocity.y); });
		if constexpr (requires { own.heading; })
		{
			// whole turns aside, from 0
			parts[name].numbers["heading"] = { [&own] { return own.heading - 360 * std::floor(own.heading / 360); }, [&own](float value) { own.heading = value; } };
		}
		if constexpr (requires { own.altitude; }) { number(name, "altitude", own.altitude); }
		if constexpr (requires { own.body; })
		{
			if (own.body)
			{
				live(name, "struck", [&own] { return own.body->struck; });
				live(name, "resting", [&own] { return own.body->resting; });
			}
		}
		if constexpr (requires { own.tie; })
		{
			if (own.tie)
			{
				live(name, "tied", [&own] { return own.tie->tied; });
				live(name, "pull", [&own] { return own.tie->pull; });
			}
		}
		if constexpr (requires { own.rise; }) { number(name, "rise", own.rise); }
		if constexpr (requires { own.light; }) { number(name, "light", own.light); }
		if constexpr (requires { own.opacity; }) { number(name, "opacity", own.opacity); }
		if constexpr (requires { own.fillsFrom; }) { number(name, "filled", own.filled); }
		if constexpr (requires { own.reach; }) { number(name, "reach", own.reach); }
		if constexpr (requires { own.angle; }) { number(name, "angle", own.angle); }
		if constexpr (requires { own.cell.column; own.cell.row; })
		{
			live(name, "column", [&own] { return static_cast<float>(own.cell.column); });
			live(name, "row", [&own] { return static_cast<float>(own.cell.row); });
			if constexpr (requires { game->boardNow(); })
			{
				live(name, "moves", [this, &own] { return isOnBoard(own) ? movesOf(game->boardNow(), own.cell) : 0.0f; });
				if constexpr (requires { game->boardNow().isFree(own.cell); }) { live(name, "covered", [this, &own] { return !isOnBoard(own) || game->boardNow().isFree(own.cell) ? 0.0f : 1.0f; }); }
				if constexpr (requires { game->boardNow().arrived(1); }) { live(name, "arrived", [this, &own] { return isOnBoard(own) ? hasArrived(own.cell) : 0.0f; }); }
			}
		}
	}

	// Whether it lies on the board: a text lies on no map, and another map can have more cells.
	bool isOnBoard(const auto& own) const
	{
		if constexpr (requires { game->boardNow().has(own.cell); }) { return game->boardNow().has(own.cell); }
		else { return own.cell.column > 0 && own.cell.row > 0; }
	}

	// Whether the piece in a cell is where its side is going, by a board with no other.
	float hasArrived(auto cell) const
	{
		const auto now = game->boardNow();
		std::remove_const_t<decltype(now)> alone;
		alone.at(cell) = now.at(cell);
		return static_cast<float>(alone.arrived(1) + alone.arrived(2));
	}

	// How many moves a piece has from its cell, and how many cells its side may put one in.
	template <typename Board, typename Cell>
	static float movesOf(const Board& now, Cell cell)
	{
		std::size_t many = 0;
		if constexpr (requires { now.allowed(cell); }) { many = now.allowed(cell).size(); }
		else if constexpr (requires { now.hops(cell); }) { many = now.hops(cell).size(); }
		if constexpr (requires { now.puts(now.at(cell)); }) { many += now.puts(now.at(cell)).size(); }
		return static_cast<float>(many);
	}

	template <typename Heard>
	static auto soundOf(const Heard& one)
	{
		if constexpr (requires { one.sound; }) { return one.sound; }
		else { return one; }
	}

	// What a page shows of its words, in the order they are read.
	template <typename Reading>
	static std::string readOf(const Reading& reading)
	{
		auto left = static_cast<std::size_t>(reading.shown);
		std::string words;
		for (const auto& part : reading.words)
		{
			if (part.page != reading.at || left == 0) { continue; }
			words += (words.empty() || part.goesOn ? "" : " ") + part.text.substr(0, left);
			left -= std::min(left, part.text.size());
		}
		return words;
	}

	template <typename One>
	static std::string textOf(const One& one)
	{
		if constexpr (requires { one.reading; })
		{
			if (one.reading) { return readOf(*one.reading); }
		}
		if constexpr (requires { one.text; one.textSize; }) { return one.textSize == 0 ? "?" : one.text; }
		else { return "?"; }
	}

	static std::string yes(bool so) { return so ? "yes" : "no"; }

	std::string answer(const std::vector<std::string>& words)
	{
		const std::string& asked = words[0];
		const std::string& name = words[1];
		const std::string& second = words[2];
		const std::string& third = words[3];
		if (asked == "begin") { begin(static_cast<unsigned>(std::stoul(name))); return "yes"; }
		if (asked == "restart") { restart(); return "yes"; }
		if (asked == "press" || asked == "release") { return press(name, asked == "press"); }
		if (asked == "stick") { return stick(name.starts_with("pad2") ? 2 : 1, name.ends_with(".2"), { std::stof(second), std::stof(third) }); }
		if (asked == "point") { return point({ std::stof(name), std::stof(second) }); }
		if (asked == "frame") { frame(std::stof(name)); return "yes"; }
		if (asked == "quiet") { if constexpr (requires { game->heard; }) { game->heard.clear(); } return "yes"; }
		if (asked == "state") { return calledSo(states); }
		if (asked == "scene") { return scenes.contains(name) ? calledSo(scenes[name]) : "?"; }
		if (asked == "enter")
		{
			const auto its = scenes.find(name.substr(0, name.find('.')));
			return its == scenes.end() ? "?" : makeSo(its->second, name);
		}
		if (asked == "sounds") { return allSo(sounds); }
		if (asked == "particles")
		{
			const auto its = particles.find(name);
			return its == particles.end() ? "?" : std::to_string(its->second());
		}
		if (asked == "names") { return joined(parts); }
		if (asked == "maps") { return onMaps(); }
		if (asked == "places") { return places(); }
		if (asked == "drawn")
		{
			std::map<const void*, std::string> called;
			for (const auto& [one, part] : parts) { if (part.thing) { called.emplace(part.thing, one); } }
			for (const Several& all : lists) { called.insert(all.called.begin(), all.called.end()); }
			std::string all;
			for (const Thing* thing : drawn())
			{
				if (const auto its = called.find(thing); its != called.end() && isShown(*thing)) { all += (all.empty() ? "" : "\t") + its->second; }
			}
			return all;
		}
		if (asked == "push")
		{
			if constexpr (requires { game->pushes(name); }) { if (!game->pushes(name)) { return "?"; } listAgain(); return "yes"; }
			else { return "?"; }
		}
		if (asked == "pass")
		{
			if constexpr (requires { game->passTurn(); }) { game->passTurn(); return "yes"; }
			else { return "?"; }
		}
		if (asked == "spawn") { return spawn(words); }
		if (asked == "reveal") { return reveal(words); }
		if (asked == "lay") { return lay(name, second, third); }
		if (asked == "send") { return send(name, second, third, words.size() > 4 ? words[4] : ""); }
		if (asked == "holder")
		{
			const Part* const item = partOf(name);
			const auto pile = std::find_if(piles.begin(), piles.end(), [&](const Holds& each) { return item && each.has(item->itself); });
			return pile == piles.end() ? "" : pile->name;
		}
		if (asked == "copies") { return copies(); }
		Part* const part = partOf(name);
		if (asked == "shown") { return part ? yes(part->thing && isShown(*part->thing)) : isOfList(name) ? "no" : "?"; }
		if (!part) { return "?"; }
		if (asked == "number" || asked == "set")
		{
			// of the one on top of what holds it: top.rank
			if (second.compare(0, 4, "top.") == 0 && !part->numbers.contains(second))
			{
				const auto pile = std::find_if(piles.begin(), piles.end(), [&](const Holds& each) { return each.name == name; });
				const std::string top = pile == piles.end() || !pile->top() ? std::string{} : nameOf(pile->top());
				return top.empty() ? "?" : answer({ asked, top, second.substr(4), third });
			}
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
			for (Several& all : lists)
			{
				const auto one = std::find_if(all.called.begin(), all.called.end(), [&](const auto& each) { return each.second == name; });
				if (one == all.called.end()) { continue; }
				all.dead.insert(name);
				if (all.takes) { all.takes(one->first); }
			}
			listAgain();
			return "yes";
		}
		if (asked == "cell") { return part->numbers.contains("column") ? numberOf(*part, "column") + " " + numberOf(*part, "row") : "?"; }
		if (asked == "colors") { return part->thing ? colorsOf(*part->thing) : "?"; }
		if (asked == "mirrored") { return part->thing ? mirrored(*part->thing) : "?"; }
		if (asked == "trigger")
		{
			const auto does = part->does.find(second);
			if (does == part->does.end()) { return "?"; }
			does->second();
			listAgain();
			return "yes";
		}
		if (asked == "word")
		{
			if (!part->word) { return "?"; }
			part->word(second);
			return "yes";
		}
		if (asked == "become") { return makeSo(part->looks, second); }
		if (asked == "look") { return part->looks.empty() ? "" : calledSo(part->looks); }
		if (asked == "reads") { return part->thing ? textOf(*part->thing) : "?"; }
		return "?";
	}

	static std::string numberOf(const Part& part, const std::string& variable)
	{
		return written(part.numbers.at(variable).get());
	}

	static std::string written(float number)
	{
		std::ostringstream text;
		text.precision(9);
		text << number;
		return text.str();
	}

	// A line's size is how far it goes, either way.
	static float leftOf(const Thing& thing) { return thing.position.x + std::min(thing.size.x, 0.0f); }
	static float topOf(const Thing& thing) { return thing.position.y + std::min(thing.size.y, 0.0f); }

	std::string placeOf(const std::string& name, const Thing& thing, const std::set<const Thing*>& shown) const
	{
		std::string place = name;
		for (const float number : { leftOf(thing), topOf(thing), std::abs(thing.size.x), std::abs(thing.size.y) }) { place += " " + written(number); }
		return place + (shown.contains(&thing) ? " yes" : " no");
	}

	// Where everything is, how large, and whether it is shown.
	std::string places()
	{
		std::set<const Thing*> shown;
		for (const Thing* thing : drawn()) { if (thing->visible && !isHidden(*thing)) { shown.insert(thing); } }
		std::string all;
		const auto add = [&](const std::string& name, const Thing* thing) { if (thing) { all += (all.empty() ? "" : "\t") + placeOf(name, *thing, shown); } };
		for (const auto& [name, part] : parts) { add(name, part.thing); }
		for (const Several& these : lists) { for (const auto& [one, called] : these.called) { if (!parts.contains(called)) { add(called, these.thingOf(one)); } } }
		return all;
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
		takeOutSurplus();
	}

	// Every color it is drawn in, each its red, green and blue.
	template <typename One>
	static std::string colorsOf(const One& one)
	{
		std::string all;
		const auto add = [&](sf::Color color) { all += (all.empty() ? "" : "\t") + std::to_string(color.r) + " " + std::to_string(color.g) + " " + std::to_string(color.b); };
		if constexpr (requires { one.reading; })
		{
			if (one.reading)
			{
				for (const auto& part : one.reading->words) { add(part.color); }
			}
		}
		if constexpr (requires { one.wears; })
		{
			if (one.wears && one.picture)
			{
				for (const auto& [letter, color] : *one.wears)
				{
					if (std::any_of(one.picture->rows.begin(), one.picture->rows.end(), [letter = letter](const auto& row) { return row.find(letter) != row.npos; })) { add(color); }
				}
				return all;
			}
		}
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
		if constexpr (requires { one.color; }) { add(one.color); }
		else { return "?"; }
		return all;
	}

	// Which of its looks it has, counted from 0; -1 for what has only one. Asked
	// of the thing itself: in a lambda given a void*, MSVC finds no look.
	template <typename One>
	static int lookNumber([[maybe_unused]] const One& one, [[maybe_unused]] int sides)
	{
		if constexpr (requires { static_cast<int>(one.look); }) { return static_cast<int>(one.look) / sides; }
		else { return -1; }
	}

	template <typename One>
	static std::string mirrored(const One& one)
	{
		if constexpr (requires { one.mirrored; }) { return yes(one.mirrored); }
		else if constexpr (requires { one.mirror == one.toward; }) { return yes(one.mirror == one.toward); }
		else if constexpr (requires { one.flipped; }) { return yes(one.flipped); }
		else { return "no"; }
	}

	// The part of that name; one that comes and goes is told of when it is asked for.
	Part* partOf(const std::string& name)
	{
		if (const auto found = parts.find(name); found != parts.end()) { return &found->second; }
		for (const Several& all : lists)
		{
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
		return std::any_of(lists.begin(), lists.end(), [&](const Several& all)
		{
			return std::any_of(all.kinds.begin(), all.kinds.end(), [&](const Kind& kind) { return name == kind.name || name.compare(0, kind.name.size() + 1, kind.name + ".") == 0; });
		});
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
			std::size_t first = 0;
			for (const Kind& kind : all.kinds) { first += kind.first; }
			for (void* one : now)
			{
				if (const auto before = all.called.find(one); before != all.called.end())
				{
					called.insert(*before);
					taken.insert(before->second);
				}
			}
			const bool anew = called.empty() && (first > 0 || all.dead.empty()) && now.size() >= first; // a new game
			if (anew) { all.dead.clear(); }
			taken.insert(all.dead.begin(), all.dead.end());
			std::map<std::string, std::size_t> place;
			if (anew) { for (Kind& kind : all.kinds) { kind.made = 0; } }
			for (void* one : now)
			{
				if (called.contains(one)) { continue; }
				const int look = all.lookOf(one);
				const auto its = std::find_if(all.kinds.begin(), all.kinds.end(), [&](const Kind& kind) { return kind.look < 0 || kind.look == look; });
				Kind& kind = its == all.kinds.end() ? all.kinds.front() : *its;
				std::string from = kind.name;
				if (kind.first > 0 && (!anew || place[from]++ >= kind.first)) { from += "." + std::to_string(kind.made++ % kind.first + 1); }
				std::size_t number = 1;
				while (taken.contains(from + "." + std::to_string(number))) { ++number; }
				taken.insert(called[one] = from + "." + std::to_string(number));
			}
			all.called = std::move(called);
		}
		addresses::giveBack();
	}

	static std::string joined(const std::map<std::string, Part>& all)
	{
		std::string names;
		for (const auto& [name, part] : all) { names += (names.empty() ? "" : "\t") + name; }
		return names;
	}

	// The parts of shapes, and the map each is on.
	std::string onMaps() const
	{
		std::string all;
		for (const auto& through : shapesOn)
		{
			through([&](void* part, const void* map)
			{
				for (const Several& each : lists)
				{
					const auto called = each.called.find(part);
					const auto on = std::find_if(maps.begin(), maps.end(), [&](const auto& one) { return one.second.map == map; });
					if (called != each.called.end() && on != maps.end()) { all += (all.empty() ? "" : "\t") + called->second + " " + on->first; }
				}
			});
		}
		return all;
	}

	std::string copies() const
	{
		std::string all;
		for (const Several& each : lists)
		{
			for (const Kind& kind : each.kinds)
			{
				all += (all.empty() ? "" : "\t") + kind.name;
				for (const auto& [one, called] : each.called) { if (called.compare(0, kind.name.size() + 1, kind.name + ".") == 0) { all += " " + called.substr(kind.name.size() + 1); } }
			}
		}
		return all;
	}

	std::string makeSo(const std::vector<Called>& all, const std::string& name)
	{
		const auto found = std::find_if(all.begin(), all.end(), [&](const Called& each) { return each.name == name; });
		if (found == all.end() || !found->make) { return "?"; }
		found->make();
		listAgain();
		return "yes";
	}

	// What was done from outside a frame is there at once.
	void listAgain()
	{
		if constexpr (requires { game->listThings(); }) { game->listThings(); }
		nameLists();
	}

	std::string spawn(const std::vector<std::string>& words)
	{
		std::map<std::string, std::string> said;
		for (std::size_t i = 2; i + 1 < words.size(); i += 2) { said[words[i]] = words[i + 1]; }
		for (Several& all : lists)
		{
			const auto kind = std::find_if(all.kinds.begin(), all.kinds.end(), [&](const Kind& each) { return each.name == words[1]; });
			if (kind == all.kinds.end()) { continue; }
			const int count = said.contains("count") ? std::stoi(said["count"]) : 1;
			for (int i = 0; i < count; ++i)
			{
				void* const made = all.makes(static_cast<int>(kind - all.kinds.begin()) + 1);
				if (!made) { return yes(i > 0); }
				listAgain();
				const std::string name = all.called[made];
				if (kind->look >= 0 && all.lookOf(made) != kind->look) { makeSo(partOf(name)->looks, partOf(name)->looks.at(static_cast<std::size_t>(kind->look)).name); }
				if (!put(*partOf(name), said)) { return "?"; }
			}
			return "yes";
		}
		return "?";
	}

	// Where a spawn says it goes, and how fast.
	bool put(Part& made, const std::map<std::string, std::string>& said)
	{
		const auto number = [&](const std::string& word) { return std::stof(said.at(word)); };
		for (const auto& [word, value] : said)
		{
			if (word == "x" || word == "y" || word == "velocity.x" || word == "velocity.y") { made.numbers.at(word).set(number(word)); }
			else if (word == "middle.x") { made.thing->position.x = number(word) - made.thing->size.x / 2; }
			else if (word == "middle.y") { made.thing->position.y = number(word) - made.thing->size.y / 2; }
			else if (word == "column" || word == "row" || word == "into")
			{
				const auto map = maps.find(said.contains("into") ? said.at("into") : "");
				if (map == maps.end()) { return false; }
				map->second.putIn(*made.thing, said.contains("column") ? std::stoi(said.at("column")) : 1, said.contains("row") ? std::stoi(said.at("row")) : 1);
			}
			else if (!word.empty() && word != "count") { return false; }
		}
		return true;
	}

	// So many of those out of play are in it again.
	std::string reveal(const std::vector<std::string>& words)
	{
		int left = static_cast<int>(std::stof(words[1]));
		for (const auto& [name, does] : revealing)
		{
			if (words[2] == name || words[2].compare(0, name.size() + 1, name + ".") == 0) { does(left); listAgain(); return "yes"; }
		}
		for (std::size_t i = 2; i < words.size() && left > 0; ++i)
		{
			Part* const part = partOf(words[i]);
			if (!part || !part->thing || part->thing->visible) { continue; }
			part->thing->visible = true;
			if (const auto was = sizes.find(part->thing); was != sizes.end()) { resize(*part->thing, was->second); sizes.erase(was); }
			if constexpr (requires { part->thing->touchable; }) { part->thing->touchable = true; }
			--left;
		}
		listAgain();
		return "yes";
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
			if constexpr (requires { game->isForTalk(true, pressed); }) { if (button == "mouse.left" && game->isForTalk(true, pressed)) { nameLists(); return "yes"; } }
			if constexpr (requires { game->clickChoice(pointer); }) { if (pressed && button == "mouse.left" && game->clickChoice(pointer)) { nameLists(); return "yes"; } }
			if constexpr (requires { game->click(click->second, pressed); }) { game->click(click->second, pressed); }
			else if constexpr (!requires { game->clickChoice(pointer); }) { return "?"; }
		}
		else if (button.compare(0, 3, "pad") == 0 && button.find('.') == 4)
		{
			static const std::vector<std::string> buttons{ "a", "b", "x", "y", "lb", "rb", "back", "start", "up", "down", "left", "right", "up2", "down2", "left2", "right2" };
			const auto its = std::find(buttons.begin(), buttons.end(), button.substr(5));
			if (its == buttons.end()) { return "?"; }
			pad(button[3] - '0', static_cast<int>(its - buttons.begin()), pressed);
		}
		else
		{
			const auto key = keysByName().find(button);
			if (key == keysByName().end()) { return "?"; }
			game->key(key->second, pressed);
			typed(button, pressed);
		}
		nameLists();
		takeOutSurplus();
		return "yes";
	}

	// A letter comes after the key that types it, if the game listens for any.
	void typed([[maybe_unused]] const std::string& button, [[maybe_unused]] bool pressed)
	{
		if constexpr (requires { game->type('A'); })
		{
			if (button == "lshift" || button == "rshift") { isShifted = pressed; }
			if (!pressed || (button.size() > 1 && button != "space" && button.compare(0, 3, "num") != 0)) { return; }
			const char letter = button == "space" ? ' ' : button.back(); // the 7 of num7
			game->type(isShifted ? static_cast<char>(std::toupper(static_cast<unsigned char>(letter))) : letter);
		}
	}

	// A game that takes no pad does nothing with one.
	void pad([[maybe_unused]] int number, [[maybe_unused]] int button, [[maybe_unused]] bool pressed)
	{
		if constexpr (requires { &Game::pad; })
		{
			const auto press = [&]<typename Its, typename Pad>(void (Its::*does)(int, Pad, bool)) { (game.get()->*does)(number, static_cast<Pad>(button), pressed); };
			press(&Game::pad);
		}
	}

	// Past halfway it is that way's button too, as in the program's own window.
	std::string stick(int number, bool second, sf::Vector2f to)
	{
		const auto ways = [](sf::Vector2f at) { return std::array{ at.y < -0.5f, at.y > 0.5f, at.x < -0.5f, at.x > 0.5f }; };
		const int up = second ? 12 : 8; // then down, left and right
		sf::Vector2f& at = sticks.at(static_cast<std::size_t>(number - 1 + (second ? 2 : 0)));
		const auto before = ways(at);
		const auto now = ways(to);
		at = to;
		for (std::size_t way = 0; way < now.size(); ++way) { if (now[way] != before[way]) { pad(number, up + static_cast<int>(way), now[way]); } }
		if constexpr (requires { game->padStick(number, to); }) { if (!second) { game->padStick(number, { (to.x + 1) / 2 * size.x, (to.y + 1) / 2 * size.y }); } }
		nameLists();
		takeOutSurplus();
		return "yes";
	}

	std::string point(sf::Vector2f at)
	{
		pointer = at;
		if constexpr (requires { game->pointAt(at); }) { game->pointAt(at); }
		if constexpr (requires { game->mouse(at); }) { game->mouse(at); nameLists(); return "yes"; }
		else if constexpr (requires { game->pointAt(at); }) { return "yes"; }
		else { return "?"; }
	}

	// Other rows for a map, for the next game begun only.
	std::string startWith(const std::vector<std::string>& words)
	{
		const auto found = maps.find(words[1]);
		if (found == maps.end()) { return "?"; }
		if (!game) { begin(1); }
		std::vector<std::string_view> now;
		for (std::size_t i = 2; i < words.size(); ++i) { if (!words[i].empty()) { now.push_back(rowsGiven.emplace_back(words[i])); } }
		if (now.size() != found->second.asWritten.size()) { return "?"; }
		if (const std::string left = leftOut(found->second.asWritten, now); !left.empty())
		{
			// The program has a place for each of these, so they start below the
			// map, and are taken out of the game there.
			if (!found->second.top) { return "?"; }
			surplusBelow = found->second.top(now.size());
			for (std::size_t i = 0; i < left.size(); i += now.front().size()) { now.push_back(rowsGiven.emplace_back((left + std::string(now.front().size(), '\n')).substr(i, now.front().size()))); }
		}
		setRows(found->second, now);
		rowsAreOthers = true;
		return "yes";
	}

	template <typename Map, typename One>
	static void putOn(const Map& map, One& thing, int column, int row)
	{
		if constexpr (requires { putInCell(thing, map, { column, row }); }) { putInCell(thing, map, { column, row }); }
	}

	static void put(const std::vector<std::string_view>* now, const std::vector<std::string_view>& rows) { const_cast<std::vector<std::string_view>&>(*now) = rows; }

	static void setRows(const Rows& map, const std::vector<std::string_view>& rows)
	{
		put(map.now, rows);
		for (const auto& [now, asWritten] : map.others) { put(now, rows); }
	}

	static void setRowsAsWritten(const Rows& map)
	{
		put(map.now, map.asWritten);
		for (const auto& [now, asWritten] : map.others) { put(now, asWritten); }
	}

	// The letters there are fewer of now, but for those of what comes and goes.
	std::string leftOut(const std::vector<std::string_view>& before, const std::vector<std::string_view>& now) const
	{
		std::map<char, int> fewer;
		for (const std::string_view row : before) { for (const char letter : row) { ++fewer[letter]; } }
		for (const std::string_view row : now) { for (const char letter : row) { --fewer[letter]; } }
		std::string all;
		for (const auto& [letter, many] : fewer) { if (many > 0 && !listed.contains(letter) && lettered.contains(letter)) { all.append(static_cast<std::size_t>(many), letter); } }
		return all;
	}

	// The rows a test gave a map whose letters the program does not know.
	void layRows()
	{
		for (const auto& [name, map] : maps)
		{
			if (map.kinds.empty()) { continue; }
			const std::vector<std::string_view> rows = *map.now;
			for (std::size_t row = 0; row < rows.size(); ++row)
			{
				for (std::size_t column = 0; column < rows[row].size(); ++column)
				{
					const auto kind = map.kinds.find(rows[row][column]);
					if (kind != map.kinds.end()) { spawn({ "spawn", kind->second, "into", name, "column", std::to_string(column + 1), "row", std::to_string(row + 1) }); }
				}
			}
		}
	}

	void takeOutSurplus()
	{
		if (!surplusBelow) { return; }
		for (auto& [name, part] : parts)
		{
			if (part.thing && part.leaves && part.thing->position.y >= *surplusBelow && isShown(*part.thing)) { part.leaves(); }
		}
	}

	void begin(unsigned seed)
	{
		if (!rowsAreOthers) { for (const auto& [name, map] : maps) { setRowsAsWritten(map); } rowsGiven.clear(); surplusBelow.reset(); }
		rowsAreOthers = false;
		if constexpr (std::is_constructible_v<Game, unsigned>) { game = std::make_unique<Game>(seed); }
		else { game = std::make_unique<Game>(); }
		sticks = {};
		states.clear();
		sounds.clear();
		particles.clear();
		scenes.clear();
		parts.clear();
		lists.clear();
		piles.clear();
		revealing.clear();
		sizes.clear();
		inShapes.clear();
		shapesOn.clear();
		passing.clear();
		names(*this, *game);
		nameLists();
		layRows();
		takeOutSurplus();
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
	sf::Vector2f pointer{ -1, -1 }; // where the mouse is
	std::vector<Called> states;
	std::vector<Called> sounds;
	std::map<std::string, std::function<std::size_t()>> particles;
	std::map<std::string, std::vector<Called>> scenes; // by the state they are in
	std::map<std::string, Part> parts;
	std::vector<Holds> piles;
	bool shrinks = false;
	bool isShifted = false;
	std::map<const Thing*, sf::Vector2f> sizes; // that those taken out had
	std::map<std::string, std::function<void(int)>> revealing;
	std::vector<Several> lists;
	std::vector<std::any> inShapes; // each goes through the lists of parts
	std::vector<std::function<void(const std::function<void(void*, const void*)>&)>> shapesOn; // and tells which map each part is on
	std::vector<std::string> passing; // of parts, those that come and go: until the next frame
	std::set<std::string> moved; // by a test, since the last frame
	std::map<std::string, Rows> maps;
	std::list<std::string> rowsGiven;
	bool rowsAreOthers = false;
	std::array<sf::Vector2f, 4> sticks{}; // how far each pad's left one is pushed, -1 to 1, then each pad's right one
	sf::Vector2f size; // of the window
	std::set<char> lettered; // letters of the maps
	std::set<char> listed; // those of what comes and goes
	std::optional<float> surplusBelow; // the map a test gave
};
