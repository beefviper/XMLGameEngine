// senses.cpp
// XML Game Engine
// author: beefviper
// date: Dec 28, 2026
//
// What a thing notices: the test of its <sight> and its cone drawn, the
// noises it hears, and the place it keeps in mind.

#include "game/game.h"
#include "game/words.h"
#include "engine/work.h"
#include "picture/bitmap.h"
#include "play/collision.h"
#include "play/executor.h"
#include "play/geometry.h"
#include "play/seeing.h"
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

		// How much of a flame's reach is gone now, 0 to 1, each in its own time.
		float flickerAt(double seconds, std::uint32_t whose)
		{
			const double own = static_cast<double>(whose) * 1.7;
			return static_cast<float>(0.5 + 0.25 * std::sin(seconds * 9.0 + own) + 0.25 * std::sin(seconds * 23.0 + own * 2.0));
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

		// Whether what is so far off that way is in the watcher's <angle> and
		// <reach>.
		bool isInCone(const Object& watcher, const Object::Sight& sight, const Vector2f& way)
		{
			const float apart = howFar(way);
			if (apart > sight.reach) { return false; }
			return sight.angle >= kAllRound || apart == 0.0f || std::abs(turnBetween(faces(watcher), headingOf(way))) <= sight.angle * 0.5f;
		}

		// Boxes, each by two corners, in one color with nothing round them.
		void drawBoxes(Bitmap& bitmap, std::span<const Vector2f> corners, const Vector2f& size, Color color)
		{
			bitmap.width = static_cast<int>(std::ceil(size.x));
			bitmap.height = static_cast<int>(std::ceil(size.y));
			bitmap.touching.clear();
			bitmap.rgba.assign(static_cast<std::size_t>(bitmap.width) * static_cast<std::size_t>(bitmap.height) * 4, 0);
			for (std::size_t i = 0; i + 1 < corners.size(); i += 2)
			{
				const int left = static_cast<int>(std::lround(corners[i].x));
				const int right = std::min(bitmap.width, static_cast<int>(std::lround(corners[i + 1].x)));
				const int bottom = std::min(bitmap.height, static_cast<int>(std::lround(corners[i + 1].y)));
				for (int y = static_cast<int>(std::lround(corners[i].y)); y < bottom; ++y)
				{
					std::size_t at = (static_cast<std::size_t>(y) * static_cast<std::size_t>(bitmap.width) + static_cast<std::size_t>(left)) * 4;
					for (int x = left; x < right; ++x)
					{
						bitmap.rgba[at++] = color.r;
						bitmap.rgba[at++] = color.g;
						bitmap.rgba[at++] = color.b;
						bitmap.rgba[at++] = color.a;
					}
				}
			}
		}

		int tilesWithin(const SightGround& ground, float reach)
		{
			return static_cast<int>(std::min(std::ceil(reach / ground.tileSize()) + 1.0f, static_cast<float>(ground.columns() + ground.rows())));
		}
	}

	const std::vector<Name> Game::kNoClasses;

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
				countWork(Deed::Sights);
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
		if (sight && sight->way != SightWay::Line) { return seesByTiles(watcher, thing, *sight, past); }
		if (sight)
		{
			if (!isInCone(watcher, *sight, end - start)) { return false; }
			if (crossesOne(start, end, sight->past, &watcher, &thing)) { return false; }
		}
		return !crossesOne(start, end, past, &watcher, &thing);
	}

	// The ground for one that looks past those of two lists of classes, looked
	// over once until something in play changes.
	SightGround& Game::sightGround(const Object& watcher, const std::vector<Name>& classes, const std::vector<Name>& more, float tile)
	{
		const auto blocks = [&](Name objClass)
		{
			return std::find(classes.begin(), classes.end(), objClass) != classes.end() || std::find(more.begin(), more.end(), objClass) != more.end();
		};
		const ObjectId without = blocks(watcher.objClass) ? watcher.id : ObjectId{};
		const MazeGrid* grid = nullptr;
		Name map;
		if (const Maze* maze = tile > 0.0f ? nullptr : mazeOf(watcher))
		{
			map = maze->map;
			grid = &mazeGrid(objects, map);
			if (grid->tile.x != grid->tile.y || !(grid->tile.x > 0.0f)) { grid = nullptr; map = Name{}; }
		}
		const Vector2f size = watcher.size;
		const float side = grid ? grid->tile.x : tile > 0.0f ? tile : std::max({ std::ceil(size.x), std::ceil(size.y), 1.0f });

		auto here = std::find_if(sighted.begin(), sighted.end(), [&](const Sighted& each)
			{
				return each.tile == side && each.map == map && each.without == without && each.classes.size() == classes.size() + more.size()
					&& std::equal(classes.begin(), classes.end(), each.classes.begin())
					&& std::equal(more.begin(), more.end(), each.classes.begin() + static_cast<std::ptrdiff_t>(classes.size()));
			});
		if (here == sighted.end())
		{
			std::vector<Name> all = classes;
			all.insert(all.end(), more.begin(), more.end());
			const auto tiles = [side](float length) { return std::max(1, static_cast<int>(std::ceil(length / side))); };
			here = sighted.insert(sighted.end(), Sighted{ std::move(all), without, map, side, 0,
				grid ? SightGround(grid->origin, grid->columns, grid->rows, side) : SightGround({}, tiles(windowDesc.width), tiles(windowDesc.height), side) });
		}
		if (here->stage != stage)
		{
			here->stage = stage;
			inTheWay.clear();
			for (const Object& object : objects)
			{
				if (blocks(object.objClass) && object.id != without && isShown(object)) { inTheWay.push_back({ object.position, object.size }); }
			}
			here->ground.blockedBy(inTheWay);
		}
		return here->ground;
	}

	// By tiles, one is seen where the tile its middle is on is; what is off the
	// ground is not, and sees nothing.
	bool Game::seesByTiles(const Object& watcher, const Object& thing, const Object::Sight& sight, const std::vector<Name>& past)
	{
		SightGround& ground = sightGround(watcher, sight.past, past, sight.tile);
		const Vector2f from = middleOf(watcher);
		const Vector2f to = middleOf(thing);
		if (sight.way == SightWay::Steps)
		{
			if (!isInCone(watcher, sight, to - from)) { return false; }
			const Box own{ thing.position, thing.size };
			return ground.clearBySteps(from, to, &own);
		}
		const auto here = ground.tileAt(from);
		const auto there = ground.tileAt(to);
		if (!here || !there) { return false; }
		if (*here == *there) { return true; }
		if (!isInCone(watcher, sight, ground.middleOfTile(*there) - from)) { return false; }
		return ground.clear(sight.way, *here, *there, tilesWithin(ground, sight.reach));
	}

	bool Game::isLitPast(const Object& lamp, const Object& lit, const Vector2f& point)
	{
		const Object::Lamp* found = objectParts.lamps.find(lamp.id);
		if (!found || found->shines.past.empty()) { return true; }
		const Object::Sight& shade = found->shines;
		SightGround& ground = sightGround(lamp, shade.past, kNoClasses, shade.tile);
		if (shade.way == SightWay::Steps)
		{
			const Box own{ lit.position, lit.size };
			return ground.clearBySteps(middleOf(lamp), point, &own);
		}
		const auto here = ground.tileAt(middleOf(lamp));
		const auto there = ground.tileAt(point);
		return here && there && ground.clear(shade.way, *here, *there, tilesWithin(ground, lamp.light));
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

	// The corners of what it sees, rays side by side cut off at what is in the
	// way; `into` that, for what shines on it, and out of it where it ends.
	void Game::seenCone(const Object& watcher, const Object::Sight& sight, float within, bool into, std::vector<Vector2f>& cone)
	{
		static thread_local std::vector<const Object*> blockers;
		const Vector2f window{ windowDesc.width, windowDesc.height };
		const Vector2f from = middleOf(watcher);
		const float reach = std::min(within, lengthOf(window));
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
		if (angle < kAllRound) { cone.push_back(from); }
		for (int i = 0; i <= rays; ++i)
		{
			Vector2f way = exactlyAhead(first + angle * static_cast<float>(i) / static_cast<float>(rays)) * reach;
			if (inside) { way = way * shareInside(from, way, window); }
			float share = 1.0f;
			const Object* stoppedBy = nullptr;
			const Box line = sweptBox({ from, {} }, way);
			for (const Object* other : blockers)
			{
				if (!boxesMeet(line, Box{ other->position, other->size })) { continue; }
				const std::optional<float> met = lineMeets(from, from + way, *other);
				if (!met || *met >= share) { continue; }
				share = *met;
				stoppedBy = other;
			}
			if (into && stoppedBy) { share = std::max(share, 1.0f - lineMeets(from + way, from, *stoppedBy).value_or(1.0f - share)); }
			cone.push_back(from + way * share);
		}
	}

	// The open tiles it sees, each row's that lie side by side as one box: its
	// first corner and the one across from it. `into`: the shut ones too.
	void Game::seenTiles(const Object& watcher, const Object::Sight& sight, float reach, bool into, std::vector<Vector2f>& corners)
	{
		SightGround& ground = sightGround(watcher, sight.past, kNoClasses, sight.tile);
		const Vector2f from = middleOf(watcher);
		const auto here = ground.tileAt(from);
		if (!here) { return; }
		const int within = tilesWithin(ground, reach);
		for (int row = std::max(0, here->row - within); row <= std::min(ground.rows() - 1, here->row + within); ++row)
		{
			bool wasSeen = false;
			for (int column = std::max(0, here->column - within); column <= std::min(ground.columns() - 1, here->column + within); ++column)
			{
				const SightGround::Place place{ column, row };
				const bool seen = place == *here || ((into || !ground.isShut(place)) && isInCone(watcher, sight, ground.middleOfTile(place) - from) && ground.clear(sight.way, *here, place, within));
				if (seen)
				{
					if (!wasSeen) { corners.push_back(ground.cornerOfTile(place)); corners.emplace_back(); }
					corners.back() = ground.cornerOfTile({ column + 1, row + 1 });
				}
				wasSeen = seen;
			}
		}
	}

	void Game::drawSights()
	{
		if (objectParts.sights.size() == 0) { return; }
		static thread_local std::vector<Vector2f> cone;

		objectParts.sights.each([&](ObjectId id, Object::Sight& sight)
		{
			const std::size_t at = objectParts.at(id);
			if (!sight.color || at >= objects.size()) { return; }
			Object& watcher = objects[at];
			if (!isShown(watcher)) { return; }

			const Vector2f from = middleOf(watcher);
			cone.clear();
			if (sight.way == SightWay::Tiles || sight.way == SightWay::Shadows) { seenTiles(watcher, sight, sight.reach, false, cone); }
			else { seenCone(watcher, sight, sight.reach, false, cone); }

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
			Color color = *sight.color;
			color.a = kConeAlpha;
			if (sight.way == SightWay::Tiles || sight.way == SightWay::Shadows)
			{
				expr.resources.redraw(beneath->drawn.bitmap, [&](Bitmap& bitmap) { drawBoxes(bitmap, cone, end - corner, color); });
			}
			else
			{
				FilledPolygon shape;
				shape.color = color;
				shape.points.reserve(cone.size());
				for (const Vector2f& point : cone) { shape.points.emplace_back(point.x, point.y); }
				expr.resources.redraw(beneath->drawn.bitmap, [&](Bitmap& bitmap) { rasterizePolygons(bitmap, std::span<const FilledPolygon>(&shape, 1)); });
			}
			beneath->size = { static_cast<float>(beneath->drawn.bitmap->width), static_cast<float>(beneath->drawn.bitmap->height) };
			beneath->drawn.picture.edit().kind = ShapeKind::Line;
			beneath->drawn.picture.edit().size = beneath->size;
			beneath->drawn.visualDirty = true;
		});
	}

	const Darkness* Game::darknessOver(bool still) const noexcept
	{
		if (currentState.empty()) { return nullptr; }
		const auto of = [&](const State& state) -> const Darkness*
		{
			const auto current = currentScenes.find(state.name);
			if (current != currentScenes.end())
			{
				const auto scene = std::find_if(state.scenes.begin(), state.scenes.end(), [&](const Scene& each) { return each.name == current->second; });
				if (scene != state.scenes.end() && scene->darkness) { return &*scene->darkness; }
			}
			return state.darkness ? &*state.darkness : nullptr;
		};
		const State& top = currentState.top();
		if (!still) { return of(top); }
		for (const Name name : top.showStates)
		{
			const auto state = std::find_if(states.begin(), states.end(), [&](const State& each) { return each.name == name; });
			if (state == states.end()) { continue; }
			if (const Darkness* darkness = of(*state)) { return darkness; }
		}
		return nullptr;
	}

	Night Game::nightNow(const Darkness& darkness, bool still, const SeenGround* ground)
	{
		Night night;
		const std::optional<float> named = numberNow(darkness.amount);
		night.dark = std::clamp(named ? *named : std::stof(darkness.amount), 0.0f, 1.0f);
		night.color = darkness.color;
		night.way = darkness.way;
		night.grain = darkness.grain;
		if (!(night.dark > 0.0f)) { return night; }
		if (ground)
		{
			night.across = ground->stepOnScreen({ 1.0f, 0.0f });
			night.down = ground->stepOnScreen({ 0.0f, 1.0f });
		}
		for (const Object& lamp : objects)
		{
			if (!(lamp.light > 0.0f) || !(still ? isStill(lamp) : isShown(lamp))) { continue; }
			const Object::Lamp* more = objectParts.lamps.find(lamp.id);
			const float reach = more ? lamp.light * (1.0f - more->flicker * flickerAt(burning, lamp.id.index)) : lamp.light;
			Glow& glow = night.glows.emplace_back();
			glow.middle = ground ? ground->onScreen(middleOf(lamp)) : middleOf(lamp);
			glow.reach = reach;
			if (more && more->color) { glow.color = *more->color; }
			if (more && (more->shines.angle < kAllRound || !more->shines.past.empty())) { shineOn(lamp, more->shines, ground, glow); }
		}
		return night;
	}

	// Round what it shines on: its beam, cut off behind what is in its way.
	void Game::shineOn(const Object& lamp, const Object::Sight& shines, const SeenGround* ground, Glow& glow)
	{
		static thread_local std::vector<Vector2f> corners;
		corners.clear();
		glow.cut = true;
		const auto placed = [&](const Vector2f& place) { return ground ? ground->onScreen(place) : place; };
		if (shines.way != SightWay::Tiles && shines.way != SightWay::Shadows)
		{
			seenCone(lamp, shines, glow.reach, true, corners);
			for (std::size_t each = 0; each < corners.size(); ++each) { glow.edges.push_back({ placed(corners[each]), placed(corners[(each + 1) % corners.size()]) }); }
			return;
		}
		seenTiles(lamp, shines, glow.reach, true, corners);
		for (std::size_t each = 0; each + 1 < corners.size(); each += 2)
		{
			const Vector2f& first = corners[each];
			const Vector2f& last = corners[each + 1];
			const Vector2f round[4]{ placed(first), placed({ last.x, first.y }), placed(last), placed({ first.x, last.y }) };
			for (std::size_t side = 0; side < 4; ++side) { glow.edges.push_back({ round[side], round[(side + 1) % 4] }); }
		}
	}
}
