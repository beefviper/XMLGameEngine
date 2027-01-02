// clear.cpp
// XML Game Engine
// author: beefviper
// date: Nov 10, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"

namespace xge
{
	// <clear>: Takes away the cells a check found, or with object= what a
	// page says.
	static Command makeClear(const WrittenCommand& written, const ValueEvaluator&)
	{
		return CmdClear{ Name::of(written.object) };
	}

	static void checkClear(const CmdClear& clear, const Checking& checking)
	{
		if (!clear.target.empty()) { checkSaidOn(checking, clear.target, "<clear object=\"" + clear.target + "\" />"); }
	}

	static bool runClear(const CmdClear& clear, const Doer& doer)
	{
		if (!clear.target.empty()) { return doer.game().clearPage(clear.target); }
		if (doer.match) { doer.game().cellMaps().clearCells(*doer.match); }
		return true;
	}

	static void printClear(std::ostream& o, const CmdClear& clear)
	{
		o << "clear" << (clear.target.empty() ? "" : "(" + clear.target.str() + ")");
	}

	static std::size_t formOfClear(const Command& command)
	{
		return std::get<CmdClear>(command).target.empty() ? 0 : 1;
	}

	extern const Verb clearVerb;
	const Verb clearVerb{
		.name = "clear",
		.forms = { { "<clear />", places::cells, kindOf<CmdClear>() }, { "<clear object>", places::changes, kindOf<CmdClear>() } },
		.formOf = formOfClear,
		.make = makeClear,
		.check = checkAs<checkClear>,
		.run = runAs<runClear>,
		.print = printAs<printClear>,
	};
}
