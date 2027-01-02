// spell.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"

#include <cmath>
#include <optional>
#include <stdexcept>
#include <string>

namespace xge
{
	// <spell object="safe" into="row" />: An object's word laid out over a
	// group, a letter for each member. Those past its end go out of play.
	// Both names are objects', where into= names a variable, so the group is
	// kept as from=.
	static void readSpell(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		requireAttribute(node, "object", where);
		command.from = requireAttribute(node, "into", where);
		command.into.clear();
		WrittenSpell& own = command.own.emplace<WrittenSpell>();
		if (const auto row = findChild(&node, "row")) { own.row = readValue(*row, where + " > <spell>"); }
	}

	static Command makeSpell(const WrittenCommand& written, const ValueEvaluator& evaluate)
	{
		const std::optional<WrittenValue>& row = ownOf<WrittenSpell>(written).row;
		return CmdSpell{ Name::of(written.object), Name::of(written.from), row ? std::optional(static_cast<int>(std::lround(evaluate(*row)))) : std::nullopt };
	}

	static void checkSpell(const CmdSpell& spell, const Checking& checking)
	{
		const std::string tag = "<spell object=\"" + spell.from + "\" into=\"" + spell.into + "\">";
		checkObject(checking, spell.from, tag);
		if (!holdsWord(checking, spell.from)) { throw std::runtime_error(checking.where + ": " + tag + ": '" + spell.from + "' has no <words> or <entry> to hold a word"); }
		checkLetters(checking, spell.into, spell.row.has_value(), tag);
	}

	static bool runSpell(const CmdSpell& spell, const Doer& doer)
	{
		return doer.game().spell(spell.from, spell.into, spell.row);
	}

	static void printSpell(std::ostream& o, const CmdSpell& spell)
	{
		o << "spell(" << spell.from << ", " << spell.into;
		if (spell.row) { o << ", row " << *spell.row; }
		o << ")";
	}

	extern const Verb spellVerb;
	const Verb spellVerb{
		.name = "spell",
		.forms = { { "<spell>", places::changes, kindOf<CmdSpell>() } },
		.names = { .object = Naming::Object, .from = Naming::Object },
		.read = readSpell,
		.make = makeSpell,
		.check = checkAs<checkSpell>,
		.run = runAs<runSpell>,
		.print = printAs<printSpell>,
	};
}
