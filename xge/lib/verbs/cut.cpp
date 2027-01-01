// cut.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"

#include <algorithm>
#include <stdexcept>
#include <string>

namespace xge
{
	// <cut>: Parts a <tie>: a rope where it was touched, else in its middle.
	static Command makeCut(const WrittenCommand& written, const ValueEvaluator&)
	{
		return CmdCut{ written.object };
	}

	static void checkCut(const CmdCut& cut, const Checking& checking)
	{
		if (cut.target.empty()) { return; }
		checkObject(checking, cut.target, "<cut>", "object or group");
		const bool ties = std::any_of(checking.objects.begin(), checking.objects.end(), [&](const Object& object) { return object.isTie && object.named(cut.target); });
		if (!ties) { throw std::runtime_error(checking.where + ": <cut object=\"" + cut.target + "\" />: '" + cut.target + "' has no <tie> to cut"); }
	}

	static void cutTie(Game& game, const Object& object)
	{
		Object::Tie* tie = game.parts().ties.find(object.id);
		if (!tie || tie->parted || tie->cut) { return; }
		tie->cut = true;
		tie->cutAt = tie->touchedAt;
	}

	static bool runCut(const CmdCut& cut, const Doer& doer)
	{
		Game& game = doer.game();
		if (cut.target.empty())
		{
			if (doer.self) { cutTie(game, *doer.self); }
			return true;
		}
		for (const Object& object : game.getCurrentObjects())
		{
			if (object.isTie && object.named(cut.target)) { cutTie(game, object); }
		}
		return true;
	}

	// Bare, it is about the object running it; with object=, about those named.
	static std::size_t formOfCut(const Command& command)
	{
		return std::get<CmdCut>(command).target.empty() ? 0 : 1;
	}

	static void printCut(std::ostream& o, const CmdCut& cut)
	{
		o << "cut" << (cut.target.empty() ? "" : "(" + cut.target + ")");
	}

	extern const Verb cutVerb;
	const Verb cutVerb{
		.name = "cut",
		.forms = { { "<cut />", places::self, kindOf<CmdCut>() }, { "<cut object>", places::changes, kindOf<CmdCut>() } },
		.formOf = formOfCut,
		.make = makeCut,
		.check = checkAs<checkCut>,
		.run = runAs<runCut>,
		.print = printAs<printCut>,
	};
}
