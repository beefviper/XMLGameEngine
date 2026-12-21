// undo.h
// XML Game Engine
// author: beefviper
// date: Dec 20, 2026

#pragma once

#include "game/name.h"
#include "game/object.h"

#include <map>
#include <optional>
#include <string>
#include <vector>

namespace xge
{
	class Game;

	// <undo />: back as before the last press that changed the game, as
	// many presses back as were kept. A press is kept when it changed a
	// piece's cell, an object's look, numbers, being there, or the items a
	// holder holds or how they lie; one that only moves a free object or a
	// pointer is not. While a hand holds items, the presses until it lets
	// go are one (a card picked up and laid is one move). A copy despawned
	// since is made again under its name (Doubles' merged numbers). Each kept press
	// holds only what it changed: the objects as they were, and the game's
	// numbers that changed. Kept only in a game with an <undo /> (keep, at
	// load), and forgotten on a new level or game.
	class Undoing
	{
	public:
		explicit Undoing(Game& owner) noexcept : game(owner) {}

		void keep() noexcept { keeps = true; }
		bool kept() const noexcept { return keeps; }
		void forget() noexcept { steps.clear(); begun.reset(); holding = false; }

		// A press begins and ends (Engine::runAsPress).
		void pressBegins();
		void pressEnds();
		// False when there is nothing to take back.
		bool undo();

		// How many presses can be taken back.
		std::size_t depth() const noexcept { return steps.size(); }

	private:
		// One object as it was.
		struct Was
		{
			Name name;
			Name copyOf;  // a copy (`tile.3`): made again if it has gone since
			Moment moment;
			std::size_t look{};
			std::optional<Object::Cells::Place> place;
			std::optional<Holder> holder;
			std::optional<Object::Item> item;
			std::optional<Hand> hand;
		};
		// The whole game as a press began.
		struct Whole
		{
			std::vector<Was> objects;
			std::map<std::string, float> variables;
		};
		// What one press changed, as it was before it.
		struct Step
		{
			std::vector<Was> objects;
			std::map<std::string, float> variables;
			// The objects there before, when the press made or took any.
			std::optional<std::vector<Name>> roster;
		};

		Was keepOne(const Object& object) const;
		Whole keepAll() const;
		bool differs(const Was& was, const Object& object) const;
		Step changedSince(const Whole& whole) const;
		void bringBack(const Step& step);

		Game& game;
		bool keeps = false;
		bool undoneThisPress = false;
		// The game as the press began; kept on into later presses while a
		// hand holds items (`holding`).
		std::optional<Whole> begun;
		bool holding = false;
		std::vector<Step> steps;
	};
}
