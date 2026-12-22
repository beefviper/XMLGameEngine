// aim.cpp
// XML Game Engine
// author: beefviper
// date: Nov 10, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"
#include "play/geometry.h"
#include "play/verbs.h"

#include <algorithm>
#include <cmath>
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

	// Where a shot at `speed` from `from` meets a target at `at` moving at
	// `velocity`: the nearest time t with |at + velocity t - from| = speed t.
	// None when the target outruns it, and then the shot goes at where it is.
	static Vector2f ledTo(Vector2f from, Vector2f at, Vector2f velocity, float speed)
	{
		const Vector2f gap = at - from;
		const float a = velocity.x * velocity.x + velocity.y * velocity.y - speed * speed;
		const float b = 2.0f * (gap.x * velocity.x + gap.y * velocity.y);
		const float c = gap.x * gap.x + gap.y * gap.y;
		float t = -1.0f;
		if (std::abs(a) < 0.0001f) { t = b < 0.0f ? -c / b : -1.0f; }
		else
		{
			const float under = b * b - 4.0f * a * c;
			if (under >= 0.0f)
			{
				const float root = std::sqrt(under);
				const float first = (-b - root) / (2.0f * a);
				const float second = (-b + root) / (2.0f * a);
				t = first > 0.0f && (first < second || second <= 0.0f) ? first : second;
			}
		}
		return t > 0.0f ? at + velocity * t : at;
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
			if (const Object* shot = game.find(command.lead)) { at = ledTo(middleOf(object), at, other->velocity, lengthOf(game.startOf(*shot).velocity)); }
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
