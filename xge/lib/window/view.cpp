// view.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#include "window/view.h"

#include "engine/resources.h"
#include "game/game.h"
#include "window/window.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <optional>

namespace xge
{
	namespace
	{
		// Places are told apart this finely in a pixel of the screen.
		constexpr float kParts = 8.0f;
		// How long a picture is kept that is not shown, in frames.
		constexpr std::size_t kKept = 4;
		// How much of its color is left on a side to the viewer, and on one
		// turned away to the left or right.
		constexpr unsigned kFront = 144;
		constexpr unsigned kAside = 104;   // of 256

		// How far the thinnest edge reaches: two tiles side by side leave no gap.
		constexpr float kOver = 1.0f / 16.0f;

		// A picture standing `tall` on the ground: what is seen of it from a
		// place on the screen, along the line that goes up through it.
		class Stood
		{
		public:
			Stood(const Bitmap& bitmap, Vector2f flatSize, Vector2f across, Vector2f down, Vector2f up, int pixelsTall) noexcept :
				picture(bitmap), perPixel{ static_cast<float>(bitmap.width) / flatSize.x, static_cast<float>(bitmap.height) / flatSize.y },
				top(static_cast<float>(pixelsTall))
			{
				const float area = crossOf(across, down);
				if (std::abs(area) < 0.001f) { return; }
				isSeen = true;
				right = Vector2f{ down.y * perPixel.x, -across.y * perPixel.y } * (1.0f / area);
				ahead = Vector2f{ -down.x * perPixel.x, across.x * perPixel.y } * (1.0f / area);
				rising = up == Vector2f{} ? Vector2f{} : (right * up.x + ahead * up.y) * -1.0f;
			}

			// The color there, none where the line goes by it.
			std::array<std::uint8_t, 4> at(Vector2f screen) const noexcept
			{
				if (!isSeen) { return {}; }
				const Vector2f ground = right * screen.x + ahead * screen.y;
				float lowest = 0.0f;
				float highest = top;
				const auto keepWithin = [&](float place, float speed, int pixels, float over)
				{
					const float length = static_cast<float>(pixels);
					if (std::abs(speed) < 0.0001f)
					{
						if (place < -over || place >= length + over) { highest = -1.0f; }
						return;
					}
					const float one = (-over - place) / speed;
					const float other = (length + over - place) / speed;
					lowest = std::max(lowest, std::min(one, other));
					highest = std::min(highest, std::max(one, other));
				};
				keepWithin(ground.x, rising.x, picture.width, kOver * perPixel.x);
				keepWithin(ground.y, rising.y, picture.height, kOver * perPixel.y);
				if (highest < lowest) { return {}; }

				// From the top down to the first of it that is there.
				const float step = 0.5f / std::max({ std::abs(rising.x), std::abs(rising.y), 0.5f });
				for (float height = highest;; height = std::max(height - step, lowest))
				{
					const Vector2f place = ground + rising * height;
					const Pixel pixel{ std::clamp(static_cast<int>(place.x), 0, picture.width - 1), std::clamp(static_cast<int>(place.y), 0, picture.height - 1) };
					if (picture.solidAt(pixel.x, pixel.y)) { return shaded(pixel, height >= top ? 256u : isFront(pixel, place) ? kFront : kAside); }
					if (height <= lowest) { return {}; }
				}
			}

		private:
			struct Pixel
			{
				int x;
				int y;
			};

			std::array<std::uint8_t, 4> shaded(Pixel pixel, unsigned light) const noexcept
			{
				const std::uint8_t* from = picture.rgba.data() + (static_cast<std::size_t>(pixel.y) * static_cast<std::size_t>(picture.width) + static_cast<std::size_t>(pixel.x)) * 4;
				const auto lit = [&](int channel) { return static_cast<std::uint8_t>(from[channel] * light / 256u); };
				return { lit(0), lit(1), lit(2), from[3] };
			}

			// Whether the side of it there is turned to the viewer: the line
			// leaves it by an edge before it, not by one beside it.
			bool isFront(Pixel pixel, Vector2f place) const noexcept
			{
				return heightToEdge(rising.y, place.y, pixel, pixel.y, 0, 1) <= heightToEdge(rising.x, place.x, pixel, pixel.x, 1, 0);
			}

