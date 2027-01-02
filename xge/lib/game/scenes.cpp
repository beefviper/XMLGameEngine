// scenes.cpp
// XML Game Engine
// author: beefviper
// date: Oct 15, 2026

#include "game/scenes.h"

#include "game/words.h"
#include "load/spelling.h"
#include "verbs/verb.h"

#include <algorithm>
#include <cctype>
#include <cstddef>
#include <map>
#include <memory>
#include <set>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

namespace xge
{
	namespace
	{
		// Every name the objects can be called by: their own, and their groups'.
		std::set<std::string> namesOf(const std::vector<WrittenObject>& objects)
		{
			std::set<std::string> names;
			for (const WrittenObject& object : objects)
			{
				names.insert(object.name);
				if (!object.groupName.empty()) { names.insert(object.groupName); }
				names.insert(object.outerGroups.begin(), object.outerGroups.end());
			}
			return names;
		}

		// The object and its groups named by their path from `prefix` on.
		void qualify(WrittenObject& object, const std::string& prefix)
		{
			object.name = prefix + object.name;
			if (!object.groupName.empty()) { object.groupName = prefix + object.groupName; }
			for (std::string& group : object.outerGroups) { group = prefix + group; }
			if (!object.cell.map.empty()) { object.cell.map = prefix + object.cell.map; }
		}

		// The copied list with the own one's added: one named like a copied
		// one takes its place there, the rest go after, in the order written.
		template <typename Item>
		std::vector<Item> mergedByName(const std::vector<Item>& copied, const std::vector<Item>& own)
		{
			std::vector<Item> merged = copied;
			for (const Item& item : own)
			{
				const auto same = item.name.empty() ? merged.end()
					: std::find_if(merged.begin(), merged.end(), [&](const Item& each) { return each.name == item.name; });
				if (same != merged.end()) { *same = item; }
				else { merged.push_back(item); }
			}
			return merged;
		}

		// A scene's variables, as written (before its path is put in front),
		// for a scene that is from= it.
		using Made = std::vector<std::pair<std::string, WrittenValue>>;

		// Where a name is used: its state and scene (a path), either or both
		// empty, and what to say in a message.
		struct Context
		{
			std::string state;
			std::string scene;
			std::string where;
		};

		// Every name in the game, written out in full, and how a name used
		// somewhere is found among them.
		class Names
		{
		public:
			std::set<std::string> objects;   // objects only
			std::set<std::string> all;       // objects and groups
			std::set<std::string> scenes;    // scene paths
			std::map<std::string, std::set<std::string>> sceneVariables;
			std::set<std::string> gameVariables; // the game's <variables>, as written (ball.radius)
			std::map<std::string, int> sceneNumbers; // each scene's place in its state, from 1
			std::map<std::string, std::set<std::string>> sceneWays; // each scene's <ways>, by name

			// An object or group, from the inside out: the scene's, the state's,
			// the game's, then the one path that ends with it. Unknown is left
			// as it is (the load says so later, as for any name); `quiet`
			// leaves a name that could be two things as it is too.
			std::string object(const std::string& name, const Context& context, bool quiet = false) const
			{
				if (name.empty()) { return name; }
				// players.current: the group found as any is.
				const std::string current = "." + words::current.str();
				if (name.size() > current.size() && name.compare(name.size() - current.size(), current.size(), current) == 0)
				{
					return object(name.substr(0, name.size() - current.size()), context, quiet) + current;
				}
				if (!context.scene.empty() && all.count(context.scene + "." + name)) { return context.scene + "." + name; }
				if (!context.state.empty() && all.count(context.state + "." + name)) { return context.state + "." + name; }
				if (all.count(name)) { return name; }

				// A copy made while the game runs (shot.2) is found by what it
				// is a copy of.
				if (const auto dot = name.rfind('.'); dot != std::string::npos && dot + 1 < name.size()
					&& std::all_of(name.begin() + static_cast<std::ptrdiff_t>(dot) + 1, name.end(), [](char c) { return std::isdigit(static_cast<unsigned char>(c)) != 0; }))
				{
					const std::string of = object(name.substr(0, dot), context, true);
					if (objects.count(of)) { return of + name.substr(dot); }
				}
				return endOfOnePath(name, all, context, quiet);
			}

