// aim.cpp
// XML Game Engine
// author: beefviper
// date: Nov 10, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"
#include "play/chasing.h"
#include "play/geometry.h"
#include "play/verbs.h"

#include <algorithm>
#include <stdexcept>
#include <string>

namespace xge
{
	// <aim>: Faces another object; with <lined>, refused unless it is lined
	// up; with <lead object="shot" />, where it will be when such a shot
	// gets there.
	static void readAim(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		// Optionally only when lined up, within so many pixels.
		requireAttribute(node, "object", where);
		WrittenAim& aim = command.own.emplace<WrittenAim>();
		if (auto lined = findChild(&node, "lined")) { aim.lined = readValue(*lined, where + " > <aim>"); }
		if (auto lead = findChild(&node, "lead")) { aim.lead = requireAttribute(*lead, "object", where + " > <aim> > <lead>"); }
	}

	static Command makeAim(const WrittenCommand& written, const ValueEvaluator& evaluate)
	{
		const std::optional<WrittenValue>& own = ownOf<WrittenAim>(written).lined;
		const bool lined = own.has_value();
		const float within = lined ? evaluate(*own) : 0.0f;
		if (within < 0.0f) { throw std::runtime_error("<aim object=\"" + written.object + "\">: the <lined> is below 0"); }
		return CmdAim{ written.object, lined, within, Name::of(ownOf<WrittenAim>(written).lead) };
	}

	static void checkAim(const CmdAim& aim, const Checking& checking)
	{
		checkObject(checking, aim.target, "<aim>");
		// The piece it leads for, called in a state by its name there.
		if (aim.lead.empty()) { return; }
		const std::string& lead = aim.lead;
		const bool found = std::any_of(checking.objects.begin(), checking.objects.end(), [&](const Object& object)
			{
				const std::string& name = object.name;
				return name == lead || (name.size() > lead.size() && name.ends_with(lead) && name[name.size() - lead.size() - 1] == '.');
			});
		if (!found) { checkObject(checking, aim.lead, "<aim> > <lead>"); }
	}

	// Turns to the nearest of `target` in play: the next shots go straight at
	// where its middle is now, and the object faces that way (to the nearest
	// of the four, or exactly, if it has a heading). Lined, only along one of
	// the eight ways, and refused (false) when none is near enough.
	static bool aimAtNearest(Game& game, Object& object, const CmdAim& command)
	{
		const Object* other = game.nearestInPlay(object, command.target);
		if (!other) { return !command.lined; }

		Vector2f at = middleOf(*other);
		if (!command.lead.empty())
		{
			if (const Object* shot = game.find(command.lead)) { at = meetingPoint(middleOf(object), at, other->velocity, lengthOf(game.startOf(*shot).velocity)); }
		}
		auto way = wayTo(middleOf(object), at);
		if (!way) { return !command.lined; }
		if (command.lined)
		{
			way = linedUp(at - middleOf(object), command.within);
			if (!way) { return false; }
		}

		object.aim = *way;
		object.facing = directionOf(*way);
		if (object.turning.hasHeading)
		{
			object.heading = headingOf(*way);
			object.showHeading();
		}
		return true;
	}

	static bool runAim(const CmdAim& aim, const Doer& doer)
	{
		return !doer.self || aimAtNearest(doer.game(), *doer.self, aim);
	}

	static void printAim(std::ostream& o, const CmdAim& aim)
	{
		o << "aim(" << aim.target << (aim.lined ? ", lined " + std::to_string(aim.within) : std::string()) << (aim.lead.empty() ? std::string() : ", lead " + std::string(aim.lead)) << ")";
	}

	extern const Verb aimVerb;
	const Verb aimVerb{
		.name = "aim",
		.forms = { { "<aim>", places::steering, kindOf<CmdAim>() } },
		.read = readAim,
		.make = makeAim,
		.check = checkAs<checkAim>,
		.run = runAs<runAim>,
		.print = printAs<printAim>,
	};
}