			float heightToEdge(float speed, float place, Pixel pixel, int at, int acrossBy, int downBy) const noexcept
			{
				constexpr int kLook = 4;
				constexpr float never = 1000.0f;
				if (std::abs(speed) < 0.0001f) { return never; }
				const int toward = speed > 0.0f ? 1 : -1;
				const float toEdge = std::max(0.0f, speed > 0.0f ? static_cast<float>(at + 1) - place : place - static_cast<float>(at));
				for (int away = 1; away <= kLook; ++away)
				{
					if (!picture.solidAt(pixel.x + acrossBy * toward * away, pixel.y + downBy * toward * away)) { return (toEdge + static_cast<float>(away - 1)) / std::abs(speed); }
				}
				return never;
			}

			const Bitmap& picture;
			Vector2f perPixel;   // pixels of the picture to one of the flat map
			float top;
			bool isSeen{ false };
			// How far on the picture a pixel across the screen goes, one down
			// it, and one of height at the same place of the screen.
			Vector2f right{};
			Vector2f ahead{};
			Vector2f rising{};
		};

		// What it shows under this view: its look's picture for it, if it has one.
		const Object::LookSet::ByView* pictureFor(const Object& object, Name view)
		{
			const std::vector<Object::LookSet::ByView>& all = object.looks.set->byView;
			if (all.empty() || view.empty()) { return nullptr; }
			const Name look = object.lookName();
			const auto found = std::find_if(all.begin(), all.end(), [&](const auto& each) { return each.view == view && (each.look.empty() || each.look == look); });
			return found == all.end() ? nullptr : &*found;
		}

		// An object, and what lies in it if it is a place of <things>: its
		// picture, in the middle.
		void drawWithThing(Window& window, Game& game, Object& object)
		{
			drawObject(window, object);
			Object* const thing = object.dark.hidden || object.blinkedOut() ? nullptr : game.things().shownIn(object);
			if (!thing) { return; }
			const Vector2f place = thing->position;
			thing->position = object.position + (object.size - thing->pictureSize()) * 0.5f;
			window.draw(*thing);
			thing->position = place;
		}

		bool staysFlat(const Object& object) { return object.underView.flat || object.drawn.picture->kind == ShapeKind::Text; }
		// The drawing of an outline is a plan of the ground already.
		bool liesDown(const Object& object) { return object.underView.lies || object.drawn.outline || object.underView.tall > 0.0f; }

		// Things drawn on the ground of a map in its view.
		class OnGround
		{
		public:
			OnGround(Window& to, Game& of, const SeenGround& seen, LaidPictures& kept) :
				window(to), game(of), ground(seen), laid(kept), view(of.views().nameNow(of))
			{
			}

			// What is written before the map is its backdrop, and stays as it
			// is, up to the first that <lies /> or is <tall>. What lies on the ground is under all that stands there, the
			// nearer of which covers the further, and what is no part of the
			// place (a text, what is <flat />) is over it all.
			void draw(const std::vector<Object*>& order)
			{
				const auto firstPiece = std::find_if(order.begin(), order.end(), [&](const Object* object) { return !game.mapOf(*object).name.empty() || object->underView.lies || object->underView.tall > 0.0f; });
				std::for_each(order.begin(), firstPiece, [&](Object* object) { drawWithThing(window, game, *object); });

				struct Standing
				{
					Object* object;
					float nearness;
				};
				std::vector<Standing> standing;
				for (auto at = firstPiece; at != order.end(); ++at)
				{
					Object& object = **at;
					if (staysFlat(object)) { continue; }
					if (object.drawn.beneath && !object.dark.hidden) { lay(*object.drawn.beneath); }
					if (liesDown(object) && !(object.underView.tall > 0.0f)) { drawIn(object); }
					else { standing.push_back({ &object, ground.nearness(object.position + object.pictureSize() * 0.5f) }); }
				}
				std::stable_sort(standing.begin(), standing.end(), [](const Standing& a, const Standing& b) { return a.nearness < b.nearness; });
				for (const Standing& each : standing) { drawIn(*each.object); }
				for (auto at = firstPiece; at != order.end(); ++at)
				{
					if (staysFlat(**at)) { drawWithThing(window, game, **at); }
				}
			}

		private:
			void lay(const Object& object) { laid.show(window, game.resources(), object, window.pictureOf(object), object.position, object.pictureSize(), 0.0f, ground); }

