// goals.cpp
// XML Game Engine
// author: beefviper
// date: Dec 18, 2026

#include "game/goals.h"

#include <algorithm>
#include <cstdlib>
#include <functional>
#include <map>
#include <set>
#include <variant>

namespace xge
{
	namespace
	{
		using Commands = std::vector<WrittenCommand>;

		// Every command a list holds, those in a condition inside it too.
		void eachCommand(const Commands& list, const std::function<void(const WrittenCommand&)>& visit);

		void eachCommand(const WrittenCondition& condition, const std::function<void(const WrittenCommand&)>& visit)
		{
			eachCommand(condition.commands, visit);
			eachCommand(condition.first, visit);
			eachCommand(condition.unheld, visit);
			for (const WrittenCondition& inner : condition.inner) { eachCommand(inner, visit); }
		}

		void eachCommand(const Commands& list, const std::function<void(const WrittenCommand&)>& visit)
		{
			for (const WrittenCommand& command : list)
			{
				visit(command);
				if (command.test) { eachCommand(*command.test, visit); }
			}
		}

		// Every list of commands an object or a state holds.
		void eachList(const WrittenObject& object, const std::function<void(const Commands&)>& visit)
		{
			for (const auto& edge : object.writtenCollisionData.edges) { visit(edge.commands); }
			for (const WrittenCollisionRule& rule : object.writtenCollisionData.others) { visit(rule.commands); }
			for (const WrittenTimer& timer : object.timers) { visit(timer.commands); }
			for (const auto& [name, list] : object.action) { visit(list); }
			for (const WrittenCheck& check : object.cell.checks) { visit(check.commands); }
			visit(object.animation.thenCommands);
			for (const auto& frame : object.animation.frameCommands) { visit(frame); }
			for (const WrittenSprite& look : object.looks)
			{
				visit(look.thenCommands);
				for (const auto& frame : look.frameCommands) { visit(frame); }
			}
		}

		void eachList(const std::vector<WrittenCondition>& conditions, const std::function<void(const Commands&)>& visit)
		{
			for (const WrittenCondition& condition : conditions)
			{
				eachCommand(condition, [&](const WrittenCommand& command) { visit({ command }); });
			}
		}

		bool isPlainNumber(const std::string& text)
		{
			char* end = nullptr;
			std::strtod(text.c_str(), &end);
			return !text.empty() && end == text.c_str() + text.size();
		}

		bool leaves(const WrittenCommand& command)
		{
			return command.verb == "push" || command.verb == "pop" || command.verb == "reset";
		}

		bool leavesAny(const WrittenCondition& condition)
		{
			bool found = false;
			eachCommand(condition, [&](const WrittenCommand& command) { found = found || leaves(command); });
			return found;
		}

		// What a condition tests that runs low: its own test and its <all>'s
		// and <any>'s.
		void lowTests(const WrittenCondition& condition, std::set<std::string>& into)
		{
			using Test = WrittenCondition::Test;
			const bool low = condition.test == Test::AtMost || condition.test == Test::Below || condition.test == Test::Equal;
			if (low && condition.total.empty() && !condition.filterObject.empty() && !condition.variableName.empty())
			{
				into.insert(condition.filterObject + "." + condition.variableName);
			}
			for (const WrittenCondition& part : condition.parts) { lowTests(part, into); }
		}

		// A state's conditions that leave it, each tested with those that
		// hold it.
		void leavingTests(const std::vector<WrittenCondition>& conditions, std::vector<const WrittenCondition*>& holders, std::set<std::string>& into)
		{
			for (const WrittenCondition& condition : conditions)
			{
				holders.push_back(&condition);
				const bool direct = std::any_of(condition.commands.begin(), condition.commands.end(), leaves)
					|| std::any_of(condition.first.begin(), condition.first.end(), leaves);
				if (direct || (condition.inner.empty() && leavesAny(condition)))
				{
					for (const WrittenCondition* each : holders) { lowTests(*each, into); }
				}
				leavingTests(condition.inner, holders, into);
				holders.pop_back();
			}
		}
	}

