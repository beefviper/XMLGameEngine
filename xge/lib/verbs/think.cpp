// think.cpp
// XML Game Engine
// author: beefviper
// date: Nov 10, 2026

#include "verbs/verb.h"
#include "engine/keys.h"
#include "load/reading.h"

#include <cmath>
#include <cstdlib>
#include <memory>
#include <stdexcept>
#include <string>

namespace xge
{
	// <think>: A <computer> looks ahead for its best move: run by Game
	// (game/think.cpp).
	static void readThink(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		const std::string here = where + " > <think>";
		WrittenThink& think = command.own.emplace<WrittenThink>();
		think.button = requireAttribute(node, "button", here);
		think.computer = node.getAttribute("computer");
		think.by = node.getAttribute("by");
		if (!think.computer.empty() && !think.by.empty()) { fail(here, "names its computer by an object's look (by=), so no computer= beside it"); }
		for (std::unique_ptr<XmlNode> child = node.getFirstChild(); child != nullptr; child = child->getNextSibling())
		{
			const std::string tag = child->getName();
			if (tag == "depth") { think.depth = readValue(*child, here + " > <depth>"); continue; }
			if (tag != "worth") { fail(here, "unknown <" + tag + ">; expected <depth> and <worth>s"); }
			const std::string look = requireAttribute(*child, "sprite", here + " > <worth>");
			const std::string text = readText(*child);
			char* end = nullptr;
			const float worth = std::strtof(text.c_str(), &end);
			if (text.empty() || end != text.c_str() + text.size()) { fail(here + " > <worth sprite=\"" + look + "\">", "is \"" + text + "\"; expected a number"); }
			think.worths.emplace_back(look, worth);
		}
		if (!think.computer.empty() && (think.depth || !think.worths.empty()))
		{
			fail(here, "computer=\"" + think.computer + "\" says how far it looks and what pieces are worth: no <depth> or <worth> here too");
		}
	}

	static Command makeThink(const WrittenCommand& written, const ValueEvaluator& evaluate)
	{
		if (written.object.empty()) { throw std::runtime_error("<think>: names the object it plays with object= (a <think> on a member of a group that takes <turns> plays that member)"); }
		const WrittenThink& own = ownOf<WrittenThink>(written);
		const KeyCode button = keyCodeFromString(own.button);
		if (button == KeyCode::Unknown)
		{
			throw std::runtime_error("<think button=\"" + own.button + "\">: there is no key named '" + own.button + "'");
		}
		const float depth = valueOr(own.depth, 4.0f, evaluate);
		if (!(depth >= 1.0f && depth <= 9.0f) || depth != std::floor(depth))
		{
			throw std::runtime_error("<think> looks " + formatDisplayNumber(depth) + " moves ahead; expected a whole number from 1 to 9");
		}
		return CmdThink{ written.objClass, written.object, button, static_cast<int>(depth), own.worths, Name::of(own.computer), Name::of(own.by) };
	}

	static void printThink(std::ostream& o, const CmdThink& think)
	{
		o << "think(" << think.objClass << ", " << think.picker << ", " << keyCodeToString(think.button) << ", " << think.depth;
		for (const auto& [look, worth] : think.worths) { o << ", " << look << "=" << worth; }
		if (!think.computer.empty()) { o << ", computer=" << think.computer; }
		if (!think.by.empty()) { o << ", by=" << think.by; }
		o << ")";
	}

	extern const Verb thinkVerb;
	const Verb thinkVerb{
		.name = "think",
		.forms = { { "<think>", places::press, kindOf<CmdThink>() } },
		.read = readThink,
		.make = makeThink,
		.print = printAs<printThink>,
	};
}
