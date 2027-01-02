// copy.cpp
// XML Game Engine
// author: beefviper
// date: Nov 10, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"

#include <algorithm>
#include <stdexcept>
#include <string>
#include <utility>
#include <variant>

namespace xge
{
	// <copy>: One variable's value into another, or with word= an object's
	// word into another object. Those two are kept as object= and from=: both
	// name an object, where into= names a variable.
	static void readCopy(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		requireAttribute(node, "into", where);
		const std::string word = node.getAttribute("word");
		if (word.empty())
		{
			requireAttribute(node, "variable", where);
			return;
		}
		if (!command.variable.empty()) { throw std::runtime_error(where + ": copies a number with variable=, or a word with word=, not both"); }
		command.object = word;
		command.from = std::exchange(command.into, {});
	}

	static Command makeCopy(const WrittenCommand& written, const ValueEvaluator&)
	{
		if (written.variable.empty()) { return CmdCopyWord{ written.object, Name::of(written.from) }; }
		return CmdCopy{ VariableName::of(written.variable), VariableName::of(written.into) };
	}

	static void checkCopyWord(const CmdCopyWord& copy, const Checking& checking)
	{
		const std::string tag = "<copy word=\"" + copy.from + "\" into=\"" + copy.into + "\" />";
		for (const Name name : { copy.from, copy.into })
		{
			checkObject(checking, name, tag, "object");
			const bool holds = std::any_of(checking.objects.begin(), checking.objects.end(), [&](const Object& object) { return object.name == name && checking.parts.words.has(object.id); });
			if (!holds) { throw std::runtime_error(checking.where + ": " + tag + ": '" + name + "' has no <words> or <entry> to hold a word"); }
		}
	}

	static bool runCopyWord(const CmdCopyWord& copy, const Doer& doer)
	{
		Game& game = doer.game();
		const Object* const from = game.find(copy.from);
		Object* const into = game.find(copy.into);
		const Object::Word* const word = from ? game.parts().words.find(from->id) : nullptr;
		return word && into && game.giveWord(*into, word->word);
	}

	static void printCopyWord(std::ostream& o, const CmdCopyWord& copy)
	{
		o << "copy word(" << copy.from << ", " << copy.into << ")";
	}

	static void checkCopy(const CmdCopy& copy, const Checking& checking)
	{
		// Both are owner.variable: a copy reads one object's variable and writes
		// another's.
		const std::string tag = "<copy variable=\"" + copy.from.written() + "\" into=\"" + copy.into.written() + "\" />";
		checkVariable(checking, copy.from, tag);
		checkVariable(checking, copy.into, tag);
		refuseFollowed(checking, copy.into, tag);
	}

	static bool runCopy(const CmdCopy& copy, const Doer& doer)
	{
		doer.game().copyVariable(copy.from, copy.into);
		return true;
	}

	static void printCopy(std::ostream& o, const CmdCopy& copy)
	{
		o << "copy(" << copy.from.written() << ", " << copy.into.written() << ")";
	}

	// Each of the two commands by its own.
	static void checkEither(const Command& command, const Checking& checking)
	{
		if (const auto* word = std::get_if<CmdCopyWord>(&command)) { checkCopyWord(*word, checking); }
		else { checkCopy(std::get<CmdCopy>(command), checking); }
	}

	static bool runEither(const Command& command, const Doer& doer)
	{
		const auto* word = std::get_if<CmdCopyWord>(&command);
		return word ? runCopyWord(*word, doer) : runCopy(std::get<CmdCopy>(command), doer);
	}

	static void printEither(std::ostream& o, const Command& command)
	{
		if (const auto* word = std::get_if<CmdCopyWord>(&command)) { printCopyWord(o, *word); }
		else { printCopy(o, std::get<CmdCopy>(command)); }
	}

	static std::size_t formOfCopy(const Command& command) { return std::holds_alternative<CmdCopy>(command) ? 0 : 1; }

	extern const Verb copyVerb;
	const Verb copyVerb{
		.name = "copy",
		.forms = { { "<copy variable>", places::changes, kindOf<CmdCopy>() }, { "<copy word>", places::changes, kindOf<CmdCopyWord>() } },
		.formOf = formOfCopy,
		.names = { .variable = Naming::Variable, .into = Naming::Variable, .from = Naming::Object },
		.read = readCopy,
		.make = makeCopy,
		.check = checkEither,
		.run = runEither,
		.print = printEither,
	};
}
