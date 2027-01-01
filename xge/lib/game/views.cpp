// views.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#include "game/views.h"

#include "game/game.h"

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <set>

namespace xge
{
	namespace
	{
		std::optional<ViewWay>& given() noexcept
		{
			static std::optional<ViewWay> way;
			return way;
		}

		MapGround groundFlat(const Object::MapPlace& map)
		{
			return { map.origin, map.tile, { static_cast<float>(map.columns), static_cast<float>(map.rows) } };
		}

		Vector2f toward(Vector2f first, Vector2f second, float way) noexcept { return first + (second - first) * way; }
	}

	std::optional<ViewWay> givenView() noexcept { return given(); }
	void giveView(std::optional<ViewWay> way) noexcept { given() = way; }

	MapView viewBy(ViewWay way, Vector2f tile) noexcept
	{
		// Whole pixels a tile, so that every tile is drawn alike.
		const auto whole = [](float across, float down) { return Vector2f{ std::round(across), std::round(down) }; };
		MapView view;
		view.across = { tile.x, 0.0f };
		view.down = { 0.0f, tile.y };
		switch (way)
		{
		case ViewWay::Above: break;
		case ViewWay::Fronts: view.up = { 0.0f, -1.0f }; break;
		case ViewWay::Leaning: view.up = { 0.5f, -0.5f }; break;
		case ViewWay::Isometric:
		{
			const float halfAcross = std::round(tile.x * 0.375f);
			const float halfDown = std::round(tile.y * 0.375f);
			view.across = { 2.0f * halfAcross, halfAcross };
			view.down = { -2.0f * halfDown, halfDown };
			view.up = { 0.0f, -1.0f };
			break;
		}
		case ViewWay::Slanted:
			view.across = whole(tile.x * 0.95f, tile.x * 0.25f);
			view.down = whole(tile.y * -0.5f, tile.y * 0.625f);
			view.up = { 0.0f, -1.0f };
			break;
		}
		return view;
	}

	SeenGround::SeenGround(const MapView& view, const MapGround& ground) noexcept :
		across(view.across * (1.0f / ground.tile.x)), down(view.down * (1.0f / ground.tile.y)), up(view.up),
		rise(view.up == Vector2f{} ? Vector2f{ 0.0f, -1.0f } : view.up),
		middle(ground.middle()), shown(middle)
	{
		if (view.position)
		{
			const Vector2f wide = view.across * ground.tiles.x;
			const Vector2f deep = view.down * ground.tiles.y;
			shown = *view.position + Vector2f{ std::abs(wide.x) + std::abs(deep.x), std::abs(wide.y) + std::abs(deep.y) } * 0.5f;
		}
		// Turned tiles meet at whole pixels, so no line shows between them.
		if (view.across.y != 0.0f || view.down.x != 0.0f)
		{
			const Vector2f corner = onScreen(ground.origin, 0.0f);
			shown = shown + Vector2f{ std::round(corner.x), std::round(corner.y) } - corner;
		}
	}

	SeenGround SeenGround::between(const SeenGround& first, const SeenGround& second, float way) noexcept
	{
		SeenGround on = second;
		on.across = toward(first.across, second.across, way);
		on.down = toward(first.down, second.down, way);
		on.up = toward(first.up, second.up, way);
		on.rise = toward(first.rise, second.rise, way);
		on.shown = toward(first.shown, second.shown, way);
		return on;
	}

	Vector2f SeenGround::onScreen(Vector2f place, float height) const noexcept
	{
		return shown + stepOnScreen(place - middle) + rise * height;
	}

	Vector2f SeenGround::unmoved(Vector2f screen) const noexcept
	{
		// Seen edge on, half way from one side to the other, it has no places.
		const float area = crossOf(across, down);
		if (std::abs(area) < 0.001f) { return {}; }
		return { crossOf(screen, down) / area, crossOf(across, screen) / area };
	}

	Vector2f SeenGround::onGround(Vector2f screen) const noexcept { return middle + unmoved(screen - shown); }

	Vector2f SeenGround::stepToward(Vector2f onTheScreen) const noexcept
	{
		const Vector2f step = unmoved(onTheScreen);
		const float length = lengthOf(step);
		return length > 0.0f ? step * (lengthOf(onTheScreen) / length) : Vector2f{};
	}

