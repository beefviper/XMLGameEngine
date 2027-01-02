// place.cpp
// XML Game Engine
// author: beefviper
// date: Nov 10, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"

namespace xge
{
	// <place>: Sets down what it picked, where it is; or puts itself, or the
	// thing object= names, in a scene or with the object that holds it.
	static void readPlace(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		const bool here = findChild(&node, "here") != nullptr;
		if (here + !command.scene.empty() + !command.into.empty() > 1) { fail(where + " > <place>", "goes to one of <here />, scene=\"...\" and into=\"...\""); }
		if (!command.object.empty() && !here && command.scene.empty() && command.into.empty()) { fail(where + " > <place object=\"" + command.object + "\">", "goes nowhere: give it <here />, scene=\"...\" or into=\"...\""); }
		command.own = WrittenPlacing{ here };
		tryWithOtherwise(node, where, command);
	}

	static Command makePlace(const WrittenCommand& written, const ValueEvaluator&)
	{
		return CmdPlace{ Name::of(written.into), Name::of(written.object), Name::of(written.scene), ownOf<WrittenPlacing>(written).here };
	}

	static void checkPlacing(const CmdPlace& place, const Checking& checking)
	{
		if (!place.object.empty()) { checkObject(checking, place.object, "<place object=\"" + place.object + "\">"); }
		if (!place.into.empty()) { checkObject(checking, place.into, "<place into=\"" + place.into + "\">", "object or group"); }
		if (!place.scene.empty()) { checkScene(checking, "place", { .scene = place.scene }); }
	}

	static bool runPlace(const CmdPlace& place, const Doer& doer)
	{
		Game& game = doer.game();
		Object* const self = place.object.empty() ? doer.self : game.find(place.object);
		if (self && (place.here || !place.scene.empty() || (!place.into.empty() && !game.isHand(*self)))) { return game.place(*self, place); }
		return self && (game.isHand(*self) ? game.holders().layItems(*self, place.into) : game.cellMaps().placePiece(*self));
	}

	static void printPlace(std::ostream& o, const CmdPlace& place)
	{
		o << "place";
		const std::string to = place.here ? "here" : place.into.empty() ? place.scene.str() : place.into.str();
		if (!place.object.empty()) { o << "(" << place.object << ", " << to << ")"; }
		else if (!to.empty()) { o << "(" << to << ")"; }
	}

	static std::size_t formOfPlace(const Command& command)
	{
		return std::get<CmdPlace>(command).object.empty() ? 0 : 1;
	}

	extern const Verb placeVerb;
	const Verb placeVerb{
		.name = "place",
		.forms = { { "<place />", places::self, kindOf<CmdPlace>() }, { "<place object>", places::changes, kindOf<CmdPlace>() } },
		.formOf = formOfPlace,
		.names = { .object = Naming::Object, .into = Naming::Object },
		.read = readPlace,
		.make = makePlace,
		.check = checkAs<checkPlacing>,
		.run = runAs<runPlace>,
		.print = printAs<printPlace>,
	};
}
