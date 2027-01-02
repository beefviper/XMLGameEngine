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
#include <cmath>
#include <cstddef>
#include <optional>
#include <stdexcept>
#include <string>
#include <vector>

namespace xge
{
	// <match>: How many numbers (or letters) two rows of things share, at
	// the same places or anywhere, into a variable; and a look for each of
	// the first by how it did.
	static void readMatch(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		// What group= and with= name is renamed as object= and from= are
		// (a state's own names).
		WrittenMatch match;
		command.object = requireAttribute(node, "group", where);
		command.from = requireAttribute(node, "with", where);
		if (command.variable.find('.') != std::string::npos)
		{
			fail(where, "<match variable=\"" + command.variable + "\">: variable= names the members' variable alone (variable=\"hue\")");
		}
		for (auto child = node.getFirstChild(); child; child = child->getNextSibling())
		{
			const std::string tag = child->getName();
			if (tag == "row") { match.row = readValue(*child, where + " > <match>"); }
			else if (tag == "anywhere") { match.anywhere = true; }
			else if (tag == "right") { match.right = requireAttribute(*child, "sprite", where); }
			else if (tag == "elsewhere") { match.elsewhere = requireAttribute(*child, "sprite", where); }
			else if (tag == "nowhere") { match.nowhere = requireAttribute(*child, "sprite", where); }
			else { fail(where, "<match> holds <row>, <anywhere />, <right>, <elsewhere> and <nowhere>, not <" + tag + ">"); }
		}
		if (command.into.empty() && match.right.empty() && match.elsewhere.empty() && match.nowhere.empty())
		{
			fail(where, "<match> changes nothing; give it an into= for how many match, or a <right>, <elsewhere> or <nowhere> look");
		}
		command.own = std::move(match);
	}

	static Command makeMatch(const WrittenCommand& written, const ValueEvaluator& evaluate)
	{
		const WrittenMatch& match = ownOf<WrittenMatch>(written);
		CmdMatch made{ Name::of(written.object), Name::of(written.from), Name::of(written.variable), {}, match.anywhere, Name::of(match.right), Name::of(match.elsewhere), Name::of(match.nowhere), std::nullopt };
		if (!written.into.empty()) { made.target = VariableName::of(written.into); }
		if (match.row) { made.row = static_cast<int>(std::lround(evaluate(*match.row))); }
		return made;
	}

	static void checkMatch(const CmdMatch& match, const Checking& checking)
	{
		const std::string tag = "<match group=\"" + match.group.str() + "\" with=\"" + match.with.str() + "\">";
		const bool letters = match.variable.empty();
		for (const Name name : { match.group, match.with })
		{
			if (letters && holdsWord(checking, name)) { continue; }
			const Object* holder = findObject(checking.objects, name.str());
			if (!(holder && checking.parts.holders.find(holder->id)) && !isGroup(checking.objects, name.str()))
			{
				throw std::runtime_error(checking.where + ": " + tag + ": '" + name.str() + "' is no group and no holder" + (letters ? ", and has no word" : "") + didYouMean(name.str(), objectNames(checking.objects)));
			}
			if (letters) { checkLetters(checking, name, match.row && name == match.group, tag); }
		}
		if (match.row && !letters) { throw std::runtime_error(checking.where + ": " + tag + ": <row> is for letters, so it goes with no variable="); }
		for (const Name look : { match.right, match.elsewhere, match.nowhere })
		{
			if (look.empty()) { continue; }
			if (!isGroup(checking.objects, match.group.str())) { throw std::runtime_error(checking.where + ": " + tag + ": '" + match.group + "' is no group, so it has no members to take a look"); }
			checkMembersLook(checking, match.group, look, tag);
		}
		if (match.target.variable.empty()) { return; }
		checkVariable(checking, match.target, tag);
		refuseFollowed(checking, match.target, tag);
	}

	namespace
	{
		// What is compared: a number, or a letter as one. Its member, for a
		// look; none for a letter of an object's word.
		struct Compared
		{
			float number{};
			Object* member{ nullptr };
		};

