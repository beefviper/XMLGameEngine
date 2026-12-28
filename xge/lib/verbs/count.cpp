// count.cpp
// XML Game Engine
// author: beefviper
// date: Nov 10, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/reading.h"

#include <stdexcept>

namespace xge
{
	// <count>: How many of a class there are, or lie about it, into a
	// variable.
	static void readCount(const XmlNode& node, const std::string& where, WrittenCommand&)
	{
		requireAttribute(node, "into", where);
	}

	static Command makeCount(const WrittenCommand& written, const ValueEvaluator&)
	{
		if (written.objClass.empty() && !written.aboutFound) { throw std::runtime_error("<count> needs class=\"...\", or a place (<around />, <distance>) that says where"); }
		return CmdCount{ written.objClass, VariableName::of(written.into), written.aboutFound };
	}

	static bool runCount(const CmdCount& count, const Doer& doer)
	{
		Game& game = doer.game();
		if (!count.aboutFound) { game.setNumber(count.target, game.cellMaps().countClass(count.objClass)); }
		else if (doer.found) { game.setNumber(count.target, static_cast<float>(doer.found->size())); }
		return true;
	}

	static void printCount(std::ostream& o, const CmdCount& count)
	{
		o << "count(" << (count.aboutFound ? std::string("found") : std::string(count.objClass)) << ", " << count.target.written() << ")";
	}

	extern const Verb countVerb;
	const Verb countVerb{
		.name = "count",
		.forms = { { "<count>", places::changes, kindOf<CmdCount>() } },
		.read = readCount,
		.make = makeCount,
		.run = runAs<runCount>,
		.print = printAs<printCount>,
	};
}
