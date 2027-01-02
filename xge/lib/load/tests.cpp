// tests.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

#include "load/tests.h"

#include "game/asking.h"
#include "load/reading.h"
#include "load/spelling.h"
#include "load/steps.h"
#include "load/xml.h"
#include "verbs/verb.h"

#include <algorithm>
#include <cstdlib>
#include <fstream>
#include <map>
#include <memory>
#include <set>
#include <string>
#include <utility>

namespace xge
{
	namespace
	{
		TestNumber readNumber(const XmlNode& node, const std::string& where)
		{
			static const std::map<std::string, TestNumber::Kind> operations{
				{ "add", TestNumber::Kind::Add }, { "subtract", TestNumber::Kind::Subtract },
				{ "multiply", TestNumber::Kind::Multiply }, { "divide", TestNumber::Kind::Divide },
				{ "random", TestNumber::Kind::Random } };

			TestNumber read;
			const std::string text = trim(node.getText());
			if (const std::unique_ptr<XmlNode> operation = node.getFirstChild())
			{
				const std::string here = where + " > <" + operation->getName() + ">";
				if (!text.empty()) { fail(here, "has '" + text + "' beside it; a number is text or one operation, not both"); }
				read.kind = operations.at(operation->getName());
				for (std::unique_ptr<XmlNode> value = operation->getFirstChild(); value; value = value->getNextSibling())
				{
					read.values.push_back(readNumber(*value, here));
				}
				return read;
			}
			if (isNumber(text))
			{
				read.number = std::strtof(text.c_str(), nullptr);
				return read;
			}
			if (!isName(text, true)) { fail(where, "'" + text + "' is not a number or a name; arithmetic is an operation, <subtract><value>ball.x</value><value>4</value></subtract>"); }
			read.kind = TestNumber::Kind::Name;
			read.name = text;
			return read;
		}

		std::vector<std::string> readRows(const XmlNode& node)
		{
			std::vector<std::string> rows;
			for (std::unique_ptr<XmlNode> child = node.getFirstChild(); child; child = child->getNextSibling())
			{
				if (child->getName() == "row") { rows.push_back(trim(child->getText())); }
			}
			return rows;
		}

		const std::map<std::string, Compare>& comparisons()
		{
			static const std::map<std::string, Compare> compares{
				{ "atleast", Compare::AtLeast }, { "atmost", Compare::AtMost }, { "above", Compare::Above },
				{ "below", Compare::Below }, { "equal", Compare::Equal }, { "unequal", Compare::Unequal } };
			return compares;
		}

		Often readOften(const XmlNode& node)
		{
			const std::unique_ptr<XmlNode> compared = node.getFirstChild();
			return { comparisons().at(compared->getName()), std::strtof(compared->getText().c_str(), nullptr) };
		}

