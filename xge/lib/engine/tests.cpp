// tests.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

#include "engine/tests.h"

#include "engine/engine.h"
#include "engine/keys.h"
#include "game/game.h"
#include "game/random.h"
#include "load/check.h"
#include "load/spelling.h"
#include "load/xml.h"
#include "window/null.h"

#include <algorithm>
#include <cmath>
#include <map>
#include <memory>
#include <optional>
#include <set>
#include <sstream>
#include <stdexcept>
#include <utility>

namespace xge
{
	namespace
	{
		// How far apart two numbers may be and still be equal: another
		// machine, or steps of another length, need not agree past it.
		constexpr float kHundredth = 0.01f;

		std::string written(float number)
		{
			std::ostringstream text;
			text << number;
			return text.str();
		}

		// The random numbers fixed while the tests play, then as they were.
		class SeedFor
		{
		public:
			explicit SeedFor(unsigned int seed) : before(fixedRandomSeed()) { fixRandomSeed(seed); }
			~SeedFor() { fixRandomSeed(before); }
			SeedFor(const SeedFor&) = delete;
			SeedFor& operator=(const SeedFor&) = delete;

		private:
			std::optional<unsigned int> before;
		};

		// One play of the game, a test's steps done in it in order.
		class Play
		{
		public:
			Play(const std::string& gameFile, XmlBackend backend, float stepSeconds) :
				game(readGame(gameFile, backend)), engine(game, std::make_unique<NullWindow>(game.getWindowDesc())), step(stepSeconds)
			{
				game.copyFrom(copiesOf(gameFile, backend));
			}

			double seconds() const noexcept { return played; }

			void run(const TestStep& each)
			{
				switch (each.kind)
				{
				case TestStep::Kind::Tap:
					engine.handleKeyPressed(keyOf(each));
					forward(step);
					engine.handleKeyReleased(keyOf(each));
					forward(step);
					break;
				case TestStep::Kind::Press: engine.handleKeyPressed(keyOf(each)); break;
				case TestStep::Kind::Release: engine.handleKeyReleased(keyOf(each)); break;
				case TestStep::Kind::Wait: wait(each.seconds); break;
				case TestStep::Kind::Set: set(each); break;
				case TestStep::Kind::Remember: remembered[each.name] = numbersOf(objectNamed(each.object)); break;
				default: expect(each); break;
				}
			}

		private:
			Game game;
			Engine engine;
			float step;
			double played{};
			std::map<std::string, std::map<std::string, float>> remembered;

			void forward(float length)
			{
				engine.input();
				engine.update(length);
				played += static_cast<double>(length);
			}

			void wait(double length)
			{
				const double end = played + length;
				while (end - played > 1e-4) { forward(std::min(step, static_cast<float>(end - played))); }
			}

			static KeyCode keyOf(const TestStep& each)
			{
				const KeyCode key = keyCodeFromString(each.name);
				if (key == KeyCode::Unknown) { throw std::runtime_error("there is no key named '" + each.name + "'" + didYouMean(each.name, keyNames())); }
				return key;
			}

			Object& objectNamed(const std::string& name)
			{
				Object* const found = game.find(Name::of(name));
				if (!found) { throw std::runtime_error("there is no object named '" + name + "'" + didYouMean(name, objectNames(game.getCurrentObjects()))); }
				return *found;
			}

			// Every object a name is of: itself, or a group's members.
			std::vector<const Object*> objectsNamed(const std::string& name)
			{
				const Name wanted = Name::of(name);
				std::vector<const Object*> found;
				for (const Object& object : game.getCurrentObjects())
				{
					if (object.exists && object.named(wanted)) { found.push_back(&object); }
				}
				if (found.empty()) { found.push_back(&objectNamed(name)); }
				return found;
			}

			std::optional<float> numberIn(const Object& object, const std::string& variable) const
			{
				if (const std::optional<float> number = numberOf(game.parts(), object, variable)) { return number; }
				if (variable == "width") { return object.size.x; }
				if (variable == "height") { return object.size.y; }
				return std::nullopt;
			}

			std::map<std::string, float> numbersOf(const Object& object) const
			{
				std::map<std::string, float> numbers{ { "width", object.size.x }, { "height", object.size.y } };
				for (const std::string& name : livePartNames())
				{
					if (const std::optional<float> number = numberOf(game.parts(), object, name)) { numbers[name] = *number; }
				}
				for (const auto& [name, value] : object.variable) { numbers[name] = value; }
				return numbers;
			}

			// ball.velocity.x as the object and its number.
			static VariableName split(const std::string& name)
			{
				const std::string part = liveNumberPart(name);
				return part.empty() || part.size() == name.size() ? VariableName::of(name) : VariableName{ name.substr(0, name.size() - part.size() - 1), part };
			}

