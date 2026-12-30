// senses.cpp
// XML Game Engine
// author: beefviper
// date: Dec 28, 2026
//
// What a thing notices: the test of its <sight> and its cone drawn, the
// noises it hears, and the place it keeps in mind.

#include "game/game.h"
#include "game/words.h"
#include "picture/bitmap.h"
#include "play/collision.h"
#include "play/executor.h"
#include "play/geometry.h"
#include "play/sums.h"
#include "verbs/verb.h"

#include <algorithm>
#include <cmath>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <utility>
#include <vector>

namespace xge
{
	namespace
	{
		constexpr float kAllRound = 360.0f;
		// A cone is seen through: what it lies on still shows.
		constexpr std::uint8_t kConeAlpha = 72;
		// How far apart a cone's rays are where it ends, in pixels.
		constexpr float kBetweenRays = 1.5f;
		constexpr int kMostRays = 720;

		Vector2f middleOf(const Object& object) { return object.position + object.size * 0.5f; }

		// The way it faces, as a heading.
		float faces(const Object& object)
		{
			return object.turning.hasHeading ? object.heading : headingOf(stepToward(object.facing, 1.0f));
		}

		// How much of `way` from `from`, a point in the window, stays in it.
		float shareInside(const Vector2f& from, const Vector2f& way, const Vector2f& window)
		{
			float share = 1.0f;
			if (way.x > 0.0f) { share = std::min(share, (window.x - from.x) / way.x); }
			if (way.x < 0.0f) { share = std::min(share, -from.x / way.x); }
			if (way.y > 0.0f) { share = std::min(share, (window.y - from.y) / way.y); }
			if (way.y < 0.0f) { share = std::min(share, -from.y / way.y); }
			return share;
		}
	}

	// Whether anything in play of those classes, but the two, lies across the
	// line.
	bool Game::crossesOne(const Vector2f& from, const Vector2f& to, const std::vector<Name>& classes, const Object* one, const Object* other)
	{
		for (const Name objClass : classes)
		{
			for (const std::size_t index : matching(objClass, Name{}))
			{
				const Object& across = objects[index];
				if (&across == one || &across == other || !isShown(across)) { continue; }
				if (lineCrosses(from, to, across)) { return true; }
			}
		}
		return false;
	}

	bool Game::sees(const Object& watcher, const Object& thing, const std::vector<Name>& past)
	{
		const Vector2f start = middleOf(watcher);
		const Vector2f end = middleOf(thing);
		const Object::Sight* sight = objectParts.sights.find(watcher.id);
		if (sight)
		{
			const Vector2f way = end - start;
			const float apart = howFar(way);
			if (apart > sight->reach) { return false; }
			if (sight->angle < kAllRound && apart > 0.0f && std::abs(turnBetween(faces(watcher), headingOf(way))) > sight->angle * 0.5f) { return false; }
			if (crossesOne(start, end, sight->past, &watcher, &thing)) { return false; }
		}
		return !crossesOne(start, end, past, &watcher, &thing);
	}

	void Game::makeNoise(const Object& maker, float reach, const std::vector<Name>& past)
	{
		noises.push_back({ maker.id, middleOf(maker), reach, past });
	}

	void Game::hearNoises()
	{
		if (noises.empty()) { return; }
		const std::vector<Noise> made = std::exchange(noises, {});
		CommandExecutor executor(*this);
		for (const Noise& noise : made)
		{
			for (std::size_t i = 0; i < objects.size(); ++i)
			{
				const Object& hearer = objects[i];
				if (hearer.id == noise.maker || !isShown(hearer)) { continue; }
				if (std::none_of(hearer.kind->collisionData.others.begin(), hearer.kind->collisionData.others.end(), [](const CollisionRule& rule) { return rule.heard; })) { continue; }
				const Object* maker = find(noise.maker);
				if (!maker) { break; }
				if (howFar(middleOf(hearer) - noise.from) > noise.reach || crossesOne(noise.from, middleOf(hearer), noise.past, &hearer, maker)) { continue; }

				const std::shared_ptr<const Kind> kind = hearer.kind;
				const std::string look = hearer.lookName();
				for (const CollisionRule& rule : kind->collisionData.others)
				{
					if (!rule.heard || (!rule.filterClass.empty() && maker->objClass != rule.filterClass) || (!rule.filterObject.empty() && !maker->named(rule.filterObject))) { continue; }
					const bool passedOver = (!rule.whileSprite.empty() && look != rule.whileSprite) || (rule.check && !holdsFor(*rule.check, &hearer, maker));
					if (isHeard()) { tell({ Topic::Noise, passedOver ? Did::PassedOver : Did::Ran, hearer.name, maker->name, rule.line }); }
					if (passedOver) { continue; }
					for (const Command& command : rule.commands)
					{
						if (!executor.run(command, Doer::hearing(objects[i], *find(noise.maker), noise.from))) { break; }
					}
				}
			}
		}
	}

