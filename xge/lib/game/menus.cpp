// menus.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#include "game/menus.h"

#include "game/game.h"

#include <algorithm>
#include <cmath>
#include <iterator>

namespace xge
{
	namespace
	{
		std::optional<MenuWay> given;

		std::optional<Direction> wayOfKey(KeyCode key) noexcept
		{
			switch (key)
			{
			case KeyCode::W: case KeyCode::Up: case KeyCode::Pad1Up: case KeyCode::Pad2Up: return Direction::Up;
			case KeyCode::S: case KeyCode::Down: case KeyCode::Pad1Down: case KeyCode::Pad2Down: return Direction::Down;
			case KeyCode::A: case KeyCode::Left: case KeyCode::Pad1Left: case KeyCode::Pad2Left: return Direction::Left;
			case KeyCode::D: case KeyCode::Right: case KeyCode::Pad1Right: case KeyCode::Pad2Right: return Direction::Right;
			default: return std::nullopt;
			}
		}

		// 1 to 9, then 0 for the tenth.
		std::optional<std::size_t> numberOf(KeyCode key) noexcept
		{
			const auto from = [&](KeyCode first) { return static_cast<std::size_t>(static_cast<int>(key) - static_cast<int>(first)); };
			std::size_t digit = 0;
			if (key >= KeyCode::Num0 && key <= KeyCode::Num9) { digit = from(KeyCode::Num0); }
			else if (key >= KeyCode::Numpad0 && key <= KeyCode::Numpad9) { digit = from(KeyCode::Numpad0); }
			else { return std::nullopt; }
			return digit == 0 ? 10 : digit;
		}
	}

	std::optional<MenuWay> givenMenuWay() noexcept { return given; }
	void giveMenuWay(std::optional<MenuWay> way) noexcept { given = way; }

	// In play, and if it shows one of the things in a bag, not without one.
	bool Menus::isThere(const Object& choice) const { return game.isShown(choice) && !game.things().isEmpty(choice); }

	std::vector<Menus::Listed> Menus::choicesOf(const Object& menu, bool inPlay)
	{
		std::vector<Listed> listed;
		game.parts().choices.each([&](ObjectId id, Object::Choice& choice)
		{
			Object* const object = game.find(id);
			if (object && object->groupName == menu.name && (!inPlay || isThere(*object))) { listed.push_back({ object, &choice }); }
		});
		return listed;
	}

	Object* Menus::listening()
	{
		if (Object* const asked = game.find(now.asked); asked && game.parts().menus.has(now.asked) && !choicesOf(*asked, true).empty()) { return asked; }
		Object* first = nullptr;
		game.parts().menus.each([&](ObjectId id, const Object::Menu&)
		{
			if (first) { return; }
			Object* const menu = game.find(id);
			if (menu && !choicesOf(*menu, true).empty()) { first = menu; }
		});
		return first;
	}

	bool Menus::ask(Object& menu)
	{
		if (!game.parts().menus.has(menu.id) || choicesOf(menu, true).empty()) { return false; }
		now.asked = menu.id;
		now.again.reset();
		return true;
	}

	// The marked one, or the next that is in play after one that is not.
	std::optional<Menus::Listed> Menus::markedOf(Object& menu)
	{
		const std::vector<Listed> choices = choicesOf(menu, true);
		Object::Menu* const own = game.parts().menus.find(menu.id);
		if (!own || choices.empty()) { return std::nullopt; }
		const auto wanted = static_cast<std::size_t>(std::max(1.0f, std::round(own->marked)));
		const auto next = std::find_if(choices.begin(), choices.end(), [&](const Listed& each) { return each.choice->number >= wanted; });
		const Listed& found = next == choices.end() ? choices.back() : *next;
		own->marked = static_cast<float>(found.choice->number);
		return found;
	}