		// What an <expect>, an <until> or a <condition> asks. A <condition>'s
		// steps come after it (`firstStep`).
		void readAsked(const XmlNode& node, const std::string& where, TestStep& step, std::unique_ptr<XmlNode>* firstStep = nullptr)
		{
			static const std::set<std::string> said{ "shown", "hidden", "reads", "infront", "mirrored", "color", "row", "silent" };
			static const std::map<std::string, Total> totals{
				{ "count", Total::Count }, { "sum", Total::Sum }, { "highest", Total::Highest }, { "lowest", Total::Lowest } };
			// What it may be made of: its attributes, then what is in it.
			static const std::map<std::string, TestStep::Kind> kinds{
				{ "state", TestStep::Kind::State },
				{ "scene", TestStep::Kind::Scene },
				{ "sound", TestStep::Kind::Sound },
				{ "sound silent", TestStep::Kind::Silent },
				{ "same", TestStep::Kind::Same },
				{ "particle compare", TestStep::Kind::Particles },
				{ "object reads", TestStep::Kind::Reads },
				{ "object infront", TestStep::Kind::InFront },
				{ "object mirrored", TestStep::Kind::Mirrored },
				{ "object color", TestStep::Kind::Colored },
				{ "map row", TestStep::Kind::Map },
				{ "object variable compare", TestStep::Kind::Compared },
				{ "object variable total compare", TestStep::Kind::Compared },
				{ "object distance compare", TestStep::Kind::Compared },
				{ "object distance total compare", TestStep::Kind::Compared },
				{ "object count compare", TestStep::Kind::Compared },
				{ "object sprite", TestStep::Kind::Look },
				{ "object holder", TestStep::Kind::Held },
				{ "object shown", TestStep::Kind::Shown },
				{ "object hidden", TestStep::Kind::Hidden } };

			std::string madeOf;
			const auto note = [&](const std::string& part) { madeOf += (madeOf.empty() ? "" : " ") + part; };
			for (const char* attribute : { "state", "scene", "sound", "same", "particle", "map", "object", "class", "variable", "distance", "total", "sprite", "holder" })
			{
				const std::string value = node.getAttribute(attribute);
				if (value.empty()) { continue; }
				const std::string name = attribute;
				note(name == "total" && value == "count" ? value : name == "class" ? "object" : name);
			}
			std::unique_ptr<XmlNode> child = node.getFirstChild();
			for (; child; child = child->getNextSibling())
			{
				const std::string name = child->getName();
				if (firstStep && !comparisons().contains(name) && !said.contains(name)) { break; }
				if (name == "within" || name == "for")
				{
					step.seconds = std::strtod(child->getText().c_str(), nullptr);
					step.throughout = name == "for";
				}
				else if (name == "often") { step.often = readOften(*child); }
				else if (const auto found = comparisons().find(name); found != comparisons().end())
				{
					note("compare");
					step.compare = found->second;
					step.value = readNumber(*child, where + " > <" + name + ">");
				}
				else if (name != "row" || step.rows.empty())
				{
					note(name);
					if (name == "row") { step.rows = readRows(node); }
					else if (name == "infront")
					{
						step.behind = child->getAttribute("object");
						step.behindByClass = step.behind.empty();
						if (step.behindByClass) { step.behind = requireAttribute(*child, "class", where + " > <infront>"); }
					}
					else if (name == "mirrored") { step.mirrored = trim(child->getText()) != "false"; }
					else if (name != "silent") { step.name = trim(child->getText()); }
				}
			}
			if (firstStep) { *firstStep = std::move(child); }

			const auto kind = kinds.find(madeOf);
			if (kind == kinds.end())
			{
				fail(where, "says one thing: state=, scene=, sound= (or that with <silent />) or same=; particle= with a comparison; map= with its <row>s; or object= (or class=) with variable= or distance= and a comparison (or total=, of all of them), with sprite=, with holder=, or with one of <shown />, <hidden />, <reads>, <infront />, <mirrored /> and <color>");
			}
			step.kind = kind->second;
			step.object = node.getAttribute("object");
			step.byClass = step.object.empty();
			if (step.byClass) { step.object = node.getAttribute("class"); }
			step.variable = node.getAttribute("variable");
			step.distance = node.getAttribute("distance");
			if (const auto total = totals.find(node.getAttribute("total")); total != totals.end()) { step.total = total->second; }
			for (const char* named : { "state", "scene", "sound", "same", "particle", "map", "sprite", "holder" })
			{
				if (const std::string name = node.getAttribute(named); !name.empty()) { step.name = name; }
			}
		}

		// How many times a <tap> is made: once when it does not say.
		int readTimes(const XmlNode& node, const std::string& where)
		{
			const std::string text = trim(node.getText());
			if (text.empty()) { return 1; }
			const bool whole = text.find_first_not_of("0123456789") == std::string::npos && text.size() < 4;
			const int times = whole ? std::atoi(text.c_str()) : 0;
			if (times < 1) { fail(where, "'" + text + "' is not how many times: a whole number from 1 to 999"); }
			return times;
		}

		TestStep readStep(const XmlNode& node, const std::string& where);

		std::vector<TestStep> readSteps(std::unique_ptr<XmlNode> first, const std::string& where)
		{
			std::vector<TestStep> steps;
			for (std::unique_ptr<XmlNode> child = std::move(first); child; child = child->getNextSibling())
			{
				steps.push_back(onLineOf(*child, [&] { return readStep(*child, where); }));
			}
			return steps;
		}

