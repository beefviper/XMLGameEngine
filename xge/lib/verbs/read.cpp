// read.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"

#include <algorithm>
#include <stdexcept>

namespace xge
{
	// <read object="story" />: the rest of its letters, else its next page.
	// With an <otherwise>, for the last page, it becomes a condition that
	// tries it (WrittenCondition::tries).
	static void readRead(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		tryWithOtherwise(node, where, command);
	}

	static Command makeRead(const WrittenCommand& written, const ValueEvaluator&)
	{
		return CmdRead{ written.object };
	}

	static void checkRead(const CmdRead& read, const Checking& checking)
	{
		if (read.target.empty()) { return; }
		checkObject(checking, read.target, "<read>", "object or group");
		const bool page = std::any_of(checking.objects.begin(), checking.objects.end(), [&](const Object& object) { return object.named(read.target) && checking.parts.readings.has(object.id); });
		if (!page) { throw std::runtime_error(checking.where + ": <read object=\"" + read.target + "\" />: its text has no <page> or <paragraph> to read on in"); }
	}

	static bool runRead(const CmdRead& read, const Doer& doer)
	{
		Game& game = doer.game();
		if (read.target.empty()) { return doer.self && game.readOn(*doer.self); }
		bool any = false;
		for (Object& object : game.getCurrentObjects())
		{
			if (object.named(read.target) && game.isShown(object) && game.readOn(object)) { any = true; }
		}
		return any;
	}

	// Bare, it is about the object running it; with object=, about those named.
	static std::size_t formOfRead(const Command& command)
	{
		return std::get<CmdRead>(command).target.empty() ? 0 : 1;
	}

	static void printRead(std::ostream& o, const CmdRead& read)
	{
		o << "read(" << read.target << ")";
	}

	extern const Verb readVerb;
	const Verb readVerb{
		.name = "read",
		.forms = { { "<read />", places::self, kindOf<CmdRead>() }, { "<read object>", places::changes, kindOf<CmdRead>() } },
		.formOf = formOfRead,
		.read = readRead,
		.make = makeRead,
		.check = checkAs<checkRead>,
		.run = runAs<runRead>,
		.print = printAs<printRead>,
	};
}