	std::optional<Menus::Listed> Menus::underPointer(const Object& menu)
	{
		const WindowDesc& window = game.getWindowDesc();
		const Vector2f pointed{ game.pointerOnScreen.x * window.width, game.pointerOnScreen.y * window.height };
		for (const Listed& each : choicesOf(menu, true))
		{
			const Object& object = *each.object;
			if (object.isDrawn && pointed.x >= object.position.x && pointed.x < object.position.x + object.size.x
				&& pointed.y >= object.position.y && pointed.y < object.position.y + object.size.y) { return each; }
		}
		return std::nullopt;
	}

	void Menus::markUnderPointer(Object& menu)
	{
		if (now.pointedAt == game.pointerOnScreen) { return; }
		now.pointedAt = game.pointerOnScreen;
		if (const auto under = underPointer(menu)) { mark(menu, *under); }
	}

	void Menus::mark(Object& menu, const Listed& which)
	{
		Object::Menu* const own = game.parts().menus.find(menu.id);
		const auto number = static_cast<float>(which.choice->number);
		if (!own || own->marked == number) { return; }
		own->marked = number;
		static const Name marked{ "marked" };
		game.liveChanged(menu, marked);
		if (!own->sound.empty() && own->way != MenuWay::Numbered) { game.sounds().request(own->sound); }
	}

	// The next or the one before, round and round.
	void Menus::along(Object& menu, int by)
	{
		const std::vector<Listed> choices = choicesOf(menu, true);
		const auto marked = markedOf(menu);
		if (!marked) { return; }
		const auto at = std::find_if(choices.begin(), choices.end(), [&](const Listed& each) { return each.choice == marked->choice; });
		const auto count = static_cast<std::ptrdiff_t>(choices.size());
		const std::ptrdiff_t next = (std::distance(choices.begin(), at) + by + count) % count;
		mark(menu, choices[static_cast<std::size_t>(next)]);
	}

	// The next one in play in its own column or row, round and round.
	void Menus::overCells(Object& menu, int across, int down)
	{
		const std::vector<Listed> choices = choicesOf(menu, false);
		const auto marked = markedOf(menu);
		if (!marked) { return; }
		int columns = 1;
		int rows = 1;
		for (const Listed& each : choices)
		{
			columns = std::max(columns, each.choice->column);
			rows = std::max(rows, each.choice->row);
		}
		int column = marked->choice->column;
		int row = marked->choice->row;
		for (int tries = across != 0 ? columns : rows; tries > 1; --tries)
		{
			column = (column - 1 + across + columns) % columns + 1;
			row = (row - 1 + down + rows) % rows + 1;
			const auto there = std::find_if(choices.begin(), choices.end(), [&](const Listed& each) { return each.choice->column == column && each.choice->row == row; });
			if (there == choices.end() || !isThere(*there->object)) { continue; }
			mark(menu, *there);
			return;
		}
	}

	void Menus::step(const Object& menu, const Object::Choice::Dial& dial, float by, bool round)
	{
		const float* const number = game.variableOf(dial.variable);
		if (!number) { return; }
		const float was = *number;
		float next = was + by * dial.step;
		// Halfway from what is not reached exactly.
		const float settled = dial.step * 0.5f;
		if (round && next > dial.max + settled) { next = dial.min; }
		next = std::clamp(next, dial.min, dial.max);
		if (next == was) { return; }
		game.setNumber(dial.variable, next);
		const Object::Menu* const own = game.parts().menus.find(menu.id);
		if (own && !own->sound.empty()) { game.sounds().request(own->sound); }
	}

	bool Menus::go(Object& menu, KeyCode key)
	{
		const std::optional<Direction> way = wayOfKey(key);
		const Object::Menu& own = *game.parts().menus.find(menu.id);
		if (!way || own.way == MenuWay::Numbered) { return false; }
		const bool upright = *way == Direction::Up || *way == Direction::Down;
		const auto turnDial = [&](float by)
		{
			if (const auto marked = markedOf(menu); marked && marked->choice->dial) { step(menu, *marked->choice->dial, by, false); }
		};

		if (own.way == MenuWay::Turned)
		{
			if (!upright) { along(menu, *way == Direction::Right ? 1 : -1); return true; }
			if (own.dials) { turnDial(*way == Direction::Up ? 1.0f : -1.0f); }
			return own.dials;
		}

		const std::vector<Listed> choices = choicesOf(menu, false);
		const bool inColumns = std::any_of(choices.begin(), choices.end(), [](const Listed& each) { return each.choice->column > 1; });
		const bool inRows = std::any_of(choices.begin(), choices.end(), [](const Listed& each) { return each.choice->row > 1; });
		if (upright)
		{
			if (inRows) { overCells(menu, 0, *way == Direction::Down ? 1 : -1); }
			return inRows;
		}
		if (inColumns) { overCells(menu, *way == Direction::Right ? 1 : -1, 0); }
		else if (own.dials) { turnDial(*way == Direction::Right ? 1.0f : -1.0f); }
		return inColumns || own.dials;
	}

