// untouchable.cpp
// XML Game Engine
// author: beefviper
// date: Dec 15, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"

#include <string>

namespace xge
{
	// <untouchable>: Nothing touches it, nor it anything, until <touchable />: it passes
	// behind or through the rest, still drawn and moving.
	static Command makeUntouchable(const WrittenCommand& written, const ValueEvaluator&)
	{
		return CmdUntouchable{ written.object };
	}

	static void checkUntouchable(const CmdUntouchable& command, const Checking& checking)
	{
		if (!command.target.empty()) { checkObject(checking, command.target, "<untouchable>", "object or group"); }
	}

	// The object running it (none in a state's list), or with object= the
	// objects it names.
	static bool runUntouchable(const CmdUntouchable& command, const Doer& doer)
	{
		Game& game = doer.game();
		if (!command.target.empty()) { game.setTouchable(command.target, false); }
		else if (doer.self) { game.setTouchable(*doer.self, false); }
		return true;
	}

	// Bare, it is about the object running it; with object=, about those named.
	static std::size_t formOfUntouchable(const Command& command)
	{
		return std::get<CmdUntouchable>(command).target.empty() ? 0 : 1;
	}

	static void printUntouchable(std::ostream& o, const CmdUntouchable& command)
	{
		o << "untouchable" << (command.target.empty() ? "" : "(" + command.target + ")");
	}

	extern const Verb untouchableVerb;
	const Verb untouchableVerb{
		.name = "untouchable",
		.forms = { { "<untouchable />", places::self, kindOf<CmdUntouchable>() }, { "<untouchable object>", places::changes, kindOf<CmdUntouchable>() } },
		.formOf = formOfUntouchable,
		.make = makeUntouchable,
		.check = checkAs<checkUntouchable>,
		.run = runAs<runUntouchable>,
		.print = printAs<printUntouchable>,
	};
}
