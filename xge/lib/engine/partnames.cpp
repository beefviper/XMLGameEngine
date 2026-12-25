// partnames.cpp
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026

#include "engine/partnames.h"

#include "game/game.h"

#include <algorithm>
#include <sstream>
#include <utility>

namespace xge
{
	namespace
	{
		std::string joined(const std::vector<std::string>& words)
		{
			std::string all;
			for (const std::string& word : words) { all += (all.empty() ? "" : ".") + word; }
			return all;
		}

		bool isDigit(char letter) { return letter >= '0' && letter <= '9'; }
		bool isNumber(const std::string& word) { return !word.empty() && std::all_of(word.begin(), word.end(), isDigit); }

		// playing.wave1.field.rocks.3 itself, then playing.wave1.rocks.3,
		// playing.field.rocks.3, playing.rocks.3 and playing.rocks3.
		std::vector<std::string> shorter(const std::string& name)
		{
			std::vector<std::string> words;
			std::istringstream all(name);
			for (std::string word; std::getline(all, word, '.');) { words.push_back(word); }
			const auto numbers = static_cast<std::size_t>(std::find_if_not(words.rbegin(), words.rend(), isNumber) - words.rbegin());
			const std::size_t own = words.size() - numbers;
			std::vector<std::string> names{ name };
			const auto add = [&](std::vector<std::string> begin)
			{
				begin.insert(begin.end(), words.begin() + static_cast<std::ptrdiff_t>(own), words.end());
				names.push_back(joined(begin));
			};
			// playing.fox.1, one of its group alone; landed.landed-message, of a
			// name that two states have.
			if (numbers == 0) { names.push_back(name + ".1"); }
			if (words.size() > 1) { names.push_back(words.front() + "." + words.front() + "-" + name.substr(words.front().size() + 1)); }
			if (own < 2) { return names; }
			for (std::size_t between = 1; own > 3 && between + 1 < own; ++between) { add({ words.front(), words[between], words[own - 1] }); }
			add({ words.front(), words[own - 1] });
			if (numbers > 0) { names.push_back(joined({ words.front(), words[own - 1] }) + joined({ words.begin() + static_cast<std::ptrdiff_t>(own), words.end() })); }
			return names;
		}
	}

	PartNames::PartNames(const Game& game, std::set<std::string> partsOfIt, std::set<std::string> listsOfIt) :
		plan(game), parts(std::move(partsOfIt)), lists(std::move(listsOfIt))
	{
		for (const Object& object : plan.getCurrentObjects())
		{
			const std::string& name = object.name.str();
			const std::string& part = of(object);
			++times[part];
			const std::string list = listOf(part);
			const std::string number = part.substr(list.size());
			if (list.empty() || name.size() < number.size() || name.compare(name.size() - number.size(), number.size(), number) != 0) { continue; }
			std::vector<OfGame>& all = named[list];
			const std::string inGame = name.substr(0, name.size() - number.size());
			if (std::none_of(all.begin(), all.end(), [&](const OfGame& each) { return each.name == inGame; })) { all.push_back({ inGame, object.ownerScene.str() }); }
		}
	}

	bool PartNames::isShared(const Object& object)
	{
		const std::string& part = of(object);
		if (const auto its = named.find(listOf(part)); its != named.end()) { return its->second.size() > 1; }
		const auto its = times.find(part);
		return its != times.end() && its->second > 1;
	}

	const std::string& PartNames::of(const Object& object)
	{
		const auto [its, isNew] = known.try_emplace(object.name.str());
		if (isNew) { its->second = found(object); }
		return its->second;
	}

	std::string PartNames::of(const std::string& name)
	{
		for (const Object& object : plan.getCurrentObjects()) { if (object.name.str() == name) { return of(object); } }
		if (const std::string its = firstKnown(name); !its.empty()) { return its; }
		const std::vector<Object>& all = plan.getCurrentObjects();
		const auto one = std::find_if(all.begin(), all.end(), [&](const Object& object) { return object.named(Name::of(name)); });
		const std::string list = one == all.end() ? std::string{} : listOf(of(*one));
		return list.empty() ? name : list;
	}

	// The first of the ways it may be called that the program knows, "" for none.
	std::string PartNames::firstKnown(const std::string& name) const
	{
		// One of every state, which the program has in the only one that has it.
		if (name.find('.') == std::string::npos && !isKnown(name))
		{
			for (const std::set<std::string>* const all : { &parts, &lists })
			{
				const auto its = std::find_if(all->begin(), all->end(), [&](const std::string& each) { return each.size() > name.size() && each.compare(each.size() - name.size() - 1, std::string::npos, "." + name) == 0; });
				if (its != all->end()) { return *its; }
			}
		}
		const std::vector<std::string> names = shorter(name);
		const auto its = std::find_if(names.begin(), names.end(), [&](const std::string& each) { return isKnown(each); });
		return its == names.end() ? std::string{} : *its;
	}

	std::string PartNames::found(const Object& object) const
	{
		if (const std::string name = firstKnown(object.name.str()); !name.empty()) { return name; }
		std::vector<std::string> groups{ object.groupName.str() };
		for (const Name group : object.outerGroups) { groups.push_back(group.str()); }
		for (const std::string& group : groups)
		{
			if (group.empty()) { continue; }
			// A list called after the group around: tiles.3 for fresh.3.
			if (const std::string list = firstKnown(group); !list.empty() && lists.contains(list))
			{
				const std::string& name = object.name.str();
				std::size_t own = name.size();
				while (own > 0 && (isDigit(name[own - 1]) || name[own - 1] == '.')) { --own; }
				return list + (own < name.size() && name[own] != '.' ? "." : "") + name.substr(own);
			}
			int place = 1;
			for (const Object& other : plan.getCurrentObjects())
			{
				if (&other == &object || other.name == object.name) { break; }
				if (other.inGroup(Name::of(group)) && other.copyOf.empty()) { ++place; }
			}
			if (const std::string name = firstKnown(group + "." + std::to_string(place)); !name.empty()) { return name; }
		}
		return object.name.str();
	}

	std::string PartNames::listOf(const std::string& part) const
	{
		std::string name = part;
		while (!lists.contains(name))
		{
			const std::size_t dot = name.rfind('.');
			if (dot == std::string::npos) { return {}; }
			name.erase(dot);
		}
		return name;
	}

	std::string PartNames::inGame(const std::string& list, const std::string& scene) const
	{
		const auto found = named.find(list);
		if (found == named.end()) { return list; }
		const auto here = std::find_if(found->second.begin(), found->second.end(), [&](const OfGame& each) { return each.scene.empty() || each.scene == scene; });
		return here == found->second.end() ? found->second.front().name : here->name;
	}
}
