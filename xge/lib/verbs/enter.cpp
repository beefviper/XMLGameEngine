// enter.cpp
// XML Game Engine
// author: beefviper
// date: Nov 10, 2026

#include "verbs/verb.h"
#include "game/condition.h"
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
		const std::unique_ptr<XmlNode> otherwise = findChild(&node, "otherwise");
		if (!otherwise) { return; }

		auto tried = std::make_shared<WrittenCondition>();
		tried->tries = true;
		tried->line = command.line;
		const std::string here = where + " > <enter> > <otherwise>";
		for (std::unique_ptr<XmlNode> each = otherwise->getFirstChild(); each != nullptr; each = each->getNextSibling())
		{
			tried->unheld.push_back(readCommand(*each, here));
		}
		if (tried->unheld.empty()) { fail(here, "is empty; leave it out"); }
		if (!command.scene.empty()) { fail(here, "never runs: a scene named by scene= is always there"); }
		tried->commands.push_back(std::move(command));

		command = {};
		command.verb = "condition";
		command.line = tried->line;
		command.test = std::move(tried);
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
