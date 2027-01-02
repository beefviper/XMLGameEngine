// check.cpp
// XML Game Engine
// author: beefviper
// date: Oct 29, 2026

#include "load/check.h"
#include "game/words.h"

#include "picture/color.h"
#include "engine/keys.h"
#include "load/reading.h"
#include "load/spelling.h"
#include "verbs/verb.h"

#include <algorithm>
#include <cctype>
#include <initializer_list>
#include <set>
#include <stdexcept>

namespace xge
{
	// The object a command names: its exact name (aliens.3.2), the name
	// from the file (aliens), or the name of its <group> - the same lookup
	// Game::find does while the game runs.
	const Object* findObject(const std::vector<Object>& objects, const std::string& name)
	{
		const auto exact = std::find_if(objects.begin(), objects.end(), [&](const Object& object) { return object.name == name; });
		if (exact != objects.end())
		{
			return &*exact;
		}

		const auto made = std::find_if(objects.begin(), objects.end(), [&](const Object& object)
			{
				return object.named(name);
			});
		if (made != objects.end()) { return &*made; }

		// A copy that will be made while the game runs (shot.2): named by
		// an object that does not exist, with a number after it.
		const auto dot = name.rfind('.');
		if (dot == std::string::npos || dot + 1 == name.size()
			|| !std::all_of(name.begin() + static_cast<std::ptrdiff_t>(dot) + 1, name.end(), [](char c) { return std::isdigit(static_cast<unsigned char>(c)) != 0; }))
		{
			return nullptr;
		}
		const Object* of = findObject(objects, name.substr(0, dot));
		return of && !of->exists ? of : nullptr;
	}

	// Every name an object can be called by (its own and its group's),
	// for a message about one the game does not have.
	std::vector<std::string> objectNames(const std::vector<Object>& objects)
	{
		std::set<std::string> names;
		for (const Object& object : objects)
		{
			// Each also as written in its state or scene (log, for
			// playing.log), the way a misspelt name was most likely meant.
			const auto add = [&](const std::string& name)
			{
				names.insert(name);
				for (const std::string* owner : { &object.ownerScene.str(), &object.ownerState.str() })
				{
					if (!owner->empty() && name.size() > owner->size() + 1 && name.compare(0, owner->size() + 1, *owner + ".") == 0)
					{
						names.insert(name.substr(owner->size() + 1));
						break;
					}
				}
			};
			add(object.name);
			if (!object.groupName.empty()) { add(object.groupName); }
			for (const std::string& group : object.outerGroups) { add(group); }
		}
		return { names.begin(), names.end() };
	}

	namespace
	{
		std::vector<std::string> stateNames(const std::vector<State>& states)
		{
			std::vector<std::string> names;
			for (const State& state : states) { names.push_back(state.name); }
			return names;
		}

	}

	// A color is one of the engine's color names; anything else would draw nothing.
	void checkColor(const std::string& name, const std::string& where)
	{
		if (!isColorName(name))
		{
			throw std::runtime_error(where + ": there is no color named '" + name + "'" + didYouMean(name, colorNames()) + ". The colors are: " + listOf(colorNames()));
		}
	}

	namespace
	{
		// The tag a command was written as, for a message about it.
		std::string tagOf(const Command& command)
		{
			if (std::holds_alternative<CmdWhen>(command)) { return "<condition>"; }
			if (const auto* fall = std::get_if<CmdFall>(&shapeOf(command)); fall && !fall->objClass.empty()) { return "<fall class=\"" + fall->objClass + "\" />"; }
			const Form* form = formOf(command);
			return form ? form->tag : std::string();
		}

		// What a place is called in a message. A command the schema lets
		// through where the engine does nothing with it is kept out by the
		// places its verb's forms name (verbs/verb.h).
		const char* nameOf(Place place)
		{
			static const char* const names[] = {
				"a screen-edge <collision>", "a <collision> with another object", "an <input>", "a <condition>", "a state's <timer>",
				"an object's <timer>", "an <action>", "a path's <step>", "a <computer>'s <condition>", "a map's check", "a <hears>", "a <told> with no class=", "a <told>", "a <talk>",
			};
			return names[static_cast<std::size_t>(place)];
		}

		// Every command that does something in a place, as a message lists them.
		std::vector<std::string> tagsFor(Place place)
		{
			std::vector<std::string> tags;
			for (const Verb* verb : allVerbs())
			{
				for (const Form& form : verb->forms)
				{
					if (form.tag && (form.places & in(place)) && std::find(tags.begin(), tags.end(), form.tag) == tags.end()) { tags.push_back(form.tag); }
				}
			}
			// A condition among an action's commands.
			if (place == Place::Action || place == Place::Told || place == Place::ThingTold || place == Place::Talk) { tags.push_back("<condition>"); }
			return tags;
		}

		// An action that runs another (<trigger>) must not come round to
		// itself again, or one press would never end.
		void checkTriggerLoop(const std::vector<Object>& objects, const std::string& objectName, const std::string& actionName,
			std::vector<std::string>& path, const std::string& where)
		{
			const std::string step = objectName + " " + actionName;
			if (std::find(path.begin(), path.end(), step) != path.end())
			{
				std::string round;
				for (const std::string& each : path) { round += each + " -> "; }
				throw std::runtime_error(where + ": its <trigger>s run actions in a circle (" + round + step + "), so a press would never end");
			}
			const Object* object = findObject(objects, objectName);
			if (!object) { return; }
			const auto found = object->kind->action.find(actionName);
			if (found == object->kind->action.end()) { return; }

			path.push_back(step);
			for (const Command& command : found->second)
			{
				// One about things found may come round: each runs at most once
				// a press (CommandExecutor::triggerFound).
				if (const auto* when = std::get_if<CmdWhen>(&command); when && when->body)
				{
					std::vector<Command> both = when->body->commands;
					both.insert(both.end(), when->body->otherwise.begin(), when->body->otherwise.end());
					for (const Command& inner : both)
					{
						const auto* nested = std::get_if<CmdTriggerAction>(&shapeOf(inner));
						if (nested && !nested->aboutFound) { checkTriggerLoop(objects, nested->object, nested->action, path, where); }
					}
				}
				const auto* trigger = std::get_if<CmdTriggerAction>(&shapeOf(command));
				if (trigger && !trigger->aboutFound)
				{
					checkTriggerLoop(objects, trigger->object, trigger->action, path, where);
				}
			}
			path.pop_back();
		}

		// A command the schema lets through where the engine does nothing with
		// it (a <move> in an <input>, a <push> in a <collision>) stops the load,
		// saying what can go there.
		void checkPlace(const std::vector<Command>& commands, Place place, const std::string& where)
		{
			for (const Command& command : commands)
			{
				const std::string tag = tagOf(command);
				// A condition's commands go where it is.
				if (const auto* when = std::get_if<CmdWhen>(&command))
				{
					if (when->body)
					{
						if (when->body->talk != TalkPart::None && place != Place::Talk) { throw std::runtime_error(where + ": <answers> are part of a <talk>"); }
						checkPlace(when->body->commands, place, insideOf(*when->body->written, where));
						checkPlace(when->body->otherwise, place, where);
					}
					continue;
				}
				const Form* form = formOf(command);
				if (form && (form->places & in(place))) { continue; }

				std::string hint;
				if (place == Place::Input && (tag == "<move>" || tag == "<fire>" || tag == "<hop>" || tag == "<jump>" || tag == "<climb>"))
				{
					hint = " A key moves or fires an object through one of its <action>s: <trigger object=\"...\" action=\"...\" />.";
				}
				throw std::runtime_error(where + ": " + tag + " does nothing in " + nameOf(place) + ", so it would be ignored." + hint
					+ " What can go there: " + listOf(tagsFor(place)));
			}
		}

	}

	// `other` left in a list that is not a rule about another object.
	static std::string otherOutOfPlace(const std::string& name)
	{
		return name == "@other" ? "; other is the object a <collision> rule touched, so only a rule about another object (class=, object= or neither) names it" : std::string();
	}