			// A scene: one of the state's, a path, or the one path ending with it.
			std::string scene(const std::string& name, const Context& context) const
			{
				if (name.empty()) { return name; }
				if (!context.state.empty() && scenes.count(context.state + "." + name)) { return context.state + "." + name; }
				if (scenes.count(name)) { return name; }
				return endOfOnePath(name, scenes, context, false);
			}

			// What <inc>/<dec> variable= names: a text object counting its own
			// number, or owner.variable with the owner found as any object is.
			std::string variableTarget(const std::string& target, const Context& context) const
			{
				const std::string whole = object(target, context, true);
				if (objects.count(whole)) { return whole; }

				if (const std::string live = liveNumberPart(target); !live.empty() && live.find('.') != std::string::npos)
				{
					return object(target.substr(0, target.size() - live.size() - 1), context) + "." + live;
				}

				const auto dot = target.rfind('.');
				if (dot == std::string::npos) { return whole; }
				return object(target.substr(0, dot), context) + target.substr(dot);
			}

			// An expression with every name in it written out: owner.variable,
			// name.width and the like by their owner, and a plain name that is
			// one of its scene's variables by the scene's path.
			std::string expression(const std::string& text, const Context& context) const
			{
				std::string out;
				const auto word = [](char c) { return std::isalnum(static_cast<unsigned char>(c)) != 0 || c == '_' || c == '.' || c == '@'; };
				std::size_t i = 0;
				while (i < text.size())
				{
					const char c = text[i];
					if (c == '@')
					{
						// the engine's own (@self.x, @window.right), as it is;
						// a scene's own <scene /> is the scene it is in
						std::size_t end = i + 1;
						while (end < text.size() && word(text[end])) { ++end; }
						const std::string own = text.substr(i, end - i);
						const auto numbered = own == "@scene" ? sceneNumbers.find(context.scene) : sceneNumbers.end();
						out += numbered == sceneNumbers.end() ? own : std::to_string(numbered->second);
						i = end;
					}
					else if (std::isalpha(static_cast<unsigned char>(c)) != 0 || c == '_')
					{
						std::size_t end = i;
						while (end < text.size() && word(text[end])) { ++end; }
						out += token(text.substr(i, end - i), context);
						i = end;
					}
					else if (std::isdigit(static_cast<unsigned char>(c)) != 0 || c == '.')
					{
						// a number (3.5, 1e3) is passed over whole
						std::size_t end = i;
						while (end < text.size() && word(text[end])) { ++end; }
						out += text.substr(i, end - i);
						i = end;
					}
					else
					{
						out += c;
						++i;
					}
				}
				return out;
			}

		private:
			std::string token(const std::string& name, const Context& context) const
			{
				const auto dot = name.rfind('.');
				if (dot == std::string::npos)
				{
					if (!context.scene.empty())
					{
						const auto variables = sceneVariables.find(context.scene);
						if (variables != sceneVariables.end() && variables->second.count(name)) { return context.scene + "." + name; }
					}
					return name;
				}

				// A game variable written with a dot is that variable, whatever
				// object its first part might name.
				if (gameVariables.count(name)) { return name; }

				// One of the numbers every object has (ball.velocity.x): the
				// owner is all before it.
				if (const std::string live = liveNumberPart(name); !live.empty() && live.find('.') != std::string::npos)
				{
					const std::string liveOwner = object(name.substr(0, name.size() - live.size() - 1), context, true);
					if (all.count(liveOwner)) { return liveOwner + "." + live; }
				}

				const std::string owner = name.substr(0, dot);
				const std::string part = name.substr(dot);
				const std::string found = object(owner, context);
				if (all.count(found)) { return found + part; }

				// A scene's variable by its scene: wave2.pace
				const std::string scenePath = scene(owner, context);
				const auto variables = sceneVariables.find(scenePath);
				if (variables != sceneVariables.end() && variables->second.count(name.substr(dot + 1))) { return scenePath + part; }

				// A variable with a dot of its own (a holder's top.shape): the
				// owner is a shorter start (bag of bag.top.shape).
				for (auto at = name.rfind('.', dot - 1); at != std::string::npos && at > 0; at = name.rfind('.', at - 1))
				{
					const std::string shorter = object(name.substr(0, at), context, true);
					if (all.count(shorter)) { return shorter + name.substr(at); }
				}
				return name;
			}