			void drawIn(Object& object)
			{
				if (object.dark.hidden || object.blinkedOut()) { return; }
				const Vector2f size = object.pictureSize();
				const Object::LookSet::ByView* other = pictureFor(object, view);
				if (liesDown(object) && !other)
				{
					laid.show(window, game.resources(), object, window.pictureOf(object), object.position, size, object.altitude, ground);
					return;
				}
				const Vector2f foot = ground.footOf(object.position, size, object.altitude);
				if (!other)
				{
					const Vector2f place = object.position;
					object.position = { foot.x - size.x * 0.5f, foot.y - size.y };
					window.draw(object);
					object.position = place;
					return;
				}
				Object shown;
				shown.name = Name::of(object.name.str() + "@" + view.str());
				shown.id = object.id;
				shown.drawn.picture = other->picture;
				shown.drawn.bitmap = other->bitmap;
				shown.mirror.flipped = object.mirror.flipped;
				shown.opacity = object.opacity;
				const Vector2f otherSize = shown.pictureSize();
				shown.position = { foot.x - otherSize.x * 0.5f, foot.y - otherSize.y };
				window.draw(shown);
			}

			Window& window;
			Game& game;
			const SeenGround& ground;
			LaidPictures& laid;
			Name view;
		};
	}

	LaidPicture layPicture(const Bitmap& picture, Vector2f size, const SeenGround& ground, Vector2f part, int tall)
	{
		const Vector2f across = ground.stepOnScreen({ 1.0f, 0.0f });
		const Vector2f down = ground.stepOnScreen({ 0.0f, 1.0f });
		const Vector2f up = ground.upward();
		Vector2f low = part;
		Vector2f high = part;
		for (const float x : { 0.0f, size.x })
		{
			for (const float y : { 0.0f, size.y })
			{
				for (const float height : { 0.0f, static_cast<float>(tall) })
				{
					const Vector2f corner = part + across * x + down * y + up * height;
					low = { std::min(low.x, corner.x), std::min(low.y, corner.y) };
					high = { std::max(high.x, corner.x), std::max(high.y, corner.y) };
				}
			}
		}
		LaidPicture made;
		made.corner = { std::floor(low.x), std::floor(low.y) };
		made.bitmap.width = std::max(1, static_cast<int>(std::ceil(high.x) - made.corner.x));
		made.bitmap.height = std::max(1, static_cast<int>(std::ceil(high.y) - made.corner.y));
		made.bitmap.rgba.assign(static_cast<std::size_t>(made.bitmap.width) * static_cast<std::size_t>(made.bitmap.height) * 4, 0);

		const Stood stood(picture, size, across, down, up, up == Vector2f{} ? 0 : tall);
		std::uint8_t* to = made.bitmap.rgba.data();
		for (int y = 0; y < made.bitmap.height; ++y)
		{
			for (int x = 0; x < made.bitmap.width; ++x, to += 4)
			{
				const std::array<std::uint8_t, 4> color = stood.at(made.corner + Vector2f{ static_cast<float>(x) + 0.5f, static_cast<float>(y) + 0.5f } - part);
				std::copy(color.begin(), color.end(), to);
			}
		}
		return made;
	}

	void LaidPictures::begin()
	{
		++frame;
		for (auto at = laid.begin(); at != laid.end();)
		{
			if (at->second.shown + kKept >= frame) { ++at; continue; }
			spare.push_back(at->second.picture);
			at = laid.erase(at);
		}
	}

	void LaidPictures::show(Window& window, Resources& resources, const Object& object, PictureId picture, Vector2f topLeft, Vector2f size, float height, const SeenGround& ground)
	{
		if (!picture.get() || picture->width <= 0 || picture->height <= 0 || size.x <= 0.0f || size.y <= 0.0f) { return; }
		const Vector2f place = ground.onScreen(topLeft, height);
		const Vector2f whole{ std::floor(place.x), std::floor(place.y) };
		const Vector2f part{ std::round((place.x - whole.x) * kParts) / kParts, std::round((place.y - whole.y) * kParts) / kParts };
		const int tall = static_cast<int>(std::lround(object.underView.tall));
		const Vector2f across = ground.stepOnScreen({ 1.0f, 0.0f });
		const Vector2f down = ground.stepOnScreen({ 0.0f, 1.0f });
		const auto fine = [](float value) { return static_cast<std::int64_t>(std::llround(static_cast<double>(value) * 65536.0)); };
		const Key key{ static_cast<std::int64_t>(picture.index()) << 32 | static_cast<std::int64_t>(picture.version()), fine(size.x), fine(size.y), fine(part.x), fine(part.y), tall,
			fine(across.x), fine(across.y), fine(down.x), fine(down.y), fine(ground.upward().x), fine(ground.upward().y) };
		const auto [at, isNew] = laid.try_emplace(key);
		Laid& now = at->second;
		if (isNew)
		{
			LaidPicture made = layPicture(*picture, size, ground, part, tall);
			if (!spare.empty())
			{
				now.picture = spare.back();
				spare.pop_back();
			}
			now.corner = made.corner;
			resources.redraw(now.picture, [&](Bitmap& bitmap) { bitmap = std::move(made.bitmap); });
		}
		now.shown = frame;

		Name& name = names[object.name];
		if (name.empty()) { name = Name::of(object.name.str() + "@ground"); }
		stand.name = name;
		stand.id = object.id;
		stand.drawn.picture.edit().kind = ShapeKind::Line;
		stand.drawn.bitmap = now.picture;
		stand.drawn.visualDirty = true;
		stand.position = whole + now.corner;
		stand.opacity = object.opacity;
		window.draw(stand);
	}

