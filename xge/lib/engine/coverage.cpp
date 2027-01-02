// coverage.cpp
// XML Game Engine
// author: beefviper
// date: Dec 27, 2026

#include "engine/coverage.h"

#include "engine/keys.h"

#include <algorithm>
#include <sstream>
#include <variant>

namespace xge
{
	namespace
	{
		std::string joined(const std::vector<std::string>& names)
		{
			constexpr std::size_t most = 12;
			std::string text;
			for (std::size_t i = 0; i < std::min(most, names.size()); ++i) { text += (i > 0 ? ", " : "") + names[i]; }
			if (names.size() > most) { text += " and " + std::to_string(names.size() - most) + " more"; }
			return text;
		}

		template <typename Kind> bool has(const std::vector<Command>& commands)
		{
			return std::any_of(commands.begin(), commands.end(), [](const Command& command) { return std::holds_alternative<Kind>(shapeOf(command)); });
		}

		// Whether a look is there to be a picture of one that moves.
		bool isFrame(const Object::Look& look, const std::vector<Object::Look>& all)
		{
			return std::any_of(all.begin(), all.end(), [&](const Object::Look& moving)
			{
				const std::vector<PictureId>& pictures = moving.frames.shows().bitmaps;
				return &moving != &look && std::find(pictures.begin(), pictures.end(), look.bitmap) != pictures.end();
			});
		}

		std::string times(std::size_t count) { return count == 1 ? "once" : std::to_string(count) + " times"; }
	}

	void Coverage::follow(Game& of)
	{
		letGo();
		game = &of;
		game->tellTo(*this);
		// The state it starts in began before anyone could hear.
		if (game->hasState())
		{
			const Name state = game->getCurrentState().name;
			began.insert(state);
			began.insert(game->currentScene(state));
		}
	}

	void Coverage::letGo()
	{
		if (!game) { return; }
		lookAtObjects();
		lookedAt.clear();
		game->stopTelling(*this);
		game = nullptr;
	}

	void Coverage::add(const Coverage& other)
	{
		began.insert(other.began.begin(), other.began.end());
		objects.insert(other.objects.begin(), other.objects.end());
		looks.insert(other.looks.begin(), other.looks.end());
		actions.insert(other.actions.begin(), other.actions.end());
		timers.insert(other.timers.begin(), other.timers.end());
		keys.insert(other.keys.begin(), other.keys.end());
		sounds.insert(other.sounds.begin(), other.sounds.end());
		const auto addTallies = [](std::map<int, Tally>& to, const std::map<int, Tally>& from)
		{
			for (const auto& [line, tally] : from)
			{
				to[line].yes += tally.yes;
				to[line].no += tally.no;
			}
		};
		addTallies(rules, other.rules);
		addTallies(conditions, other.conditions);
	}

	void Coverage::lookAtObjects()
	{
		const std::vector<Object>& all = game->getCurrentObjects();
		lookedAt.resize(all.size());
		for (std::size_t i = 0; i < all.size(); ++i)
		{
			const Object& object = all[i];
			const std::pair<Name, Name> now{ object.name, object.lookName() };
			if (now == lookedAt[i] || !game->isShown(object)) { continue; }
			lookedAt[i] = now;
			objects.insert(object.line);
			looks.emplace(object.line, now.second);
		}
	}

	void Coverage::stepBegan(float)
	{
		lookAtObjects();
		// The scene a state opens in is its own, not entered.
		if (game->hasState()) { began.insert(game->currentScene(game->getCurrentState().name)); }
	}

	void Coverage::hear(const Event& event)
	{
		const auto count = [&](std::map<int, Tally>& in, bool yes) { ++(yes ? in[event.line].yes : in[event.line].no); };
		switch (event.topic)
		{
		case Topic::State: began.insert(event.who); break;
		case Topic::Key: if (event.did == Did::Pressed && game->hasState()) { keys.emplace(game->getCurrentState().name, event.who); } break;
		case Topic::Touch:
		case Topic::Noise: count(rules, event.did == Did::Ran); break;
		case Topic::Condition: count(conditions, event.did == Did::Held); break;
		case Topic::Timer: timers.insert(event.line); break;
		case Topic::Action: actions.emplace(event.line, event.other); break;
		case Topic::Object: if (event.did == Did::Became) { looks.emplace(event.line, event.other); } break;
		case Topic::Sound: sounds.insert(event.who); break;
		case Topic::Verb: case Topic::Number: case Topic::Speed: case Topic::Warning: break;
		}
	}

	std::vector<std::string> Coverage::notPressed(const State& state) const
	{
		// By what they do: one of several keys for the same is enough.
		std::map<std::string, std::vector<std::string>> doing;
		std::set<std::string> done;
		for (const auto* const map : state.keyMaps())
		{
			for (const auto& [key, commands] : *map)
			{
				// Not this game's: the window's, the demo's, a new game's.
				if (has<CmdFullscreen>(commands) || has<CmdDemo>(commands) || has<CmdReset>(commands)) { continue; }
				std::ostringstream what;
				for (const Command& command : commands) { what << command << ';'; }
				const std::string name = keyCodeToString(key);
				doing[what.str()].push_back(name);
				if (keys.contains({ state.name, Name::of(name) })) { done.insert(what.str()); }
			}
		}
		std::vector<std::string> names;
		for (const auto& [what, those] : doing)
		{
			if (!done.contains(what)) { names.push_back(those.front()); }
		}
		return names;
	}

