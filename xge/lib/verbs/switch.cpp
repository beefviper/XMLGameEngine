// switch.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"
#include "load/spelling.h"

#include <algorithm>
#include <memory>
#include <stdexcept>
#include <string>
#include <vector>

namespace xge
{
	// <switch view="turned">: The maps are seen in another of their views, at
	// once or gliding there.
	static void readSwitch(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		WrittenSwitch& to = command.own.emplace<WrittenSwitch>();
		to.view = node.getAttribute("view");
		const std::string here = where + " > <switch>";
		for (std::unique_ptr<XmlNode> child = node.getFirstChild(); child != nullptr; child = child->getNextSibling())
		{
			const std::string tag = child->getName();
			if (tag == "seconds") { to.seconds = readValue(*child, here + " > <seconds>"); continue; }
			if (tag != "next" && tag != "previous") { fail(here, "unknown <" + tag + ">; expected <next /> or <previous />, and <seconds>"); }
			if (to.by != 0) { fail(here, "goes one way, <next /> or <previous />"); }
			to.by = tag == "next" ? 1 : -1;
		}
		if (to.view.empty() == (to.by == 0)) { fail(here, "goes to a view=\"...\", or to the <next /> or the <previous />, one of them"); }
	}

	static Command makeSwitch(const WrittenCommand& written, const ValueEvaluator& worth)
	{
		const WrittenSwitch& to = ownOf<WrittenSwitch>(written);
		const float seconds = to.seconds ? worth(*to.seconds) : 0.0f;
		if (seconds < 0.0f) { throw std::runtime_error("<switch> has <seconds> of " + formatDisplayNumber(seconds) + "; expected 0 or more"); }
		return CmdSwitch{ Name::of(to.view), to.by, seconds };
	}

	static void checkSwitch(const CmdSwitch& to, const Checking& checking)
	{
		std::vector<std::string> names;
		for (const Object& object : checking.objects)
		{
			const auto& views = mapOf(checking.parts, object).views;
			if (!views) { continue; }
			for (const MapView& view : *views)
			{
				if (to.view.empty() || view.name == to.view) { return; }
				if (std::find(names.begin(), names.end(), view.name.str()) == names.end()) { names.push_back(view.name); }
			}
		}
		if (names.empty()) { throw std::runtime_error(checking.where + ": <switch>: no map of the game has a <view>"); }
		throw std::runtime_error(checking.where + ": <switch view=\"" + to.view + "\">: no map has a <view> of that name" + didYouMean(to.view, names));
	}

	static bool runSwitch(const CmdSwitch& to, const Doer& doer)
	{
		doer.game().views().switchTo(doer.game(), to.view, to.by, to.seconds);
		return true;
	}

	static void printSwitch(std::ostream& o, const CmdSwitch& to)
	{
		o << "switch(" << (to.by > 0 ? "next" : to.by < 0 ? "previous" : to.view.str()) << ")";
	}

	extern const Verb switchVerb;
	const Verb switchVerb{
		.name = "switch",
		.forms = { { "<switch>", places::changes, kindOf<CmdSwitch>() } },
		.read = readSwitch,
		.make = makeSwitch,
		.check = checkAs<checkSwitch>,
		.run = runAs<runSwitch>,
		.print = printAs<printSwitch>,
	};
}
