// testplay.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

#include "engine/testplay.h"

#include "audio/audio.h"
#include "engine/engine.h"
#include "engine/keys.h"
#include "game/game.h"
#include "game/random.h"
#include "load/check.h"
#include "load/reading.h"
#include "load/spelling.h"
#include "load/xml.h"
#include "picture/color.h"
#include "play/executor.h"
#include "play/verbs.h"
#include "verbs/verb.h"
#include "window/null.h"

#include <algorithm>
#include <cmath>
#include <iomanip>
#include <memory>
#include <optional>
#include <set>
#include <sstream>
#include <stdexcept>

namespace xge
{
	namespace
	{
		constexpr float kHundredth = 0.01f;

		std::string written(float number)
		{
			std::ostringstream text;
			text << number;
			return text.str();
		}

		std::string writtenToHundredth(float number)
		{
			std::ostringstream text;
			text << std::round(number / kHundredth) * kHundredth;
			return text.str();
		}

		// A window nobody sees, over which a test's <point> moves the mouse.
		class PointedWindow : public NullWindow
		{
		public:
			PointedWindow(const WindowDesc& desc, const Controls& pointed) : NullWindow(desc), at(pointed) {}
			Controls controls() override { return at; }

		private:
			const Controls& at;
		};

		// Sound nobody hears, noting the name of each sound begun.
		class HeardAudio : public NullAudio
		{
		public:
			explicit HeardAudio(std::set<std::string>& names) : heard(names) {}
			void play(const std::string& name) override { heard.insert(name); }
			void loop(const std::string& name) override { heard.insert(name); }

		private:
			std::set<std::string>& heard;
		};

		// One play of the game, a test's steps done in it in order.
		class Play
		{
		public:
			explicit Play(const PlaySetup& setupOfIt, std::map<const TestStep*, Tally>& talliesOfIt) :
				setup(setupOfIt), tallies(talliesOfIt), step(setupOfIt.step), machine(std::make_unique<Machine>(setupOfIt, pointer, heard)) {}

			// Throws Stopped at the first step that does not hold.
			void run(const std::vector<TestStep>& steps)
			{
				for (const TestStep& each : steps)
				{
					try { act(each); }
					catch (const Stopped&) { throw; }
					catch (const std::exception& error) { throw Stopped(located(each, error.what())); }
				}
			}

			SeenThings seen()
			{
				SeenThings things{ { "the state", game().getCurrentState().name } };
				for (const Object& object : game().getCurrentObjects())
				{
					if (!object.exists) { continue; }
					const std::string name = object.name.str();
					things[name + " on the screen"] = isOnScreen(object) ? "yes" : "no";
					things[name + "'s look"] = object.lookName().str();
					for (const auto& [variable, number] : numbersOf(object)) { things[name + "." + variable] = writtenToHundredth(number); }
				}
				return things;
			}

		private:
			// The step that ended the play, said with its line.
			struct Stopped : std::runtime_error { using std::runtime_error::runtime_error; };
			// What an <expect> says is not so; any other error is one that
			// means nothing in this game (a name it has not).
			struct NotSo : std::runtime_error { using std::runtime_error::runtime_error; };

			// The game as it runs, all of it new after a <restart />.
			struct Machine
			{
				Machine(const PlaySetup& setup, const Controls& pointer, std::set<std::string>& heard) :
					game(readGame(setup.gameFile, setup.backend, setup.begin)),
					engine(game, std::make_unique<PointedWindow>(game.getWindowDesc(), pointer), std::make_unique<HeardAudio>(heard)),
					executor(game)
				{
					game.copyFrom(copiesOf(setup.gameFile, setup.backend, setup.begin));
					// The engine only notes where the controls are the first time.
					engine.handleControls(Controls{});
				}

				Game game;
				Engine engine;
				CommandExecutor executor;
			};

			const PlaySetup& setup;
			std::map<const TestStep*, Tally>& tallies;
			float step;
			Controls pointer;
			std::set<std::string> heard; // since the last step that was no <expect>
			std::unique_ptr<Machine> machine;
			double played{};
			std::map<std::string, std::map<std::string, float>> remembered;
			std::map<std::string, float> numbers; // remembered one by one

			Game& game() const noexcept { return machine->game; }
			Engine& engine() const noexcept { return machine->engine; }