	void checkObject(const Checking& checking, const std::string& name, const std::string& what, const char* kind)
	{
		if (!findObject(checking.objects, name) && name != words::remembered.str())
		{
			throw std::runtime_error(checking.where + ": " + what + " names '" + name + "', and there is no " + kind + " of that name" + didYouMean(name, objectNames(checking.objects)) + otherOutOfPlace(name));
		}
	}

	void checkState(const Checking& checking, const std::string& name, const std::string& what)
	{
		const bool known = std::any_of(checking.states.begin(), checking.states.end(), [&](const State& state) { return state.name == name; });
		if (!known)
		{
			throw std::runtime_error(checking.where + ": " + what + " names no state of the game" + didYouMean(name, stateNames(checking.states)));
		}
	}

	void checkSaidOn(const Checking& checking, Name target, const std::string& tag)
	{
		checkObject(checking, target, tag, "object or group");
		for (const Object& object : checking.objects)
		{
			if (!object.named(target)) { continue; }
			const std::shared_ptr<const PageLook>& page = object.drawn.picture->page;
			if (!checking.parts.readings.has(object.id) || !page) { throw std::runtime_error(checking.where + ": " + tag + ": '" + object.name + "' is no text with a <page>"); }
			if (!(page->height > 0.0f)) { throw std::runtime_error(checking.where + ": " + tag + ": the <page> of '" + object.name + "' has no <height>, so it would never be full"); }
			if (page->rate > 0.0f) { throw std::runtime_error(checking.where + ": " + tag + ": the <page> of '" + object.name + "' comes letter by letter (<rate>), and for now what is said comes at once"); }
		}
	}

	void checkDeed(const Deeds& deeds, const std::string& name, const std::string& what)
	{
		if (std::any_of(deeds.all.begin(), deeds.all.end(), [&](const Deeds::Deed& deed) { return deed.name == name; })) { return; }
		std::vector<std::string> names;
		for (const Deeds::Deed& deed : deeds.all) { names.push_back(deed.name); }
		throw std::runtime_error(what + ": the game has no <deed> of that name" + didYouMean(name, names) + (names.empty() ? std::string(" (it has no <deeds>)") : ". Its deeds are: " + listOf(names)));
	}

	void checkParticle(const std::vector<ParticleKind>& particles, const std::string& name, const std::string& what)
	{
		if (std::any_of(particles.begin(), particles.end(), [&](const ParticleKind& kind) { return kind.name == name; })) { return; }
		std::vector<std::string> names;
		for (const ParticleKind& kind : particles) { names.push_back(kind.name); }
		throw std::runtime_error(what + " names no <particle> of the game" + didYouMean(name, names));
	}

	void checkSound(const Checking& checking, const char* verb, const std::string& name)
	{
		const bool known = std::any_of(checking.sounds.begin(), checking.sounds.end(), [&](const SoundDesc& sound) { return sound.name == name; });
		if (!known)
		{
			std::vector<std::string> names;
			for (const SoundDesc& sound : checking.sounds) { names.push_back(sound.name); }
			throw std::runtime_error(checking.where + ": <" + verb + " sound=\"" + name + "\" /> names no sound of the game" + didYouMean(name, names));
		}
	}

	void checkScene(const Checking& checking, const char* verb, const WhichScene& which)
	{
		const std::string& scene = which.scene.str();
		const std::string& way = which.way.str();
		std::vector<std::string> names;
		std::vector<std::string> ways;
		for (const State& state : checking.states)
		{
			for (const Scene& each : state.scenes)
			{
				names.push_back(each.name);
				for (const auto& entry : each.ways)
				{
					if (std::find(ways.begin(), ways.end(), entry.first) == ways.end()) { ways.push_back(entry.first); }
				}
			}
		}
		if (which.place != ScenePlace::None)
		{
			// Whether there is one is known only when it runs.
			if (names.empty()) { throw std::runtime_error(checking.where + ": <" + verb + "> asks for a scene by its place, and no state has <scenes>"); }
		}
		else if (!way.empty())
		{
			// Which scene's way it is, is known only when it runs; one
			// that no scene has can never lead anywhere.
			if (std::find(ways.begin(), ways.end(), way) == ways.end())
			{
				throw std::runtime_error(checking.where + ": <" + verb + " way=\"" + way + "\" /> names no way of any scene" + didYouMean(way, ways)
					+ (ways.empty() ? std::string(" (no scene has <ways>)") : ". The ways are: " + listOf(ways)));
			}
		}
		else if (std::find(names.begin(), names.end(), scene) == names.end())
		{
			throw std::runtime_error(checking.where + ": <" + verb + " scene=\"" + scene + "\" /> names no scene of the game" + didYouMean(scene, names)
				+ (names.empty() ? std::string(" (no state has <scenes>)") : ". The scenes are: " + listOf(names)));
		}
	}

	void checkCellMap(const Checking& checking, const std::string& map, const std::string& tag)
	{
		const bool found = std::any_of(checking.objects.begin(), checking.objects.end(), [&](const Object& object) { return object.onCells && mapOf(checking.parts, object).name == map; });
		if (!found) { throw std::runtime_error(checking.where + ": " + tag + " names no map with <cells />"); }
	}

	void refuseFollowed(const Checking& checking, const VariableName& target, const std::string& tag)
	{
		const Object* owner = target.variable.empty() ? nullptr : findObject(checking.objects, target.owner);
		const Object::Follows* follows = owner ? checking.parts.follows.find(owner->id) : nullptr;
		if (follows && follows->has(target.variable))
		{
			throw std::runtime_error(checking.where + ": " + tag + ": '" + target.written() + "' is update=\"live\", worked out every frame from what it reads;"
				" no command can change it. Change what it reads, or leave out update=\"live\"");
		}
	}

	bool isGroup(const std::vector<Object>& objects, const std::string& name)
	{
		return std::none_of(objects.begin(), objects.end(), [&](const Object& object) { return object.name == name; })
			&& std::any_of(objects.begin(), objects.end(), [&](const Object& object) { return object.inGroup(name); });
	}

	bool holdsWord(const Checking& checking, Name name)
	{
		return std::any_of(checking.objects.begin(), checking.objects.end(), [&](const Object& object) { return object.name == name && checking.parts.words.has(object.id); });
	}

	void checkLetters(const Checking& checking, Name group, bool inRows, const std::string& tag)
	{
		checkObject(checking, group, tag, "group");
		for (const Object& object : checking.objects)
		{
			if (!object.named(group)) { continue; }
			const Object::Word* const word = checking.parts.words.find(object.id);
			if (!word) { throw std::runtime_error(checking.where + ": " + tag + ": '" + object.name + "' has no <words /> to hold a letter"); }
			if (inRows && word->row == 0) { throw std::runtime_error(checking.where + ": " + tag + " > <row>: '" + group + "' is not laid out in <columns> and <rows>"); }
		}
	}

	void checkMembersLook(const Checking& checking, Name group, Name sprite, const std::string& tag)
	{
		for (const Object& object : checking.objects)
		{
			if (!object.named(group)) { continue; }
			const auto looks = object.looks.all();
			if (std::none_of(looks.begin(), looks.end(), [&](const Object::Look& look) { return look.name == sprite; }))
			{
				throw std::runtime_error(checking.where + ": " + tag + ": '" + object.name + "' has no look '" + sprite + "'");
			}
		}
	}

	void refuseGroupOwner(const Checking& checking, const std::string& owner, const std::string& tag)
	{
		if (!isGroup(checking.objects, owner)) { return; }
		throw std::runtime_error(checking.where + ": " + tag + ": '" + owner + "' is a group, and a variable belongs to one object of it."
			" Name one member, or " + owner + ".current for the one on its turn; <set group=\"" + owner + "\"> sets every member's");
	}

	const Object* currentMember(const Checking& checking, const std::string& owner, const std::string& tag)
	{
		const std::string ending = "." + words::current.str();
		if (owner.size() <= ending.size() || owner.compare(owner.size() - ending.size(), ending.size(), ending) != 0) { return nullptr; }
		const std::string group = owner.substr(0, owner.size() - ending.size());
		const std::vector<Object>& objects = checking.objects;
		const auto member = std::find_if(objects.begin(), objects.end(), [&](const Object& object)
			{
				const Object::Turns* turns = checking.parts.turns.find(object.id);
				return object.inGroup(group) && turns && turns->takes;
			});
		if (member == objects.end())
		{
			throw std::runtime_error(checking.where + ": " + tag + ": '" + owner + "' is the member on its turn, and '" + group + "' is no group that takes <turns />");
		}
		return &*member;
	}

