// ride.cpp
// XML Game Engine
// author: beefviper
// date: Nov 10, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/reading.h"
#include "play/collision.h"
#include "play/geometry.h"
#include "play/numbers.h"

#include <algorithm>
#include <ostream>
#include <stdexcept>
#include <string>

namespace xge
{
	// <ride>: Is carried along by what it stands on.
	static void readRide(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		WrittenRide& own = command.own.emplace<WrittenRide>();
		if (hasContent(node)) { own.share = readValue(node, where); }
	}

	static Command makeRide(const WrittenCommand& written, const ValueEvaluator& evaluate)
	{
		const float share = valueOr(ownOf<WrittenRide>(written).share, 0.0f, evaluate);
		if (!(share >= 0.0f && share <= 1.0f)) { throw std::runtime_error("<ride> takes " + formatDisplayNumber(share) + " of it to be on; expected 0 up to 1"); }
		return CmdRide{ share };
	}

	// <ride />: moves with `other` for this frame.
	//
	// Not kept: worked out again every frame from whatever is still being
	// touched, so the moment it is off the other one, it is at rest.
	//
	// Ground that flows (a belt) lends that too. Of several it touches, the
	// one nearest its middle has it.
	static void ride(Object& object, const Object& other, const Object::Flow* flow)
	{
		if (!flow)
		{
			object.riding = other.velocity;
			return;
		}
		const Vector2f middle = object.position + object.size * 0.5f;
		const Vector2f nearest{ std::clamp(middle.x, other.position.x, other.position.x + other.size.x), std::clamp(middle.y, other.position.y, other.position.y + other.size.y) };
		const float from = lengthOf(middle - nearest);
		if (from > object.fromFlow) { return; }
		object.fromFlow = from;
		object.riding = other.velocity + flow->speed;
	}

	static bool runRide(const CmdRide& command, const Doer& doer)
	{
		if (!doer.self || !doer.touch) { return true; }
		if (command.share > 0.0f && shareCovered(*doer.self, *doer.other) < command.share) { return false; }
		const Parts& parts = doer.game().parts();
		ride(*doer.self, *doer.other, parts.surfaces.has(doer.other->id) ? parts.flows.find(doer.other->id) : nullptr);
		return true;
	}

	static void printRide(std::ostream& o, const CmdRide& command)
	{
		o << "ride";
		if (command.share > 0.0f) { o << "(" << command.share << ")"; }
	}

	extern const Verb rideVerb;
	const Verb rideVerb{
		.name = "ride",
		.forms = { { "<ride />", places::touch, kindOf<CmdRide>() } },
		.read = readRide,
		.make = makeRide,
		.run = runAs<runRide>,
		.print = printAs<printRide>,
	};
}