			std::string located(const TestStep& each, const std::string& what) const
			{
				std::ostringstream problem;
				problem.precision(3);
				problem << "line " << each.line << ", " << played << " seconds in: ";
				if (each.line > 0 && static_cast<std::size_t>(each.line) <= setup.lines.size()) { problem << setup.lines[static_cast<std::size_t>(each.line) - 1]; }
				problem << "\n" << what;
				return problem.str();
			}

			static bool isExpect(const TestStep& each) noexcept { return each.kind >= TestStep::Kind::State; }

			void act(const TestStep& each)
			{
				if (!isExpect(each)) { heard.clear(); }
				switch (each.kind)
				{
				case TestStep::Kind::Tap: tap(keyOf(each), each.times); break;
				case TestStep::Kind::Press: engine().handleKeyPressed(keyOf(each)); break;
				case TestStep::Kind::Release: engine().handleKeyReleased(keyOf(each)); break;
				case TestStep::Kind::Point: point(valueOf(each.x), valueOf(each.y)); break;
				case TestStep::Kind::Wait: wait(each.seconds); break;
				case TestStep::Kind::Set: set(each); break;
				case TestStep::Kind::Die: takeOut(each.object); break;
				case TestStep::Kind::Lay: lay(each); break;
				case TestStep::Kind::Verb: doVerb(*each.verb); break;
				case TestStep::Kind::Remember: remember(each); break;
				case TestStep::Kind::Restart: restart(); break;
				case TestStep::Kind::Repeat: repeat(each); break;
				case TestStep::Kind::Condition: run(whatIsWrong(each.asked.front()).empty() ? each.steps : each.otherwise); break;
				default: expect(each); break;
				}
			}

			void tap(KeyCode key, int times)
			{
				for (int time = 0; time < times; ++time)
				{
					engine().handleKeyPressed(key);
					forward(step);
					engine().handleKeyReleased(key);
					forward(step);
				}
			}

			void point(float x, float y)
			{
				pointer.pointerInside = true;
				pointer.pointerX = x;
				pointer.pointerY = y;
				engine().handleControls(pointer);
			}

			// The program closed and started again: only what the game keeps is left.
			void restart()
			{
				std::stringstream kept;
				game().saveKept(kept);
				pointer = Controls{};
				machine = std::make_unique<Machine>(setup, pointer, heard);
				game().loadKept(kept);
			}

			// The steps over and over until what is asked is so, looked at
			// before each round, or for so many seconds. A round that takes no time lasts one step.
			void repeat(const TestStep& each)
			{
				constexpr double longest = 600.0;
				const TestStep* const until = each.asked.empty() ? nullptr : &each.asked.front();
				const double most = !until ? each.seconds : until->seconds > 0.0 ? until->seconds : longest;
				const double start = played;
				while (true)
				{
					const std::string wrong = until ? whatIsWrong(*until) : std::string{};
					if (until && wrong.empty()) { return; }
					if (played - start >= most - 1e-4)
					{
						if (!until) { return; }
						throw NotSo("after " + written(static_cast<float>(most)) + " seconds of it, " + wrong);
					}
					const double before = played;
					run(each.steps);
					if (played - before < 1e-9) { forward(step); }
				}
			}

			// An action nothing named has is a mistake in the test, not a step that does nothing.
			static void wantAction(const std::vector<const Object*>& objects, const std::string& called, const std::string& action)
			{
				std::vector<std::string> names;
				for (const Object* object : objects)
				{
					for (const auto& entry : object->kind->action) { names.push_back(entry.first); }
				}
				if (std::find(names.begin(), names.end(), action) == names.end())
				{
					throw std::runtime_error("'" + called + "' has no action named '" + action + "'" + didYouMean(action, names));
				}
			}

			// One of the games' own verbs, done as a state's list would do it.
			void doVerb(const WrittenCommand& said)
			{
				WrittenCommand command = said;
				const VerbNames names = namesOf(command);
				const auto makeWhole = [&](std::string& name, Naming naming)
				{
					if (!name.empty() && (naming == Naming::Object || naming == Naming::OneObject)) { name = game().fullName(Name::of(name)); }
				};
				makeWhole(command.object, names.object);
				makeWhole(command.into, names.into);
				makeWhole(command.from, names.from);
				if (!command.scene.empty()) { command.scene = sceneNamed(command.scene).str(); }
				if (!command.object.empty())
				{
					const std::vector<const Object*> objects = objectsNamed(command.object);
					if (command.verb == "become" && !command.sprite.empty()) { wantLook(objects, command.object, command.sprite); }
					if (command.verb == "trigger") { wantAction(objects, command.object, command.action); }
				}
				const Command made = makeCommand(command, [&](const WrittenValue& value)
				{
					return game().evaluateNow(withNumbers(value), "<" + command.verb + ">");
				});
				if (!machine->executor.run(made, Doer{})) { throw std::runtime_error("the game refuses it"); }
				game().settleSpawns(); // what it made is there for the next step
			}

