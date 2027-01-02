// obey.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"
#include "play/executor.h"

#include <cstddef>
#include <stdexcept>
#include <string>
#include <vector>

namespace xge
{
	// <obey word="you" with="bag" />: what was typed, done: its deed and its
	// thing looked for, and what they are <told> run. Refused when nobody
	// does anything about it.
	static void readObey(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		const std::string here = where + " > <obey>";
		WrittenObey own{ node.getAttribute("word"), node.getAttribute("deed"), node.getAttribute("with") };
		if (own.word.empty() == own.deed.empty()) { fail(here, "needs word=\"...\", whose word is the order, or deed=\"...\", one of them"); }
		if (!own.deed.empty() && !own.with.empty()) { fail(here, "with= is where the things of a typed order are looked for too; a deed= has none"); }
		command.own = std::move(own);
		tryWithOtherwise(node, where, command);
	}

	static Command makeObey(const WrittenCommand& written, const ValueEvaluator&)
	{
		const WrittenObey& own = ownOf<WrittenObey>(written);
		return CmdObey{ Name::of(own.word), Name::of(own.deed), Name::of(own.with) };
	}

	static void checkObey(const CmdObey& obey, const Checking& checking)
	{
		if (!obey.deed.empty()) { checkDeed(checking.deeds, obey.deed, checking.where + ": <obey deed=\"" + obey.deed + "\">"); return; }
		const std::string tag = "<obey word=\"" + obey.word + "\">";
		if (checking.deeds.all.empty()) { throw std::runtime_error(checking.where + ": " + tag + ": the game has no <deeds> to order"); }
		checkObject(checking, obey.word, tag);
		if (!holdsWord(checking, obey.word)) { throw std::runtime_error(checking.where + ": " + tag + ": '" + obey.word + "' has no <entry> or <words>, so no word to obey"); }
		if (!obey.with.empty()) { checkObject(checking, obey.with, "<obey with>"); }
	}

	static bool runObey(const CmdObey& obey, const Doer& doer)
	{
		// Copied: what runs can end the state they are the state's.
		struct Said
		{
			Game::Answer by;
			std::vector<Command> commands;
		};
		Game& game = doer.game();
		std::vector<Said> all;
		for (const Game::Answer& answer : game.answersTo(obey)) { all.push_back({ answer, *answer.commands }); }
		for (const Said& said : all)
		{
			if (game.isHeard()) { game.tell({ Topic::Action, Did::Ran, said.by.from, said.by.action, said.by.line }); }
			Doer told = Doer::of(said.by.thing);
			told.byRule = doer.byRule;
			if (said.by.own) { told.action = &said.by.action; }
			std::size_t done = 0;
			while (done < said.commands.size() && doer.executor->run(said.commands[done], told)) { ++done; }
			if (done > 0 || said.commands.empty()) { return true; }
			if (game.isHeard()) { game.tell({ Topic::Action, Did::Refused, said.by.from, said.by.action, said.by.line }); }
		}
		return false;
	}

	static void printObey(std::ostream& o, const CmdObey& obey)
	{
		o << "obey(" << (obey.deed.empty() ? obey.word : obey.deed) << ")";
	}

	extern const Verb obeyVerb;
	const Verb obeyVerb{
		.name = "obey",
		.forms = { { "<obey>", places::order, kindOf<CmdObey>() } },
		.read = readObey,
		.make = makeObey,
		.check = checkAs<checkObey>,
		.run = runAs<runObey>,
		.print = printAs<printObey>,
	};
}
