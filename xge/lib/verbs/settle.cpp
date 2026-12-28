// settle.cpp
// XML Game Engine
// author: beefviper
// date: Nov 10, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/reading.h"

#include <memory>
#include <string>

namespace xge
{
	// <settle>: A falling shape becomes part of its map.
	static void readSettle(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		const std::unique_ptr<XmlNode> child = node.getFirstChild();
		if (!child) { return; }
		if (child->getName() != "fall" || child->getNextSibling()) { fail(where + " > <settle>", "holds <" + child->getName() + ">; expected one <fall />, or nothing"); }
		WrittenSettle& settle = command.own.emplace<WrittenSettle>();
		settle.falls = true;
		settle.fallClass = child->getAttribute("class");
	}

	static Command makeSettle(const WrittenCommand& written, const ValueEvaluator&)
	{
		const WrittenSettle& own = ownOf<WrittenSettle>(written);
		return CmdSettle{ own.falls, own.fallClass };
	}

	static bool runSettle(const CmdSettle& settle, const Doer& doer)
	{
		if (doer.self) { doer.game().cellMaps().settle(*doer.self, settle); }
		return true;
	}

	static void printSettle(std::ostream& o, const CmdSettle& settle)
	{
		o << "settle";
		if (settle.falls) { o << "(fall" << (settle.fallClass.empty() ? std::string{} : " " + settle.fallClass) << ")"; }
	}

	extern const Verb settleVerb;
	const Verb settleVerb{
		.name = "settle",
		.forms = { { "<settle />", places::self, kindOf<CmdSettle>() } },
		.read = readSettle,
		.make = makeSettle,
		.run = runAs<runSettle>,
		.print = printAs<printSettle>,
	};
}