			// Every digit of it, to be read back as the same number.
			static std::string writtenWhole(float number)
			{
				std::ostringstream text;
				text << std::setprecision(9) << number;
				return text.str();
			}

			// The value with each name in it, a remembered one too, as the number it is now.
			WrittenValue withNumbers(WrittenValue value)
			{
				const auto known = [&](std::string& text) { if (isName(text, true)) { text = writtenWhole(valueNamed(text)); } };
				for (std::string* const text : { &value.text, &value.min, &value.max }) { known(*text); }
				if (value.operations)
				{
					std::vector<WrittenOperation> own = *value.operations;
					for (WrittenOperation& operation : own)
					{
						for (WrittenOperand& operand : operation.operands) { operand.value = withNumbers(operand.value); }
					}
					value.operations = std::make_shared<const std::vector<WrittenOperation>>(std::move(own));
				}
				return value;
			}

			void forward(float length)
			{
				engine().input();
				engine().update(length);
				played += static_cast<double>(length);
			}

			void wait(double length)
			{
				const double end = played + length;
				while (end - played > 1e-4) { forward(std::min(step, static_cast<float>(end - played))); }
			}

			void remember(const TestStep& each)
			{
				if (each.object.empty()) { numbers[each.name] = valueOf(each.value); }
				else { remembered[each.name] = numbersOf(objectNamed(each.object)); }
			}

			// A scene's whole name (playing.wave2) for its own: that of the
			// state the game is in before another's.
			Name sceneNamed(const std::string& name) const
			{
				std::vector<std::string> names;
				Name found;
				for (const State& state : game().getStates())
				{
					for (const Scene& scene : state.scenes)
					{
						names.push_back(scene.name.str());
						const bool wanted = scene.name.str() == name || scene.name.str() == state.name + "." + name;
						if (wanted && (found.empty() || state.name == game().getCurrentState().name)) { found = scene.name; }
					}
				}
				if (found.empty()) { throw std::runtime_error("the game has no scene named '" + name + "'" + didYouMean(name, names)); }
				return found;
			}

			static KeyCode keyOf(const TestStep& each)
			{
				const KeyCode key = keyCodeFromString(each.name);
				if (key == KeyCode::Unknown) { throw std::runtime_error("there is no key named '" + each.name + "'" + didYouMean(each.name, keyNames())); }
				return key;
			}

			Object& objectNamed(const std::string& name)
			{
				Object* const found = game().find(Name::of(name));
				if (!found) { throw std::runtime_error("there is no object named '" + name + "'" + didYouMean(name, objectNames(game().getCurrentObjects()))); }
				return *found;
			}

			// Every object a name is of: itself, or a group's members.
			std::vector<const Object*> objectsNamed(const std::string& name)
			{
				const Name wanted = game().fullName(Name::of(name));
				std::vector<const Object*> found;
				for (const Object& object : game().getCurrentObjects())
				{
					if (object.exists && object.named(wanted)) { found.push_back(&object); }
				}
				if (found.empty()) { found.push_back(&objectNamed(name)); }
				return found;
			}

			// What an <expect> is about: its object, group or class.
			std::vector<const Object*> objectsOf(const TestStep& each)
			{
				if (!each.byClass) { return objectsNamed(each.object); }
				const Name wanted = Name::of(each.object);
				std::vector<const Object*> found;
				bool any = false;
				for (const Object& object : game().getCurrentObjects())
				{
					if (!(object.objClass == wanted)) { continue; }
					any = true;
					if (object.exists) { found.push_back(&object); }
				}
				if (!any) { throw std::runtime_error("nothing is of class '" + each.object + "'"); }
				return found;
			}

			std::optional<float> numberIn(const Object& object, const std::string& variable) const
			{
				if (const std::optional<float> number = numberOf(game().parts(), object, variable)) { return number; }
				if (variable == "width") { return object.size.x; }
				if (variable == "height") { return object.size.y; }
				return std::nullopt;
			}

