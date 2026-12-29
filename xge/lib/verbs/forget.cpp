// forget.cpp
// XML Game Engine
// author: beefviper
// date: Dec 28, 2026

#include "verbs/verb.h"
#include "game/game.h"

namespace xge
{
	// <forget />: Nothing in mind any more.
	static Command makeForget(const WrittenCommand&, const ValueEvaluator&)
	{
		return CmdForget{};
	}

	static bool runForget(const CmdForget&, const Doer& doer)
	{
		if (doer.self) { doer.game().parts().memories.remove(doer.self->id); }
		return true;
	}

	extern const Verb forgetVerb;
	const Verb forgetVerb{
		.name = "forget",
		.forms = { { "<forget />", places::self, kindOf<CmdForget>() } },
		.make = makeForget,
		.run = runAs<runForget>,
	};
}
