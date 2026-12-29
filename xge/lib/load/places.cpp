// places.cpp
// XML Game Engine
// author: beefviper
// date: Dec 28, 2026
//
// Which things a condition or a command is about, by where they are: the
// place tags, and the commands that hold them.

#include "load/places.h"

#include "game/words.h"
#include "load/reading.h"
#include "verbs/verb.h"

#include <algorithm>
#include <array>
#include <utility>

namespace xge
{
	namespace
	{
		using Where = WrittenCondition::Where;
		using Test = WrittenCondition::Test;

		constexpr std::array<std::pair<const char*, Where>, 8> kPlaces{ {
			{ "distance", Where::Distance }, { "touching", Where::Touching }, { "sees", Where::Sees }, { "seen", Where::Seen },
			{ "here", Where::Cells }, { "around", Where::Cells }, { "beside", Where::Cells }, { "nearest", Where::Nearest } } };

		CellPlace readCells(const XmlNode& place, const std::string& here)
		{
			CellPlace cells;
			const std::string tag = place.getName();
			if (tag == "beside")
			{
				const std::string way = requireAttribute(place, "direction", here);
				cells.where = CellPlace::Where::Beside;
				for (std::size_t from = 0; from <= way.size();)
				{
					const std::size_t end = std::min(way.find('-', from), way.size());
					const std::string part = way.substr(from, end - from);
					if (part == "up" || part == "down") { cells.down = part == "up" ? -1 : 1; }
					else if (part == "left" || part == "right") { cells.across = part == "left" ? -1 : 1; }
					else { fail(here, "has direction=\"" + way + "\"; expected up, down, left, right, up-left, up-right, down-left or down-right"); }
					from = end + 1;
				}
				return cells;
			}
			cells.where = tag == "here" ? CellPlace::Where::Here : CellPlace::Where::Around;
			for (std::unique_ptr<XmlNode> child = place.getFirstChild(); child != nullptr; child = child->getNextSibling())
			{
				const std::string held = child->getName();
				if (cells.where == CellPlace::Where::Here) { fail(here, "holds <" + held + ">; it is empty"); }
				if (held == "straight" && !cells.straight) { cells.straight = true; continue; }
				if (held == "alike" && cells.alike.empty()) { cells.alike = requireAttribute(*child, "variable", here + " > <alike>"); continue; }
				fail(here, "holds <" + held + ">; expected <straight /> and <alike variable=\"...\" />, each once if wanted");
			}
			return cells;
		}

		WrittenCondition readPlace(const XmlNode& node, const std::string& where)
		{
			const std::string tag = node.getName();
			const std::string here = where + " > <" + tag + ">";
			WrittenCondition place;
			place.line = node.line();
			place.where = std::find_if(kPlaces.begin(), kPlaces.end(), [&](const auto& each) { return tag == each.first; })->second;
			place.test = Test::Shows;
			place.filterClass = node.getAttribute("class");
			place.filterObject = node.getAttribute("object");
			if (const std::string who = readWho(node, here); !who.empty())
			{
				if (!place.filterObject.empty()) { fail(here, "has object= and who=; who= says which object, so give one"); }
				place.filterObject = who;
			}

			std::unique_ptr<XmlNode> held = node.getFirstChild();
			if (held && held->getName() == "remembered" && place.where == Where::Distance)
			{
				if (!place.filterClass.empty() || !place.filterObject.empty()) { fail(here, "has a <remembered /> and says what else to measure from; it is one or the other"); }
				place.filterObject = words::remembered.str();
				held = held->getNextSibling();
			}
			switch (place.where)
			{
			case Where::Distance:
			case Where::Touching:
				if (!held)
				{
					if (place.where == Where::Distance) { fail(here, "needs a test of how far, such as <below>80</below>"); }
					break;
				}
				if (!isNumberTest(held->getName(), place.test)) { fail(here, "holds <" + held->getName() + ">; expected <atleast>, <atmost>, <above>, <below>, <equal> or <unequal>"); }
				if (held->getNextSibling()) { fail(here, "holds one test; for a second, write another <" + tag + ">"); }
				place.threshold = readValue(*held, here);
				break;
			case Where::Sees:
			case Where::Seen:
				for (std::unique_ptr<XmlNode> past = node.getFirstChild(); past != nullptr; past = past->getNextSibling())
				{
					if (past->getName() != "past") { fail(here, "holds <" + past->getName() + ">; expected <past class=\"...\" />"); }
					place.past.push_back(requireAttribute(*past, "class", here + " > <past>"));
				}
				break;
			case Where::Cells:
				place.cells = readCells(node, here);
				break;
			case Where::Nearest:
				if (held || !readText(node).empty())
				{
					place.test = Test::AtMost;
					place.threshold = readValue(node, here);
				}
				break;
			case Where::None: break;
			}
			return place;
		}

