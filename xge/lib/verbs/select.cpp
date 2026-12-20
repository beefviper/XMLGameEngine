// select.cpp
// XML Game Engine
// author: beefviper
// date: Dec 20, 2026

#include "verbs/verb.h"
#include "game/game.h"

namespace xge
{
	// <select />: A hand selects the item it points at in a <selecting>
	// holder, or lets it go again (game/holders.cpp).
	static Command makeSelect(const WrittenCommand&, const ValueEvaluator&)
	{
		return CmdSelect{};
	}

	static bool runSelect(const CmdSelect&, const Doer& doer)
	{
		Object* const self = doer.self;
		return self && doer.game().isHand(*self) && doer.game().holders().selectItem(*self);
	}

	static void printSelect(std::ostream& o, const CmdSelect&)
	{
		o << "select";
	}

	extern const Verb selectVerb;
	const Verb selectVerb{
		.name = "select",
		.forms = { { "<select />", places::self, kindOf<CmdSelect>() } },
		.make = makeSelect,
		.run = runAs<runSelect>,
		.print = printAs<printSelect>,
	};
}
