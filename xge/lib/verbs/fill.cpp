// fill.cpp
// XML Game Engine
// author: beefviper
// date: Dec 16, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"

namespace xge
{
	// <fill>: On cells, a line drawn across the map closes: the line and
	// every empty area it shuts in become that piece.
	static void readFill(const XmlNode& node, const std::string& where, WrittenCommand&)
	{
		requireAttribute(node, "object", where);
	}

	static Command makeFill(const WrittenCommand& written, const ValueEvaluator&)
	{
		return CmdFill{ Name::of(written.object), Name::of(written.objClass) };
	}

	static void checkFill(const CmdFill& fill, const Checking& checking)
	{
		checkObject(checking, fill.piece, "<fill>", "object or group");
	}

	static bool runFill(const CmdFill& fill, const Doer& doer)
	{
		if (doer.self) { doer.game().cellMaps().fillAreas(*doer.self, fill.piece, fill.lineClass); }
		return true;
	}

	static void printFill(std::ostream& o, const CmdFill& fill)
	{
		o << "fill(" << fill.piece << (fill.lineClass.empty() ? "" : ", " + std::string(fill.lineClass)) << ")";
	}

	extern const Verb fillVerb;
	const Verb fillVerb{
		.name = "fill",
		.forms = { { "<fill object>", places::self, kindOf<CmdFill>() } },
		.read = readFill,
		.make = makeFill,
		.check = checkAs<checkFill>,
		.run = runAs<runFill>,
		.print = printAs<printFill>,
	};
}