	Menus::Took Menus::choose(Object& menu, const Listed& which)
	{
		if (const auto& dial = which.choice->dial) { step(menu, *dial, 1.0f, true); }
		return { true, which.object };
	}

	Menus::Took Menus::press(KeyCode key)
	{
		Object* const menu = listening();
		if (!menu) { return {}; }
		const Object::Menu& own = *game.parts().menus.find(menu->id);

		if (key == KeyCode::MouseLeft)
		{
			const auto under = underPointer(*menu);
			if (!under) { return {}; }
			mark(*menu, *under);
			return choose(*menu, *under);
		}
		if (own.way == MenuWay::Numbered)
		{
			const std::optional<std::size_t> number = numberOf(key);
			if (!number) { return {}; }
			const std::vector<Listed> choices = choicesOf(*menu, true);
			const auto chosen = std::find_if(choices.begin(), choices.end(), [&](const Listed& each) { return each.choice->number == *number; });
			if (chosen == choices.end()) { return {}; }
			mark(*menu, *chosen);
			return choose(*menu, *chosen);
		}
		if (isYes(key))
		{
			const auto marked = markedOf(*menu);
			return marked ? choose(*menu, *marked) : Took{};
		}
		if (!go(*menu, key)) { return {}; }
		now.again = key;
		now.untilAgain = kFirstAgain;
		return { true, nullptr };
	}

	void Menus::show()
	{
		const auto unmark = [this](Object::Menu& own)
		{
			if (Object* const before = game.find(own.shownOn); before && before->lookName() == own.sprite) { game.showLook(*before, own.before); }
			own.shownOn = {};
			if (Object* const pointer = own.pointer.empty() ? nullptr : game.find(own.pointer)) { pointer->isDrawn = false; }
		};
		game.parts().menus.each([&](ObjectId id, Object::Menu& own)
		{
			Object* const menu = game.find(id);
			if (!menu) { return; }
			const std::vector<Listed> choices = choicesOf(*menu, true);
			if (choices.empty())
			{
				// Under another state it is as it was left.
				if (!game.hasState() || menu->ownerState == game.getCurrentState().name) { unmark(own); }
				return;
			}
			const Listed marked = *markedOf(*menu);
			const bool hasMark = own.way != MenuWay::Numbered && listening() == menu;

			if (const ObjectId shownOn = hasMark ? marked.object->id : ObjectId{}; !(own.shownOn == shownOn) && !own.sprite.empty())
			{
				unmark(own);
				own.shownOn = shownOn;
				if (hasMark)
				{
					own.before = marked.object->lookName();
					game.showLook(*marked.object, own.sprite);
				}
			}

			// One at a time, all in the place of the first.
			if (own.way == MenuWay::Turned)
			{
				const std::vector<Listed> all = choicesOf(*menu, false);
				const Object& first = *all.front().object;
				for (const Listed& each : all)
				{
					each.object->isDrawn = each.choice == marked.choice;
					each.object->position.y = first.position.y;
					if (each.choice->column > 1) { each.object->position.x = first.position.x; }
				}
			}

			if (Object* const pointer = own.pointer.empty() ? nullptr : game.find(own.pointer))
			{
				const Object& beside = *marked.object;
				pointer->isDrawn = hasMark;
				pointer->position = { beside.position.x - pointer->size.x * 1.5f, beside.position.y + (beside.size.y - pointer->size.y) * 0.5f };
			}
		});
	}
}