	void checkVariable(const Checking& checking, const VariableName& target, const std::string& tag)
	{
		const std::vector<Object>& objects = checking.objects;
		const std::string& where = checking.where;
		if (target.variable.empty())
		{
			throw std::runtime_error(where + ": " + tag + ": '" + target.owner + "' is no variable; name one as owner.variable (player.score)"
				+ ". A variable that changes belongs to an object; the game's own <variables> are fixed numbers");
		}
		const std::string& ownerName = target.owner;
		const Object* owner = currentMember(checking, ownerName, tag);
		if (!owner)
		{
			refuseGroupOwner(checking, ownerName, tag);
			owner = findObject(objects, ownerName);
		}
		if (!owner)
		{
			throw std::runtime_error(where + ": " + tag + ": there is no object named '" + ownerName + "'" + didYouMean(ownerName, objectNames(objects)) + otherOutOfPlace(ownerName)
				+ ". A variable that changes belongs to an object (paddle1.score is paddle1's <variable name=\"score\">); the game's own <variables> are fixed numbers");
		}
		const std::string& variableName = target.variable;
		if (!owner->variable.countText(variableName))
		{
			std::vector<std::string> names;
			for (const auto& entry : owner->variable) { names.push_back(entry.first); }
			throw std::runtime_error(where + ": " + tag + ": '" + ownerName + "' has no variable named '" + variableName + "'" + didYouMean(variableName, names)
				+ (names.empty() ? std::string("; it has no <variables>") : "; its variables are: " + listOf(names)));
		}
	}

	void wantPalette(const Checking& checking, const Object& object, const std::string& style)
	{
		const std::vector<WrittenStyle>& styles = checking.styles;
		if (std::none_of(styles.begin(), styles.end(), [&](const WrittenStyle& each) { return each.name == style; }))
		{
			std::vector<std::string> names;
			for (const WrittenStyle& each : styles) { names.push_back(each.name); }
			throw std::runtime_error(checking.where + ": <become style=\"" + style + "\" /> names no <style> of the game's <styles>" + didYouMean(style, names));
		}
		std::vector<std::string>& list = checking.wanted[object.name];
		if (std::find(list.begin(), list.end(), style) == list.end()) { list.push_back(style); }
	}

	namespace
	{
		// Every state, object and action a command names has to exist: each
		// verb checks its own (Verb::check). Found here, when the game loads,
		// rather than the first time the command runs: pressing a key bound
		// to <push state="pasued" /> would otherwise stop the game in the
		// middle of play.
		void checkCommand(const Command& command, const Checking& checking)
		{
			// A <trigger> about things found: some of what it looks for has
			// the action.
			const auto checkFoundAct = [](const WhenBody& body, const Checking& among)
			{
				const auto* trigger = std::get_if<CmdTriggerAction>(&shapeOf(body.commands.front()));
				if (!trigger) { return; }
				const WrittenCondition& sought = *body.written;
				const bool any = std::any_of(among.objects.begin(), among.objects.end(), [&](const Object& object)
					{
						return (sought.filterClass.empty() || object.objClass == sought.filterClass) && (sought.filterObject.empty() || object.named(sought.filterObject))
							&& object.kind->action.count(trigger->action) != 0;
					});
				if (any) { return; }
				throw std::runtime_error(among.where + ": <trigger action=\"" + trigger->action + "\""
					+ (sought.filterClass.empty() ? " object=\"" + sought.filterObject + "\">: nothing of that name" : " class=\"" + sought.filterClass + "\">: no object of that class") + " has an action of that name");
			};
			if (const auto* when = std::get_if<CmdWhen>(&command))
			{
				if (!when->body) { return; }
				const std::string inside = insideOf(*when->body->written, checking.where);
				if (when->body->ofCommand) { checkFoundAct(*when->body, checking); }
				for (const Command& inner : when->body->commands)
				{
					checkCommand(inner, { checking.states, checking.objects, checking.sounds, checking.paths, checking.styles, checking.wanted, inside, checking.parts, checking.randoms, checking.particles, checking.deeds });
				}
				for (const std::vector<Command>& made : std::exchange(when->body->loadChecks, {}))
				{
					for (const Command& inner : made) { checkCommand(inner, { checking.states, checking.objects, checking.sounds, checking.paths, checking.styles, checking.wanted, inside, checking.parts, checking.randoms, checking.particles, checking.deeds }); }
				}
				for (const Command& inner : when->body->otherwise) { checkCommand(inner, checking); }
				if (!when->body->test && !when->body->tries && when->body->talk == TalkPart::None)
				{
					throw std::runtime_error(checking.where + ": a command here cannot look for things by where they are; it can in an action, a timer, a key, a <condition> or a <collision>");
				}
				return;
			}
			const Verb* verb = verbOf(command);
			if (verb && verb->check) { verb->check(shapeOf(command), checking); }
		}
	}

	// Which objects can fly each path: those a <follow> anywhere sends
	// (itself, in an object's own commands, or every one of the name or
	// group it names), and those of a path whose step sends its flier on
	// along another.
	std::map<std::string, std::set<std::string>> followersOf(const std::vector<State>& states, const std::vector<Object>& objects,
		const std::map<std::string, Path>& paths)
	{
		std::map<std::string, std::set<std::string>> followers;
		const auto visit = [&](const std::vector<Command>& commands, const Object* self)
		{
			for (const Command& command : commands)
			{
				const auto* follow = std::get_if<CmdFollow>(&shapeOf(command));
				if (!follow) { continue; }
				if (follow->target.empty())
				{
					if (self) { followers[follow->path].insert(self->name); }
					continue;
				}
				for (const Object& object : objects)
				{
					if (object.named(follow->target)) { followers[follow->path].insert(object.name); }
				}
			}
		};

		for (const State& state : states)
		{
			for (const auto* keys : state.keyMaps())
			{
				for (const auto& [key, commands] : *keys) { visit(commands, nullptr); }
			}
			for (const auto& [axis, commands] : state.axes) { visit(commands, nullptr); }
			for (const auto* conditions : { &state.conditions, &state.computer })
			{
				for (const Condition& condition : *conditions) { visit(condition.commands, nullptr); }
			}
			for (const Timer& timer : state.timers) { visit(timer.commands, nullptr); }
			for (const Told& told : state.told) { visit(told.commands, nullptr); }
			for (const TalksHeld::Talk& talk : state.talks.all) { visit(talk.body->commands, nullptr); }
			for (const Scene& scene : state.scenes)
			{
				for (const Condition& condition : scene.conditions) { visit(condition.commands, nullptr); }
				for (const Timer& timer : scene.timers) { visit(timer.commands, nullptr); }
				for (const Told& told : scene.told) { visit(told.commands, nullptr); }
			}
		}
		for (const Object& object : objects)
		{
			for (const Timer& timer : object.kind->timers) { visit(timer.commands, &object); }
			visit(object.animation.frames.shows().then, &object);
			for (const auto& frame : object.animation.frames.shows().commands) { visit(frame, &object); }
			for (const Object::Look& look : object.looks.all())
			{
				visit(look.frames.shows().then, &object);
				for (const auto& frame : look.frames.shows().commands) { visit(frame, &object); }
			}
			for (const auto& [name, commands] : object.kind->action) { visit(commands, &object); }
			for (const auto& rule : object.kind->collisionData.others) { visit(rule.commands, &object); }
			for (const auto& edgeRules : object.kind->collisionData.edges)
			{
				visit(edgeRules.commands, &object);
			}
		}

		// A step that sends its flier on along another path: that path's
		// fliers are this one's too, until nothing more is added.
		for (bool grew = true; grew;)
		{
			grew = false;
			for (const auto& [name, path] : paths)
			{
				for (const PathStep& step : path.steps)
				{
					for (const Command& command : step.commands)
					{
						const auto* follow = std::get_if<CmdFollow>(&shapeOf(command));
						if (!follow || !follow->target.empty() || follow->path == name || !followers.count(name)) { continue; }
						const std::set<std::string> from = followers[name];
						std::set<std::string>& to = followers[follow->path];
						const std::size_t before = to.size();
						to.insert(from.begin(), from.end());
						grew = grew || to.size() != before;
					}
				}
			}
		}
		return followers;
	}

