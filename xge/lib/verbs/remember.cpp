// remember.cpp
// XML Game Engine
// author: beefviper
// date: Dec 28, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"

#include <ostream>
#include <string>

namespace xge
{
	// <remember>: Keeps in mind where another object is now.
	static void readRemember(const XmlNode&, const std::string& where, WrittenCommand& command)
	{
		if (command.object.empty()) { fail(where + " > <remember>", "needs object=\"...\" or who=\"other\": what to keep in mind the place of"); }
	}

	static Command makeRemember(const WrittenCommand& written, const ValueEvaluator&)
	{
		return CmdRemember{ written.object };
	}

	static void checkRemember(const CmdRemember& remember, const Checking& checking)
	{
		checkObject(checking, remember.target, "<remember>");
	}

	static bool runRemember(const CmdRemember& remember, const Doer& doer)
	{
		if (doer.self) { doer.game().remember(*doer.self, remember.target, doer.other, doer.noise); }
		return true;
	}

	static void printRemember(std::ostream& o, const CmdRemember& remember)
	{
		o << "remember(" << remember.target << ")";
	}

	extern const Verb rememberVerb;
	const Verb rememberVerb{
		.name = "remember",
		.forms = { { "<remember>", places::self, kindOf<CmdRemember>() } },
		.read = readRemember,
		.make = makeRemember,
		.check = checkAs<checkRemember>,
		.run = runAs<runRemember>,
		.print = printAs<printRemember>,
	};
}