			std::string endOfOnePath(const std::string& name, const std::set<std::string>& among, const Context& context, bool quiet) const
			{
				// The shortest path that ends with it: rock is playing.rock (the
				// rock of every scene) before playing.room1.rock.
				const std::vector<std::string>* ending = endingsOf(among, name);
				std::vector<std::string> found;
				std::size_t fewest = std::string::npos;
				for (const std::string& candidate : ending ? *ending : std::vector<std::string>{})
				{
					const auto dots = static_cast<std::size_t>(std::count(candidate.begin(), candidate.end(), '.'));
					if (dots < fewest) { found.clear(); fewest = dots; }
					if (dots == fewest) { found.push_back(candidate); }
				}
				if (found.size() == 1) { return found.front(); }
				if (found.size() > 1 && !quiet)
				{
					throw std::runtime_error(context.where + ": '" + name + "' could be " + listOf(found) + "; write the path of the one meant");
				}
				return name;
			}

		private:
			// Each set's paths by every ending after a dot (playing.room1.rock
			// under room1.rock and rock), made when first asked and again if
			// the set has grown: a lookup is then one search, not a pass over
			// every name.
			struct Endings
			{
				std::size_t madeFrom{ std::string::npos };
				std::map<std::string, std::vector<std::string>, std::less<>> byEnding;
			};
			mutable std::map<const std::set<std::string>*, Endings> endings;

			const std::vector<std::string>* endingsOf(const std::set<std::string>& among, const std::string& name) const
			{
				Endings& kept = endings[&among];
				if (kept.madeFrom != among.size())
				{
					kept.byEnding.clear();
					for (const std::string& path : among)
					{
						for (std::size_t dot = path.find('.'); dot != std::string::npos; dot = path.find('.', dot + 1))
						{
							kept.byEnding[path.substr(dot + 1)].push_back(path);
						}
					}
					kept.madeFrom = among.size();
				}
				const auto found = kept.byEnding.find(name);
				return found == kept.byEnding.end() ? nullptr : &found->second;
			}
		};

		class Resolver
		{
		public:
			explicit Resolver(const Names& names) : names_(names) {}

			void value(WrittenValue& value, const Context& context) const
			{
				switch (value.kind)
				{
				case WrittenValue::Kind::Asked:
				{
					std::vector<WrittenCondition> one{ *value.asks };
					conditions(one, context);
					value.asks = std::make_shared<const WrittenCondition>(std::move(one.front()));
					break;
				}
				case WrittenValue::Kind::Expression:
				case WrittenValue::Kind::Centered:
					value.text = names_.expression(value.text, context);
					if (!value.offset.empty()) { value.offset = names_.expression(value.offset, context); }
					// <centered> holding an operation: its steps, below
					if (value.kind == WrittenValue::Kind::Expression || !value.operations) { break; }
					[[fallthrough]];
				case WrittenValue::Kind::Random:
					// with an operation end, its ends are an operation (below)
					if (!value.operations)
					{
						if (value.min.empty()) { break; } // <random from="pieces" />
						value.min = names_.expression(value.min, context);
						value.max = names_.expression(value.max, context);
						break;
					}
					[[fallthrough]];
				case WrittenValue::Kind::Formula:
					if (value.operations)
					{
						// The steps are shared with every copy of the value, so
						// this one gets steps of its own.
						auto operations = std::make_shared<std::vector<WrittenOperation>>(*value.operations);
						for (WrittenOperation& operation : *operations)
						{
							for (WrittenOperand& operand : operation.operands) { this->value(operand.value, context); }
						}
						value.operations = std::move(operations);
					}
					break;
				}
			}

