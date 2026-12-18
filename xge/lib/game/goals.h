// goals.h
// XML Game Engine
// author: beefviper
// date: Dec 18, 2026

#pragma once

#include "game/object.h"
#include "game/states.h"

#include <string>
#include <vector>

namespace xge
{
	// What a game wants of its player, worked out from how it is written,
	// for a computer that plays it by looking ahead (engine/ahead.cpp).
	// Each is a variable as "owner.name".
	struct Goals
	{
		// Lives: taken away (<dec>) somewhere, and tested by a state's
		// condition that leaves the state when they run low (<atmost>,
		// <below> or <equal>, then <push>, <pop> or <reset>).
		std::vector<std::string> lives;
		// Score: only ever added to (<inc>), never set, and shown in a
		// text. The first seat's own, and those of objects that only other
		// seats' keys move (`against`: another player's).
		std::vector<std::string> score;
		std::vector<std::string> against;
		// The states that take lives themselves: a player shown dying.
		std::vector<std::string> losing;
	};

	Goals goalsOf(const std::vector<WrittenState>& states, const std::vector<WrittenObject>& objects);
}
