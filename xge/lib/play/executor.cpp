// executor.cpp
// XML Game Engine
// author: beefviper
// date: Sept 28, 2026

#include "play/executor.h"

#include "engine/work.h"
#include "game/game.h"
#include "play/geometry.h"
#include "play/maze.h"
#include "play/verbs.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <optional>
#include <utility>

namespace xge
{
	namespace
	{
		// The verbs of an object's action of that name; none if it has none.
		const std::vector<Command>& actionOf(const Object& object, Name name)
		{
			static const std::vector<Command> none;
			const auto found = object.kind->action.find(name);
			return found == object.kind->action.end() ? none : found->second;
		}
	}

	const Command& CommandExecutor::now(const Command& command, Command& made, const Object* self, const Object* other)
	{
		if (const auto* live = std::get_if<CmdLive>(&command))
		{
			made = game.makeNow(*live, self, other);
			return made;
		}
		return command;
	}

	bool CommandExecutor::executeInput(const Command& command, bool keyPressed)
	{
		Doer doer;
		doer.pressed = keyPressed;
		doer.byRule = false;
		return run(command, doer);
	}

	void CommandExecutor::executeAxis(const Command& command, Axis axis, float fraction)
	{
		const auto* trigger = std::get_if<CmdTriggerAction>(&shapeOf(command));
		if (!trigger)
		{
			return;
		}

		const bool across = axis == Axis::MouseX || axis == Axis::Pad1X || axis == Axis::Pad2X;
		Object* turn = game.players().takesTurns(trigger->object) ? game.players().onTurn(trigger->object) : nullptr;
		if (game.players().takesTurns(trigger->object) && (!turn || !game.players().answers(*turn))) { return; }
		Object& object = turn ? *turn : game.object(trigger->object);
		// from=: only while it shows that look.
		if (!trigger->from.empty() && object.lookName() != trigger->from) { return; }
		// What a map's <view> leaves where it is goes by the window.
		if (object.underView.flat && axis == Axis::MouseX) { fraction = std::clamp(game.pointerOnScreen.x, 0.0f, 1.0f); }
		if (object.underView.flat && axis == Axis::MouseY) { fraction = std::clamp(game.pointerOnScreen.y, 0.0f, 1.0f); }
		if (game.isHeard()) { game.tell({ Topic::Action, Did::Ran, object.name, trigger->action, object.line }); }
		Doer doer;
		doer.self = &object;
		doer.executor = this;
		for (const auto& action : object.kind->action[trigger->action])
		{
			const Command& shape = shapeOf(action);
			if (const Verb* verb = verbOf(shape); verb && verb->point) { verb->point(shape, doer, across, fraction); }
		}
	}

	bool CommandExecutor::run(const Command& command, const Doer& doer)
	{
		// A let-go key: only a held verb still acts (a move, a climb, a
		// thrust, a turn, a sound that loops stops; an action it runs is let
		// go too, and so is what a condition in it holds, while the condition
		// does). Anything else belongs to the press alone.
		const Verb* shape = verbOf(command);
		const bool condition = std::holds_alternative<CmdWhen>(shapeOf(command));
		if (!doer.pressed && !condition && !(shape && shape->onRelease)) { return true; }

		// A command whose numbers change as the game runs is made again first.
		Command made;
		const Command& current = doer.pressed ? now(command, made, doer.self, doer.other) : shapeOf(command);

		// A condition in an action: its commands while it holds, up to one
		// refused; else the next case's.
		if (const auto* when = std::get_if<CmdWhen>(&current))
		{
			return !when->body || runWhen(*when->body, doer);
		}

		// <track /> answers a pointing control (Verb::point), <hold> and
		// <think> in a <computer>: they have no run of their own.
		const Verb* verb = verbOf(current);
		if (!verb || !verb->run) { return true; }
		countWork(Deed::Commands);
		Doer here = doer;
		here.executor = this;
		if (!game.isHeard()) { return verb->run(current, here); }
		// Its name first: the verb may take the object out of the game.
		const Name doing = doer.self ? doer.self->name : Name{};
		const bool done = verb->run(current, here);
		if (doer.pressed) { game.tell({ Topic::Verb, done ? Did::Ran : Did::Refused, doing, Name::of(verb->name) }); }
		return done;
	}

	bool CommandExecutor::runWhen(const WhenBody& body, const Doer& doer)
	{
		const auto allDone = [&](const std::vector<Command>& list) { return std::all_of(list.begin(), list.end(), [&](const Command& inner) { return run(inner, doer); }); };
		if (body.tries)
		{
			const bool done = allDone(body.commands);
			// A let-go key lets go of what either held.
			if (!done || !doer.pressed) { allDone(body.otherwise); }
			return true;
		}
		if (!body.test) { return true; }

		const bool asksWhich = body.ofCommand || std::find(body.aboutFound.begin(), body.aboutFound.end(), true) != body.aboutFound.end();
		std::vector<Object*> found;
		const bool holds = game.testHolds(*body.test, doer.self, doer.other, asksWhich ? &found : nullptr);
		if (game.isHeard() && !body.ofCommand) { game.tell({ Topic::Condition, holds ? Did::Held : Did::NotHeld, doer.self ? doer.self->name : Name{}, {}, body.test->line }); }
		if (!asksWhich)
		{
			allDone(holds ? body.commands : body.otherwise);
			return true;
		}
		if (!holds && !body.ofCommand)
		{
			allDone(body.otherwise);
			return true;
		}

		// About each thing found, those that name it; then the rest once.
		bool done = true;
		for (Object* each : found)
		{
			if (!each->exists) { continue; }
			Doer about = doer;
			about.other = each;
			about.touch = nullptr;
			for (std::size_t i = 0; i < body.commands.size(); ++i)
			{
				if (body.aboutFound[i] && !run(body.commands[i], about)) { done = false; break; }
			}
		}
		Doer once = doer;
		if (body.ofCommand) { once.found = &found; }
		for (std::size_t i = 0; i < body.commands.size(); ++i)
		{
			if (!body.aboutFound[i] && !run(body.commands[i], once)) { done = false; break; }
		}
		if (!body.ofCommand) { return true; }

		// An <aim> with <lined> at nothing is not lined up.
		const auto* aim = found.empty() ? std::get_if<CmdAim>(&shapeOf(body.commands.front())) : nullptr;
		return done && !(aim && aim->lined);
	}