			float valueNamed(const std::string& name)
			{
				const std::size_t dot = name.find('.');
				if (dot == std::string::npos)
				{
					if (!game.hasVariable(name)) { throw std::runtime_error("the game has no variable named '" + name + "'"); }
					return game.getVariable(Name::of(name));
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

			void set(const TestStep& each)
			{
				const VariableName target = split(each.variable);
				const Object& object = objectNamed(target.owner);
				if (!numberOf(game.parts(), object, target.variable) || !game.setNumber(VariableName{ object.name, target.variable }, valueOf(each.value)))
				{
					throw std::runtime_error("'" + target.owner + "' has no number named '" + target.variable + "' to set");
				}
			}

			// Looked at now and then after each step of its <within>.
			void expect(const TestStep& each)
			{
				const double end = played + each.seconds;
				while (true)
				{
					const std::string wrong = whatIsWrong(each);
					if (wrong.empty()) { return; }
					if (end - played <= 1e-4) { throw std::runtime_error(wrong); }
					forward(std::min(step, static_cast<float>(end - played)));
				}
			}

			// What an <expect> finds in place of what it says; "" when it holds.
			std::string whatIsWrong(const TestStep& each)
			{
				switch (each.kind)
				{
				case TestStep::Kind::State: return wrongState(each.name);
				case TestStep::Kind::Compared: return wrongNumber(each);
				case TestStep::Kind::Look: return wrongLook(each);
				default: return wrongOnScreen(each);
				}
			}

			std::string wrongState(const std::string& name) const
			{
				std::vector<std::string> names;
				for (const State& state : game.getStates()) { names.push_back(state.name); }
				if (std::find(names.begin(), names.end(), name) == names.end()) { throw std::runtime_error("the game has no state named '" + name + "'" + didYouMean(name, names)); }
				const std::string now = game.getCurrentState().name;
				return now == name ? std::string{} : "the state is '" + now + "'";
			}

			static bool compares(Compare compare, float number, float against)
			{
				const bool equal = std::abs(number - against) <= kHundredth;
				if (compare == Compare::Equal) { return equal; }
				if (compare == Compare::Unequal) { return !equal; }
				return passes(compare, number, against);
			}

			std::string wrongNumber(const TestStep& each)
			{
				const float against = valueOf(each.value);
				std::string found;
				for (const Object* object : objectsNamed(each.object))
				{
					const std::optional<float> number = numberIn(*object, each.variable);
					if (!number) { continue; }
					if (compares(each.compare, *number, against)) { return {}; }
					found += (found.empty() ? "" : ", ") + written(*number);
				}
				if (found.empty()) { throw std::runtime_error("'" + each.object + "' has no number named '" + each.variable + "'"); }
				return each.object + "." + each.variable + " is " + found + (each.value.kind == TestNumber::Kind::Number ? std::string{} : ", compared with " + written(against));
			}

			std::string wrongLook(const TestStep& each)
			{
				std::vector<std::string> looks;
				std::string found;
				for (const Object* object : objectsNamed(each.object))
				{
					for (const auto& look : object->looks.all()) { looks.push_back(look.name); }
					if (object->lookName() == each.name) { return {}; }
					found += (found.empty() ? "'" : ", '") + std::string(object->lookName()) + "'";
				}
				if (std::find(looks.begin(), looks.end(), each.name) == looks.end())
				{
					throw std::runtime_error("'" + each.object + "' has no look named '" + each.name + "'" + didYouMean(each.name, looks));
				}
				return each.object + " shows " + found;
			}

			// A group is shown when one of it is, and hidden when none is.
			std::string wrongOnScreen(const TestStep& each)
			{
				const std::vector<const Object*> objects = objectsNamed(each.object);
				const bool shown = std::any_of(objects.begin(), objects.end(), [&](const Object* object) { return game.isShown(*object) || game.isStill(*object); });
				if (shown == (each.kind == TestStep::Kind::Shown)) { return {}; }
				return each.object + (shown ? " is on the screen" : " is not on the screen");
			}
		};

		// A test's steps after those of the test it is from.
		std::vector<TestStep> stepsOf(const GameTest& test, const std::map<std::string, const GameTest*>& byName)
		{
			std::vector<TestStep> steps;
			if (!test.from.empty()) { steps = stepsOf(*byName.at(test.from), byName); }
			steps.insert(steps.end(), test.steps.begin(), test.steps.end());
			return steps;
		}
	}

	std::vector<TestResult> playTests(const GameTests& tests, const std::string& gameFile, XmlBackend backend, const TestPace& pace)
	{
		const SeedFor seed(pace.seed);
		std::map<std::string, const GameTest*> byName;
		for (const GameTest& test : tests.tests) { byName[test.name] = &test; }

		std::set<std::string> failed;
		std::vector<TestResult> results;
		for (const GameTest& test : tests.tests)
		{
			TestResult result{ test.name, test.says, {} };
			if (failed.count(test.from) > 0)
			{
				result.problem = "not played: it is from '" + test.from + "', which does not hold";
			}
			else
			{
				Play play(gameFile, backend, pace.step);
				for (const TestStep& step : stepsOf(test, byName))
				{
					try { play.run(step); }
					catch (const std::exception& error)
					{
						std::ostringstream problem;
						problem.precision(3);
						problem << "line " << step.line << ", " << play.seconds() << " seconds in: ";
						if (step.line > 0 && static_cast<std::size_t>(step.line) <= tests.lines.size()) { problem << tests.lines[static_cast<std::size_t>(step.line) - 1]; }
						problem << "\n" << error.what();
						result.problem = problem.str();
						break;
					}
				}
			}
			if (!result.problem.empty()) { failed.insert(test.name); }
			results.push_back(std::move(result));
		}
		return results;
	}
}
