// undo.cpp
// XML Game Engine
// author: beefviper
// date: Dec 20, 2026

#include "game/undo.h"
#include "game/game.h"

#include <algorithm>

namespace xge
{
	namespace
	{
		bool sameNumbers(const Variables& a, const Variables& b) noexcept
		{
			if (a.size() != b.size()) { return false; }
			return std::equal(a.begin(), a.end(), b.begin(), [](const auto& x, const auto& y) { return x.first == y.first && x.second == y.second; });
		}
	}

	Undoing::Was Undoing::keepOne(const Object& object) const
	{
		Was was{ object.name, object.copyOf, static_cast<const Moment&>(object), object.looks.shown, {}, {}, {}, {} };
		const Parts& parts = std::as_const(game).parts();
		if (const Object::Cells* cells = parts.cells.find(object.id)) { was.place = cells->place; }
		if (const Holder* holder = parts.holders.find(object.id)) { was.holder = *holder; }
		if (const Object::Item* item = parts.items.find(object.id)) { was.item = *item; }
		if (const Hand* hand = parts.hands.find(object.id)) { was.hand = *hand; }
		return was;
	}

	Undoing::Whole Undoing::keepAll() const
	{
		Whole whole;
		whole.objects.reserve(game.getCurrentObjects().size());
		for (const Object& object : game.getCurrentObjects()) { whole.objects.push_back(keepOne(object)); }
		whole.variables = game.variables;
		return whole;
	}

	// What a move is made of: where a piece stands, its look and numbers,
	// whether it is there, what a holder holds and how it lies, what a hand
	// holds. Not where a free object or a pointer is.
	bool Undoing::differs(const Was& was, const Object& object) const
	{
		if (was.look != object.looks.shown || was.moment.exists != object.exists || was.moment.isVisible != object.isVisible) { return true; }
		if (!sameNumbers(was.moment.variable, object.variable)) { return true; }
		const Parts& parts = std::as_const(game).parts();
		if (was.place)
		{
			const Object::Cells* cells = parts.cells.find(object.id);
			if (!cells || cells->place.column != was.place->column || cells->place.row != was.place->row) { return true; }
		}
		if (was.holder)
		{
			const Holder* holder = parts.holders.find(object.id);
			if (!holder || holder->items != was.holder->items || holder->broken != was.holder->broken || holder->played != was.holder->played) { return true; }
		}
		if (was.item)
		{
			const Object::Item* item = parts.items.find(object.id);
			if (!item || item->faceUp != was.item->faceUp || item->selected != was.item->selected) { return true; }
		}
		if (was.hand)
		{
			const Hand* hand = parts.hands.find(object.id);
			if (!hand || hand->held != was.hand->held) { return true; }
		}
		return false;
	}

	Undoing::Step Undoing::changedSince(const Whole& whole) const
	{
		Step step;
		const auto& objects = game.getCurrentObjects();
		bool sameRoster = objects.size() == whole.objects.size() && game.spawning().empty();
		std::size_t at = 0;
		for (const Object& object : objects)
		{
			const Was* was = at < whole.objects.size() && whole.objects[at].name == object.name ? &whole.objects[at] : nullptr;
			++at;
			if (!was)
			{
				const auto found = std::find_if(whole.objects.begin(), whole.objects.end(), [&](const Was& each) { return each.name == object.name; });
				was = found == whole.objects.end() ? nullptr : &*found;
			}
			if (!was)
			{
				sameRoster = false;
				continue;
			}
			if (differs(*was, object)) { step.objects.push_back(*was); }
		}
		// Gone since (a despawned copy, taken out): kept whole, to be made again.
		for (const Was& was : whole.objects)
		{
			if (!was.copyOf.empty() && was.moment.exists && !game.find(was.name))
			{
				sameRoster = false;
				step.objects.push_back(was);
			}
		}
		if (!sameRoster)
		{
			std::vector<Name> names;
			names.reserve(whole.objects.size());
			for (const Was& was : whole.objects) { names.push_back(was.name); }
			step.roster = std::move(names);
		}
		for (const auto& [name, value] : whole.variables)
		{
			if (const auto now = game.variables.find(name); now != game.variables.end() && now->second != value) { step.variables[name] = value; }
		}
		return step;
	}