		// A command as its verb reads it: its places and its class= left out,
		// about `object`.
		class WithoutPlaces : public XmlNode
		{
		public:
			WithoutPlaces(const XmlNode& written, std::string about) : node(written), object(std::move(about)) {}

			std::string getName() const override { return node.getName(); }
			std::string getAttribute(const std::string& name) const override
			{
				if (name == "object") { return object; }
				return name == "class" || (name == "who" && getName() != "count") ? std::string() : node.getAttribute(name);
			}
			std::vector<std::pair<std::string, std::string>> getAttributes() const override { return node.getAttributes(); }
			std::string getText() const override { return node.getText(); }
			std::unique_ptr<XmlNode> getFirstChild() const override
			{
				std::unique_ptr<XmlNode> child = node.getFirstChild();
				while (child && (isPlace(child->getName()) || child->getName() == "remembered")) { child = child->getNextSibling(); }
				return child;
			}
			std::unique_ptr<XmlNode> getNextSibling() const override { return node.getNextSibling(); }
			int line() const override { return node.line(); }

		private:
			const XmlNode& node;
			std::string object;
		};

		bool steersAtOne(const std::string& verb) { return verb == "chase" || verb == "hunt" || verb == "aim"; }
	}

	bool isPlace(const std::string& tag)
	{
		return std::any_of(kPlaces.begin(), kPlaces.end(), [&](const auto& each) { return tag == each.first; });
	}

	bool isNumberTest(const std::string& tag, Test& test)
	{
		static constexpr std::array<std::pair<const char*, Test>, 6> tests{ {
			{ "atleast", Test::AtLeast }, { "atmost", Test::AtMost }, { "above", Test::Above }, { "below", Test::Below },
			{ "equal", Test::Equal }, { "unequal", Test::Unequal } } };
		const auto found = std::find_if(tests.begin(), tests.end(), [&](const auto& each) { return tag == each.first; });
		if (found == tests.end()) { return false; }
		test = found->second;
		return true;
	}

	std::unique_ptr<XmlNode> readPlaces(const XmlNode& node, const std::string& here, std::vector<WrittenCondition>& places)
	{
		std::unique_ptr<XmlNode> child = node.getFirstChild();
		for (; child && isPlace(child->getName()); child = child->getNextSibling())
		{
			if (!places.empty() && places.back().where == Where::Nearest) { fail(here, "has a <" + child->getName() + "> after <nearest>; the nearest are taken last, of those every other place leaves"); }
			places.push_back(readPlace(*child, here));
		}
		return child;
	}

	bool isAskedNumber(const std::string& tag) { return tag == "count" || tag == "distance"; }

