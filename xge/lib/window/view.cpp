// view.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#include "window/view.h"

#include "game/game.h"
#include "window/window.h"

#include <algorithm>
#include <cstddef>

namespace xge
{
	namespace
	{
		std::optional<ViewWay>& given() noexcept
		{
			static std::optional<ViewWay> way;
			return way;
		}

		Vector2f middleOf(const Object& object) { return object.position + object.pictureSize() * 0.5f; }

		// A thing put where the view shows it, and back once it is drawn.
		class Moved
		{
		public:
			Moved(Object& shown, const SeenGround& ground) :
				object(shown), place(shown.position), altitude(shown.altitude)
			{
				object.position = ground.standing(place, object.pictureSize(), altitude);
				object.altitude = 0.0f;
			}
			~Moved()
			{
				object.position = place;
				object.altitude = altitude;
			}
			Moved(const Moved&) = delete;
			Moved& operator=(const Moved&) = delete;

		private:
			Object& object;
			Vector2f place;
			float altitude;
		};

		struct Standing
		{
			Object* object;
			float nearness;
		};

		// What is written before the map is its backdrop, and a text is read,
		// not stood up: both stay. All else stands on the map's ground.
		void drawOn(const SeenGround& ground, Window& window, const Game& game, const std::vector<Object*>& order)
		{
			const auto isPiece = [&](const Object* object) { return !game.mapOf(*object).name.empty(); };
			const auto firstPiece = std::find_if(order.begin(), order.end(), isPiece);
			const auto stays = [](const Object* object) { return object->drawn.picture->kind == ShapeKind::Text; };

			std::vector<Standing> standing;
			for (auto at = firstPiece; at != order.end(); ++at)
			{
				if (!stays(*at)) { standing.push_back({ *at, ground.nearness(middleOf(**at)) }); }
			}
			std::stable_sort(standing.begin(), standing.end(), [](const Standing& a, const Standing& b) { return a.nearness < b.nearness; });

			for (auto at = order.begin(); at != firstPiece; ++at) { drawObject(window, **at); }
			auto next = standing.begin();
			for (auto at = firstPiece; at != order.end(); ++at)
			{
				if (stays(*at))
				{
					drawObject(window, **at);
					continue;
				}
				Object& object = *(next++)->object;
				const Moved moved(object, ground);
				drawObject(window, object);
			}
		}
	}

	std::optional<ViewWay> givenView() noexcept { return given(); }
	void giveView(std::optional<ViewWay> way) noexcept { given() = way; }

	MapView viewBy(ViewWay way, Vector2f tile) noexcept
	{
		const Vector2f asItIsAcross{ tile.x, 0.0f };
		const Vector2f asItIsDown{ 0.0f, tile.y };
		switch (way)
		{
		case ViewWay::Above: return { asItIsAcross, asItIsDown, { 0.0f, 0.0f } };
		case ViewWay::Fronts: return { asItIsAcross, asItIsDown, { 0.0f, -1.0f } };
		case ViewWay::Leaning: return { asItIsAcross, asItIsDown, { 0.5f, -0.5f } };
		case ViewWay::Isometric: return { { tile.x * 0.75f, tile.x * 0.375f }, { tile.y * -0.75f, tile.y * 0.375f }, { 0.0f, -1.0f } };
		case ViewWay::Slanted: return { { tile.x * 0.95f, tile.x * 0.25f }, { tile.y * -0.5f, tile.y * 0.625f }, { 0.0f, -1.0f } };
		}
		return { asItIsAcross, asItIsDown, { 0.0f, 0.0f } };
	}

	SeenGround::SeenGround(const MapView& view, Vector2f tile, Vector2f middleOfMap) noexcept :
		across(view.across * (1.0f / tile.x)), down(view.down * (1.0f / tile.y)), up(view.up), middle(middleOfMap)
	{
	}

	Vector2f SeenGround::onScreen(Vector2f place, float height) const noexcept
	{
		const Vector2f from = place - middle;
		return middle + across * from.x + down * from.y + up * height;
	}

	Vector2f SeenGround::onGround(Vector2f screen) const noexcept
	{
		const Vector2f from = screen - middle;
		const float whole = across.x * down.y - down.x * across.y;
		return middle + Vector2f{ (from.x * down.y - from.y * down.x) / whole, (from.y * across.x - from.x * across.y) / whole };
	}

	Vector2f SeenGround::standing(Vector2f topLeft, Vector2f size, float height) const noexcept
	{
		const Vector2f at = onScreen(topLeft + size * 0.5f, height);
		const float foot = at.y + size.y * 0.5f * down.y;
		return { at.x - size.x * 0.5f, foot - size.y };
	}

	float SeenGround::nearness(Vector2f place) const noexcept
	{
		// Down the screen is nearer. Where height leans to a side, of two as
		// far down the one it leans away from is.
		constexpr float aside = 1.0f / 1024.0f;
		const Vector2f at = onScreen(place);
		return at.y - at.x * up.x * aside;
	}

	std::optional<SeenGround> seenGround(Game& game)
	{
		const std::optional<ViewWay> way = givenView();
		if (!way || *way == ViewWay::Above) { return std::nullopt; }
		const Object::MapPlace* largest = nullptr;
		const auto tiles = [](const Object::MapPlace& map) { return map.columns * map.rows; };
		for (const Object& object : game.getCurrentObjects())
		{
			const Object::MapPlace* map = object.isDrawn && game.isShown(object) ? &game.mapOf(object) : nullptr;
			if (map && !map->name.empty() && (!largest || tiles(*map) > tiles(*largest))) { largest = map; }
		}
		if (!largest) { return std::nullopt; }
		const Vector2f size{ largest->tile.x * static_cast<float>(largest->columns), largest->tile.y * static_cast<float>(largest->rows) };
		return SeenGround(viewBy(*way, largest->tile), largest->tile, largest->origin + size * 0.5f);
	}

	void drawGame(Window& window, Game& game)
	{
		const std::optional<SeenGround> ground = seenGround(game);
		const auto draw = [&](const auto& which)
		{
			if (ground) { drawOn(*ground, window, game, drawingOrder(game.getCurrentObjects(), which)); }
			else { drawInOrder(window, game.getCurrentObjects(), which); }
		};
		window.clear(game.getWindowDesc().background);
		draw([&](const Object& object) { return object.isDrawn && game.isStill(object); });
		draw([&](const Object& object) { return object.isDrawn && game.isShown(object); });
		window.display();
	}
}
