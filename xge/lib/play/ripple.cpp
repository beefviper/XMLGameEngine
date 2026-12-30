// ripple.cpp
// XML Game Engine
// author: beefviper
// date: Dec 30, 2026

#include "play/ripple.h"

#include "game/object.h"
#include "play/frame.h"
#include "play/verbs.h"

#include <algorithm>
#include <cstddef>
#include <vector>

namespace xge
{
	bool ripples(const Object& object) noexcept
	{
		return object.kind->collisionData.march == March::Ripple;
	}

	namespace
	{
		struct Members
		{
			std::size_t written{ 0 };   // in the game, in play or not
			std::size_t first{ 0 };     // in play
			bool any{ false };
			bool allPlaced{ true };     // as the game began, or a reset put them
		};

		Members membersOf(int formation, const std::vector<Object>& objects, FrameRules& rules)
		{
			Members members;
			for (std::size_t i = 0; i < objects.size(); ++i)
			{
				if (objects[i].kind->collisionData.lockstep != formation || !objects[i].exists) { continue; }
				++members.written;
				if (!rules.inPlay(objects[i])) { continue; }
				if (!members.any) { members.first = i; }
				members.any = true;
				if (!objects[i].placed) { members.allPlaced = false; }
			}
			return members;
		}
	}

	void FrameRules::join(const Object& object)
	{
		if (ripples(object)) { rippling.try_emplace(object.kind->collisionData.lockstep); }
	}

	void moveRipples(std::vector<Object>& objects, FrameRules& rules, float seconds)
	{
		for (auto& [formation, ripple] : rules.rippleRounds())
		{
			const Members members = membersOf(formation, objects, rules);
			if (!members.any) { continue; }
			if (members.allPlaced) { ripple = {}; }
			ripple.owed += seconds / kSixtieth;
			for (; ripple.owed > 1.0f - kTimeSlack; ripple.owed -= 1.0f)
			{
				const auto isMember = [&](std::size_t i) { return objects[i].kind->collisionData.lockstep == formation && rules.inPlay(objects[i]); };
				ripple.next = std::min(ripple.next, objects.size());
				while (ripple.next > 0 && !isMember(ripple.next - 1)) { --ripple.next; }
				if (ripple.next == 0)
				{
					ripple.step = objects[members.first].velocity * (static_cast<float>(members.written) * kSixtieth) + ripple.asked;
					ripple.asked = {};
					ripple.next = objects.size();
					while (!isMember(ripple.next - 1)) { --ripple.next; }
				}
				--ripple.next;
				objects[ripple.next].position += ripple.step;
			}
		}
	}
}
