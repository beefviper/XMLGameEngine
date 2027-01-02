// talk.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"
#include "load/spelling.h"

#include <ostream>
#include <stdexcept>
#include <string>
#include <vector>

namespace xge
{
	// <talk name="cook" />: that talk begins, in place of any that is on.
	static void readTalk(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		command.own.emplace<WrittenTalkNamed>().name = requireAttribute(node, "name", where);
	}

	static Command makeTalk(const WrittenCommand& written, const ValueEvaluator&)
	{
		return CmdTalk{ Name::of(ownOf<WrittenTalkNamed>(written).name) };
	}

	static void checkTalk(const CmdTalk& talk, const Checking& checking)
	{
		std::vector<std::string> names;
		for (const State& state : checking.states)
		{
			for (const TalksHeld::Talk& each : state.talks.all)
			{
				if (each.name == talk.name) { return; }
				names.push_back(each.name.str());
			}
		}
		throw std::runtime_error(checking.where + ": <talk name=\"" + talk.name + "\" />: no state's <talks> has one of that name" + didYouMean(talk.name.str(), names));
	}

	static bool runTalk(const CmdTalk& talk, const Doer& doer)
	{
		return doer.game().talks().begin(talk.name, *doer.executor);
	}

	static void printTalk(std::ostream& o, const CmdTalk& talk)
	{
		o << "talk(" << talk.name << ")";
	}

	extern const Verb talkVerb;
	const Verb talkVerb{
		.name = "talk",
		.forms = { { "<talk>", places::changes, kindOf<CmdTalk>() } },
		.read = readTalk,
		.make = makeTalk,
		.check = checkAs<checkTalk>,
		.run = runAs<runTalk>,
		.print = printAs<printTalk>,
	};
}
