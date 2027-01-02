// again.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#include "verbs/verb.h"

namespace xge
{
	// <again />: in an <answer>, back to the answers it is among. What it does
	// is the talk's own way on (Talks::goOn).
	static Command makeAgain(const WrittenCommand&, const ValueEvaluator&)
	{
		return CmdAgain{};
	}

	extern const Verb againVerb;
	const Verb againVerb{
		.name = "again",
		.forms = { { "<again />", places::talk, kindOf<CmdAgain>() } },
		.make = makeAgain,
	};
}
