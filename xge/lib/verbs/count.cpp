// count.cpp
// XML Game Engine
// author: beefviper
// date: Nov 10, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/reading.h"

namespace xge
{
	// <count>: How many of a class there are, or lie about it, into a
	// variable.
	static void readCount(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		// Any piece in the cells it names, with no class=.
		if (!node.getFirstChild()) { requireAttribute(node, "class", where); }
		requireAttribute(node, "into", where);
		if (node.getFirstChild()) { command.own.emplace<WrittenCount>().cells = readCellPlace(node, where + " > <count>"); }
	}

	static Command makeCount(const WrittenCommand& written, const ValueEvaluator&)
	{
		return CmdCount{ written.objClass, VariableName::of(written.into), ownOf<WrittenCount>(written).cells };
	}

	static bool runCount(const CmdCount& count, const Doer& doer)
	{
		Game& game = doer.game();
		if (!count.place.any()) { game.setNumber(count.target, game.cellMaps().countClass(count.objClass)); }
		else if (doer.self) { game.setNumber(count.target, static_cast<float>(game.cellMaps().piecesAbout(*doer.self, count.objClass, count.place).size())); }
		return true;
	}

	static void printCount(std::ostream& o, const CmdCount& count)
	{
		o << "count(" << (count.objClass.empty() ? std::string("any") : std::string(count.objClass)) << ", " << count.target.written() << cellPlaceText(count.place) << ")";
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