			void commands(std::vector<WrittenCommand>& commands, const Context& context) const
			{
				for (WrittenCommand& command : commands)
				{
					const VerbNames names = namesOf(command);
					const auto rename = [&](std::string& name, Naming naming)
					{
						if (naming == Naming::Variable) { name = names_.variableTarget(name, context); }
						else if (naming != Naming::None) { name = names_.object(name, context); }
					};
					rename(command.object, names.object);
					rename(command.variable, names.variable);
					rename(command.into, names.into);
					rename(command.from, names.from);
					if (WrittenHunt* hunt = std::get_if<WrittenHunt>(&command.own))
					{
						hunt->partner = names_.object(hunt->partner, context);
						hunt->retreat = names_.object(hunt->retreat, context);
					}
					if (WrittenChase* chase = std::get_if<WrittenChase>(&command.own)) { chase->avoidObject = names_.object(chase->avoidObject, context); }
					if (WrittenFlock* flock = std::get_if<WrittenFlock>(&command.own))
					{
						for (WrittenFlock::Pull& pull : flock->pulls) { pull.object = names_.object(pull.object, context); }
					}
					if (WrittenSay* say = std::get_if<WrittenSay>(&command.own)) { pieces(say->pieces, context); }
					if (WrittenObey* obey = std::get_if<WrittenObey>(&command.own))
					{
						obey->word = names_.object(obey->word, context);
						obey->with = names_.object(obey->with, context);
					}
					command.scene = names_.scene(command.scene, context);
					if (!command.way.empty() && !context.scene.empty())
					{
						// Inside a scene, a way it does not have can only be a mistake.
						const auto ways = names_.sceneWays.find(context.scene);
						if (ways == names_.sceneWays.end() || !ways->second.count(command.way))
						{
							const std::vector<std::string> known = ways == names_.sceneWays.end() ? std::vector<std::string>{} : std::vector<std::string>(ways->second.begin(), ways->second.end());
							throw std::runtime_error(context.where + ": way=\"" + command.way + "\" is no way of scene '" + context.scene + "'" + didYouMean(command.way, known)
								+ (known.empty() ? std::string(" (it has no <ways>)") : ". Its ways are: " + listOf(known)));
						}
					}
					command.forEachValue([&](WrittenValue& each) { value(each, context); });
					// A condition in an action: its test and its commands.
					if (command.test)
					{
						command.test = std::make_shared<WrittenCondition>(*command.test);
						std::vector<WrittenCondition> one{ *command.test };
						conditions(one, context);
						*command.test = std::move(one.front());
						this->commands(command.test->commands, context);
						this->commands(command.test->unheld, context);
					}
				}
			}

			void pieces(std::vector<WrittenTextPiece>& pieces, const Context& context) const
			{
				for (WrittenTextPiece& piece : pieces)
				{
					value(piece.value, context);
					piece.object = names_.object(piece.object, context);
				}
			}

			void sprite(WrittenSprite& sprite, const Context& context) const
			{
				for (WrittenLine& line : sprite.lines)
				{
					value(line.from.x, context);
					value(line.from.y, context);
					value(line.to.x, context);
					value(line.to.y, context);
					if (line.thickness) { value(*line.thickness, context); }
				}
				for (WrittenPolygon& polygon : sprite.polygons)
				{
					for (WrittenVector2& point : polygon.points)
					{
						value(point.x, context);
						value(point.y, context);
					}
				}
				for (WrittenOutline& outline : sprite.outline)
				{
					if (outline.margin) { value(*outline.margin, context); }
					if (outline.radius) { value(*outline.radius, context); }
					for (WrittenOutline::Band& band : outline.bands)
					{
						if (band.thickness) { value(*band.thickness, context); }
						for (WrittenSprite& pattern : band.pattern) { this->sprite(pattern, context); }
					}
					for (auto& shape : outline.shapes) { this->sprite(shape.sprite, context); }
				}
				if (sprite.scale) { value(*sprite.scale, context); }
				if (sprite.svgRegion)
				{
					for (WrittenValue* part : { &sprite.svgRegion->x, &sprite.svgRegion->y, &sprite.svgRegion->width, &sprite.svgRegion->height }) { value(*part, context); }
				}
				for (WrittenValue* part : { &sprite.radius, &sprite.width, &sprite.height, &sprite.size, &sprite.thickness })
				{
					value(*part, context);
				}
				pieces(sprite.text, context);
				for (WrittenSprite::Ink& ink : sprite.inks) { value(ink.size, context); }
				if (sprite.page)
				{
					for (std::optional<WrittenValue>* part : { &sprite.page->width, &sprite.page->height, &sprite.page->gap, &sprite.page->apart, &sprite.page->rate })
					{
						if (*part) { value(**part, context); }
					}
				}
				if (!sprite.tetherFrom.empty()) { sprite.tetherFrom = names_.object(sprite.tetherFrom, context); }
				if (!sprite.tetherTo.empty()) { sprite.tetherTo = names_.object(sprite.tetherTo, context); }
			}

			void timers(std::vector<WrittenTimer>& timers, const Context& context) const
			{
				for (WrittenTimer& timer : timers)
				{
					value(timer.interval, context);
					commands(timer.commands, context);
				}
			}

