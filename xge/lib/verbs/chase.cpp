// chase.cpp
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

#include <optional>
#include <stdexcept>
#include <string>

namespace xge
{
	// <chase>: Heads for another object, in one of four ways, and round what
	// is between.
	static void readChase(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		// Its speed as its content, then how near is near enough and what it
		// goes round.
		requireAttribute(node, "object", where);
		const std::string here = where + " > <chase>";
		WrittenChase& chase = command.own.emplace<WrittenChase>();
		chase.speed = readLeadValue(node, { "near", "avoid" }, "its speed, then <near> and <avoid> if wanted", where);
		chase.way = readNamed(node, "method", kChaseNames, ChaseWay::Straight, here);
		if (auto nearNode = findChild(&node, "near")) { chase.near = readValue(*nearNode, here); }
		if (auto avoid = findChild(&node, "avoid"))
		{
			chase.avoidClass = avoid->getAttribute("class");
			chase.avoidObject = avoid->getAttribute("object");
			if (chase.avoidClass.empty() == chase.avoidObject.empty()) { fail(here + " > <avoid>", "goes round the things of a class= or an object=, one of the two"); }
			chase.avoidBy = readNamed(*avoid, "method", kAvoidNames, AvoidWay::Field, here + " > <avoid>");
			if (auto tile = findChild(avoid.get(), "tile")) { chase.avoidTile = readValue(*tile, here + " > <avoid>"); }
			if (auto bend = findChild(avoid.get(), "bend")) { chase.avoidBend = readValue(*bend, here + " > <avoid>"); }
			if (chase.avoidTile && chase.avoidBy != AvoidWay::Field) { fail(here + " > <avoid>", "goes by no tiles this way, so it has no <tile>"); }
			if (chase.avoidBend && chase.avoidBy == AvoidWay::Field) { fail(here + " > <avoid>", "has a <bend> only by method=\"corners\" or \"mesh\""); }
		}
	}

	static Command makeChase(const WrittenCommand& written, const ValueEvaluator& evaluate)
	{
		const WrittenChase& own = ownOf<WrittenChase>(written);
		const float speed = evaluate(own.speed);
		const float stopWithin = valueOr(own.near, 0.0f, evaluate);
		if (speed < 0.0f) { throw std::runtime_error("<chase object=\"" + written.object + "\">: its speed is below 0"); }
		if (stopWithin < 0.0f) { throw std::runtime_error("<chase object=\"" + written.object + "\">: the <near> is below 0"); }
		const float tile = valueOr(own.avoidTile, 0.0f, evaluate);
		if (own.avoidTile && tile < 1.0f) { throw std::runtime_error("<chase object=\"" + written.object + "\">: the <tile> is below 1"); }
		const float bend = valueOr(own.avoidBend, 0.0f, evaluate);
		if (bend < 0.0f) { throw std::runtime_error("<chase object=\"" + written.object + "\">: the <bend> is below 0"); }
		return CmdChase{ written.object, speed, stopWithin, givenChase().value_or(own.way), Name::of(own.avoidClass), Name::of(own.avoidObject), givenAvoid().value_or(own.avoidBy), tile, bend };
	}

	static void checkChase(const CmdChase& chase, const Checking& checking)
	{
		checkObject(checking, chase.target, "<chase>");
		if (!chase.avoidObject.empty()) { checkObject(checking, chase.avoidObject, "<chase> > <avoid>"); }
	}

	// Where it heads to meet one it goes straight for, or the next place on
	// its way round.
	static Vector2f headedFor(Game& game, const Object& object, const Object& target, const CmdChase& command, bool& round)
	{
		const Vector2f there = middleOf(target);
		if (command.avoids())
		{
			if (const auto next = game.wayRound(object, there, command))
			{
				round = true;
				return *next;
			}
		}
		return command.way == ChaseWay::Meet ? meetingPoint(middleOf(object), there, target.velocity, command.speed) : there;
	}

	// At the nearest one's middle, stopping within `stopWithin` of it (inside
	// this step, if it gets there), facing the way it goes. With none in play
	// it carries on as it was.
	static void chaseNearest(Game& game, Object& object, const CmdChase& command)
	{
		const Object* target = game.nearestInPlay(object, command.target);
		if (!target) { return; }

		const Vector2f here = middleOf(object);
		const Vector2f apart = middleOf(*target) - here;
		bool round = false;
		std::optional<Vector2f> way;
		if (lengthOf(apart) <= command.stopWithin) { object.velocity = {}; }
		else if (const Vector2f at = headedFor(game, object, *target, command, round); !round && (command.way == ChaseWay::Eight || command.way == ChaseWay::Four))
		{
			object.velocity = alongAxes(command.way, apart, command.speed, game.stepTime());
			way = wayTo({}, object.velocity);
			if (!way) { way = wayTo({}, alongAxes(command.way, apart, 1.0f, 0.0f)); }
		}
		else
		{
			way = xge::chase(here, at, command.speed, at == middleOf(*target) ? command.stopWithin : 0.0f, game.stepTime(), object.velocity);
		}

		if (way)
		{
			object.facing = directionOf(*way);
			if (object.turning.hasHeading)
			{
				object.heading = headingOf(*way);
				object.showHeading();
			}
		}
	}

	static bool runChase(const CmdChase& chase, const Doer& doer)
	{
		if (doer.self) { chaseNearest(doer.game(), *doer.self, chase); }
		return true;
	}

	static std::string nameOf(ChaseWay way)
	{
		for (const auto& [name, each] : kChaseNames) { if (each == way) { return std::string(name); } }
		return {};
	}

	static void printChase(std::ostream& o, const CmdChase& chase)
	{
		o << "chase(" << chase.target << (chase.way == ChaseWay::Straight ? std::string() : ", " + nameOf(chase.way)) << ", " << chase.speed << (chase.stopWithin > 0.0f ? ", near " + formatDisplayNumber(chase.stopWithin) : std::string{})
			<< (chase.avoids() ? ", round " + (chase.avoidClass.empty() ? chase.avoidObject : chase.avoidClass).str() : std::string{}) << ")";
	}

	extern const Verb chaseVerb;
	const Verb chaseVerb{
		.name = "chase",
		.forms = { { "<chase>", places::steering, kindOf<CmdChase>() } },
		.read = readChase,
		.make = makeChase,
		.check = checkAs<checkChase>,
		.run = runAs<runChase>,
		.print = printAs<printChase>,
	};
}
