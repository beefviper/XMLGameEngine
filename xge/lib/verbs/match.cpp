// match.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"
#include "load/spelling.h"

#include <algorithm>
#include <stdexcept>
#include <string>
#include <vector>

namespace xge
{
	// <match>: How many numbers two rows of things share, at the same
	// places or anywhere, into a variable.
	static void readMatch(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		// What group= and with= name is renamed as object= and from= are
		// (a state's own names).
		WrittenMatch match;
		command.object = requireAttribute(node, "group", where);
		command.from = requireAttribute(node, "with", where);
		requireAttribute(node, "variable", where);
		requireAttribute(node, "into", where);
		if (command.variable.find('.') != std::string::npos)
		{
			fail(where, "<match variable=\"" + command.variable + "\">: variable= names the members' variable alone (variable=\"hue\")");
		}
		for (auto child = node.getFirstChild(); child; child = child->getNextSibling())
		{
			if (child->getName() != "anywhere") { fail(where, "<match> holds only <anywhere />, not <" + child->getName() + ">"); }
			match.anywhere = true;
		}
		command.own = std::move(match);
	}

	static Command makeMatch(const WrittenCommand& written, const ValueEvaluator&)
	{
		const WrittenMatch& match = ownOf<WrittenMatch>(written);
		return CmdMatch{ Name::of(written.object), Name::of(written.from), Name::of(written.variable), VariableName::of(written.into), match.anywhere };
	}

	static void checkMatch(const CmdMatch& match, const Checking& checking)
	{
		const std::string tag = "<match group=\"" + match.group.str() + "\" with=\"" + match.with.str() + "\">";
		for (const Name name : { match.group, match.with })
		{
			const Object* holder = findObject(checking.objects, name.str());
			if (!(holder && checking.parts.holders.find(holder->id)) && !isGroup(checking.objects, name.str()))
			{
				throw std::runtime_error(checking.where + ": " + tag + ": '" + name.str() + "' is no group and no holder" + didYouMean(name.str(), objectNames(checking.objects)));
			}
		}
		checkVariable(checking, match.target, tag);
		refuseFollowed(checking, match.target, tag);
	}

	namespace
	{
		// The numbers of a holder's items, the bottom first, or of a
		// group's members in their order.
		std::vector<float> numbersOf(Game& game, Name name, Name variable)
		{
			std::vector<float> numbers;
			const auto value = [&](const Object& object) { return object.variable.valueOr(variable, 0.0f); };
			for (const Object& object : game.getCurrentObjects())
			{
				if (object.name == name && game.isHolder(object))
				{
					for (const Object* item : game.holders().heldIn(name)) { numbers.push_back(value(*item)); }
					return numbers;
				}
			}
			for (const Object& object : game.getCurrentObjects())
			{
				if (object.inGroup(name) || object.inGroup(game.fullName(name))) { numbers.push_back(value(object)); }
			}
			return numbers;
		}
	}

	static bool runMatch(const CmdMatch& match, const Doer& doer)
	{
		Game& game = doer.game();
		const std::vector<float> mine = numbersOf(game, match.group, match.variable);
		std::vector<float> theirs = numbersOf(game, match.with, match.variable);
		int matched = 0;
		if (!match.anywhere)
		{
			for (std::size_t at = 0; at < std::min(mine.size(), theirs.size()); ++at)
			{
				if (mine[at] == theirs[at]) { ++matched; }
			}
		}
		else
		{
			// Each of theirs taken once.
			for (const float number : mine)
			{
				const auto found = std::find(theirs.begin(), theirs.end(), number);
				if (found != theirs.end()) { theirs.erase(found); ++matched; }
			}
		}
		game.setNumber(match.target, static_cast<float>(matched));
		return true;
	}

	static void printMatch(std::ostream& o, const CmdMatch& match)
	{
		o << "match(" << match.group << ", " << match.with << ", " << match.variable << (match.anywhere ? ", anywhere" : "") << ", " << match.target.written() << ")";
	}

	extern const Verb matchVerb;
	const Verb matchVerb{
		.name = "match",
		.forms = { { "<match>", places::changes, kindOf<CmdMatch>() } },
		.names = { .object = Naming::Object, .into = Naming::Variable, .from = Naming::Object },
		.read = readMatch,
		.make = makeMatch,
		.check = checkAs<checkMatch>,
		.run = runAs<runMatch>,
		.print = printAs<printMatch>,
	};
}