			void conditions(std::vector<WrittenCondition>& conditions, const Context& context) const
			{
				for (WrittenCondition& condition : conditions)
				{
					condition.filterObject = names_.object(condition.filterObject, context);
					value(condition.threshold, context);
					if (condition.word) { condition.word->object = names_.object(condition.word->object, context); }
					this->conditions(condition.places, context);
					this->conditions(condition.parts, context);
					this->conditions(condition.inner, context);
					commands(condition.first, context);
					commands(condition.commands, context);
				}
			}

			void object(WrittenObject& object) const
			{
				const Context context{ object.ownerState, object.ownerScene, "object '" + object.name + "'" };

				sprite(object.sprite, context);
				for (WrittenSprite& look : object.looks)
				{
					sprite(look, context);
					commands(look.thenCommands, context);
					value(look.interval, context);
					for (WrittenValue& time : look.times) { value(time, context); }
					for (std::vector<WrittenCommand>& frame : look.frameCommands) { commands(frame, context); }
				}
				value(object.animation.interval, context);
				commands(object.animation.thenCommands, context);
				for (std::vector<WrittenCommand>& frame : object.animation.frameCommands) { commands(frame, context); }
				for (WrittenValue& time : object.animation.times) { value(time, context); }
				for (WrittenSprite& frame : object.animation.frames) { sprite(frame, context); }
				object.forEachValue([&](WrittenValue& each) { value(each, context); });
				timers(object.timers, context);

				WrittenCollisionData& collisions = object.writtenCollisionData;
				for (auto& edge : collisions.edges)
				{
					commands(edge.commands, context);
					for (EdgeGuard& guard : edge.guards) { conditions(guard.writtenCheck.parts, context); }
				}
				for (WrittenCollisionRule& rule : collisions.others)
				{
					rule.filterObject = names_.object(rule.filterObject, context);
					conditions(rule.check.parts, context);
					commands(rule.commands, context);
				}

				for (auto& [name, list] : object.action) { commands(list, context); }
				for (auto& [name, variable] : object.variable) { value(variable, context); }

				sprite(object.cell.slot, context);
				value(object.cell.gapBefore, context);
				value(object.cell.gapAbove, context);
				value(object.cell.drop, context);
				value(object.cell.tileWidth, context);
				value(object.cell.tileHeight, context);
				object.maze.map = names_.object(object.maze.map, context);
				for (auto& [character, piece] : object.shapePieces) { piece = names_.object(piece, context); }
				object.chain = names_.object(object.chain, context);
				object.trail = names_.object(object.trail, context);
				if (object.rider) { object.rider->field = names_.object(object.rider->field, context); }
				for (WrittenCheck& check : object.cell.checks) { commands(check.commands, context); }
				for (auto& [name, strength] : object.writtenPulls)
				{
					name = names_.object(name, context);
					value(strength, context);
				}
				object.seekTarget = names_.object(object.seekTarget, context);
				if (object.menu) { object.menu->pointer = names_.object(object.menu->pointer, context); }
				if (object.things) { object.things->holder = names_.object(object.things->holder, context); }
				if (object.dial) { object.dial->variable = names_.variableTarget(object.dial->variable, context); }
				object.shadowOf = names_.object(object.shadowOf, context);
			}

		private:
			const Names& names_;
		};
	}