	namespace
	{
		// A <tether> joins two objects the game has, and a <pull> and a
		// <seek> name ones it has.
		void checkObjectNames(const Parts& parts, const std::vector<Object>& objects)
		{
			for (const Object& object : objects)
			{
				onLine(object.line, [&]
				{
					const Object::Pull* pull = parts.pulls.find(object.id);
					const Object::Aloft* aloft = parts.alofts.find(object.id);
					for (const auto& [name, strength] : pull ? pull->toward : std::vector<std::pair<Name, float>>{})
					{
						if (!findObject(objects, name))
						{
							throw std::runtime_error("object '" + object.name + "' > <pull>: there is no object named '" + name + "'" + didYouMean(name, objectNames(objects)));
						}
					}
					if (aloft && !aloft->shadowOf.empty() && !findObject(objects, aloft->shadowOf))
					{
						throw std::runtime_error("object '" + object.name + "' > <shadow>: there is no object named '" + aloft->shadowOf + "'" + didYouMean(aloft->shadowOf, objectNames(objects)));
					}
					if (pull && !pull->seek.empty() && !findObject(objects, pull->seek))
					{
						throw std::runtime_error("object '" + object.name + "' > <seek>: there is no object named '" + pull->seek + "'" + didYouMean(pull->seek, objectNames(objects)));
					}
					const Object::Tether* tether = parts.tethers.find(object.id);
					const char* const tag = object.isTie ? "' > <tie>: " : "' > <tether>: ";
					for (const Name* end : { tether ? &tether->from : nullptr, tether ? &tether->to : nullptr })
					{
						if (!end) { continue; }
						if (!end->empty() && !findObject(objects, *end))
						{
							throw std::runtime_error("object '" + object.name + tag + "there is no object named '" + *end + "'" + didYouMean(*end, objectNames(objects)));
						}
					}
					if (!object.isTie) { return; }
					bool moves = false;
					for (const Name& end : { tether->from, tether->to })
					{
						const Object& tied = *findObject(objects, end);
						if (!tied.isBody) { throw std::runtime_error("object '" + object.name + tag + "'" + end + "' has no <body>, and a tie is between two that do"); }
						moves = moves || tied.motion.mass > 0.0f;
					}
					const Object::Tie& tie = *parts.ties.find(object.id);
					if (!moves && !(tie.kind == Object::Tie::Kind::Rope && tie.links > 1)) { throw std::runtime_error("object '" + object.name + tag + "neither of the two has a <mass>, so nothing would move either"); }
				});
			}
		}

		// A collision rule's class=, unless= and through= name a class that
		// some object has (a piece only ever spawned counts: it is among the
		// objects, not yet in play), and its object= an object or a group.
		// A misspelt one would never match and the rule would never run.
		void checkRuleNames(const Parts& parts, const std::vector<Object>& objects)
		{
			std::set<std::string> classSet;
			for (const Object& object : objects)
			{
				if (!object.objClass.empty()) { classSet.insert(object.objClass); }
			}
			const std::vector<std::string> gameClasses(classSet.begin(), classSet.end());
			const auto checkClass = [&](const Object& object, const char* tag, const char* attribute, const std::string& name)
			{
				if (name.empty() || classSet.count(name)) { return; }
				throw std::runtime_error("object '" + object.name + "' > <" + tag + " " + attribute + "=\"" + name + "\">: no object has the class '" + name + "'"
					+ didYouMean(name, gameClasses) + (gameClasses.empty() ? std::string("; no object has a class") : ". The classes are: " + listOf(gameClasses)));
			};
			// A rule's hitbox= names a hitbox of its own object, and its by= one
			// that something has; a misspelt one never matched.
			std::set<std::string> hitboxSet;
			for (const Object& object : objects)
			{
				for (const std::string& name : object.hitboxNames()) { hitboxSet.insert(name); }
			}
			const std::vector<std::string> gameHitboxes(hitboxSet.begin(), hitboxSet.end());
			const auto checkHitbox = [&](const Object& object, const char* attribute, const std::string& name, const std::vector<std::string>& known)
			{
				if (name.empty() || std::find(known.begin(), known.end(), name) != known.end()) { return; }
				throw std::runtime_error("object '" + object.name + "' > <collision " + attribute + "=\"" + name + "\">: "
					+ (attribute == std::string("hitbox") ? "it has no <hitbox name=\"" + name + "\">" : "no object has a <hitbox name=\"" + name + "\">")
					+ didYouMean(name, known) + (known.empty() ? std::string("; no hitbox there has a name") : ". The names are: " + listOf(known)));
			};
			for (const Object& object : objects)
			{
				onLine(object.line, [&]
				{
					for (const CollisionRule& rule : object.kind->collisionData.others)
					{
						onLine(rule.line, [&]
						{
							checkHitbox(object, "hitbox", rule.hitbox, object.hitboxNames());
							checkHitbox(object, "by", rule.by, gameHitboxes);
							checkClass(object, rule.heard ? "hears" : "collision", "class", rule.filterClass);
							checkClass(object, "collision", "unless", rule.unlessClass);
							checkClass(object, "collision", "through", rule.throughClass);
							if (!rule.filterObject.empty() && !findObject(objects, rule.filterObject))
							{
								throw std::runtime_error("object '" + object.name + "' > <" + (rule.heard ? "hears" : "collision") + " object=\"" + rule.filterObject + "\">: there is no object or group named '" + rule.filterObject + "'"
									+ didYouMean(rule.filterObject, objectNames(objects)));
							}
						});
					}
					for (const auto& edge : object.kind->collisionData.edges)
					{
						for (const EdgeGuard& guard : edge.guards) { checkClass(object, "collision", "unless", guard.unlessClass); }
					}
					if (const Object::Lamp* lamp = parts.lamps.find(object.id))
					{
						for (const std::string& each : lamp->shines.past) { checkClass(object, "light > <past", "class", each); }
					}
					if (const Object::Sight* sight = parts.sights.find(object.id))
					{
						for (const std::string& each : sight->past) { checkClass(object, "sight > <past", "class", each); }
					}
				});
			}
		}

