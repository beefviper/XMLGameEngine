// take.cpp
// XML Game Engine
// author: beefviper
// date: Dec 18, 2026

#include "verbs/verb.h"
#include "game/game.h"

namespace xge
{
	// <take />: After a line with <take /> that its last put or move made,
	// the other side's piece in its cell goes (game/cells.cpp).
	static Command makeTake(const WrittenCommand&, const ValueEvaluator&)
	{
		return CmdTake{};
	}

	static bool runTake(const CmdTake&, const Doer& doer)
	{
		Object* const self = doer.self;
		return self && doer.game().cellMaps().takePiece(*self);
	}

	static void printTake(std::ostream& o, const CmdTake&)
	{
		o << "take";
	}

	extern const Verb takeVerb;
	const Verb takeVerb{
		.name = "take",
		.forms = { { "<take />", places::self, kindOf<CmdTake>() } },
		.make = makeTake,
		.run = runAs<runTake>,
		.print = printAs<printTake>,
	};
}