		// <repeat>: its <until> or <for>, then the steps done over and over
		// until that holds, or for so long.
		void readRepeat(const XmlNode& node, const std::string& where, TestStep& step)
		{
			const std::unique_ptr<XmlNode> until = node.getFirstChild();
			step.steps = readSteps(until->getNextSibling(), where);
			if (until->getName() == "for")
			{
				step.seconds = std::strtod(until->getText().c_str(), nullptr);
				return;
			}
			TestStep& asked = step.asked.emplace_back();
			asked.line = until->line();
			readAsked(*until, where + " > <until>", asked);
			if (asked.throughout || asked.often) { fail(where + " > <until>", "takes <within>, how long it may take, not <for> or <often>"); }
		}

		// <condition>: what it asks, the steps done when that is so, and
		// last an <otherwise> with those done when it is not.
		void readCondition(const XmlNode& node, const std::string& where, TestStep& step)
		{
			TestStep& asked = step.asked.emplace_back();
			asked.line = node.line();
			std::unique_ptr<XmlNode> child;
			readAsked(node, where, asked, &child);
			for (; child; child = child->getNextSibling())
			{
				if (child->getName() == "otherwise") { step.otherwise = readSteps(child->getFirstChild(), where + " > <otherwise>"); }
				else { step.steps.push_back(onLineOf(*child, [&] { return readStep(*child, where); })); }
			}
		}

		void readPoint(const XmlNode& node, const std::string& where, TestStep& step)
		{
			step.stick = node.getAttribute("stick");
			for (std::unique_ptr<XmlNode> child = node.getFirstChild(); child; child = child->getNextSibling())
			{
				(child->getName() == "x" ? step.x : step.y) = readNumber(*child, where + " > <" + child->getName() + ">");
			}
		}

		TestStep readStep(const XmlNode& node, const std::string& where)
		{
			static const std::set<std::string> verbs{ "become", "spawn", "reveal", "send", "pass", "enter", "push", "trigger" };
			const std::string tag = node.getName();
			const std::string here = where + " > <" + tag + ">";
			TestStep step;
			step.line = node.line();
			if (tag == "tap" || tag == "press" || tag == "release")
			{
				step.kind = tag == "tap" ? TestStep::Kind::Tap : tag == "press" ? TestStep::Kind::Press : TestStep::Kind::Release;
				step.name = requireAttribute(node, "button", here);
				if (tag == "tap") { step.times = readTimes(node, here); }
			}
			else if (tag == "type")
			{
				step.kind = TestStep::Kind::Type;
				step.name = node.getText();
				const auto other = std::find_if(step.name.begin(), step.name.end(), [](char each) { return !keyTyping(each); });
				if (other != step.name.end()) { fail(here, std::string("no key types '") + *other + "' here; letters, digits and spaces are typed"); }
			}
			else if (tag == "wait")
			{
				step.kind = TestStep::Kind::Wait;
				step.seconds = std::strtod(node.getText().c_str(), nullptr);
			}
			else if (tag == "set")
			{
				step.kind = TestStep::Kind::Set;
				step.object = node.getAttribute("group");
				step.variable = requireAttribute(node, "variable", here);
				step.value = readNumber(node, here);
			}
			else if (tag == "die")
			{
				step.kind = TestStep::Kind::Die;
				step.object = requireAttribute(node, "object", here);
			}
			else if (tag == "remember")
			{
				step.kind = TestStep::Kind::Remember;
				step.name = requireAttribute(node, "name", here);
				step.object = node.getAttribute("object");
				const bool number = node.getFirstChild() || !trim(node.getText()).empty();
				if (number != step.object.empty()) { fail(here, "keeps an object's numbers (object=) or one number, written in it"); }
				if (number) { step.value = readNumber(node, here); }
			}
			else if (tag == "point")
			{
				step.kind = TestStep::Kind::Point;
				readPoint(node, here, step);
			}
			else if (tag == "restart") { step.kind = TestStep::Kind::Restart; }
			else if (tag == "repeat")
			{
				step.kind = TestStep::Kind::Repeat;
				readRepeat(node, here, step);
			}
			else if (tag == "condition")
			{
				step.kind = TestStep::Kind::Condition;
				readCondition(node, here, step);
			}
			else if (tag == "send" && node.getAttribute("from").empty())
			{
				step.kind = TestStep::Kind::Lay;
				step.object = node.getAttribute("object");
				if (step.object.empty()) { fail(here, "needs from=, the holder the top ones are taken from, or object=, one held thing wherever it lies"); }
				step.into = requireAttribute(node, "into", here);
				step.name = node.getAttribute("sprite");
				if (node.getFirstChild() || !trim(node.getText()).empty()) { fail(here, "with object= and no from= sends that one thing: nothing is written in it"); }
			}
			else if (verbs.contains(tag))
			{
				step.kind = TestStep::Kind::Verb;
				step.verb = std::make_shared<const WrittenCommand>(readCommand(node, where));
			}
			else { readAsked(node, here, step); }
			return step;
		}