		// The variables a holder, a pattern or a cell check go by are ones
		// some object has (a card's rank, a jewel's hue), or a number the
		// engine keeps; a misspelt one read nothing, and nothing ever matched.
		void checkHeldVariables(const Parts& parts, const std::vector<Object>& objects)
		{
			std::set<std::string> variableSet(livePartNames().begin(), livePartNames().end());
			for (const Object& object : objects)
			{
				for (const auto& [name, value] : object.variable) { variableSet.insert(name); }
			}
			const std::vector<std::string> gameVariables(variableSet.begin(), variableSet.end());
			const auto checkVariable = [&](const Object& object, const std::string& tag, const std::string& name)
			{
				if (name.empty() || variableSet.count(name)) { return; }
				throw std::runtime_error("object '" + object.name + "' > <" + tag + " variable=\"" + name + "\">: no object has a variable or number of that name" + didYouMean(name, gameVariables));
			};
			for (const Object& object : objects)
			{
				onLine(object.line, [&]
				{
					if (const Object::Cells* cells = parts.cells.find(object.id)) { for (const auto& check : cells->checks) { checkVariable(object, "alike", check.alike); } }
					const Holder* holder = parts.holders.find(object.id);
					if (!holder) { return; }
					for (const std::string& by : holder->orderBy) { checkVariable(object, "by", by); }
					// The looks a holder's words name are ones what it holds has.
					const Holder& holds = *holder;
					if (!holds.holdsClass.empty())
					{
						const std::string where = "object '" + object.name + "' > <holds class=\"" + holds.holdsClass + "\">";
						const auto member = std::find_if(objects.begin(), objects.end(), [&](const Object& other) { return parts.items.has(other.id) && other.objClass == holds.holdsClass; });
						if (member == objects.end()) { throw std::runtime_error(where + ": nothing is of class " + holds.holdsClass); }
						std::vector<std::string> looks;
						for (const Object::Look& look : member->looks.all()) { looks.push_back(look.name); }
						for (const auto& [look, part] : { std::pair{ &holds.holdsSprite, "its" }, std::pair{ &holds.topSprite, "<top>" }, std::pair{ &holds.spreadSprite, "<spread>" } })
						{
							if (look->empty() || std::find(looks.begin(), looks.end(), *look) != looks.end()) { continue; }
							throw std::runtime_error(where + ": " + part + " sprite=\"" + *look + "\", a look the members of class " + holds.holdsClass + " have not" + didYouMean(*look, looks));
						}
					}
					// A holder that counts gets a variable of that name itself
					// (load/expr.cpp), so what it adds up is another's: a member's.
					const std::string& counts = holds.counts;
					if (!counts.empty() && std::none_of(objects.begin(), objects.end(), [&](const Object& other)
						{
							const Holder* its = parts.holders.find(other.id);
							return (its ? its->counts : Name{}) != counts && numberOf(parts, other, counts);
						}))
					{
						throw std::runtime_error("object '" + object.name + "' > <counts variable=\"" + counts + "\">: no object has a variable or number of that name" + didYouMean(counts, gameVariables));
					}
					const HolderRule& takes = holds.takes;
					checkVariable(object, "wild", takes.wildVariable);
					checkVariable(object, "trick", takes.trickBy);
					for (const auto* rules : { &takes.rules, &takes.emptyRules, &takes.anyRules, &takes.wildRules, &takes.opens, &takes.firstRules })
					{
						for (const HolderRule::VarRule& rule : *rules)
						{
							checkVariable(object, "condition", rule.variable);
							checkVariable(object, "condition", rule.topVariable);
						}
					}
				});
			}
		}

		// What a state's <shows> name is something the game has: a misspelt
		// one was never drawn; and its <music> names one of the game's sounds.
		void checkStateNames(const std::vector<State>& states, const std::vector<Object>& objects, const std::vector<SoundDesc>& sounds)
		{
			for (const State& state : states)
			{
				onLine(state.line, [&]
				{
					for (const std::string& shown : state.show)
					{
						if (!findObject(objects, shown))
						{
							throw std::runtime_error("state '" + state.name + "' > <show object=\"" + shown + "\" />: there is no object or group of that name" + didYouMean(shown, objectNames(objects)));
						}
					}
				});
			}

			for (const State& state : states)
			{
				onLine(state.line, [&]
				{
					if (!state.music.empty() && std::none_of(sounds.begin(), sounds.end(), [&](const SoundDesc& sound) { return sound.name == state.music; }))
					{
						std::vector<std::string> names;
						for (const SoundDesc& sound : sounds) { names.push_back(sound.name); }
						throw std::runtime_error("state '" + state.name + "': <music sound=\"" + state.music + "\" /> names no sound of the game" + didYouMean(state.music, names));
					}
				});
			}
		}

		// The checks of the commands of rules, actions, timers and the rest.
		struct CommandChecks
		{
			const std::vector<State>& states;
			const std::vector<Object>& objects;
			const std::vector<SoundDesc>& sounds;
			const std::map<std::string, Path>& paths;
			const std::vector<WrittenStyle>& styles;
			WantedPalettes& wanted;
			const Parts& parts;
			const std::vector<RandomWay>& randoms;
			const std::vector<ParticleKind>& particles;
			const Deeds& deeds;

			void all(const std::vector<Command>& commands, const std::string& where) const
			{
				for (const auto& command : commands)
				{
					checkCommand(command, { states, objects, sounds, paths, styles, wanted, where, parts, randoms, particles, deeds });
				}
			}

			// A <follow> with no object= is about the object running it, which a
			// state's commands do not have.
			void ownFollow(const std::vector<Command>& commands, const std::string& where) const
			{
				for (const auto& command : commands)
				{
					const auto* follow = std::get_if<CmdFollow>(&shapeOf(command));
					if (follow && follow->target.empty())
					{
						throw std::runtime_error(where + ": <follow path=\"" + follow->path + "\" /> needs object=\"...\" here; only an object's own rules, actions and timers can leave it out");
					}
				}
			}

			// A <become> with no object= is about the object running it, which
			// a state's commands do not have, and which must have that look.
			void ownLooks(const std::vector<Command>& commands, const Object* self, const std::string& where) const
			{
				for (const auto& command : commands)
				{
					if (const auto* when = std::get_if<CmdWhen>(&command))
					{
						if (when->body)
						{
							ownLooks(when->body->commands, self, insideOf(*when->body->written, where));
							ownLooks(when->body->otherwise, self, where);
						}
						continue;
					}
					const auto* become = std::get_if<CmdBecome>(&shapeOf(command));
					if (!become || !become->target.empty()) { continue; }
					if (!self)
					{
						throw std::runtime_error(where + ": <become> needs object=\"...\" here; only an object's own rules, actions and timers can leave it out");
					}
					if (!become->style.empty()) { wantPalette({ states, objects, sounds, paths, styles, wanted, where, parts, randoms, particles, deeds }, *self, become->style); }
					if (!become->sprite.empty() && std::none_of(self->looks.all().begin(), self->looks.all().end(), [&](const Object::Look& look) { return look.name == become->sprite; }))
					{
						throw std::runtime_error(where + ": <become sprite=\"" + become->sprite + "\" />: it has no look of that name (a look is one of several named <sprite>s)");
					}
				}
			}

			// Commands a state runs, with no object of their own.
			void stateCommands(const std::vector<Command>& commands, Place place, const std::string& here) const
			{
				all(commands, here); ownLooks(commands, nullptr, here); ownFollow(commands, here); checkPlace(commands, place, here);
			}
		};

		// A step of so many <tiles> is flown by what walks a map, whose tiles
		// those are.
		void checkTileSteps(const Parts& parts, const std::vector<State>& states, const std::vector<Object>& objects, const std::map<std::string, Path>& paths)
		{
			const bool any = std::any_of(paths.begin(), paths.end(), [](const auto& path)
				{
					return std::any_of(path.second.steps.begin(), path.second.steps.end(), [](const PathStep& step) { return step.tilesToward.has_value(); });
				});
			if (!any) { return; }
			for (const auto& [name, followers] : followersOf(states, objects, paths))
			{
				const auto path = paths.find(name);
				if (path == paths.end() || std::none_of(path->second.steps.begin(), path->second.steps.end(), [](const PathStep& step) { return step.tilesToward.has_value(); })) { continue; }
				for (const Object& object : objects)
				{
					if (followers.count(object.name) && !parts.mazes.has(object.id))
					{
						throw std::runtime_error("path '" + name + "' > <step>: goes so many <tiles>, and '" + object.name + "', which follows it, walks no map (<maze>)");
					}
				}
			}
		}

		// A path's commands are run by whichever object is flying it, as on
		// one of its own timers.
		void checkPathCommands(const CommandChecks& checks)
		{
			const std::map<std::string, Path>& paths = checks.paths;
			for (const auto& [name, path] : paths)
			{
				for (const auto& step : path.steps)
				{
					checks.all(step.commands, "path '" + name + "' > <step>");
					checkPlace(step.commands, Place::PathStep, "path '" + name + "' > <step>");
					for (const auto& [follower, own] : step.ownBy)
					{
						const std::string here = "path '" + name + "' > <step>, flown by '" + follower + "'";
						checks.all(own, here);
						checkPlace(own, Place::PathStep, here);
					}
					for (const auto& command : step.commands)
					{
						const auto* become = std::get_if<CmdBecome>(&shapeOf(command));
						if (become && become->target.empty() && !become->style.empty())
						{
							throw std::runtime_error("path '" + name + "' > <step>: <become style=\"" + become->style + "\" /> needs object=\"...\" here; which palettes a path's flier has is not known");
						}
					}
				}
			}
		}