			std::map<std::string, float> numbersOf(const Object& object) const
			{
				std::map<std::string, float> all{ { "width", object.size.x }, { "height", object.size.y } };
				for (const std::string& name : livePartNames())
				{
					if (const std::optional<float> number = numberOf(game().parts(), object, name)) { all[name] = *number; }
				}
				for (const auto& [name, value] : object.variable) { all[name] = value; }
				return all;
			}

			// ball.velocity.x as the object and its number, and so tune.top.bell.
			VariableName split(const std::string& name)
			{
				const std::string part = liveNumberPart(name);
				const VariableName said = part.empty() || part.size() == name.size() ? VariableName::of(name) : VariableName{ name.substr(0, name.size() - part.size() - 1), part };
				std::string owner = said.owner.str();
				while (!game().find(Name::of(owner)))
				{
					if (isMissingCopy(owner)) { return said; }
					const std::size_t dot = owner.rfind('.');
					if (dot == std::string::npos) { return said; }
					owner.erase(dot);
				}
				return VariableName{ owner, name.substr(owner.size() + 1) };
			}

			float valueNamed(const std::string& name)
			{
				const std::size_t dot = name.find('.');
				if (dot == std::string::npos)
				{
					if (const auto kept = numbers.find(name); kept != numbers.end()) { return kept->second; }
					if (!game().hasVariable(name)) { throw std::runtime_error("the game has no variable named '" + name + "'"); }
					return game().getVariable(Name::of(name));
				}
				if (const auto kept = remembered.find(name.substr(0, dot)); kept != remembered.end())
				{
					const auto number = kept->second.find(name.substr(dot + 1));
					if (number == kept->second.end()) { throw std::runtime_error("'" + kept->first + "' has no number named '" + name.substr(dot + 1) + "'"); }
					return number->second;
				}
				const VariableName said = split(name);
				const std::optional<float> number = numberIn(objectNamed(said.owner), said.variable);
				if (!number) { throw std::runtime_error("'" + said.owner + "' has no number named '" + said.variable + "'"); }
				return *number;
			}

			float valueOf(const TestNumber& number)
			{
				if (number.kind == TestNumber::Kind::Number) { return number.number; }
				if (number.kind == TestNumber::Kind::Name) { return valueNamed(number.name); }
				if (number.kind == TestNumber::Kind::Random) { return randomBetween(valueOf(number.values.front()), valueOf(number.values.back())); }
				float value = valueOf(number.values.front());
				for (std::size_t i = 1; i < number.values.size(); ++i)
				{
					const float other = valueOf(number.values[i]);
					switch (number.kind)
					{
					case TestNumber::Kind::Add: value += other; break;
					case TestNumber::Kind::Subtract: value -= other; break;
					case TestNumber::Kind::Multiply: value *= other; break;
					default:
						if (other == 0.0f) { throw std::runtime_error("divides by 0"); }
						value /= other;
						break;
					}
				}
				return value;
			}

			// The word an object of <words> holds: <set variable="stone.1.word">BASIL</set>.
			bool setWord(Object& object, const std::string& variable, const TestNumber& value)
			{
				return variable == "word" && value.kind == TestNumber::Kind::Name && game().giveWord(object, value.name);
			}

			void set(const TestStep& each)
			{
				if (each.object.empty())
				{
					const VariableName target = split(each.variable);
					if (setWord(objectNamed(target.owner), target.variable, each.value)) { return; }
					setNumber(objectNamed(target.owner), target.variable, valueOf(each.value));
					return;
				}
				const float value = valueOf(each.value);
				for (const Object* member : objectsNamed(each.object)) { setNumber(*member, each.variable, value); }
			}

			void setNumber(const Object& object, const std::string& variable, float value)
			{
				if (!numberOf(game().parts(), object, variable) || !game().setNumber(VariableName{ object.name, variable }, value))
				{
					throw std::runtime_error("'" + object.name.str() + "' has no number named '" + variable + "' to set");
				}
			}

			void takeOut(const std::string& name)
			{
				for (const Object* found : objectsNamed(name)) { die(*game().find(found->id), game().parts()); }
			}

			// A card, a die: laid on a holder from wherever it lies.
			void lay(const TestStep& each)
			{
				Object& item = objectNamed(each.object);
				Object& into = holderNamed(each.into);
				if (!game().itemOf(item).is) { throw std::runtime_error("'" + each.object + "' is nothing a holder holds"); }
				if (!each.name.empty()) { wantLook({ &item }, each.object, each.name); }
				if (!game().holders().layItem(item, into, Name::of(each.name))) { throw std::runtime_error("the game refuses it"); }
			}

