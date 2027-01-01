// carry.cpp
// XML Game Engine
// author: beefviper
// date: Nov 10, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "play/verbs.h"

namespace xge
{
	// <carry>: Picks up what it touched.
	static Command makeCarry(const WrittenCommand&, const ValueEvaluator&)
	{
		return CmdCarry{};
	}

	// Picks `item` up, held where it is now, putting down what it carried
	// before; refused if it has it, or just put it down and still touches it.
	// Taken from whatever had it: one thing is carried by one object at a time.
	static bool takeUp(Game& game, Object& object, const Object& item, const Vector2f& touchedAt)
	{
		Parts& parts = game.parts();
		if (const Object::Carry* mine = parts.carries.find(object.id); &item == &object || (mine && (item.name == mine->what || item.name == mine->dropped)))
		{
			return false;
		}

		for (auto& other : game.getCurrentObjects())
		{
			Object::Carry* theirs = parts.carries.find(other.id);
			if (&other != &object && theirs && theirs->what == item.name)
			{
				theirs->what.clear();
			}
		}

		Object::Carry& carry = parts.give(parts.carries, object.id);
		carry.what = item.name;
		carry.offset = item.position - object.position;
		carry.fromPivot = middleOf(item) - object.pivotOnScreen();
		carry.heading = object.heading;
		carry.touchedAt = touchedAt;
		return true;
	}

	static bool runCarry(const CmdCarry&, const Doer& doer)
	{
		return !doer.touching() || takeUp(doer.game(), *doer.self, *doer.other, doer.touch->point);
	}

	static void printCarry(std::ostream& o, const CmdCarry&)
	{
		o << "carry";
	}

	extern const Verb carryVerb;
	const Verb carryVerb{
		.name = "carry",
		.forms = { { "<carry />", places::touch, kindOf<CmdCarry>() } },
		.make = makeCarry,
		.run = runAs<runCarry>,
		.print = printAs<printCarry>,
	};
}