		void checkTold(const CommandChecks& checks, const std::vector<Told>& all, const std::string& where)
		{
			for (const Told& told : all)
			{
				onLine(told.line, [&]
				{
					const std::string here = where + " > " + told.tag;
					if (!told.deed.empty()) { checkDeed(checks.deeds, told.deed, here); }
					checks.stateCommands(told.commands, told.objClass.empty() ? Place::Told : Place::ThingTold, here);
				});
			}
		}

		// How many answers <answers> can hold at once.
		std::size_t mostAnswers(const std::vector<Command>& list)
		{
			std::size_t most = 0;
			for (const Command& command : list)
			{
				const auto* when = std::get_if<CmdWhen>(&command);
				if (!when || !when->body) { continue; }
				most += when->body->talk == TalkPart::Answer ? 1 : std::max(mostAnswers(when->body->commands), mostAnswers(when->body->otherwise));
			}
			return most;
		}

		// What is said, asked and gone back to, where it can be.
		void checkTalking(const std::vector<Command>& list, const TalksHeld& talks, std::size_t rows, bool amongAnswers, const std::string& where)
		{
			for (const Command& command : list)
			{
				if (std::holds_alternative<CmdAgain>(command) && !amongAnswers) { throw std::runtime_error(where + ": <again /> goes back to the answers it is among, and this is in no <answer>"); }
				const auto* when = std::get_if<CmdWhen>(&command);
				if (!when || !when->body) { continue; }
				const WhenBody& body = *when->body;
				if (body.talk == TalkPart::Answers)
				{
					const std::string here = where + " > <answers>";
					if (talks.answers.empty()) { throw std::runtime_error(here + ": its <talks> names no answers=\"...\", the <menu> they are chosen from"); }
					if (const std::size_t most = mostAnswers(body.commands); most > rows)
					{
						throw std::runtime_error(here + ": there can be " + std::to_string(most) + " at once, and '" + talks.answers + "' has room for " + std::to_string(rows));
					}
				}
				const bool named = std::find(body.aboutFound.begin(), body.aboutFound.end(), true) != body.aboutFound.end();
				if (named && std::any_of(body.commands.begin(), body.commands.end(), [](const Command& each) { const auto* say = std::get_if<CmdSay>(&shapeOf(each)); return say && say->inTalk; }))
				{
					throw std::runtime_error(where + " > <condition>: does something about each thing it finds, so nothing is said in it");
				}
				checkTalking(body.commands, talks, rows, amongAnswers || body.talk == TalkPart::Answer, insideOf(*body.written, where));
				checkTalking(body.otherwise, talks, rows, amongAnswers, where);
			}
		}

		void checkTalks(const CommandChecks& checks, const TalksHeld& talks, const std::string& where)
		{
			if (talks.all.empty()) { return; }
			const std::string here = where + " > <talks>";
			const Checking checking{ checks.states, checks.objects, checks.sounds, checks.paths, checks.styles, checks.wanted, here, checks.parts, checks.randoms, checks.particles, checks.deeds };
			checkObject(checking, talks.box, "in=\"" + talks.box + "\"");
			const Object* const box = findObject(checks.objects, talks.box.str());
			if (!box || !checks.parts.readings.has(box->id)) { throw std::runtime_error(here + ": in=\"" + talks.box + "\" is no text with a <page>"); }
			std::size_t rows = 0;
			if (!talks.answers.empty())
			{
				checkObject(checking, talks.answers, "answers=\"" + talks.answers + "\"", "group");
				const Object* const menu = findObject(checks.objects, talks.answers.str());
				if (!menu || !checks.parts.menus.has(menu->id)) { throw std::runtime_error(here + ": answers=\"" + talks.answers + "\" is no group with a <menu>"); }
				rows = static_cast<std::size_t>(std::count_if(checks.objects.begin(), checks.objects.end(), [&](const Object& object) { return object.groupName == talks.answers; }));
			}
			for (const TalksHeld::Talk& talk : talks.all)
			{
				onLine(talk.line, [&]
				{
					const std::string inTalk = where + " > " + tagOfTalk(talk.name.str());
					checks.stateCommands(talk.body->commands, Place::Talk, inTalk);
					checkTalking(talk.body->commands, talks, rows, false, inTalk);
				});
			}
		}

		void checkStateCommands(const CommandChecks& checks)
		{
			const std::vector<State>& states = checks.states;
			for (const auto& state : states)
			{
				onLine(state.line, [&]
				{
					const std::string where = "state '" + state.name + "'";
					for (std::size_t moment = 0; moment < keyMoments.size(); ++moment)
					{
						for (const auto& [key, commands] : *state.keyMaps()[moment])
						{
							const std::string here = where + " > <input button=\"" + keyCodeToString(key) + "\"" + (moment == 0 ? std::string() : std::string(" on=\"") + keyMoments[moment] + "\"") + ">";
							checks.stateCommands(commands, Place::Input, here);
						}
					}
					for (const auto& [axis, commands] : state.axes)
					{
						const std::string here = where + " > <input axis=\"" + axisToString(axis) + "\">";
						checks.all(commands, here);
						for (const Command& command : commands)
						{
							if (!std::holds_alternative<CmdTriggerAction>(shapeOf(command)))
							{
								throw std::runtime_error(here + ": " + tagOf(command) + " does nothing on a control that points; it runs an object's <action> with <trigger object=\"...\" action=\"...\" />, and a <track /> there follows it");
							}
						}
					}
					for (const auto& condition : state.conditions)
					{
						onLine(condition.line, [&]
						{
							const std::string here = where + " > <condition>";
							checks.stateCommands(condition.commands, Place::Condition, here);
						});
					}
					for (const auto& condition : state.computer)
					{
						checkPlace(condition.commands, Place::Computer, where + " > <computer> > <condition>");
					}
					for (const auto& timer : state.timers)
					{
						const std::string here = where + " > <timer>";
						checks.stateCommands(timer.commands, Place::StateTimer, here);
					}
					checkTold(checks, state.told, where);
					checkTalks(checks, state.talks, where);
					for (const auto& scene : state.scenes)
					{
						const std::string sceneWhere = "scene '" + scene.name + "'";
						checkTold(checks, scene.told, sceneWhere);
						for (const auto& condition : scene.conditions)
						{
							onLine(condition.line, [&]
							{
								const std::string here = sceneWhere + " > <condition>";
								checks.stateCommands(condition.commands, Place::Condition, here);
							});
						}
						for (const auto& timer : scene.timers)
						{
							const std::string here = sceneWhere + " > <timer>";
							checks.stateCommands(timer.commands, Place::StateTimer, here);
						}
					}
					for (const auto& still : state.showStates)
					{
						if (std::none_of(states.begin(), states.end(), [&](const State& other) { return other.name == still; }))
						{
							throw std::runtime_error(where + " > <show state=\"" + still + "\" />: there is no state of that name" + didYouMean(still, stateNames(states)));
						}
					}
				});
			}
		}