			Object& holderNamed(const std::string& name)
			{
				Object& found = objectNamed(name);
				if (!game().isHolder(found)) { throw std::runtime_error("'" + name + "' holds nothing"); }
				return found;
			}

			void expect(const TestStep& each)
			{
				if (!each.often)
				{
					look(each);
					return;
				}
				Tally& tally = tallies[&each];
				++tally.looked;
				try { look(each); }
				catch (const NotSo&) { return; }
				++tally.held;
			}

			// Looked at now and then after each step of its <within> or <for>.
			void look(const TestStep& each)
			{
				const double end = played + each.seconds;
				while (true)
				{
					const std::string wrong = whatIsWrong(each);
					if (wrong.empty() && !each.throughout) { return; }
					const bool last = end - played <= 1e-4;
					if (!wrong.empty() && (each.throughout || last)) { throw NotSo(wrong); }
					if (last) { return; }
					forward(std::min(step, static_cast<float>(end - played)));
				}
			}

			// What an <expect> finds in place of what it says; "" when it holds.
			// ember.2 of <spawn object="ember">, before it is there or once it is gone.
			bool isMissingCopy(const std::string& name)
			{
				const std::size_t dot = name.rfind('.');
				if (dot == std::string::npos || game().find(Name::of(name))) { return false; }
				const std::string number = name.substr(dot + 1);
				const bool numbered = !number.empty() && std::all_of(number.begin(), number.end(), [](char digit) { return digit >= '0' && digit <= '9'; });
				return numbered && game().find(Name::of(name.substr(0, dot)));
			}

			std::string whatIsWrong(const TestStep& each)
			{
				if (!each.byClass && !each.object.empty() && isMissingCopy(each.object))
				{
					return each.kind == TestStep::Kind::Hidden ? std::string{} : each.object + " is not in the game";
				}
				switch (each.kind)
				{
				case TestStep::Kind::State: return wrongState(each.name);
				case TestStep::Kind::Compared: return each.total == Total::None ? wrongNumber(each) : wrongTotal(each);
				case TestStep::Kind::Map: return wrongMap(each);
				case TestStep::Kind::Look: return wrongLook(each);
				case TestStep::Kind::Held: return wrongHolder(each);
				case TestStep::Kind::Scene: return wrongScene(each.name);
				case TestStep::Kind::Reads: return wrongWords(each);
				case TestStep::Kind::InFront: return wrongOrder(each);
				case TestStep::Kind::Mirrored: return wrongWay(each);
				case TestStep::Kind::Colored: return wrongColor(each);
				case TestStep::Kind::Sound: return wrongSound(each.name);
				case TestStep::Kind::Same: return wrongEnd(each.name);
				default: return wrongOnScreen(each);
				}
			}

			std::string wrongState(const std::string& name) const
			{
				std::vector<std::string> names;
				for (const State& state : game().getStates()) { names.push_back(state.name); }
				if (std::find(names.begin(), names.end(), name) == names.end()) { throw std::runtime_error("the game has no state named '" + name + "'" + didYouMean(name, names)); }
				const std::string now = game().getCurrentState().name;
				return now == name ? std::string{} : "the state is '" + now + "'";
			}

			std::string wrongScene(const std::string& name) const
			{
				const Name wanted = sceneNamed(name);
				const Name now = game().currentScene(Name::of(wanted.str().substr(0, wanted.str().find('.'))));
				return now == wanted ? std::string{} : "the scene is '" + now.str() + "'";
			}

			std::string wrongSound(const std::string& name) const
			{
				std::vector<std::string> names;
				for (const SoundDesc& sound : game().getSounds()) { names.push_back(sound.name); }
				if (std::find(names.begin(), names.end(), name) == names.end()) { throw std::runtime_error("the game has no sound named '" + name + "'" + didYouMean(name, names)); }
				if (heard.contains(name) || game().sounds().playing(name)) { return {}; }
				std::string found;
				for (const std::string& each : heard) { found += (found.empty() ? "'" : ", '") + each + "'"; }
				return found.empty() ? "no sound is played" : "played: " + found;
			}

