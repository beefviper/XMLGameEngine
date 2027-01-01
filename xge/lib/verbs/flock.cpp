// flock.cpp
// XML Game Engine
// author: beefviper
// date: Dec 31, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"
#include "play/geometry.h"
#include "play/verbs.h"

#include <algorithm>
#include <limits>
#include <memory>
#include <stdexcept>
#include <string>

namespace xge
{
	// <flock>: Goes along with others of its kind, apart from them, to some
	// things and away from others.
	static void readFlock(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		const std::string here = where + " > <flock>";
		if (command.object.empty() == command.objClass.empty()) { fail(here, "goes along with the things of a class= or an object=, one of the two"); }
		WrittenFlock& flock = command.own.emplace<WrittenFlock>();
		flock.speed = readLeadValue(node, { "near", "apart", "alike", "together", "toward", "from" },
			"its speed, then <near>, and <apart>, <alike>, <together>, <toward> and <from>, each if wanted", where);
		flock.reach = readValueOf(node, "near", here);
		const auto optional = [&](const char* tag, std::optional<WrittenValue>& into)
		{
			if (auto child = findChild(&node, tag)) { into = readValue(*child, here + " > <" + tag + ">"); }
		};
		optional("apart", flock.apart);
		optional("alike", flock.alike);
		optional("together", flock.together);
		for (std::unique_ptr<XmlNode> child = node.getFirstChild(); child != nullptr; child = child->getNextSibling())
		{
			const std::string tag = child->getName();
			if (tag != "toward" && tag != "from") { continue; }
			const std::string inside = here + " > <" + tag + ">";
			WrittenFlock::Pull pull{ tag == "from", child->getAttribute("class"), child->getAttribute("object") };
			if (pull.objClass.empty() == pull.object.empty()) { fail(inside, "names a class= or an object=, one of the two"); }
			flock.pulls.push_back(std::move(pull));
			flock.weights.push_back(readValue(*child, inside));
		}
	}

	static Command makeFlock(const WrittenCommand& written, const ValueEvaluator& evaluate)
	{
		const WrittenFlock& own = ownOf<WrittenFlock>(written);
		const auto atLeastNone = [](float number, const char* what)
		{
			if (number < 0.0f) { throw std::runtime_error(std::string("<flock>: ") + what + " is below 0"); }
			return number;
		};
		CmdFlock flock;
		flock.objClass = Name::of(written.objClass);
		flock.object = Name::of(written.object);
		flock.speed = atLeastNone(evaluate(own.speed), "its speed");
		flock.reach = atLeastNone(evaluate(own.reach), "the <near>");
		flock.apart = atLeastNone(valueOr(own.apart, 0.0f, evaluate), "the <apart>");
		flock.alike = atLeastNone(valueOr(own.alike, 0.0f, evaluate), "the <alike>");
		flock.together = atLeastNone(valueOr(own.together, 0.0f, evaluate), "the <together>");
		for (std::size_t i = 0; i < own.pulls.size(); ++i)
		{
			const WrittenFlock::Pull& pull = own.pulls[i];
			flock.pulls.push_back({ pull.away, Name::of(pull.objClass), Name::of(pull.object), atLeastNone(evaluate(own.weights[i]), pull.away ? "a <from>" : "a <toward>") });
		}
		return flock;
	}

	static void checkFlock(const CmdFlock& flock, const Checking& checking)
	{
		if (!flock.object.empty()) { checkObject(checking, flock.object, "<flock>"); }
		for (const CmdFlock::Pull& pull : flock.pulls)
		{
			if (!pull.object.empty()) { checkObject(checking, pull.object, pull.away ? "<flock> > <from>" : "<flock> > <toward>"); }
		}
	}

	static bool isOne(const Object& object, Name objClass, Name name) { return name.empty() ? object.objClass == objClass : object.named(name); }

	static Vector2f noLongerThanOne(Vector2f way) noexcept
	{
		const float length = lengthOf(way);
		return length > 1.0f ? way * (1.0f / length) : way;
	}

	// What those near it pull: away from each, more the closer; the way they
	// go on average; and to the middle of them. None is ever more than 1.
	static Vector2f pulledByItsKind(Game& game, const Object& object, const CmdFlock& flock)
	{
		const Vector2f here = middleOf(object);
		Vector2f away;
		Vector2f going;
		Vector2f middle;
		int count = 0;
		for (const Object& other : game.getCurrentObjects())
		{
			if (&other == &object || !isOne(other, flock.objClass, flock.object)) { continue; }
			const Vector2f apart = here - middleOf(other);
			const float distance = lengthOf(apart);
			if (distance >= flock.reach || !game.isShown(other)) { continue; }
			if (distance > 0.0f) { away += apart * ((1.0f / distance) * (1.0f - distance / flock.reach)); }
			going += other.velocity;
			middle -= apart;
			++count;
		}
		if (count == 0) { return {}; }

		const float share = 1.0f / static_cast<float>(count);
		Vector2f pull = noLongerThanOne(away) * flock.apart + middle * (share / flock.reach * flock.together);
		if (flock.speed > 0.0f) { pull += noLongerThanOne(going * (share / flock.speed)) * flock.alike; }
		return pull;
	}

	// To the nearest of some things however far, or from it when within reach,
	// more the closer.
	static Vector2f pulledBy(Game& game, const Object& object, const CmdFlock::Pull& pull, float reach)
	{
		const Vector2f here = middleOf(object);
		Vector2f nearest;
		float least = std::numeric_limits<float>::max();
		for (const Object& other : game.getCurrentObjects())
		{
			if (&other == &object || !isOne(other, pull.objClass, pull.object) || !game.isShown(other)) { continue; }
			const Vector2f apart = middleOf(other) - here;
			const float distance = lengthOf(apart);
			if (distance >= least) { continue; }
			least = distance;
			nearest = apart;
		}
		if (least == std::numeric_limits<float>::max() || least == 0.0f) { return {}; }
		const Vector2f way = nearest * (1.0f / least);
		if (!pull.away) { return way * pull.weight; }
		return least < reach ? way * (pull.weight * (least / reach - 1.0f)) : Vector2f{};
	}

	static bool runFlock(const CmdFlock& flock, const Doer& doer)
	{
		if (!doer.self) { return true; }
		Object& object = *doer.self;
		Game& game = doer.game();
		Vector2f pull = noLongerThanOne(flock.speed > 0.0f ? object.velocity * (1.0f / flock.speed) : Vector2f{}) + pulledByItsKind(game, object, flock);
		for (const CmdFlock::Pull& each : flock.pulls) { pull += pulledBy(game, object, each, flock.reach); }

		const std::optional<Vector2f> way = wayTo({}, pull);
		if (!way) { return true; }
		object.velocity = *way * flock.speed;
		object.facing = directionOf(*way);
		if (object.turning.hasHeading)
		{
			object.heading = headingOf(*way);
			object.showHeading();
		}
		return true;
	}

	static void printFlock(std::ostream& o, const CmdFlock& flock)
	{
		o << "flock(" << (flock.object.empty() ? flock.objClass : flock.object) << ", " << flock.speed << ", near " << flock.reach << ")";
	}

	extern const Verb flockVerb;
	const Verb flockVerb{
		.name = "flock",
		.forms = { { "<flock>", places::steering, kindOf<CmdFlock>() } },
		.read = readFlock,
		.make = makeFlock,
		.check = checkAs<checkFlock>,
		.run = runAs<runFlock>,
		.print = printAs<printFlock>,
	};
}