		// A map as the test begins, with other rows than the game's.
		void readBegin(const XmlNode& node, const std::string& where, MapRows& begin)
		{
			const std::string name = requireAttribute(node, "name", where + " > <map>");
			if (!begin.emplace(name, readRows(node)).second) { fail(where, "begins map '" + name + "' twice"); }
		}

		GameTest readTest(const XmlNode& node)
		{
			GameTest test;
			test.name = requireAttribute(node, "name", "<test>");
			test.from = node.getAttribute("from");
			for (std::unique_ptr<XmlNode> child = node.getFirstChild(); child; child = child->getNextSibling())
			{
				if (child->getName() == "says") { test.says = trim(child->getText()); }
				else if (child->getName() == "tries") { test.tries = onLineOf(*child, [&] { return readTimes(*child, "test '" + test.name + "' > <tries>"); }); }
				else if (child->getName() == "map") { onLineOf(*child, [&] { readBegin(*child, "test '" + test.name + "'", test.begin); }); }
				else { test.steps.push_back(onLineOf(*child, [&] { return readStep(*child, "test '" + test.name + "'"); })); }
			}
			return test;
		}

		// Calls `so` with each step and those in it.
		template <typename So>
		void forEachStep(const std::vector<TestStep>& steps, const So& so)
		{
			for (const TestStep& step : steps)
			{
				so(step);
				forEachStep(step.asked, so);
				forEachStep(step.steps, so);
				forEachStep(step.otherwise, so);
			}
		}

		// A from= or same= names a test written before it, so none can go
		// round in a circle and a file reads from the top.
		void checkNames(const GameTest& test, const std::vector<GameTest>& before)
		{
			std::vector<std::string> names;
			for (const GameTest& each : before) { names.push_back(each.name); }
			const std::string where = "test '" + test.name + "'";
			if (std::find(names.begin(), names.end(), test.name) != names.end()) { fail(where, "there are two tests of that name"); }
			if (!test.from.empty() && std::find(names.begin(), names.end(), test.from) == names.end())
			{
				fail(where, "from=\"" + test.from + "\" names no test above it" + didYouMean(test.from, names));
			}
			forEachStep(test.steps, [&](const TestStep& step)
			{
				const std::string here = "line " + std::to_string(step.line) + ", " + where;
				if (step.kind == TestStep::Kind::Same && std::find(names.begin(), names.end(), step.name) == names.end())
				{
					fail(here, "same=\"" + step.name + "\" names no test above it" + didYouMean(step.name, names));
				}
				if (step.often && test.tries == 1) { fail(here, "<often> is of a test's <tries>, and this one is played once"); }
			});
		}

		std::vector<std::string> linesOf(const std::string& filename)
		{
			std::ifstream file(filename, std::ios::binary);
			std::vector<std::string> lines;
			for (std::string line; std::getline(file, line);) { lines.push_back(trim(line)); }
			return lines;
		}
	}

	GameTests readTests(const std::string& filename, XmlBackend backend)
	{
		std::vector<LoadStep> unused;
		StepClock clock(unused);
		const std::unique_ptr<XmlDocument> document = loadChecked(filename, "xgetests.xsd", backend, clock);
		const std::unique_ptr<XmlNode> root = document->getRootElement();

		if (root->getName() != "tests") { fail(filename, "holds <" + root->getName() + ">, not the <tests> of a game"); }

		GameTests read;
		read.game = requireAttribute(*root, "game", "<tests>");
		for (std::unique_ptr<XmlNode> node = root->getFirstChild(); node; node = node->getNextSibling())
		{
			GameTest test = readTest(*node);
			onLineOf(*node, [&] { checkNames(test, read.tests); });
			read.tests.push_back(std::move(test));
		}
		read.lines = linesOf(filename);
		return read;
	}
}