			std::string wrongEnd(const std::string& test)
			{
				const SeenThings& then = setup.ends.at(test);
				const SeenThings now = seen();
				for (const auto& [name, thing] : now)
				{
					const auto other = then.find(name);
					if (other == then.end()) { return name + " is " + thing + "; there is none at the end of '" + test + "'"; }
					if (other->second != thing) { return name + " is " + thing + "; it is " + other->second + " at the end of '" + test + "'"; }
				}
				for (const auto& [name, thing] : then)
				{
					if (!now.contains(name)) { return "there is no " + name + "; it is " + thing + " at the end of '" + test + "'"; }
				}
				return {};
			}

			// The number of its own that is asked about, or how far its middle
			// is from the nearest one's on the screen.
			std::optional<float> askedOf(const Object& object, const TestStep& each)
			{
				if (each.distance.empty()) { return numberIn(object, each.variable); }
				std::optional<float> nearest;
				for (const Object* other : objectsNamed(each.distance))
				{
					if (other == &object || !isOnScreen(*other)) { continue; }
					const float away = lengthOf(middleOf(*other) - middleOf(object));
					nearest = nearest ? std::min(*nearest, away) : away;
				}
				if (!nearest) { throw NotSo(each.distance + " is not on the screen"); }
				return nearest;
			}

			static std::string askedName(const TestStep& each)
			{
				return !each.distance.empty() ? "'s distance from " + each.distance : each.variable.empty() ? "" : "." + each.variable;
			}

			std::string wrongNumber(const TestStep& each)
			{
				const float against = valueOf(each.value);
				std::string found;
				for (const Object* object : objectsOf(each))
				{
					const std::optional<float> number = askedOf(*object, each);
					if (!number) { continue; }
					if (comparesInTest(each.compare, *number, against)) { return {}; }
					found += (found.empty() ? "" : ", ") + written(*number);
				}
				if (found.empty()) { throw std::runtime_error("'" + each.object + "' has no number named '" + each.variable + "'"); }
				return each.object + askedName(each) + " is " + found + (each.value.kind == TestNumber::Kind::Number ? std::string{} : ", compared with " + written(against));
			}

			// Something the dark hides is not on the screen.
			bool isOnScreen(const Object& object) { return (game().isShown(object) || game().isStill(object)) && !object.dark.hidden; }

			// One number over all of them on the screen.
			std::string wrongTotal(const TestStep& each)
			{
				float total = 0.0f;
				float count = 0.0f;
				for (const Object* object : objectsOf(each))
				{
					if (!object->exists || !isOnScreen(*object)) { continue; }
					float number = 1.0f;
					if (each.total != Total::Count)
					{
						const std::optional<float> found = askedOf(*object, each);
						if (!found) { throw std::runtime_error("'" + object->name.str() + "' has no number named '" + each.variable + "'"); }
						number = *found;
					}
					if (each.total == Total::Highest && count > 0.0f) { total = std::max(total, number); }
					else if (each.total == Total::Lowest && count > 0.0f) { total = std::min(total, number); }
					else { total += number; }
					count += 1.0f;
				}
				const bool extreme = each.total == Total::Highest || each.total == Total::Lowest;
				if (extreme && count == 0.0f) { return each.object + " is not on the screen"; }
				const float against = valueOf(each.value);
				if (comparesInTest(each.compare, total, against)) { return {}; }
				static const std::map<Total, std::string> said{
					{ Total::Count, "count" }, { Total::Sum, "sum" }, { Total::Highest, "highest" }, { Total::Lowest, "lowest" } };
				return "the " + said.at(each.total) + " of " + each.object + askedName(each) + " is " + written(total);
			}

			// Whether a map's whole name (playing.board) is, or ends, this one.
			static bool isMap(const std::string& whole, const std::string& name)
			{
				return whole == name || (whole.size() > name.size() && whole.compare(whole.size() - name.size() - 1, std::string::npos, "." + name) == 0);
			}

			// The map as the game writes it, a character a tile: the piece's
			// on it, '.' for none. What is no cell (a gap, a line drawn
			// between two) is as the test writes it.
			std::vector<std::string> rowsNow(const std::string& map, const std::vector<std::string>& expected)
			{
				std::vector<std::string> rows;
				for (const Object& object : game().getCurrentObjects())
				{
					const Object::MapPlace& on = game().mapOf(object);
					if (!object.onCells || !isMap(on.name.str(), map)) { continue; }
					if (rows.empty()) { rows = emptyRows(on, expected); }
					if (!object.exists || !isOnScreen(object)) { continue; }
					const int column = static_cast<int>(std::lround(game().place(object).column));
					const int row = static_cast<int>(std::lround(game().place(object).row));
					if (on.character == '\0' || !on.isCell(column, row)) { continue; }
					const auto [x, y] = tileOf(object, on, column, row);
					rows.at(static_cast<std::size_t>(y)).at(static_cast<std::size_t>(x)) = on.character;
				}
				if (rows.empty()) { throw std::runtime_error("the game has no map of cells named '" + map + "'"); }
				return rows;
			}

