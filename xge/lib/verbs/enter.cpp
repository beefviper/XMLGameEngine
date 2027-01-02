// enter.cpp
// XML Game Engine
// author: beefviper
// date: Nov 10, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"

#include <memory>

namespace xge
{
	// <enter>: Goes to another scene of the state. With an <otherwise> it
	// becomes a condition that tries it (WrittenCondition::tries).
	static void readEnter(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		readScenePlace(node, where, command);
		if (!command.scene.empty() + !command.way.empty() + std::holds_alternative<WrittenScenePlace>(command.own) != 1)
		{
			fail(where, "<enter> names a scene=\"...\" or a way=\"...\", or holds <next />, <previous /> or <number>, one of them");
		}
		if (ownOf<WrittenScenePlace>(command).place == ScenePlace::Current) { fail(where, "<enter> <current /> goes nowhere; <reset> <current /> starts the scene again"); }
		if (!command.scene.empty() && findChild(&node, "otherwise")) { fail(where + " > <enter> > <otherwise>", "never runs: a scene named by scene= is always there"); }
		tryWithOtherwise(node, where, command);
	}

	static Command makeEnter(const WrittenCommand& written, const ValueEvaluator& worth)
	{
		return CmdEnterScene{ whichScene(written, worth) };
	}

	static void checkEnter(const CmdEnterScene& enter, const Checking& checking)
	{
		checkScene(checking, "enter", enter.which);
	}

	static bool runEnter(const CmdEnterScene& enterScene, const Doer& doer)
	{
		return doer.game().enter(enterScene.which);
	}

	static void printEnter(std::ostream& o, const CmdEnterScene& enterScene)
	{
		const WhichScene& which = enterScene.which;
		o << "enter(" << (which.scene.empty() ? describe(which) : which.scene.str()) << ")";
	}

	extern const Verb enterVerb;
	const Verb enterVerb{
		.name = "enter",
		.forms = { { "<enter>", places::changes, kindOf<CmdEnterScene>() } },
		.read = readEnter,
		.make = makeEnter,
		.check = checkAs<checkEnter>,
		.run = runAs<runEnter>,
		.print = printAs<printEnter>,
	};
}
