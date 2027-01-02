// type.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"

#include <string>

namespace xge
{
	// <type class="word" />: The letter of the key that ran it knocks the
	// first letter off a word of that class (an object with <words>): the
	// word being typed, or else the lowest one starting with it. Refused
	// when no word takes it, so what follows runs only for a letter typed
	// right.
	//
	// <type group="secret" sprite="shown" />: The letters of that group that
	// are the one typed take a look. Refused when none is, or each of them
	// shows it already.
	static void readType(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		command.object = node.getAttribute("group");
		if (command.object.empty() == command.objClass.empty()) { fail(where, "<type> needs a class= (words to knock a letter off) or a group= (letters to give a look)"); }
		if (command.object.empty() != command.sprite.empty()) { fail(where, "<type group=\"...\"> says with sprite= the look its letters take, and <type class=\"...\"> takes none"); }
	}

	static Command makeType(const WrittenCommand& written, const ValueEvaluator&)
	{
		return CmdType{ Name::of(written.objClass), Name::of(written.object), Name::of(written.sprite) };
	}

	static void checkType(const CmdType& type, const Checking& checking)
	{
		if (type.group.empty()) { return; }
		const std::string tag = "<type group=\"" + type.group + "\">";
		checkLetters(checking, type.group, false, tag);
		checkMembersLook(checking, type.group, type.sprite, tag);
	}

	static bool runType(const CmdType& type, const Doer& doer)
	{
		return type.group.empty() ? doer.game().typeLetter(type.objClass) : doer.game().typeInto(type.group, type.sprite);
	}

	static void printType(std::ostream& o, const CmdType& type)
	{
		o << "type(" << type.objClass << type.group << (type.group.empty() ? "" : ", ") << type.sprite << ")";
	}

	extern const Verb typeVerb;
	const Verb typeVerb{
		.name = "type",
		.forms = { { "<type>", in(Place::Input) | in(Place::Action) | in(Place::Condition), kindOf<CmdType>() } },
		.read = readType,
		.make = makeType,
		.check = checkAs<checkType>,
		.run = runAs<runType>,
		.print = printAs<printType>,
	};
}