			// How many tiles a cell of the map is, across and down.
			static std::pair<int, int> tilesOf(const Object::MapPlace& map) noexcept
			{
				return { map.stackAcross ? map.stack : 1, map.stackAcross ? 1 : map.stack };
			}

			// The tile (from 0) a piece in that cell is on: in a tall cell,
			// the one its middle is over.
			static std::pair<int, int> tileOf(const Object& object, const Object::MapPlace& map, int column, int row)
			{
				const auto [across, down] = tilesOf(map);
				const Vector2f inCell = middleOf(object) - map.middleOf(column, row) + map.tile * 0.5f;
				const int right = std::clamp(static_cast<int>(inCell.x / map.tile.x * static_cast<float>(across)), 0, across - 1);
				const int below = std::clamp(static_cast<int>(inCell.y / map.tile.y * static_cast<float>(down)), 0, down - 1);
				return { (column - 1) * across + right, (row - 1) * down + below };
			}

			static std::vector<std::string> emptyRows(const Object::MapPlace& map, const std::vector<std::string>& expected)
			{
				const auto [across, down] = tilesOf(map);
				std::vector<std::string> rows(static_cast<std::size_t>(map.rows * down), std::string(static_cast<std::size_t>(map.columns * across), '.'));
				for (std::size_t row = 0; row < rows.size() && row < expected.size(); ++row)
				{
					for (std::size_t column = 0; column < rows[row].size() && column < expected[row].size(); ++column)
					{
						if (!map.isCell(static_cast<int>(column) / across + 1, static_cast<int>(row) / down + 1)) { rows[row][column] = expected[row][column]; }
					}
				}
				return rows;
			}

			std::string wrongMap(const TestStep& each)
			{
				const std::vector<std::string> rows = rowsNow(each.name, each.rows);
				if (rows == each.rows) { return {}; }
				std::string found = "map " + each.name + " is";
				for (const std::string& row : rows) { found += "\n  " + row; }
				return found;
			}

			static void wantLook(const std::vector<const Object*>& objects, const std::string& name, const std::string& look)
			{
				std::vector<std::string> looks;
				for (const Object* object : objects)
				{
					for (const auto& each : object->looks.all()) { looks.push_back(each.name); }
				}
				if (std::find(looks.begin(), looks.end(), look) == looks.end())
				{
					throw std::runtime_error("'" + name + "' has no look named '" + look + "'" + didYouMean(look, looks));
				}
			}

			// "" when one of them is so, else what they are instead, each once.
			template <typename Thing, typename Wanted>
			static std::string unlessOne(const std::vector<const Object*>& objects, const Thing& thing, const Wanted& wanted)
			{
				std::string found;
				for (const Object* object : objects)
				{
					const std::string is = "'" + thing(*object) + "'";
					if (is == "'" + wanted + "'") { return {}; }
					if (found.find(is) == std::string::npos) { found += (found.empty() ? "" : ", ") + is; }
				}
				return found;
			}

			std::string wrongLook(const TestStep& each)
			{
				const std::vector<const Object*> objects = objectsOf(each);
				wantLook(objects, each.object, each.name);
				const std::string found = unlessOne(objects, [](const Object& object) { return object.lookName().str(); }, each.name);
				return found.empty() ? found : each.object + " shows " + found;
			}

			std::string wrongHolder(const TestStep& each)
			{
				const Object& wanted = objectNamed(each.name);
				if (!game().isHolder(wanted) && !game().isHand(wanted)) { throw std::runtime_error("'" + each.name + "' holds nothing"); }
				const auto holderOf = [&](const Object& object) { return game().holders().whereIs(object).str(); };
				const std::string found = unlessOne(objectsOf(each), holderOf, wanted.name.str());
				return found.empty() ? found : each.object + " is in " + found;
			}

