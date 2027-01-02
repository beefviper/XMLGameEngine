// ask.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"

#include <stdexcept>

namespace xge
{
	// <ask object="you" />: a word is typed into it from now on, until it is
	// done (Asking); of a menu, it is the one that listens (Menus).
	static void readAsk(const XmlNode& node, const std::string& where, WrittenCommand&)
	{
		requireAttribute(node, "object", where);
	}

	static Command makeAsk(const WrittenCommand& written, const ValueEvaluator&)
	{
		return CmdAsk{ written.object };
	}

	static void checkAsk(const CmdAsk& ask, const Checking& checking)
	{
		checkObject(checking, ask.target, "<ask>", "object");
		for (const Object& object : checking.objects)
		{
			if (object.name == ask.target && (checking.parts.entries.has(object.id) || checking.parts.menus.has(object.id))) { return; }
		}
		throw std::runtime_error(checking.where + ": <ask object=\"" + ask.target + "\" />: it has no <entry> to type in, and is no group with a <menu>");
	}

	static bool runAsk(const CmdAsk& ask, const Doer& doer)
	{
		Object* const object = doer.game().find(ask.target);
		if (object && doer.game().parts().menus.has(object->id)) { return doer.game().menus().ask(*object); }
		return object && doer.game().asking().ask(*object);
	}

	static void printAsk(std::ostream& o, const CmdAsk& ask)
	{
		o << "ask(" << ask.target << ")";
	}

	extern const Verb askVerb;
	const Verb askVerb{
		.name = "ask",
		.forms = { { "<ask>", places::changes, kindOf<CmdAsk>() } },
		.read = readAsk,
		.make = makeAsk,
		.check = checkAs<checkAsk>,
		.run = runAs<runAsk>,
		.print = printAs<printAsk>,
	};
}
