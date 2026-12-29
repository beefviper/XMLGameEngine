// throw.cpp
// XML Game Engine
// author: beefviper
// date: Dec 28, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"
#include "play/numbers.h"

#include <ostream>
#include <stdexcept>
#include <string>

namespace xge
{
	// <throw>: Others are sent straight away from the one doing it.
	static void readThrow(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		if (command.object.empty()) { fail(where + " > <throw>", "needs object=\"...\" or who=\"other\": what is thrown"); }
		WrittenThrow& own = command.own.emplace<WrittenThrow>();
		own.speed = readLeadValue(node, { "fade" }, "how fast it is thrown, then maybe a <fade>", where);
		if (const auto fade = findChild(&node, "fade")) { own.fade = readValue(*fade, where + " > <throw>"); }
	}

	static Command makeThrow(const WrittenCommand& written, const ValueEvaluator& evaluate)
	{
		const WrittenThrow& own = ownOf<WrittenThrow>(written);
		CmdThrow made{ written.object, evaluate(own.speed), std::nullopt };
		if (own.fade)
		{
			made.fade = evaluate(*own.fade);
			if (!(*made.fade > 0.0f)) { throw std::runtime_error("<throw> > <fade> is " + formatDisplayNumber(*made.fade) + " pixels; expected more than 0"); }
		}
		return made;
	}

	static void checkThrow(const CmdThrow& thrown, const Checking& checking)
	{
		checkObject(checking, thrown.target, "<throw>", "object or group");
	}

	static bool runThrow(const CmdThrow& thrown, const Doer& doer)
	{
		if (doer.self) { doer.game().throwAway(*doer.self, thrown.target, thrown.speed, thrown.fade); }
		return true;
	}

	static void printThrow(std::ostream& o, const CmdThrow& thrown)
	{
		o << "throw(" << thrown.target << ", " << thrown.speed;
		if (thrown.fade) { o << ", fade " << *thrown.fade; }
		o << ")";
	}

	extern const Verb throwVerb;
	const Verb throwVerb{
		.name = "throw",
		.forms = { { "<throw>", places::self, kindOf<CmdThrow>() } },
		.read = readThrow,
		.make = makeThrow,
		.check = checkAs<checkThrow>,
		.run = runAs<runThrow>,
		.print = printAs<printThrow>,
	};
}