	// Whether a state that began could have shown it: its own, or one that
	// names it in a <show>. One that no state names counts too: it can never
	// be in play, and is worth saying.
	bool Coverage::couldBeShown(const Object& object, const std::vector<State>& states) const
	{
		const auto hasBegun = [&](Name name) { return name.empty() || began.contains(name); };
		if (!object.ownerState.empty()) { return hasBegun(object.ownerState) && hasBegun(object.ownerScene); }
		bool shown = false;
		for (const State& state : states)
		{
			if (std::none_of(state.show.begin(), state.show.end(), [&](Name name) { return object.named(name); })) { continue; }
			if (hasBegun(state.name)) { return true; }
			shown = true;
		}
		return !shown;
	}

	std::vector<NeverSeen> Coverage::neverSeen(const Game& loaded) const
	{
		std::vector<NeverSeen> never;
		// Each line once: many objects are made from one.
		std::set<std::pair<std::string, int>> said;
		const auto say = [&](const char* kind, int line, const std::string& how)
		{
			if (line == 0 || said.emplace(kind, line).second) { never.push_back({ kind, line, how }); }
		};
		const auto hasBegun = [&](Name name) { return name.empty() || began.contains(name); };

		const auto sayConditions = [&](const std::vector<Condition>& written)
		{
			for (const Condition& condition : written)
			{
				if (condition.line == 0) { continue; }
				const auto found = conditions.find(condition.line);
				if (found == conditions.end() || found->second.yes == 0) { say("condition", condition.line, "never held"); }
			}
		};
		const auto sayTimers = [&](const std::vector<Timer>& written)
		{
			for (const Timer& timer : written)
			{
				if (timer.line != 0 && !has<CmdDemo>(timer.commands) && !timers.contains(timer.line)) { say("timer", timer.line, "never went off"); }
			}
		};

		// An answer is known by its line, as an action of no name.
		const std::function<void(const std::vector<Command>&)> sayAnswers = [&](const std::vector<Command>& written)
		{
			for (const Command& command : written)
			{
				const auto* when = std::get_if<CmdWhen>(&command);
				if (!when || !when->body) { continue; }
				const int line = when->body->written->line;
				if (when->body->talk == TalkPart::Answer && !actions.contains({ line, Name::of("<answer>") })) { say("answer", line, "never given"); }
				sayAnswers(when->body->commands);
				sayAnswers(when->body->otherwise);
			}
		};

		const auto sayTold = [&](const std::vector<Told>& written)
		{
			for (const Told& told : written)
			{
				if (!actions.contains({ told.line, Name::of(told.tag) })) { say("told", told.line, told.tag + " never ran"); }
			}
		};

		for (const State& state : loaded.getStates())
		{
			if (!hasBegun(state.name))
			{
				say("state", state.line, state.name + " never began");
				continue;
			}
			const std::vector<std::string> unpressed = notPressed(state);
			if (!unpressed.empty()) { say("key", state.line, "never pressed in " + state.name + ": " + joined(unpressed)); }
			sayConditions(state.conditions);
			sayTimers(state.timers);
			sayTold(state.told);
			for (const TalksHeld::Talk& talk : state.talks.all)
			{
				if (!actions.contains({ talk.line, Name::of(tagOfTalk(talk.name.str())) })) { say("talk", talk.line, tagOfTalk(talk.name.str()) + " never began"); continue; }
				sayAnswers(talk.body->commands);
			}
			for (const Scene& scene : state.scenes)
			{
				if (!hasBegun(scene.name))
				{
					say("scene", scene.line, scene.name + " never began");
					continue;
				}
				sayConditions(scene.conditions);
				sayTimers(scene.timers);
				sayTold(scene.told);
			}
		}

		std::set<int> looked;
		for (const Object& object : loaded.getCurrentObjects())
		{
			if (object.line == 0 || looked.contains(object.line) || !couldBeShown(object, loaded.getStates())) { continue; }
			looked.insert(object.line);
			if (!objects.contains(object.line))
			{
				// One with no picture only holds numbers.
				if (object.drawn.picture->kind == ShapeKind::Unknown) { continue; }
				say("object", object.line, (object.groupName.empty() ? object.name : object.groupName) + " was never in play");
				continue;
			}
			std::vector<std::string> notShown;
			for (const Object::Look& look : object.looks.all())
			{
				if (!looks.contains({ object.line, look.name }) && !isFrame(look, object.looks.all())) { notShown.push_back(look.name); }
			}
			if (!notShown.empty()) { say("look", object.line, "never shown: " + joined(notShown)); }
			if (!object.kind) { continue; }
			std::vector<std::string> notRun;
			for (const auto& [name, commands] : object.kind->action)
			{
				if (!actions.contains({ object.line, name })) { notRun.push_back(Object::spokenAction(name)); }
			}
			if (!notRun.empty()) { say("action", object.line, "never ran: " + joined(notRun)); }
			sayTimers(object.kind->timers);

			const auto sayRule = [&](int line)
			{
				const auto found = rules.find(line);
				if (line == 0 || (found != rules.end() && found->second.yes > 0)) { return; }
				say("rule", line, found == rules.end() ? "never met" : "met " + times(found->second.no) + ", but its tests never held");
			};
			for (const auto& edge : object.kind->collisionData.edges)
			{
				for (const EdgeGuard& guard : edge.guards) { sayRule(guard.line); }
			}
			for (const CollisionRule& rule : object.kind->collisionData.others) { sayRule(rule.line); }
		}

		// Those in actions and rules: said only when they were asked, as
		// what they are in is said otherwise.
		for (const auto& [line, tally] : conditions)
		{
			if (tally.yes == 0) { say("condition", line, "asked " + times(tally.no) + ", but never held"); }
		}
		for (const SoundDesc& sound : loaded.getSounds())
		{
			if (!sounds.contains(Name::of(sound.name))) { say("sound", 0, sound.name + " was never heard"); }
		}
		return never;
	}
}