	void Undoing::pressBegins()
	{
		undoneThisPress = false;
		// While a hand holds items, the press that picked them up began the move.
		if (!keeps || holding) { return; }
		begun = keepAll();
	}

	void Undoing::pressEnds()
	{
		if (!keeps || !begun) { return; }
		holding = false;
		if (undoneThisPress)
		{
			begun.reset();
			return;
		}
		// Still holding: the move goes on into the next press.
		for (const Object& object : game.getCurrentObjects())
		{
			if (const Hand* hand = std::as_const(game).parts().hands.find(object.id); hand && !hand->held.empty())
			{
				holding = true;
				return;
			}
		}
		Step step = changedSince(*begun);
		begun.reset();
		if (!step.objects.empty() || !step.variables.empty() || step.roster) { steps.push_back(std::move(step)); }
	}

	bool Undoing::undo()
	{
		// Holding items: back as before they were picked up.
		if (holding && begun)
		{
			Step step = changedSince(*begun);
			begun.reset();
			holding = false;
			undoneThisPress = true;
			bringBack(step);
			return true;
		}
		if (steps.empty()) { return false; }
		const Step step = std::move(steps.back());
		steps.pop_back();
		undoneThisPress = true;
		bringBack(step);
		return true;
	}

	void Undoing::bringBack(const Step& step)
	{
		if (step.roster)
		{
			for (Object& made : game.spawning()) { made.exists = false; }
			for (Object& object : game.getCurrentObjects())
			{
				// Made since: gone again.
				if (object.exists && std::find(step.roster->begin(), step.roster->end(), object.name) == step.roster->end()) { game.despawn(object); }
			}
		}
		// Taken out since: made again from what it is a copy of.
		game.settleSpawns();
		bool made = false;
		for (const Was& was : step.objects)
		{
			if (was.copyOf.empty() || game.find(was.name)) { continue; }
			if (const Object* original = game.find(was.copyOf)) { made = game.spawnCopy(*original, was.name) != nullptr || made; }
		}
		if (made) { game.settleSpawns(); }
		Parts& parts = game.parts();
		bool held = false;
		for (const Was& was : step.objects)
		{
			Object* object = game.find(was.name);
			if (!object) { continue; }
			static_cast<Moment&>(*object) = was.moment;
			object->placed = true;
			if (object->looks.shown != was.look && was.look < object->looks.all().size()) { object->showLook(was.look); }
			if (was.place)
			{
				if (Object::Cells* cells = parts.cells.find(object->id)) { cells->place = *was.place; }
			}
			if (was.holder)
			{
				if (Holder* holder = parts.holders.find(object->id)) { *holder = *was.holder; holder->scoreDue = true; }
				held = true;
			}
			if (was.item)
			{
				if (Object::Item* item = parts.items.find(object->id)) { *item = *was.item; }
				held = true;
			}
			if (was.hand)
			{
				if (Hand* hand = parts.hands.find(object->id)) { *hand = *was.hand; }
				held = true;
			}
			for (const auto& [variable, value] : was.moment.variable) { game.setVariable(object->name, variable, value); }
			game.shareVariables(*object);
		}
		for (const auto& [name, value] : step.variables)
		{
			if (const auto at = game.variables.find(name); at != game.variables.end()) { at->second = value; }
		}
		if (held)
		{
			for (Object& object : game.getCurrentObjects())
			{
				if (game.isHolder(object)) { game.holders().refreshHolder(object); }
			}
			game.holders().layOutItems();
		}
		game.stageChanged();
	}
}
