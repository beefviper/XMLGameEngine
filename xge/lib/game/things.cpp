// things.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#include "game/things.h"

#include "game/game.h"

#include <algorithm>
#include <map>
#include <string>
#include <vector>

namespace xge
{
	bool Things::isOf(const Object::ThingPlace& place, const Object& thing) const
	{
		if (!thing.exists || !thing.isVisible || thing.kind->answersTo.empty() || (!place.objClass.empty() && thing.objClass != place.objClass)) { return false; }
		if (!place.holder.empty()) { return thing.ownerScene == place.holder; }
		return game.isShown(thing);
	}

	void Things::show()
	{
		Parts& parts = game.parts();
		struct Lying
		{
			const Object* first;
			int count;
		};
		struct Group
		{
			std::vector<Lying> lying;
			std::size_t next{ 0 };
		};
		std::map<std::string, Group> groups;
		bool changed = false;
		parts.thingPlaces.each([&](ObjectId id, Object::ThingPlace& place)
		{
			Object* const object = game.find(id);
			if (!object) { return; }
			const auto [at, isFirst] = groups.try_emplace(object->groupName.empty() ? object->name.str() : object->groupName.str());
			Group& group = at->second;
			if (isFirst)
			{
				for (const Object& thing : game.getCurrentObjects())
				{
					if (!isOf(place, thing)) { continue; }
					const std::string& called = thing.kind->listed;
					const auto same = !place.alike || called.empty() ? group.lying.end()
						: std::find_if(group.lying.begin(), group.lying.end(), [&](const Lying& each) { return each.first->kind->listed == called; });
					if (same == group.lying.end()) { group.lying.push_back({ &thing, 1 }); }
					else { ++same->count; }
				}
			}
			const Lying here = group.next < group.lying.size() ? group.lying[group.next++] : Lying{ nullptr, 0 };
			place.thing = here.first ? here.first->id : ObjectId{};
			if (const auto count = static_cast<float>(here.count); place.count != count)
			{
				static const Name counted{ "count" };
				place.count = count;
				game.liveChanged(*object, counted);
			}
			if (!place.words) { return; }
			if (here.first) { game.giveWord(*object, here.first->kind->listed); }
			const bool isShown = here.first != nullptr;
			changed = changed || object->isVisible != isShown;
			object->isVisible = isShown;
		});
		if (changed) { game.stageChanged(); }
	}

	bool Things::isEmpty(const Object& place) const
	{
		const Object::ThingPlace* const own = game.parts().thingPlaces.find(place.id);
		return own && own->count == 0.0f;
	}

	Object* Things::shownIn(const Object& place)
	{
		const Object::ThingPlace* const own = game.parts().thingPlaces.find(place.id);
		return own && !own->words && own->count > 0.0f ? game.find(own->thing) : nullptr;
	}

	bool Things::isFull(Name holder) const
	{
		const Object* const keeper = game.find(holder);
		const Object::Room* const room = keeper ? game.parts().rooms.find(keeper->id) : nullptr;
		if (!room) { return false; }
		const std::vector<Object>& all = game.getCurrentObjects();
		const auto kept = std::count_if(all.begin(), all.end(), [&](const Object& each) { return each.exists && each.ownerScene == holder; });
		return static_cast<float>(kept) + 1.0f > room->most;
	}

	Object* Things::chosen() { return about ? game.find(about) : nullptr; }

	Things::Choosing::Choosing(Things& of, const Object& place) : things(of)
	{
		if (const Object::ThingPlace* const own = of.game.parts().thingPlaces.find(place.id); own && own->count > 0.0f) { of.about = own->thing; }
	}
}