	void takeStates(std::vector<WrittenState>& states)
	{
		for (std::size_t index = 0; index < states.size(); ++index)
		{
			WrittenState& state = states[index];
			if (state.from.empty()) { continue; }

			const std::string where = "state '" + state.name + "'";
			const auto earlier = std::find_if(states.begin(), states.begin() + static_cast<std::ptrdiff_t>(index),
				[&](const WrittenState& each) { return each.name == state.from; });
			if (earlier == states.begin() + static_cast<std::ptrdiff_t>(index))
			{
				throw std::runtime_error(where + ": from=\"" + state.from + "\" names no state before it");
			}
			if (!earlier->scenes.empty())
			{
				throw std::runtime_error(where + ": from=\"" + state.from + "\" names a state with scenes, and a copy of one is not built yet");
			}

			// Its objects are the earlier state's already, changed by its own
			// (load/merge, as the file was read).
			WrittenState made = *earlier;
			made.name = state.name;
			made.from = state.from;
			made.objects = std::move(state.objects);

			const auto add = [](std::vector<std::string>& to, const std::vector<std::string>& own)
			{
				for (const std::string& name : own)
				{
					if (std::find(to.begin(), to.end(), name) == to.end()) { to.push_back(name); }
				}
			};
			add(made.show, state.show);
			add(made.showStates, state.showStates);
			for (std::size_t moment = 0; moment < keyMoments.size(); ++moment)
			{
				for (const auto& [button, commands] : *state.keyMaps()[moment])
				{
					(*made.keyMaps()[moment])[button] = commands;
					if (const auto seats = state.seats.find(button); seats != state.seats.end()) { made.seats[button] = seats->second; }
					else { made.seats.erase(button); }
				}
			}
			for (const auto& [axis, commands] : state.axes)
			{
				made.axes[axis] = commands;
				if (const auto seats = state.axisSeats.find(axis); seats != state.axisSeats.end()) { made.axisSeats[axis] = seats->second; }
				else { made.axisSeats.erase(axis); }
			}
			made.conditions = mergedByName(earlier->conditions, state.conditions);
			made.computer = mergedByName(earlier->computer, state.computer);
			if (!state.computer.empty() || !state.computerPlays.empty())
			{
				made.computerSeat = state.computerSeat;
				made.computerPaced = state.computerPaced;
				made.computerPlays = state.computerPlays;
			}
			made.timers = mergedByName(earlier->timers, state.timers);
			made.told = mergedByName(earlier->told, state.told);
			made.talks.all = mergedByName(earlier->talks.all, state.talks.all);
			made.talks.box = state.talks.box.empty() ? earlier->talks.box : state.talks.box;
			made.talks.answers = state.talks.answers.empty() ? earlier->talks.answers : state.talks.answers;
			if (!state.music.empty()) { made.music = state.music; }
			if (state.darkness) { made.darkness = state.darkness; }
			made.scenes = std::move(state.scenes);

			state = std::move(made);
		}
	}

	namespace
	{
		// A state's objects and its scenes' added to all, each under its full
		// name, with the scene variables (and the scene each is read in) as they
		// are made.
		void layOutState(WrittenState& state, Names& names, std::vector<WrittenObject>& all, std::vector<std::pair<std::size_t, Context>>& sceneVariables,
			std::vector<std::pair<std::string, WrittenValue>>& variables)
		{
			const std::string where = "state '" + state.name + "'";
			const bool stateOwns = !state.objects.empty() || !state.scenes.empty();
			if (stateOwns && state.name.find('.') != std::string::npos)
			{
				throw std::runtime_error(where + ": a state that has objects or scenes has no dots in its name: they join the parts of a path");
			}

			std::map<std::string, Made> made;
			for (std::size_t index = 0; index < state.scenes.size(); ++index)
			{
				WrittenScene& scene = state.scenes[index];
				const std::string sceneWhere = where + " > scene '" + scene.name + "'";
				const std::string path = state.name + "." + scene.name;
				if (made.count(scene.name)) { throw std::runtime_error(where + ": has two scenes called '" + scene.name + "'"); }

				// Its objects are made already (load/merge); its variables are
				// those of the scene it is from=, its own over them.
				Made local;
				if (!scene.from.empty())
				{
					const auto from = made.find(scene.from);
					if (from == made.end()) { throw std::runtime_error(sceneWhere + ": from=\"" + scene.from + "\" names no scene before it"); }
					local = from->second;

					// Its ways, conditions and timers too: its own are added,
					// each in place of the one of the same name, if there is one.
					const WrittenScene& earlier = *std::find_if(state.scenes.begin(), state.scenes.begin() + static_cast<std::ptrdiff_t>(index),
						[&](const WrittenScene& each) { return each.name == scene.from; });
					std::vector<std::pair<std::string, std::string>> ways = earlier.ways;
					for (const auto& way : scene.ways)
					{
						const auto existing = std::find_if(ways.begin(), ways.end(), [&](const auto& each) { return each.first == way.first; });
						if (existing != ways.end()) { existing->second = way.second; }
						else { ways.push_back(way); }
					}
					scene.ways = std::move(ways);
					scene.conditions = mergedByName(earlier.conditions, scene.conditions);
					scene.timers = mergedByName(earlier.timers, scene.timers);
					scene.told = mergedByName(earlier.told, scene.told);
					if (!scene.darkness) { scene.darkness = earlier.darkness; }
				}

				for (const auto& [name, value] : scene.variables)
				{
					const auto& named = name;
					const auto existing = std::find_if(local.begin(), local.end(), [&](const auto& entry) { return entry.first == named; });
					if (existing != local.end()) { existing->second = value; }
					else { local.emplace_back(name, value); }
				}

				names.scenes.insert(path);
				names.sceneNumbers[path] = static_cast<int>(index) + 1;
				for (const auto& way : scene.ways) { names.sceneWays[path].insert(way.first); }
				for (const auto& [name, value] : local)
				{
					names.sceneVariables[path].insert(name);
					sceneVariables.emplace_back(variables.size(), Context{ state.name, path, sceneWhere + " > <variable name=\"" + name + "\">" });
					variables.emplace_back(path + "." + name, value);
				}

				// Moved, not copied: the scene's list is cleared below.
				for (WrittenObject& object : scene.objects)
				{
					// Each name it has inside its scene is also a name in its
					// state for the same thing in every scene (playing.rock), so
					// the state's own rules can say rock and mean whichever is
					// in play.
					std::vector<std::string> acrossScenes{ state.name + "." + object.name };
					if (!object.groupName.empty()) { acrossScenes.push_back(state.name + "." + object.groupName); }
					for (const std::string& group : object.outerGroups) { acrossScenes.push_back(state.name + "." + group); }

					qualify(object, path + ".");
					object.outerGroups.insert(object.outerGroups.end(), acrossScenes.begin(), acrossScenes.end());
					object.ownerState = state.name;
					object.ownerScene = path;
					all.push_back(std::move(object));
				}
				made[scene.name] = std::move(local);
			}

			// Moved, not copied: the state's list is cleared just below.
			for (WrittenObject& object : state.objects)
			{
				qualify(object, state.name + ".");
				object.ownerState = state.name;
				all.push_back(std::move(object));
			}

			// Laid out: what is left of them is the scenes' names, conditions and timers.
			// Swapped away, not cleared, to give back their room: a big map's
			// is megabytes.
			std::vector<WrittenObject>().swap(state.objects);
			for (WrittenScene& scene : state.scenes) { std::vector<WrittenObject>().swap(scene.objects); }
		}