	Goals goalsOf(const std::vector<WrittenState>& states, const std::vector<WrittenObject>& objects)
	{
		std::set<std::string> added;
		std::set<std::string> taken;
		std::set<std::string> set;
		// The object whose lists are read: who="self" names its own.
		std::string self;
		const auto whose = [&](const std::string& variable)
		{
			const std::string pronoun = "@self.";
			return !self.empty() && variable.rfind(pronoun, 0) == 0 ? self + "." + variable.substr(pronoun.size()) : variable;
		};
		const auto note = [&](const Commands& list)
		{
			eachCommand(list, [&](const WrittenCommand& command)
			{
				if (command.verb == "inc") { added.insert(whose(command.variable)); }
				if (command.verb == "dec") { taken.insert(whose(command.variable)); }
				// Set to a number (a charge let go, put back to 0), or copied into.
				const auto* value = std::get_if<WrittenSet>(&command.own);
				if (command.verb == "set" && value && value->value.kind == WrittenValue::Kind::Expression && isPlainNumber(value->value.text)) { set.insert(whose(command.variable)); }
				if (command.verb == "copy") { set.insert(whose(command.into)); }
			});
		};
		std::set<std::string> taxing;   // taken other than by a timer that repeats (a clock is no lives)
		const auto noteTaken = [&](const Commands& list)
		{
			eachCommand(list, [&](const WrittenCommand& command)
			{
				if (command.verb == "dec") { taxing.insert(whose(command.variable)); }
			});
		};
		// Which seats' keys move each object (none: everyone's).
		std::map<std::string, std::set<int>> movedBy;
		std::set<std::string> low;
		std::vector<const WrittenCondition*> holders;
		std::set<std::string> shown;
		const auto texts = [&](const WrittenObject& object)
		{
			const auto pieces = [&](const WrittenSprite& sprite)
			{
				for (const WrittenTextPiece& piece : sprite.text)
				{
					if (piece.kind == WrittenTextPiece::Kind::Number) { shown.insert(piece.value.text); }
				}
			};
			pieces(object.sprite);
			for (const WrittenSprite& look : object.looks) { pieces(look); }
		};
		const auto lists = [&](const WrittenObject& object)
		{
			self = object.name;
			eachList(object, note);
			const auto untimed = [&](const Commands& list)
			{
				const bool timed = std::any_of(object.timers.begin(), object.timers.end(), [&](const WrittenTimer& timer) { return timer.repeat && &timer.commands == &list; });
				if (!timed) { noteTaken(list); }
			};
			eachList(object, untimed);
			self.clear();
			texts(object);
		};
		for (const WrittenObject& object : objects) { lists(object); }
		std::map<std::string, std::set<std::string>> takenIn;   // by each state's own timers and conditions
		for (const WrittenState& state : states)
		{
			std::set<std::string>& here = takenIn[state.name];
			const auto takenHere = [&](const Commands& list)
			{
				eachCommand(list, [&](const WrittenCommand& command)
				{
					if (command.verb == "dec") { here.insert(command.variable); }
				});
			};
			for (const WrittenTimer& timer : state.timers) { takenHere(timer.commands); }
			eachList(state.conditions, takenHere);
			for (const auto* map : state.keyMaps())
			{
				for (const auto& [key, list] : *map)
				{
					note(list);
					noteTaken(list);
					const auto seats = state.seats.find(key);
					eachCommand(list, [&](const WrittenCommand& command)
					{
						if (command.verb != "trigger" || command.object.empty()) { return; }
						std::set<int>& by = movedBy[command.object];
						if (seats == state.seats.end()) { by.insert(0); }
						else { by.insert(seats->second.begin(), seats->second.end()); }
					});
				}
			}
			for (const WrittenTimer& timer : state.timers)
			{
				note(timer.commands);
				if (!timer.repeat) { noteTaken(timer.commands); }
			}
			eachList(state.conditions, note);
			eachList(state.conditions, noteTaken);
			leavingTests(state.conditions, holders, low);
			for (const WrittenScene& scene : state.scenes)
			{
				for (const WrittenTimer& timer : scene.timers)
				{
					note(timer.commands);
					if (!timer.repeat) { noteTaken(timer.commands); }
				}
				eachList(scene.conditions, note);
				eachList(scene.conditions, noteTaken);
				leavingTests(scene.conditions, holders, low);
				for (const WrittenObject& object : scene.objects) { lists(object); }
			}
			for (const WrittenObject& object : state.objects) { lists(object); }
		}

		Goals goals;
		for (const std::string& name : low)
		{
			if (taxing.count(name)) { goals.lives.push_back(name); }
		}
		for (const auto& [state, here] : takenIn)
		{
			const bool takesLives = std::any_of(goals.lives.begin(), goals.lives.end(), [&](const std::string& name) { return here.count(name) != 0; });
			if (takesLives) { goals.losing.push_back(state); }
		}
		for (const std::string& name : added)
		{
			if (taken.count(name) || set.count(name) || !shown.count(name)) { continue; }
			const auto mover = movedBy.find(name.substr(0, name.rfind('.')));
			const bool others = mover != movedBy.end() && !mover->second.count(0) && !mover->second.count(1);
			(others ? goals.against : goals.score).push_back(name);
		}
		return goals;
	}
}
