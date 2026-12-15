// touchable.cpp
// XML Game Engine
// author: beefviper
// date: Dec 15, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"

#include <string>

namespace xge
{
	// <touchable>: Touches and is touched again, as its <collisions> say. An object out
	// of play stays out: <reveal>, <fire> or <reset> bring it back.
	static Command makeTouchable(const WrittenCommand& written, const ValueEvaluator&)
	{
		return CmdTouchable{ written.object };
	}

	static void checkTouchable(const CmdTouchable& command, const Checking& checking)
	{
		if (!command.target.empty()) { checkObject(checking, command.target, "<touchable>", "object or group"); }
	}

	// The object running it (none in a state's list), or with object= the
	// objects it names.
	static bool runTouchable(const CmdTouchable& command, const Doer& doer)
	{
		Game& game = doer.game();
		if (!command.target.empty()) { game.setTouchable(command.target, true); }
		else if (doer.self) { game.setTouchable(*doer.self, true); }
		return true;
	}

	// Bare, it is about the object running it; with object=, about those named.
	static std::size_t formOfTouchable(const Command& command)
	{
		return std::get<CmdTouchable>(command).target.empty() ? 0 : 1;
	}

	static void printTouchable(std::ostream& o, const CmdTouchable& command)
	{
		o << "touchable" << (command.target.empty() ? "" : "(" + command.target + ")");
	}

	extern const Verb touchableVerb;
	const Verb touchableVerb{
		.name = "touchable",
		.forms = { { "<touchable />", places::self, kindOf<CmdTouchable>() }, { "<touchable object>", places::changes, kindOf<CmdTouchable>() } },
		.formOf = formOfTouchable,
		.make = makeTouchable,
		.check = checkAs<checkTouchable>,
		.run = runAs<runTouchable>,
		.print = printAs<printTouchable>,
	};
}
