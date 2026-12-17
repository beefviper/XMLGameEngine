// type.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"

#include <string>

namespace xge
{
	// <type class="word" />: The letter of the key that ran it knocks the
	// first letter off a word of that class (an object with <words>): the
	// word being typed, or else the lowest one starting with it. Refused
	// when no word takes it, so what follows runs only for a letter typed
	// right.
	static Command makeType(const WrittenCommand& written, const ValueEvaluator&)
	{
		return CmdType{ Name::of(written.objClass) };
	}

	static bool runType(const CmdType& type, const Doer& doer)
	{
		return doer.game().typeLetter(type.objClass);
	}

	static void printType(std::ostream& o, const CmdType& type)
	{
		o << "type(" << type.objClass << ")";
	}

	extern const Verb typeVerb;
	const Verb typeVerb{
		.name = "type",
		.forms = { { "<type class>", in(Place::Input) | in(Place::Action), kindOf<CmdType>() } },
		.make = makeType,
		.run = runAs<runType>,
		.print = printAs<printType>,
	};
}