	const Object* rememberedBy(const Parts& parts, const Object& object) noexcept
	{
		const Object::Memory* memory = parts.memories.find(object.id);
		return memory ? memory->place.get() : nullptr;
	}

	void Game::remember(Object& object, Name name, const Object* maker, const Vector2f* noise)
	{
		const bool ofNoise = maker && noise && maker->named(name);
		const Object* thing = ofNoise ? maker : nearestInPlay(object, name);
		if (!thing) { return; }
		const Vector2f middle = ofNoise ? *noise : middleOf(*thing);
		const Vector2f size = thing->size;
		const Direction facing = thing->facing;

		Object::Memory* memory = objectParts.memories.find(object.id);
		if (!memory) { memory = &objectParts.memories.add(object.id, objectParts.orderOf(object.id), {}); }
		// One a copy of the game has too is left to that.
		if (!memory->place || memory->place.use_count() > 1)
		{
			memory->place = std::make_shared<Object>();
			memory->place->name = words::remembered;
		}
		memory->place->size = size;
		memory->place->position = middle - size * 0.5f;
		memory->place->facing = facing;
	}

	void Game::drawSights()
	{
		if (objectParts.sights.size() == 0) { return; }
		const Vector2f window{ windowDesc.width, windowDesc.height };
		static thread_local std::vector<const Object*> blockers;
		static thread_local std::vector<Vector2f> cone;

		objectParts.sights.each([&](ObjectId id, Object::Sight& sight)
		{
			const std::size_t at = objectParts.at(id);
			if (!sight.color || at >= objects.size()) { return; }
			Object& watcher = objects[at];
			if (!isShown(watcher)) { return; }

			const Vector2f from = middleOf(watcher);
			const float reach = std::min(sight.reach, lengthOf(window));
			const float angle = std::min(sight.angle, kAllRound);
			const Box around{ from - Vector2f{ reach, reach }, Vector2f{ reach, reach } * 2.0f };
			blockers.clear();
			for (const Name objClass : sight.past)
			{
				for (const std::size_t index : matching(objClass, Name{}))
				{
					const Object& other = objects[index];
					if (&other != &watcher && boxesMeet(around, Box{ other.position, other.size }) && isShown(other)) { blockers.push_back(&other); }
				}
			}

			const int rays = std::clamp(static_cast<int>(std::ceil(angle / 180.0f * 3.14159265f * reach / kBetweenRays)), 2, kMostRays);
			const bool inside = from.x >= 0.0f && from.y >= 0.0f && from.x <= window.x && from.y <= window.y;
			const float first = faces(watcher) - angle * 0.5f;
			cone.clear();
			if (angle < kAllRound) { cone.push_back(from); }
			for (int i = 0; i <= rays; ++i)
			{
				Vector2f way = exactlyAhead(first + angle * static_cast<float>(i) / static_cast<float>(rays)) * reach;
				if (inside) { way = way * shareInside(from, way, window); }
				float share = 1.0f;
				const Box line = sweptBox({ from, {} }, way);
				for (const Object* other : blockers)
				{
					if (!boxesMeet(line, Box{ other->position, other->size })) { continue; }
					if (const std::optional<float> met = lineMeets(from, from + way, *other)) { share = std::min(share, *met); }
				}
				cone.push_back(from + way * share);
			}

			Vector2f corner = from;
			Vector2f end = from;
			for (const Vector2f& point : cone)
			{
				corner = { std::min(corner.x, point.x), std::min(corner.y, point.y) };
				end = { std::max(end.x, point.x), std::max(end.y, point.y) };
			}
			if (end.x - corner.x < 1.0f || end.y - corner.y < 1.0f)
			{
				watcher.drawn.beneath.reset();
				return;
			}
			corner = { std::floor(corner.x), std::floor(corner.y) };
			for (Vector2f& point : cone) { point = point - corner; }

			// One a copy of it draws too is not changed, but left to the copy.
			std::shared_ptr<Object>& beneath = watcher.drawn.beneath;
			const bool fresh = !beneath || beneath.use_count() > 1;
			if (fresh)
			{
				beneath = std::make_shared<Object>();
				beneath->name = Name::of(watcher.name.str() + "@sight");
			}
			beneath->position = corner;
			if (!fresh && cone == sight.cone) { return; }

			sight.cone = cone;
			FilledPolygon shape;
			shape.color = *sight.color;
			shape.color.a = kConeAlpha;
			shape.points.reserve(cone.size());
			for (const Vector2f& point : cone) { shape.points.emplace_back(point.x, point.y); }
			expr.resources.redraw(beneath->drawn.bitmap, [&](Bitmap& bitmap) { rasterizePolygons(bitmap, std::span<const FilledPolygon>(&shape, 1)); });
			beneath->size = { static_cast<float>(beneath->drawn.bitmap->width), static_cast<float>(beneath->drawn.bitmap->height) };
			beneath->drawn.picture.edit().kind = ShapeKind::Line;
			beneath->drawn.picture.edit().size = beneath->size;
			beneath->drawn.visualDirty = true;
		});
	}
}
