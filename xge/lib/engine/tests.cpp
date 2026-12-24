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
#include "play/verbs.h"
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
			Play(const std::string& gameFile, XmlBackend backend, const MapRows& begin, float stepSeconds) :
				game(readGame(gameFile, backend, begin)), engine(game, std::make_unique<NullWindow>(game.getWindowDesc())), step(stepSeconds)
			{
				game.copyFrom(copiesOf(gameFile, backend, begin));
			}

			double seconds() const noexcept { return played; }

			void run(const TestStep& each)
			{
				switch (each.kind)
				{
				case TestStep::Kind::Tap:
					for (int time = 0; time < each.times; ++time)
					{
						engine.handleKeyPressed(keyOf(each));
						forward(step);
						engine.handleKeyReleased(keyOf(each));
						forward(step);
					}
					break;
				case TestStep::Kind::Press: engine.handleKeyPressed(keyOf(each)); break;
				case TestStep::Kind::Release: engine.handleKeyReleased(keyOf(each)); break;
				case TestStep::Kind::Wait: wait(each.seconds); break;
				case TestStep::Kind::Set: set(each); break;
				case TestStep::Kind::Die: takeOut(each.object); break;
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
				const Name wanted = game.fullName(Name::of(name));
				std::vector<const Object*> found;
				for (const Object& object : game.getCurrentObjects())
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
				for (const Object& object : game.getCurrentObjects())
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
				const float value = valueOf(each.value);
				if (each.object.empty())
				{
					const VariableName target = split(each.variable);
					setNumber(objectNamed(target.owner), target.variable, value);
					return;
				}
				for (const Object* member : objectsNamed(each.object)) { setNumber(*member, each.variable, value); }
			}

			void setNumber(const Object& object, const std::string& variable, float value)
			{
				if (!numberOf(game.parts(), object, variable) || !game.setNumber(VariableName{ object.name, variable }, value))
				{
					throw std::runtime_error("'" + object.name.str() + "' has no number named '" + variable + "' to set");
				}
			}

			void takeOut(const std::string& name)
			{
				for (const Object* found : objectsNamed(name)) { die(*game.find(found->id), game.parts()); }
			}

			// Looked at now and then after each step of its <within> or <for>.
			void expect(const TestStep& each)
			{
				const double end = played + each.seconds;
				while (true)
				{
					const std::string wrong = whatIsWrong(each);
					if (wrong.empty() && !each.throughout) { return; }
					const bool last = end - played <= 1e-4;
					if (!wrong.empty() && (each.throughout || last)) { throw std::runtime_error(wrong); }
					if (last) { return; }
					forward(std::min(step, static_cast<float>(end - played)));
				}
			}

			// What an <expect> finds in place of what it says; "" when it holds.
			std::string whatIsWrong(const TestStep& each)
			{
				switch (each.kind)
				{
				case TestStep::Kind::State: return wrongState(each.name);
				case TestStep::Kind::Compared: return each.total == Total::None ? wrongNumber(each) : wrongTotal(each);
				case TestStep::Kind::Map: return wrongMap(each);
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
				for (const Object* object : objectsOf(each))
				{
					const std::optional<float> number = numberIn(*object, each.variable);
					if (!number) { continue; }
					if (compares(each.compare, *number, against)) { return {}; }
					found += (found.empty() ? "" : ", ") + written(*number);
				}
				if (found.empty()) { throw std::runtime_error("'" + each.object + "' has no number named '" + each.variable + "'"); }
				return each.object + "." + each.variable + " is " + found + (each.value.kind == TestNumber::Kind::Number ? std::string{} : ", compared with " + written(against));
			}

			bool isOnScreen(const Object& object) { return game.isShown(object) || game.isStill(object); }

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
						const std::optional<float> found = numberIn(*object, each.variable);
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
				if (compares(each.compare, total, against)) { return {}; }
				static const std::map<Total, std::string> said{
					{ Total::Count, "count" }, { Total::Sum, "sum" }, { Total::Highest, "highest" }, { Total::Lowest, "lowest" } };
				return "the " + said.at(each.total) + " of " + each.object + (each.variable.empty() ? "" : "." + each.variable) + " is " + written(total);
			}

			// Whether a map's whole name (playing.board) is, or ends, this one.
			static bool isMap(const std::string& whole, const std::string& name)
			{
				return whole == name || (whole.size() > name.size() && whole.compare(whole.size() - name.size() - 1, std::string::npos, "." + name) == 0);
			}

			// The map as rows: each cell the character of the piece on it, '.'
			// for one with none. What is no cell (a gap, a line drawn between
			// two) is as the test writes it.
			std::vector<std::string> rowsNow(const std::string& map, const std::vector<std::string>& expected)
			{
				std::vector<std::string> rows;
				for (const Object& object : game.getCurrentObjects())
				{
					const Object::MapPlace& on = game.mapOf(object);
					if (!object.onCells || !isMap(on.name.str(), map)) { continue; }
					if (on.stack > 1) { throw std::runtime_error("map '" + map + "' has several pieces to a cell, which rows cannot say"); }
					if (rows.empty()) { rows = emptyRows(on, expected); }
					if (!object.exists || !isOnScreen(object)) { continue; }
					const int column = static_cast<int>(std::lround(game.place(object).column));
					const int row = static_cast<int>(std::lround(game.place(object).row));
					if (on.character == '\0' || !on.isCell(column, row)) { continue; }
					rows[static_cast<std::size_t>(row - 1)][static_cast<std::size_t>(column - 1)] = on.character;
				}
				if (rows.empty()) { throw std::runtime_error("the game has no map of cells named '" + map + "'"); }
				return rows;
			}

			static std::vector<std::string> emptyRows(const Object::MapPlace& map, const std::vector<std::string>& expected)
			{
				std::vector<std::string> rows(static_cast<std::size_t>(map.rows), std::string(static_cast<std::size_t>(map.columns), '.'));
				for (std::size_t row = 0; row < rows.size() && row < expected.size(); ++row)
				{
					for (std::size_t column = 0; column < rows[row].size() && column < expected[row].size(); ++column)
					{
						if (!map.isCell(static_cast<int>(column) + 1, static_cast<int>(row) + 1)) { rows[row][column] = expected[row][column]; }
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

			std::string wrongLook(const TestStep& each)
			{
				std::vector<std::string> looks;
				std::string found;
				for (const Object* object : objectsOf(each))
				{
					for (const auto& look : object->looks.all()) { looks.push_back(look.name); }
					if (object->lookName() == each.name) { return {}; }
					const std::string shows = "'" + std::string(object->lookName()) + "'";
					if (found.find(shows) == std::string::npos) { found += (found.empty() ? "" : ", ") + shows; }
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
				const std::vector<const Object*> objects = objectsOf(each);
				const bool shown = std::any_of(objects.begin(), objects.end(), [&](const Object* object) { return isOnScreen(*object); });
				if (shown == (each.kind == TestStep::Kind::Shown)) { return {}; }
				return each.object + (shown ? " is on the screen" : " is not on the screen");
			}
		};

		// The maps a test begins from: those of the test it is from, its own
		// in place of one of the same name.
		MapRows beginOf(const GameTest& test, const std::map<std::string, const GameTest*>& byName)
		{
			MapRows begin = test.begin;
			if (!test.from.empty()) { begin.merge(beginOf(*byName.at(test.from), byName)); }
			return begin;
		}

		// A test's steps after those of the test it is from.
		std::vector<TestStep> stepsOf(const GameTest& test, const std::map<std::string, const GameTest*>& byName)
		{
			std::vector<TestStep> steps;
			if (!test.from.empty()) { steps = stepsOf(*byName.at(test.from), byName); }
			steps.insert(steps.end(), test.steps.begin(), test.steps.end());
			return steps;
		}

		// What went wrong in a play of the steps, "" when all of them held.
		std::string problemIn(Play& play, const std::vector<TestStep>& steps, const std::vector<std::string>& lines)
		{
			for (const TestStep& step : steps)
			{
				try { play.run(step); }
				catch (const std::exception& error)
				{
					std::ostringstream problem;
					problem.precision(3);
					problem << "line " << step.line << ", " << play.seconds() << " seconds in: ";
					if (step.line > 0 && static_cast<std::size_t>(step.line) <= lines.size()) { problem << lines[static_cast<std::size_t>(step.line) - 1]; }
					problem << "\n" << error.what();
					return problem.str();
				}
			}
			return {};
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
				try
				{
					Play play(gameFile, backend, beginOf(test, byName), pace.step);
					result.problem = problemIn(play, stepsOf(test, byName), tests.lines);
				}
				catch (const std::exception& error) { result.problem = error.what(); }
			}
			if (!result.problem.empty()) { failed.insert(test.name); }
			results.push_back(std::move(result));
		}
		return results;
	}
}