		// Every name, and no name twice where both can be seen.
		void checkOwnNames(const std::vector<WrittenObject>& all, Names& names, const std::set<std::string>& gameNames)
		{
			std::map<std::string, std::string> objectOwners;
			for (const WrittenObject& object : all)
			{
				names.objects.insert(object.name);
				names.all.insert(object.name);
				if (!object.groupName.empty()) { names.all.insert(object.groupName); }
				names.all.insert(object.outerGroups.begin(), object.outerGroups.end());
				if (!objectOwners.emplace(object.name, object.ownerScene.empty() ? object.ownerState : object.ownerScene).second && !object.ownerState.empty())
				{
					throw std::runtime_error("object '" + object.name + "': there are two objects of that name");
				}
			}
			for (const WrittenObject& object : all)
			{
				if (object.ownerState.empty()) { continue; }

				const std::string owner = object.ownerScene.empty() ? object.ownerState : object.ownerScene;
				std::vector<std::string> own{ object.name };
				if (!object.groupName.empty()) { own.push_back(object.groupName); }
				for (const std::string& group : object.outerGroups)
				{
					if (group.compare(0, owner.size() + 1, owner + ".") == 0) { own.push_back(group); }
				}
				for (const std::string& name : own)
				{
					const std::string local = name.substr(owner.size() + 1);
					const bool inScene = !object.ownerScene.empty();
					if (inScene && std::any_of(all.begin(), all.end(), [&](const WrittenObject& other)
						{
							return other.ownerScene.empty() && other.ownerState == object.ownerState
								&& other.named(object.ownerState + "." + local);
						}))
					{
						throw std::runtime_error("scene '" + owner + "': its '" + local + "' and state '" + object.ownerState + "''s '" + local + "' would both be '" + local + "' inside it; give one another name");
					}
					if (gameNames.count(local))
					{
						throw std::runtime_error(std::string(inScene ? "scene '" : "state '") + owner + "': its '" + local + "' and the game's '" + local + "' would both be '" + local + "' inside it; give one another name");
					}
				}
			}
			for (const std::string& scene : names.scenes)
			{
				if (names.all.count(scene)) { throw std::runtime_error("scene '" + scene + "': an object of the state has the same name; give one another name"); }
			}
		}