		// A walker walks a map the game has; only a walker goes, hunts or
		// wanders. A hole is cut in a picture that stays as it is.
		void checkWalksAndHoles(const Object& object, const std::vector<Object>& objects, const Parts& parts, const std::string& where)
		{
			const Maze* maze = parts.mazes.find(object.id);
			if (maze && std::any_of(objects.begin(), objects.end(), [&](const Object& other)
				{
					const Object::MapPlace& map = mapOf(parts, other);
					return map.name == maze->map && map.views && std::any_of(map.views->begin(), map.views->end(), [](const MapView& view) { return view.keysByScreen; });
				}))
			{
				throw std::runtime_error(where + " > <maze map=\"" + maze->map + "\">: a <view> of that map has <keys method=\"screen\" />, and up the screen is between two ways of a maze; leave it out, and keys go along the grid");
			}
			if (maze && std::none_of(objects.begin(), objects.end(), [&](const Object& other) { return mapOf(parts, other).name == maze->map; }))
			{
				std::vector<std::string> maps;
				for (const Object& other : objects)
				{
					if (!mapOf(parts, other).name.empty() && std::find(maps.begin(), maps.end(), mapOf(parts, other).name) == maps.end()) { maps.push_back(mapOf(parts, other).name); }
				}
				throw std::runtime_error(where + " > <maze map=\"" + maze->map + "\">: the game has no <map> of that name" + didYouMean(maze->map, maps)
					+ (maps.empty() ? std::string(" (it has no <map>s)") : ". Its maps are: " + listOf(maps)));
			}
			// A trail leaves a piece of this map.
			const Object::Cells* cells = parts.cells.find(object.id);
			if (cells && !cells->trail.empty() && std::none_of(objects.begin(), objects.end(), [&](const Object& other)
				{ return (other.named(cells->trail) || other.inGroup(cells->trail)) && mapOf(parts, other).name == mapOf(parts, object).name; }))
			{
				throw std::runtime_error(where + " > <trail object=\"" + std::string(cells->trail) + "\">: no piece of that name on its map");
			}
			// A rider rides an object with a <field>.
			const Object::Rider* rider = parts.riders.find(object.id);
			if (rider && std::none_of(objects.begin(), objects.end(), [&](const Object& other) { return other.named(rider->field) && parts.fields.has(other.id); }))
			{
				throw std::runtime_error(where + " > <rides object=\"" + std::string(rider->field) + "\">: no object of that name has a <field>");
			}
			const auto checkWalks = [&](const std::vector<Command>& commands, const std::string& here)
			{
				for (const Command& command : commands)
				{
					// On a map of cells a <go> goes a cell at a time, with no maze.
					if (std::holds_alternative<CmdGo>(shapeOf(command)) && object.onCells) { continue; }
					if ((std::holds_alternative<CmdGo>(shapeOf(command)) || std::holds_alternative<CmdHunt>(shapeOf(command)) || std::holds_alternative<CmdWander>(shapeOf(command))) && !maze && !rider)
					{
						throw std::runtime_error(here + ": " + tagOf(command) + " steers an object through a maze or along a field's edge, and this one walks neither: give it a <maze map=\"...\"> or <rides object=\"...\">");
					}
				}
			};
			for (const auto& timer : object.kind->timers) { checkWalks(timer.commands, where + " > <timer>"); }
			checkWalks(object.animation.frames.shows().then, where + " > <animation> > <then>");
			for (const auto& frame : object.animation.frames.shows().commands) { checkWalks(frame, where + " > <animation> > <frame>"); }
			for (const auto& look : object.looks.all())
			{
				checkWalks(look.frames.shows().then, where + " > <animation name=\"" + look.name + "\"> > <then>");
				for (const auto& frame : look.frames.shows().commands) { checkWalks(frame, where + " > <animation name=\"" + look.name + "\"> > <frame>"); }
			}
			for (const auto& [name, commands] : object.kind->action) { checkWalks(commands, where + " > <action name=\"" + name + "\">"); }
			for (const auto& rule : object.kind->collisionData.others) { onLine(rule.line, [&] { checkWalks(rule.commands, where + " > <collision>"); }); }

			// A hole is cut in a picture that stays as it is: one of
			// <line>s or a <bitmap>, not turned, animated or swapped.
			for (const auto& rule : object.kind->collisionData.others)
			{
				onLine(rule.line, [&]
				{
					for (const Command& command : rule.commands)
					{
						if (!std::holds_alternative<CmdHole>(shapeOf(command))) { continue; }
						if (!object.drawn.bitmap || object.turning.hasHeading || !object.animation.frames.shows().bitmaps.empty() || !object.looks.all().empty() || object.mirror.on)
						{
							throw std::runtime_error(where + " > <collision>: <hole> cuts a picture that stays as it is - a sprite of <line>s or <polygon>s, or a <bitmap>, with no <heading>, <animation>, <mirror> or second <sprite>");
						}
					}
				});
			}
			for (const auto& edgeRules : object.kind->collisionData.edges)
			{
				checkWalks(edgeRules.commands, where + " > <collision edge>");
			}
		}

		// The first of these that would hold or push its object off another,
		// which the solver does already where both have a <body>.
		const Command* findPushing(const std::vector<Command>& commands)
		{
			for (const Command& command : commands)
			{
				const Command& shape = shapeOf(command);
				if (std::holds_alternative<CmdKnock>(shape) || std::holds_alternative<CmdBounce>(shape) || std::holds_alternative<CmdStop>(shape)
					|| std::holds_alternative<CmdLand>(shape) || std::holds_alternative<CmdRide>(shape) || std::holds_alternative<CmdStick>(shape)
					|| std::holds_alternative<CmdDeflect>(shape)) { return &command; }
				const auto* when = std::get_if<CmdWhen>(&shape);
				if (!when || !when->body) { continue; }
				if (const Command* inner = findPushing(when->body->commands)) { return inner; }
				if (const Command* inner = findPushing(when->body->otherwise)) { return inner; }
			}
			return nullptr;
		}

		void checkBodyRules(const Object& object, const std::vector<Object>& objects, const std::string& where)
		{
			if (!object.isBody && !object.isTie) { return; }
			for (const CollisionRule& rule : object.kind->collisionData.others)
			{
				const Command* pushing = findPushing(rule.commands);
				if (!pushing) { continue; }
				const auto touches = [&](const Object& other)
				{
					if (&other == &object || !other.collisionsOn) { return false; }
					if (!rule.filterObject.empty()) { return other.named(rule.filterObject); }
					return rule.filterClass.empty() || rule.filterClass == other.objClass;
				};
				const bool bodies = std::any_of(objects.begin(), objects.end(), touches)
					&& std::all_of(objects.begin(), objects.end(), [&](const Object& other) { return !touches(other) || other.isBody || other.isTie; });
				if (!bodies) { continue; }
				onLine(rule.line, [&]
				{
					throw std::runtime_error(where + " > <collision>: " + tagOf(*pushing) + " would push two that each have a <body>, which push and hold each other already: take it out");
				});
			}
		}

		// How it is drawn under a <view>: a view some map has, and one of its looks.
		void checkUnderViews(const Object& object, const std::vector<Object>& objects, const Parts& parts, const std::string& where)
		{
			if (object.underView.tall > 0.0f && (object.underView.lies || object.underView.flat))
			{
				throw std::runtime_error(where + ": <tall> stands up under a <view>, and " + (object.underView.lies ? "<lies />" : "<flat />") + " says it does not; one or the other");
			}
			if (object.underView.lies && object.underView.flat) { throw std::runtime_error(where + ": it <lies /> on the ground of a map, or is <flat /> on the window; one or the other"); }
			for (const Object::LookSet::ByView& other : object.looks.set->byView)
			{
				const std::string here = where + " > <sprite view=\"" + other.view.str() + "\">";
				std::vector<std::string> views;
				for (const Object& piece : objects)
				{
					const auto& its = mapOf(parts, piece).views;
					if (!its) { continue; }
					for (const MapView& view : *its)
					{
						if (std::find(views.begin(), views.end(), view.name.str()) == views.end()) { views.push_back(view.name.str()); }
					}
				}
				if (views.empty()) { throw std::runtime_error(here + ": no map of the game has a <view>"); }
				if (std::find(views.begin(), views.end(), other.view.str()) == views.end()) { throw std::runtime_error(here + ": no map has a <view> of that name" + didYouMean(other.view.str(), views)); }
				if (other.look.empty()) { continue; }
				std::vector<std::string> looks;
				for (const Object::Look& look : object.looks.set->all) { looks.push_back(look.name.str()); }
				if (std::find(looks.begin(), looks.end(), other.look.str()) == looks.end()) { throw std::runtime_error(here + ": it has no look named '" + other.look.str() + "' to be drawn in place of" + didYouMean(other.look.str(), looks)); }
			}
		}