	namespace
	{
		// The particles of one pass, each cloud with the object it came from.
		struct CloudsHere
		{
			struct Cloud
			{
				const Particles::Cloud* cloud;
				const Object* source;
			};
			std::vector<Cloud> clouds;

			bool have(const Object& object) const { return std::any_of(clouds.begin(), clouds.end(), [&](const Cloud& each) { return each.source == &object; }); }
		};

		template <typename Which>
		CloudsHere cloudsOf(Game& game, bool still, Which which)
		{
			CloudsHere here;
			for (const Particles::Cloud& cloud : game.particles().shown())
			{
				const Object* source = game.sourceOf(cloud);
				if (source && which(cloud.kind->objClass) && game.belongs(*source, still)) { here.clouds.push_back({ &cloud, source }); }
			}
			return here;
		}

		// Each cloud under or over the object it came from, which is not
		// always there to draw itself any more.
		template <typename Which>
		void drawWithClouds(Window& window, Game& game, const CloudsHere& here, Which which)
		{
			const auto asIs = [](Vector2f place) { return place; };
			const auto draw = [&](const Object& source, bool under)
			{
				for (const CloudsHere::Cloud& each : here.clouds)
				{
					if (each.source == &source && each.cloud->under == under) { window.drawParticles(*each.cloud, asIs); }
				}
			};
			for (Object* object : drawingOrder(game.getCurrentObjects(), [&](const Object& each) { return which(each) || here.have(each); }))
			{
				draw(*object, true);
				if (which(*object)) { drawWithThing(window, game, *object); }
				draw(*object, false);
			}
		}
	}

	void drawGame(Window& window, Game& game)
	{
		const std::optional<SeenGround> ground = game.views().seen(game);
		if (ground) { window.laid().begin(); }
		// Under a map's view the particles are over all that stands there.
		const auto draw = [&](const auto& which, bool still, const auto& ofClass)
		{
			const CloudsHere here = cloudsOf(game, still, ofClass);
			if (ground)
			{
				OnGround(window, game, *ground, window.laid()).draw(drawingOrder(game.getCurrentObjects(), which));
				for (const CloudsHere::Cloud& each : here.clouds) { window.drawParticles(*each.cloud, [&](Vector2f place) { return ground->onScreen(place, 0.0f); }); }
			}
			else if (here.clouds.empty())
			{
				for (Object* object : drawingOrder(game.getCurrentObjects(), which)) { drawWithThing(window, game, *object); }
			}
			else { drawWithClouds(window, game, here, which); }
		};
		const auto everyClass = [](Name) { return true; };
		window.clear(game.getWindowDesc().background);
		// What stands still first, then what is in play, each under its own
		// dark, and what that leaves bright over it.
		const auto inItsDark = [&](bool still, const auto& which)
		{
			const Darkness* darkness = game.darknessOver(still);
			if (!darkness)
			{
				draw(which, still, everyClass);
				return;
			}
			const Night night = game.nightNow(*darkness, still, ground ? &*ground : nullptr);
			if (!(night.dark > 0.0f))
			{
				draw(which, still, everyClass);
				return;
			}
			draw([&](const Object& object) { return which(object) && !darkness->leaves(object.objClass); }, still, [&](Name objClass) { return !darkness->leaves(objClass); });
			window.darken(night, { game.getWindowDesc().width, game.getWindowDesc().height }, still ? 0 : 1);
			draw([&](const Object& object) { return which(object) && darkness->leaves(object.objClass); }, still, [&](Name objClass) { return darkness->leaves(objClass); });
		};
		inItsDark(true, [&](const Object& object) { return object.isDrawn && game.isStill(object); });
		inItsDark(false, [&](const Object& object) { return object.isDrawn && game.isShown(object); });
		game.asking().draw(window);
		window.display();
	}
}