		// The numbers of a holder's items, the bottom first, or of a
		// group's members in their order.
		std::vector<Compared> numbersOf(Game& game, Name name, Name variable)
		{
			std::vector<Compared> numbers;
			const auto value = [&](const Object& object) { return object.variable.valueOr(variable, 0.0f); };
			for (const Object& object : game.getCurrentObjects())
			{
				if (object.name == name && game.isHolder(object))
				{
					for (const Object* item : game.holders().heldIn(name)) { numbers.push_back({ value(*item) }); }
					return numbers;
				}
			}
			for (Object& object : game.getCurrentObjects())
			{
				if (object.inGroup(name) || object.inGroup(game.fullName(name))) { numbers.push_back({ value(object), &object }); }
			}
			return numbers;
		}

		// The letters of an object's word, or of a group's members (one row
		// of them) in their order, those out of play passed over.
		std::vector<Compared> lettersOf(Game& game, Name name, std::optional<int> row)
		{
			std::vector<Compared> letters;
			const auto add = [&](const std::string& word, Object* member)
			{
				for (const char letter : inCapitals(word)) { letters.push_back({ static_cast<float>(letter), member }); }
			};
			const auto& words = game.parts().words;
			const auto isIn = [&](const Object& object) { return object.inGroup(name) || object.inGroup(game.fullName(name)); };
			// A group's name finds its first member too.
			if (const Object* const object = game.find(name); object && !isIn(*object))
			{
				if (const Object::Word* const word = words.find(object->id)) { add(word->word, nullptr); }
				return letters;
			}
			for (Object& object : game.getCurrentObjects())
			{
				const Object::Word* const word = isIn(object) && object.isVisible ? words.find(object.id) : nullptr;
				if (word && (!row || word->row == *row)) { add(word->word, &object); }
			}
			return letters;
		}

		enum class Fit { Nowhere, Elsewhere, Right };

		// How each of `mine` did, each of `theirs` taken once, and first by
		// the one at its own place.
		std::vector<Fit> compare(const std::vector<Compared>& mine, const std::vector<Compared>& theirs)
		{
			std::vector<Fit> did(mine.size(), Fit::Nowhere);
			std::vector<bool> taken(theirs.size(), false);
			for (std::size_t at = 0; at < std::min(mine.size(), theirs.size()); ++at)
			{
				if (mine[at].number != theirs[at].number) { continue; }
				did[at] = Fit::Right;
				taken[at] = true;
			}
			for (std::size_t at = 0; at < mine.size(); ++at)
			{
				for (std::size_t other = 0; did[at] == Fit::Nowhere && other < theirs.size(); ++other)
				{
					if (taken[other] || mine[at].number != theirs[other].number) { continue; }
					did[at] = Fit::Elsewhere;
					taken[other] = true;
				}
			}
			return did;
		}
	}

	static bool runMatch(const CmdMatch& match, const Doer& doer)
	{
		Game& game = doer.game();
		const auto of = [&](Name name, std::optional<int> row) { return match.variable.empty() ? lettersOf(game, name, row) : numbersOf(game, name, match.variable); };
		const std::vector<Compared> mine = of(match.group, match.row);
		const std::vector<Fit> did = compare(mine, of(match.with, std::nullopt));
		for (std::size_t at = 0; at < mine.size(); ++at)
		{
			const Name look = did[at] == Fit::Right ? match.right : did[at] == Fit::Elsewhere ? match.elsewhere : match.nowhere;
			if (!look.empty() && mine[at].member) { game.showLook(*mine[at].member, look); }
		}
		if (match.target.variable.empty()) { return true; }
		const auto matched = std::count_if(did.begin(), did.end(), [&](Fit each) { return each == Fit::Right || (match.anywhere && each == Fit::Elsewhere); });
		game.setNumber(match.target, static_cast<float>(matched));
		return true;
	}

	static void printMatch(std::ostream& o, const CmdMatch& match)
	{
		o << "match(" << match.group << ", " << match.with;
		if (!match.variable.empty()) { o << ", " << match.variable; }
		if (match.row) { o << ", row " << *match.row; }
		if (match.anywhere) { o << ", anywhere"; }
		if (!match.target.variable.empty()) { o << ", " << match.target.written(); }
		o << ")";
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