	WrittenValue readAskedNumber(const XmlNode& node, const std::string& where)
	{
		const std::string tag = node.getName();
		const std::string here = where + " > <" + tag + ">";
		auto asks = std::make_shared<WrittenCondition>();
		asks->line = node.line();
		asks->ofCommand = true;
		asks->test = Test::Shows;
		asks->total = tag == "count" ? "count" : "";
		asks->filterClass = node.getAttribute("class");
		asks->filterObject = node.getAttribute("object");
		if (const std::string who = readWho(node, here); !who.empty())
		{
			if (!asks->filterObject.empty()) { fail(here, "has object= and who=; who= says which object, so give one"); }
			asks->filterObject = who;
		}
		if (const auto after = readPlaces(node, here, asks->places)) { fail(here, "holds <" + after->getName() + ">; as a number it holds only places (<seen>, <touching>...), and no test"); }
		if (asks->filterClass.empty() && asks->filterObject.empty() && (tag == "distance" || asks->places.empty())) { fail(here, "needs class=\"...\" or object=\"...\": what it is about"); }
		if (tag == "distance" && (asks->places.empty() || asks->places.back().where != Where::Nearest))
		{
			WrittenCondition& nearest = asks->places.emplace_back();
			nearest.line = node.line();
			nearest.where = Where::Nearest;
			nearest.test = Test::Shows;
		}
		for (WrittenCondition& place : asks->places)
		{
			if (place.filterClass.empty() && place.filterObject.empty()) { place.filterObject = "@self"; }
		}
		WrittenValue value;
		value.kind = WrittenValue::Kind::Asked;
		value.asks = std::move(asks);
		return value;
	}

	bool isForRemembered(const XmlNode& node)
	{
		if (node.getName() != "hunt" && node.getName() != "chase") { return false; }
		const std::unique_ptr<XmlNode> first = node.getFirstChild();
		return first && first->getName() == "remembered";
	}

	WrittenCommand readForRemembered(const XmlNode& node, const std::string& where)
	{
		for (const char* attribute : { "object", "class" })
		{
			if (!node.getAttribute(attribute).empty()) { fail(where + " > <" + node.getName() + ">", std::string("has ") + attribute + "= and a <remembered />; it goes for one or the other"); }
		}
		return readCommand(WithoutPlaces(node, words::remembered.str()), where);
	}

	bool isAboutFound(const XmlNode& node)
	{
		const std::string verb = node.getName();
		if (steersAtOne(verb) && !node.getAttribute("class").empty()) { return true; }
		if (!steersAtOne(verb) && verb != "count" && verb != "trigger") { return false; }
		const std::unique_ptr<XmlNode> first = node.getFirstChild();
		return first && isPlace(first->getName());
	}

	WrittenCommand readAboutFound(const XmlNode& node, const std::string& where)
	{
		const std::string verb = node.getName();
		const std::string here = where + " > <" + verb + ">";
		auto finding = std::make_shared<WrittenCondition>();
		finding->line = node.line();
		finding->ofCommand = true;
		finding->test = Test::Shows;
		finding->filterClass = node.getAttribute("class");
		finding->filterObject = node.getAttribute("object");
		// A <count>'s who= is whose variable it writes.
		if (const std::string who = verb == "count" ? std::string() : readWho(node, where); !who.empty())
		{
			if (!finding->filterObject.empty()) { fail(here, "has object= and who=; who= says which object, so give one"); }
			finding->filterObject = who;
		}
		readPlaces(node, here, finding->places);

		const bool eachOne = steersAtOne(verb);
		if (eachOne && (finding->places.empty() || finding->places.back().where != Where::Nearest))
		{
			WrittenCondition& nearest = finding->places.emplace_back();
			nearest.line = node.line();
			nearest.where = Where::Nearest;
			nearest.test = Test::Shows;
		}
		if (finding->filterClass.empty() && finding->filterObject.empty() && verb != "count")
		{
			fail(here, "with <" + node.getFirstChild()->getName() + "> needs class=\"...\" or object=\"...\": what it looks for there");
		}

		finding->commands.push_back(readCommand(WithoutPlaces(node, eachOne ? "@other" : ""), where));
		finding->commands.back().aboutFound = !eachOne;

		WrittenCommand when;
		when.verb = "condition";
		when.line = node.line();
		when.test = std::move(finding);
		return when;
	}
}