		// Every name used, written out in full where it is used.
		void resolveNames(GameData& data, const Names& names, std::vector<WrittenObject>& all, const std::vector<std::pair<std::size_t, Context>>& sceneVariables)
		{
			const Resolver resolve(names);
			const auto nameAmount = [&](std::optional<WrittenDarkness>& darkness, const Context& context)
			{
				if (!darkness || darkness->amount.find_first_not_of("0123456789.") == std::string::npos) { return; }
				darkness->amount = names.variableTarget(darkness->amount, context);
			};
			for (WrittenObject& object : all) { resolve.object(object); }
			for (const auto& [index, context] : sceneVariables) { resolve.value(data.variables[index].second, context); }

			for (WrittenState& state : data.states)
			{
				const Context context{ state.name, {}, "state '" + state.name + "'" };
				for (std::string& shown : state.show) { shown = names.object(shown, context); }
				for (auto* keys : state.keyMaps())
				{
					for (auto& [button, list] : *keys) { resolve.commands(list, context); }
				}
				for (auto& [axis, list] : state.axes) { resolve.commands(list, context); }
				resolve.conditions(state.conditions, context);
				resolve.conditions(state.computer, context);
				resolve.timers(state.timers, context);
				for (WrittenTold& told : state.told) { resolve.commands(told.commands, context); }
				for (WrittenTalks::Talk& talk : state.talks.all) { resolve.commands(talk.commands, context); }
				state.talks.box = names.object(state.talks.box, context);
				state.talks.answers = names.object(state.talks.answers, context);
				nameAmount(state.darkness, context);
				for (WrittenScene& scene : state.scenes)
				{
					const std::string path = state.name + "." + scene.name;
					const Context inScene{ state.name, path, "state '" + state.name + "' > scene '" + scene.name + "'" };
					resolve.conditions(scene.conditions, inScene);
					resolve.timers(scene.timers, inScene);
					for (WrittenTold& told : scene.told) { resolve.commands(told.commands, inScene); }
					nameAmount(scene.darkness, inScene);
				}
			}

			const Context game{ {}, {}, "the game's <paths>" };
			for (WrittenPath& path : data.paths)
			{
				for (WrittenPathStep& step : path.steps)
				{
					resolve.value(step.x, game);
					resolve.value(step.y, game);
					for (auto* each : { &step.bend, &step.tiles, &step.seconds })
					{
						if (*each) { resolve.value(**each, game); }
					}
					resolve.commands(step.commands, game);
				}
			}
		}
	}

	// The choices of a menu that is a talk's answers hold the words of one
	// each, and wait until there are any. A place of <things> that is a text
	// holds what its thing is called.
	static void holdAnswers(GameData& data)
	{
		for (WrittenObject& object : data.objects)
		{
			if (object.things && object.sprite.kind == "text" && !object.words) { object.words = WrittenObject::WrittenWords{}; }
		}
		for (const WrittenState& state : data.states)
		{
			if (state.talks.answers.empty()) { continue; }
			for (WrittenObject& object : data.objects)
			{
				if (object.groupName != state.talks.answers) { continue; }
				object.isVisible = false;
				if (!object.words) { object.words = WrittenObject::WrittenWords{}; }
			}
		}
	}

	static void layOutNames(GameData& data);

	void layOutScenes(GameData& data)
	{
		layOutNames(data);
		holdAnswers(data);
	}

	static void layOutNames(GameData& data)
	{
		const bool owns = std::any_of(data.states.begin(), data.states.end(), [](const WrittenState& state)
			{
				return !state.objects.empty() || !state.scenes.empty();
			});
		if (!owns) { return; }

		Names names;
		for (const auto& variable : data.variables) { names.gameVariables.insert(variable.first); }
		const std::set<std::string> gameNames = namesOf(data.objects);

		// The game's own objects first, then each state's, with the scene
		// variables (and the scene each is read in) as they are made.
		std::vector<WrittenObject> all = std::move(data.objects);
		std::vector<std::pair<std::size_t, Context>> sceneVariables;
		std::size_t count = all.size();
		for (const WrittenState& state : data.states)
		{
			count += state.objects.size();
			for (const WrittenScene& scene : state.scenes) { count += scene.objects.size(); }
		}
		all.reserve(count);

		for (WrittenState& state : data.states) { layOutState(state, names, all, sceneVariables, data.variables); }

		checkOwnNames(all, names, gameNames);
		resolveNames(data, names, all, sceneVariables);
		data.objects = std::move(all);
	}
}