		// Turning and thrust along the heading, jumps and climbs need what
		// they move by.
		void checkActionMoves(const Object& object, const std::vector<Object>& objects, const Parts& parts, const std::string& name, const std::vector<Command>& commands, const std::string& where)
		{
			for (const auto& command : commands)
			{
				const Object::Cells* cells = parts.cells.find(object.id);
				if (std::holds_alternative<CmdTurn>(shapeOf(command)) && cells && cells->shapeSize > 0) { continue; }
				if ((std::holds_alternative<CmdTurn>(shapeOf(command)) || std::holds_alternative<CmdThrust>(shapeOf(command)) || std::holds_alternative<CmdSwing>(shapeOf(command))) && !object.turning.hasHeading)
				{
					throw std::runtime_error(where + ": action '" + name + "' turns it or thrusts along its heading, and it has no <heading>");
				}

				// A jump rises against the object's own pull, and only
				// from the ground, which a <land /> rule gives it, or what its
				// <body> stands on.
				if (std::holds_alternative<CmdJump>(shapeOf(command)) && !(object.acceleration.y > 0.0f))
				{
					throw std::runtime_error(where + ": action '" + name + "' has a <jump>, and nothing pulls the object down to come back:"
						" give it an <acceleration> with a <y> above 0, and a <collision> with <land /> to stand on");
				}
				if (std::holds_alternative<CmdJump>(shapeOf(command)) && !object.isBody && std::none_of(object.kind->collisionData.others.begin(), object.kind->collisionData.others.end(),
					[](const CollisionRule& rule) { return std::any_of(rule.commands.begin(), rule.commands.end(), [](const Command& c) { return std::holds_alternative<CmdLand>(shapeOf(c)); }); }))
				{
					throw std::runtime_error(where + ": action '" + name + "' has a <jump>, and the object never stands on anything to jump from:"
						" give it a <collision> with <land /> (<collision class=\"girder\"><land /></collision>), or a <body />");
				}
				if (const auto* climb = std::get_if<CmdClimb>(&shapeOf(command)))
				{
					std::vector<std::string> classes;
					for (const Object& other : objects)
					{
						if (!other.objClass.empty() && std::find(classes.begin(), classes.end(), other.objClass) == classes.end()) { classes.push_back(other.objClass); }
					}
					if (std::find(classes.begin(), classes.end(), climb->ladderClass) == classes.end())
					{
						throw std::runtime_error(where + ": action '" + name + "' climbs class=\"" + climb->ladderClass + "\", and no object has that class"
							+ didYouMean(climb->ladderClass, classes) + (classes.empty() ? std::string{} : ". The classes are: " + listOf(classes)));
					}
				}
			}
		}

		// What a <menu>, the <dial> of a choice and a <things> name is there.
		void checkMenu(const CommandChecks& checks, const Object& object, const std::string& name)
		{
			const auto checking = [&](const std::string& where) { return Checking{ checks.states, checks.objects, checks.sounds, checks.paths, checks.styles, checks.wanted, where, checks.parts, checks.randoms, checks.particles, checks.deeds }; };
			if (const Object::Menu* menu = checks.parts.menus.find(object.id))
			{
				const std::string where = "group '" + name + "' > <menu>";
				if (!menu->sound.empty()) { checkSound(checking(where), "marked", menu->sound); }
				if (!menu->pointer.empty()) { checkObject(checking(where), menu->pointer, "<pointer>"); }
			}
			if (const Object::ThingPlace* place = checks.parts.thingPlaces.find(object.id); place && !place->holder.empty())
			{
				checkObject(checking("object '" + name + "'"), place->holder, "<things holder=\"" + place->holder + "\">");
			}
			if (const Object::Choice* choice = checks.parts.choices.find(object.id); choice && choice->dial)
			{
				const std::string where = "object '" + name + "'";
				checkVariable(checking(where), choice->dial->variable, "<dial>");
			}
		}

		void checkObjectCommands(const CommandChecks& checks)
		{
			const std::vector<Object>& objects = checks.objects;
			for (const auto& object : objects)
			{
				onLine(object.line, [&]
				{
					const std::string where = "object '" + object.name + "'";

					checkMenu(checks, object, object.name);
					checkWalksAndHoles(object, objects, checks.parts, where);
					checkBodyRules(object, objects, where);
					checkUnderViews(object, objects, checks.parts, where);

					for (const auto& timer : object.kind->timers)
					{
						checks.all(timer.commands, where + " > <timer>"); checks.ownLooks(timer.commands, &object, where + " > <timer>");
						checkPlace(timer.commands, Place::ObjectTimer, where + " > <timer>");
					}
					// An animation's <then> runs as an object's timer does.
					const auto checkThen = [&](const std::vector<Command>& commands, const std::string& here)
					{
						checks.all(commands, here); checks.ownLooks(commands, &object, here);
						checkPlace(commands, Place::ObjectTimer, here);
					};
					checkThen(object.animation.frames.shows().then, where + " > <animation> > <then>");
					for (const auto& frame : object.animation.frames.shows().commands) { checkThen(frame, where + " > <animation> > <frame>"); }
					for (const auto& look : object.looks.all())
					{
						checkThen(look.frames.shows().then, where + " > <animation name=\"" + look.name + "\"> > <then>");
						for (const auto& frame : look.frames.shows().commands) { checkThen(frame, where + " > <animation name=\"" + look.name + "\"> > <frame>"); }
					}
					for (const auto& [name, commands] : object.kind->action) { checks.ownLooks(commands, &object, where); }
					for (const auto& rule : object.kind->collisionData.others) { onLine(rule.line, [&] { checks.ownLooks(rule.commands, &object, where); }); }
					for (const auto& edgeRules : object.kind->collisionData.edges)
					{
						checks.ownLooks(edgeRules.commands, &object, where);
					}
					for (const auto& [name, commands] : object.kind->action)
					{
						if (name == Object::entryDone)
						{
							checks.stateCommands(commands, Place::Input, where + " > <entry> > <done>");
							continue;
						}
						if (name == Object::choiceChosen)
						{
							if (!checks.parts.choices.has(object.id)) { throw std::runtime_error(where + " > <chosen>: it is in no menu; give its <group> a <menu>"); }
							checks.stateCommands(commands, Place::Input, where + " > <chosen>");
							continue;
						}
						const std::string here = where + " > " + Object::tagOfAction(name.str());
						const bool told = name.str().starts_with(Object::toldOf({}));
						if (told && name != Object::toldOf({})) { checkDeed(checks.deeds, name.str().substr(Object::toldOf({}).size() + 1), here); }
						checks.all(commands, where);
						checkPlace(commands, told ? Place::ThingTold : Place::Action, here);
						std::vector<std::string> path;
						checkTriggerLoop(objects, object.name, name, path, here);

						checkActionMoves(object, objects, checks.parts, name, commands, where);
					}
					for (const auto& rule : object.kind->collisionData.others)
					{
						onLine(rule.line, [&]
						{
							checks.all(rule.commands, where);
							for (const std::vector<Command>& made : rule.loadChecks) { checks.all(made, where); }
							checkPlace(rule.commands, rule.heard ? Place::Hears : Place::Touch, where + (rule.heard ? " > <hears>" : " > <collision>"));
						});
					}
					for (const auto& edgeRules : object.kind->collisionData.edges)
					{
						checks.all(edgeRules.commands, where);
						checkPlace(edgeRules.commands, Place::Edge, where + " > <collision edge>");
					}
				});
			}
		}
	}

	WantedPalettes checkReferences(const Parts& parts, const std::vector<State>& states, const std::vector<Object>& objects, const std::vector<SoundDesc>& sounds,
		const std::map<std::string, Path>& paths, const std::vector<WrittenStyle>& styles, const std::vector<RandomWay>& randoms, const std::vector<ParticleKind>& particles, const Deeds& deeds)
	{
		WantedPalettes wanted;
		checkObjectNames(parts, objects);
		checkRuleNames(parts, objects);
		checkHeldVariables(parts, objects);
		checkStateNames(states, objects, sounds);
		const CommandChecks checks{ states, objects, sounds, paths, styles, wanted, parts, randoms, particles, deeds };
		checkPathCommands(checks);
		checkTileSteps(parts, states, objects, paths);
		checkStateCommands(checks);
		checkObjectCommands(checks);
		for (const Object& object : objects)
		{
			const Object::Stream* stream = parts.streams.find(object.id);
			if (stream) { onLine(object.line, [&] { checkParticle(particles, stream->particle, "object '" + object.name + "' > <stream particle=\"" + stream->particle + "\">"); }); }
		}
		return wanted;
	}
}
