// tests.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

#include "load/tests.h"

#include "load/reading.h"
#include "load/spelling.h"
#include "load/steps.h"
#include "load/xml.h"

#include <algorithm>
#include <cstdlib>
#include <fstream>
#include <map>
#include <memory>
#include <utility>

namespace xge
{
	namespace
	{
		TestNumber readNumber(const XmlNode& node, const std::string& where)
		{
			static const std::map<std::string, TestNumber::Kind> operations{
				{ "add", TestNumber::Kind::Add }, { "subtract", TestNumber::Kind::Subtract },
				{ "multiply", TestNumber::Kind::Multiply }, { "divide", TestNumber::Kind::Divide } };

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

		void readExpect(const XmlNode& node, const std::string& where, TestStep& step)
		{
			static const std::map<std::string, Compare> compares{
				{ "atleast", Compare::AtLeast }, { "atmost", Compare::AtMost }, { "above", Compare::Above },
				{ "below", Compare::Below }, { "equal", Compare::Equal }, { "unequal", Compare::Unequal } };
			static const std::map<std::string, Total> totals{
				{ "count", Total::Count }, { "sum", Total::Sum }, { "highest", Total::Highest }, { "lowest", Total::Lowest } };
			// What it may be made of: its attributes, then what is in it.
			static const std::map<std::string, TestStep::Kind> kinds{
				{ "state", TestStep::Kind::State },
				{ "map row", TestStep::Kind::Map },
				{ "object variable compare", TestStep::Kind::Compared },
				{ "object variable total compare", TestStep::Kind::Compared },
				{ "object count compare", TestStep::Kind::Compared },
				{ "object sprite", TestStep::Kind::Look },
				{ "object shown", TestStep::Kind::Shown },
				{ "object hidden", TestStep::Kind::Hidden } };

			std::string madeOf;
			const auto note = [&](const std::string& part) { madeOf += (madeOf.empty() ? "" : " ") + part; };
			for (const char* attribute : { "state", "map", "object", "class", "variable", "total", "sprite" })
			{
				const std::string value = node.getAttribute(attribute);
				if (value.empty()) { continue; }
				const std::string name = attribute;
				note(name == "total" && value == "count" ? value : name == "class" ? "object" : name);
			}
			for (std::unique_ptr<XmlNode> child = node.getFirstChild(); child; child = child->getNextSibling())
			{
				const std::string name = child->getName();
				if (name == "within" || name == "for")
				{
					step.seconds = std::strtod(child->getText().c_str(), nullptr);
					step.throughout = name == "for";
				}
				else if (const auto found = compares.find(name); found != compares.end())
				{
					note("compare");
					step.compare = found->second;
					step.value = readNumber(*child, where + " > <" + name + ">");
				}
				else if (name != "row" || step.rows.empty())
				{
					note(name);
					step.rows = readRows(node);
				}
			}

			const auto kind = kinds.find(madeOf);
			if (kind == kinds.end())
			{
				fail(where, "says one thing: state=; map= with its <row>s; or object= (or class=) with variable= and a comparison (or total=, of all of them), with sprite=, or with <shown /> or <hidden />");
			}
			step.kind = kind->second;
			step.object = node.getAttribute("object");
			step.byClass = step.object.empty();
			if (step.byClass) { step.object = node.getAttribute("class"); }
			step.variable = node.getAttribute("variable");
			if (const auto total = totals.find(node.getAttribute("total")); total != totals.end()) { step.total = total->second; }
			if (step.kind == TestStep::Kind::State) { step.name = node.getAttribute("state"); }
			else if (step.kind == TestStep::Kind::Map) { step.name = node.getAttribute("map"); }
			else if (step.kind == TestStep::Kind::Look) { step.name = node.getAttribute("sprite"); }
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

		TestStep readStep(const XmlNode& node, const std::string& where)
		{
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
				step.object = requireAttribute(node, "object", here);
			}
			else { readExpect(node, here, step); }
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
				else if (child->getName() == "map") { onLineOf(*child, [&] { readBegin(*child, "test '" + test.name + "'", test.begin); }); }
				else { test.steps.push_back(onLineOf(*child, [&] { return readStep(*child, "test '" + test.name + "'"); })); }
			}
			return test;
		}

		// A from= names a test written before it, so none can go round in a
		// circle and a file reads from the top.
		void checkFrom(const GameTest& test, const std::vector<GameTest>& before)
		{
			std::vector<std::string> names;
			for (const GameTest& each : before) { names.push_back(each.name); }
			const std::string where = "test '" + test.name + "'";
			if (std::find(names.begin(), names.end(), test.name) != names.end()) { fail(where, "there are two tests of that name"); }
			if (!test.from.empty() && std::find(names.begin(), names.end(), test.from) == names.end())
			{
				fail(where, "from=\"" + test.from + "\" names no test above it" + didYouMean(test.from, names));
			}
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
			onLineOf(*node, [&] { checkFrom(test, read.tests); });
			read.tests.push_back(std::move(test));
		}
		read.lines = linesOf(filename);
		return read;
	}
}