			std::string wrongWords(const TestStep& each)
			{
				std::vector<const Object*> objects = objectsOf(each);
				std::erase_if(objects, [&](const Object* object) { return object->drawn.picture->kind != ShapeKind::Text; });
				if (objects.empty()) { throw std::runtime_error("'" + each.object + "' is no text"); }
				std::erase_if(objects, [&](const Object* object) { return !isOnScreen(*object); });
				if (objects.empty()) { return each.object + " is not on the screen"; }
				const std::string found = unlessOne(objects, [](const Object& object) { return object.drawn.picture->text; }, each.name);
				return found.empty() ? found : each.object + " reads " + found;
			}

			std::string wrongWay(const TestStep& each)
			{
				const std::vector<const Object*> objects = objectsOf(each);
				if (std::none_of(objects.begin(), objects.end(), [](const Object* object) { return object->mirror.on; })) { throw std::runtime_error("'" + each.object + "' has no <mirror>"); }
				const bool so = std::any_of(objects.begin(), objects.end(), [&](const Object* object) { return object->mirror.flipped == each.mirrored; });
				return so ? std::string{} : each.object + (each.mirrored ? " is not mirrored" : " is mirrored");
			}

			// Whether any of its picture is of that color.
			static bool shows(const Object& object, const Color& color)
			{
				if (!object.drawn.bitmap)
				{
					const Color own = colorFromName(object.drawn.picture->color.str());
					return own.r == color.r && own.g == color.g && own.b == color.b;
				}
				const Bitmap& picture = *object.drawn.bitmap;
				for (std::size_t at = 0; at + 3 < picture.rgba.size(); at += 4)
				{
					if (picture.rgba[at + 3] != 0 && picture.rgba[at] == color.r && picture.rgba[at + 1] == color.g && picture.rgba[at + 2] == color.b) { return true; }
				}
				return false;
			}

			std::string wrongColor(const TestStep& each)
			{
				if (!isColorName(each.name)) { throw std::runtime_error("there is no color named '" + each.name + "'" + didYouMean(each.name, colorNames())); }
				const Color color = colorFromName(each.name);
				const std::vector<const Object*> objects = objectsOf(each);
				const bool so = std::any_of(objects.begin(), objects.end(), [&](const Object* object) { return isOnScreen(*object) && shows(*object, color); });
				return so ? std::string{} : "nothing of " + each.object + " on the screen is " + each.name;
			}

			// Every one of them drawn after every one of the others.
			std::string wrongOrder(const TestStep& each)
			{
				TestStep others;
				others.object = each.behind;
				others.byClass = each.behindByClass;
				const std::vector<const Object*> front = objectsOf(each);
				const std::vector<const Object*> back = objectsOf(others);
				const Object* first = nullptr;
				const Object* coveredBy = nullptr;
				bool anyBehind = false;
				for (const Object* object : drawingOrder(game().getCurrentObjects(), [&](const Object& of) { return of.exists && isOnScreen(of); }))
				{
					if (!first && std::find(front.begin(), front.end(), object) != front.end()) { first = object; }
					if (std::find(back.begin(), back.end(), object) == back.end()) { continue; }
					anyBehind = true;
					if (first) { coveredBy = object; }
				}
				if (!first) { return each.object + " is not on the screen"; }
				if (!anyBehind) { return each.behind + " is not on the screen"; }
				return coveredBy ? first->name.str() + " is drawn under " + coveredBy->name.str() : std::string{};
			}

			// A group is shown when one of it is, and hidden when none is.
			std::string wrongOnScreen(const TestStep& each)
			{
				const std::vector<const Object*> objects = objectsOf(each);
				const bool shown = std::any_of(objects.begin(), objects.end(), [&](const Object* object) { return isOnScreen(*object); });
				if (shown == (each.kind == TestStep::Kind::Shown)) { return {}; }
				return each.object + (shown ? " is on the screen" : " is not on the screen");
			}
		};
	}

	bool comparesInTest(Compare compare, float number, float against)
	{
		const bool equal = std::abs(number - against) <= kHundredth;
		if (compare == Compare::Equal) { return equal; }
		if (compare == Compare::Unequal) { return !equal; }
		return passes(compare, number, against);
	}

	PlayEnd playSteps(const PlaySetup& setup, const std::vector<TestStep>& steps, std::map<const TestStep*, Tally>& tallies)
	{
		PlayEnd end;
		try
		{
			Play play(setup, tallies);
			play.run(steps);
			end.seen = play.seen();
		}
		catch (const std::exception& error) { end.problem = error.what(); }
		return end;
	}
}