	bool CommandExecutor::executeHeldInput(const Command& held)
	{
		Command made;
		const Command& command = now(held, made, nullptr, nullptr);
		Doer doer;
		doer.executor = this;

		// Right on a key (a looping sound goes on again, as a move does), or
		// each verb of the action the key triggers.
		const auto* trigger = std::get_if<CmdTriggerAction>(&command);
		if (!trigger)
		{
			const Verb* verb = verbOf(command);
			return verb && verb->hold && verb->hold(command, doer);
		}

		Object& object = game.object(trigger->object);
		if (!trigger->from.empty() && object.lookName() != trigger->from) { return true; }
		doer.self = &object;
		doer.action = &trigger->action;
		for (const auto& written : actionOf(object, trigger->action))
		{
			// Only one that can be held is made again (a <set> would draw
			// its <random> for nothing).
			const Verb* verb = verbOf(shapeOf(written));
			if (!verb || !verb->hold) { continue; }
			Command madeNow;
			verb->hold(now(written, madeNow, &object, nullptr), doer);
		}
		return true;
	}

	void CommandExecutor::triggerObjectAction(Name objectName, Name actionName, bool keyPressed, bool byRule, Name from)
	{
		// What a press began, letting go ends, whatever it looks like by then.
		const auto showing = [&](const Object& object) { return from.empty() || !keyPressed || object.lookName() == from; };
		lastTriggerRefused = false;
		Object& first = game.object(objectName);
		if (first.name == objectName || !first.inGroup(objectName))
		{
			if (showing(first)) { lastTriggerRefused = runAction(first, actionName, keyPressed, byRule); }
			return;
		}

		// A group's name: every member, each its own press (by place, since an
		// action may spawn and so grow the list). Those it reaches are found
		// first: a piece one of them sends onto its map (the next shape of
		// Quadfall) does not answer the same press.
		std::vector<Object>& objects = game.getCurrentObjects();
		std::vector<std::size_t> reached;
		// Players taking turns: a key reaches the one on its turn, and only
		// as the one who plays it presses (the computer, or a person).
		for (std::size_t i = 0; i < objects.size(); ++i)
		{
			if (objects[i].inGroup(objectName) && showing(objects[i]) && !game.awayFromHome(objects[i]) && (byRule || game.players().answers(objects[i]))) { reached.push_back(i); }
		}
		bool refused = !reached.empty();
		for (const std::size_t i : reached) { refused = runAction(objects[i], actionName, keyPressed, byRule) && refused; }
		lastTriggerRefused = refused;
	}

	void CommandExecutor::triggerFound(const std::vector<Object*>& found, const CmdTriggerAction& trigger, bool byRule)
	{
		// The outermost one starts afresh; those it leads to share its list
		// of pieces reached, so each runs once and a flood ends.
		if (aboutDepth == 0) { aboutReached.clear(); }
		++aboutDepth;
		lastTriggerRefused = false;
		for (Object* piece : found)
		{
			if (!trigger.from.empty() && piece->lookName() != trigger.from) { continue; }
			if (std::find(aboutReached.begin(), aboutReached.end(), piece->name) != aboutReached.end()) { continue; }
			aboutReached.push_back(piece->name);
			runAction(*piece, trigger.action, true, byRule);
		}
		--aboutDepth;
	}

	bool CommandExecutor::runAction(Object& object, Name actionName, bool keyPressed, bool byRule)
	{
		// An object out of play does not act on a key: a ship that is not
		// there does not fire, and a cannon not yet brought in does nothing.
		// Letting go still goes through, so nothing stays held.
		if (keyPressed && !object.isVisible)
		{
			return false;
		}
		// A piece sent away from its own map (a next-piece box) is only shown.
		if (game.awayFromHome(object))
		{
			return false;
		}
		// One in a scene that is not current is not there: a key reaches
		// the worker of the room being played, not every room's.
		if (game.isAway(object))
		{
			return false;
		}

		Doer doer;
		doer.self = &object;
		doer.pressed = keyPressed;
		doer.byRule = byRule;
		doer.action = &actionName;
		const auto tell = [&, name = object.name, line = object.line](Did did) { if (keyPressed && game.isHeard()) { game.tell({ Topic::Action, did, name, actionName, line }); } };
		tell(Did::Ran);
		for (const auto& written : actionOf(object, actionName))
		{
			// Refused: what comes after it answers a press that did nothing.
			if (!run(written, doer))
			{
				tell(Did::Refused);
				return true;
			}
		}
		return false;
	}
}