	Vector2f SeenGround::footOf(Vector2f topLeft, Vector2f size, float height) const noexcept
	{
		const Vector2f at = onScreen(topLeft + size * 0.5f, height);
		return { at.x, at.y + size.y * 0.5f * down.y };
	}

	float SeenGround::nearness(Vector2f place) const noexcept
	{
		// From straight above nothing is: what is written later lies on top.
		if (up == Vector2f{}) { return 0.0f; }
		// Down the screen is nearer. Where height leans to a side, of two as
		// far down the one it leans away from is.
		constexpr float aside = 1.0f / 1024.0f;
		const Vector2f at = onScreen(place);
		return at.y - at.x * up.x * aside;
	}

	struct Views::InPlay
	{
		Name name;
		const Object::MapPlace* map;
	};

	std::optional<Views::InPlay> Views::mapInPlay(Game& game)
	{
		const bool any = givenView().has_value();
		std::optional<InPlay> found;
		const auto tiles = [](const Object::MapPlace& map) { return map.columns * map.rows; };
		for (const Object& object : game.getCurrentObjects())
		{
			const Object::MapPlace& map = game.mapOf(object);
			if (map.name.empty() || !(any || map.views) || (found && found->name == map.name)) { continue; }
			if (!game.isShown(object) && !game.isStill(object)) { continue; }
			if (!found || tiles(map) > tiles(*found->map)) { found = InPlay{ map.name, &map }; }
			if (!any) { break; }
		}
		return found;
	}

	const MapView* Views::viewOf(const InPlay& map) const
	{
		if (!map.map->views) { return nullptr; }
		const auto at = shown.find(map.name);
		return &(*map.map->views)[at == shown.end() ? 0 : at->second.at];
	}

	SeenGround Views::groundOf(const InPlay& map) const
	{
		const MapGround flat = groundFlat(*map.map);
		if (const std::optional<ViewWay> way = givenView()) { return SeenGround(viewBy(*way, flat.tile), flat); }
		const SeenGround there(*viewOf(map), flat);
		const auto at = shown.find(map.name);
		if (at == shown.end() || !at->second.from || at->second.passed >= at->second.seconds) { return there; }
		// Gently off and gently to a stop.
		const float way = at->second.passed / at->second.seconds;
		return SeenGround::between(*at->second.from, there, way * way * (3.0f - 2.0f * way));
	}

	std::optional<SeenGround> Views::seen(Game& game) const
	{
		if (givenView() == ViewWay::Above) { return std::nullopt; }
		const std::optional<InPlay> map = mapInPlay(game);
		return map ? std::optional<SeenGround>(groundOf(*map)) : std::nullopt;
	}

	Name Views::nameNow(Game& game) const
	{
		const std::optional<InPlay> map = mapInPlay(game);
		const MapView* view = map && !givenView() ? viewOf(*map) : nullptr;
		return view ? view->name : Name{};
	}

	std::optional<SeenGround> Views::keysBy(Game& game) const
	{
		const std::optional<InPlay> map = mapInPlay(game);
		const MapView* view = map && !givenView() ? viewOf(*map) : nullptr;
		if (!view || !view->keysByScreen) { return std::nullopt; }
		return SeenGround(*view, groundFlat(*map->map));
	}

	void Views::switchTo(Game& game, Name view, int by, float seconds)
	{
		std::set<Name> switched;
		for (const Object& object : game.getCurrentObjects())
		{
			const Object::MapPlace& map = game.mapOf(object);
			if (!map.views || !switched.insert(map.name).second) { continue; }
			const std::vector<MapView>& all = *map.views;
			const InPlay seenNow{ map.name, &map };
			const auto now = shown.find(map.name);
			const std::size_t at = now == shown.end() ? 0 : now->second.at;
			std::size_t to = static_cast<std::size_t>(static_cast<int>(at) + by + static_cast<int>(all.size())) % all.size();
			if (!view.empty())
			{
				const auto named = std::find_if(all.begin(), all.end(), [&](const MapView& each) { return each.name == view; });
				if (named == all.end()) { continue; }
				to = static_cast<std::size_t>(named - all.begin());
			}
			if (to == at) { continue; }
			const SeenGround from = groundOf(seenNow);
			shown[map.name] = Showing{ to, seconds > 0.0f ? std::optional<SeenGround>(from) : std::nullopt, seconds, 0.0f };
		}
	}

	void Views::pass(float seconds) noexcept
	{
		for (auto& each : shown) { each.second.passed += seconds; }
	}
}
