// fields.cpp
// XML Game Engine
// author: beefviper
// date: Dec 16, 2026

#include "play/fields.h"

#include "game/random.h"
#include "game/words.h"
#include "play/geometry.h"
#include "play/verbs.h"

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <optional>
#include <utility>

namespace xge
{
	namespace
	{
		using Points = std::vector<Vector2f>;

		Vector2f unit(Direction way) noexcept { return stepToward(way, 1.0f); }

		Direction opposite(Direction way) noexcept
		{
			switch (way)
			{
			case Direction::Up: return Direction::Down;
			case Direction::Down: return Direction::Up;
			case Direction::Left: return Direction::Right;
			default: return Direction::Left;
			}
		}

		// Lines go only across or down, so a line's length is how far it
		// goes either way.
		float apart(const Vector2f& a, const Vector2f& b) noexcept { return std::abs(b.x - a.x) + std::abs(b.y - a.y); }

		bool same(const Vector2f& a, const Vector2f& b) noexcept { return a.x == b.x && a.y == b.y; }

		// Whether q is on the line from a to b (across or down).
		bool onLine(const Vector2f& q, const Vector2f& a, const Vector2f& b) noexcept
		{
			if (a.x == b.x) { return q.x == a.x && q.y >= std::min(a.y, b.y) && q.y <= std::max(a.y, b.y); }
			return q.y == a.y && q.x >= std::min(a.x, b.x) && q.x <= std::max(a.x, b.x);
		}

		// Twice the area, above 0 going clockwise on the screen.
		float twiceArea(const Points& polygon) noexcept
		{
			float sum = 0.0f;
			for (std::size_t i = 0; i < polygon.size(); ++i)
			{
				const Vector2f& a = polygon[i];
				const Vector2f& b = polygon[(i + 1) % polygon.size()];
				sum += a.x * b.y - b.x * a.y;
			}
			return sum;
		}

		float areaOf(const Points& polygon) noexcept { return std::abs(twiceArea(polygon)) * 0.5f; }

		bool onEdge(const Points& polygon, const Vector2f& q) noexcept
		{
			for (std::size_t i = 0; i < polygon.size(); ++i)
			{
				if (onLine(q, polygon[i], polygon[(i + 1) % polygon.size()])) { return true; }
			}
			return false;
		}

		// Whether q is inside, not on the edge: an odd number of the
		// polygon's upright sides to its right.
		bool inside(const Points& polygon, const Vector2f& q) noexcept
		{
			if (onEdge(polygon, q)) { return false; }
			bool in = false;
			for (std::size_t i = 0; i < polygon.size(); ++i)
			{
				const Vector2f& a = polygon[i];
				const Vector2f& b = polygon[(i + 1) % polygon.size()];
				if (a.x != b.x || a.x <= q.x) { continue; }
				if (q.y >= std::min(a.y, b.y) && q.y < std::max(a.y, b.y)) { in = !in; }
			}
			return in;
		}

		// No point twice in a row and none in the middle of a straight line
		// (nor at the tip of a line that turns straight back), going
		// clockwise.
		Points tidied(Points polygon)
		{
			bool changed = true;
			while (changed && polygon.size() >= 3)
			{
				changed = false;
				for (std::size_t i = 0; i < polygon.size() && polygon.size() >= 3; ++i)
				{
					const Vector2f& a = polygon[(i + polygon.size() - 1) % polygon.size()];
					const Vector2f& b = polygon[i];
					const Vector2f& c = polygon[(i + 1) % polygon.size()];
					const bool repeated = same(a, b);
					const bool straight = (a.x == b.x && b.x == c.x) || (a.y == b.y && b.y == c.y);
					if (repeated || straight)
					{
						polygon.erase(polygon.begin() + static_cast<std::ptrdiff_t>(i));
						changed = true;
						break;
					}
				}
			}
			if (twiceArea(polygon) < 0.0f) { std::reverse(polygon.begin(), polygon.end()); }
			return polygon;
		}

		// A place on the edge: on the line from corner `side` to the next,
		// `along` from that corner (0 up to the line's length, not it).
		struct Place
		{
			std::size_t side{};
			float along{};
		};

		// The open part's edge, where a line being drawn closes.
		class Outline
		{
		public:
			explicit Outline(const Points& corners) : at(corners) {}

			std::size_t next(std::size_t side) const noexcept { return (side + 1) % at.size(); }
			float length(std::size_t side) const noexcept { return apart(at[side], at[next(side)]); }
			Vector2f way(std::size_t side) const noexcept { return (at[next(side)] - at[side]) * (1.0f / length(side)); }

			// The place on the edge nearest q.
			Place nearest(const Vector2f& q) const noexcept
			{
				Place best;
				float bestApart = -1.0f;
				for (std::size_t i = 0; i < at.size(); ++i)
				{
					const Vector2f w = way(i);
					const float along = std::clamp((q.x - at[i].x) * w.x + (q.y - at[i].y) * w.y, 0.0f, length(i));
					const Vector2f there = at[i] + w * along;
					const float off = apart(q, there);
					if (bestApart < 0.0f || off < bestApart)
					{
						bestApart = off;
						best = { i, along };
					}
				}
				if (best.along >= length(best.side)) { best = { next(best.side), 0.0f }; }
				return best;
			}

			// The corners passed going clockwise from a to b, in order.
			Points cornersBetween(const Place& a, const Place& b) const
			{
				std::size_t steps = (b.side + at.size() - a.side) % at.size();
				if (steps == 0 && b.along < a.along) { steps = at.size(); }
				Points corners;
				for (std::size_t k = 1; k <= steps; ++k) { corners.push_back(at[(a.side + k) % at.size()]); }
				return corners;
			}

		private:
			const Points& at;
		};

		// Every line of a field, buried ones too: the open part's edge and
		// each claimed part's, which riders keep to.
		class Lines
		{
		public:
			Lines(const Points& open, const std::vector<Points>& parts)
			{
				add(open);
				for (const Points& each : parts) { add(each); }
			}

			// Whether a point is on a line.
			bool covers(const Vector2f& q) const noexcept
			{
				return std::any_of(all.begin(), all.end(), [&](const Line& line) { return onLine(q, line.a, line.b); });
			}

			// Whether a line goes from p that way.
			bool goes(const Vector2f& p, Direction way) const noexcept { return covers(p + unit(way) * 0.01f); }

			// How far that way to the next place lines meet or end (or turn).
			float toNext(const Vector2f& p, Direction way) const noexcept
			{
				const Vector2f w = unit(way);
				const bool across = w.x != 0.0f;
				const float from = across ? p.x : p.y;
				const float sign = across ? w.x : w.y;
				const float line = across ? p.y : p.x;
				float best = -1.0f;
				const auto consider = [&](float at)
				{
					const float ahead = (at - from) * sign;
					if (ahead > 0.0001f && (best < 0.0f || ahead < best)) { best = ahead; }
				};
				for (const Line& each : all)
				{
					const bool flat = each.a.y == each.b.y;
					if (flat == across)
					{
						if ((across ? each.a.y : each.a.x) != line) { continue; }
						consider(across ? each.a.x : each.a.y);
						consider(across ? each.b.x : each.b.y);
					}
					else
					{
						const float low = across ? std::min(each.a.y, each.b.y) : std::min(each.a.x, each.b.x);
						const float high = across ? std::max(each.a.y, each.b.y) : std::max(each.a.x, each.b.x);
						if (line >= low && line <= high) { consider(across ? each.a.x : each.a.y); }
					}
				}
				return best;
			}

			// The point on a line nearest q.
			Vector2f nearest(const Vector2f& q) const noexcept
			{
				Vector2f best = q;
				float bestApart = -1.0f;
				for (const Line& each : all)
				{
					const Vector2f there{ std::clamp(q.x, std::min(each.a.x, each.b.x), std::max(each.a.x, each.b.x)),
						std::clamp(q.y, std::min(each.a.y, each.b.y), std::max(each.a.y, each.b.y)) };
					const float off = apart(q, there);
					if (bestApart < 0.0f || off < bestApart)
					{
						bestApart = off;
						best = there;
					}
				}
				return best;
			}

			// The fewest pixels along the lines from each pixel of a field
			// `width` by `height` to the one nearest `to`; -1 where none.
			std::vector<int> stepsTo(const Vector2f& to, int width, int height) const
			{
				const auto at = [width](int x, int y) { return static_cast<std::size_t>(y) * static_cast<std::size_t>(width) + static_cast<std::size_t>(x); };
				std::vector<int> steps(static_cast<std::size_t>(width) * static_cast<std::size_t>(height), -1);
				const Vector2f start = nearest(to);
				const int sx = static_cast<int>(std::lround(start.x));
				const int sy = static_cast<int>(std::lround(start.y));
				if (sx < 0 || sy < 0 || sx >= width || sy >= height) { return steps; }
				std::vector<std::pair<int, int>> reached{ { sx, sy } };
				steps[at(sx, sy)] = 0;
				for (std::size_t next = 0; next < reached.size(); ++next)
				{
					const auto [x, y] = reached[next];
					for (const Direction way : { Direction::Up, Direction::Left, Direction::Down, Direction::Right })
					{
						const Vector2f here{ static_cast<float>(x), static_cast<float>(y) };
						if (!goes(here, way)) { continue; }
						const Vector2f there = here + unit(way);
						const int nx = static_cast<int>(there.x);
						const int ny = static_cast<int>(there.y);
						if (nx < 0 || ny < 0 || nx >= width || ny >= height || steps[at(nx, ny)] >= 0) { continue; }
						steps[at(nx, ny)] = steps[at(x, y)] + 1;
						reached.emplace_back(nx, ny);
					}
				}
				return steps;
			}

		private:
			struct Line
			{
				Vector2f a;
				Vector2f b;
			};
			std::vector<Line> all;

			void add(const Points& polygon)
			{
				for (std::size_t i = 0; i < polygon.size(); ++i) { all.push_back({ polygon[i], polygon[(i + 1) % polygon.size()] }); }
			}
		};

		void clear(Bitmap& bitmap, int width, int height, const Color& color)
		{
			bitmap.width = width;
			bitmap.height = height;
			bitmap.rgba.resize(static_cast<std::size_t>(width) * static_cast<std::size_t>(height) * 4);
			for (std::size_t i = 0; i < bitmap.rgba.size(); i += 4)
			{
				bitmap.rgba[i] = color.r;
				bitmap.rgba[i + 1] = color.g;
				bitmap.rgba[i + 2] = color.b;
				bitmap.rgba[i + 3] = color.a;
			}
		}

		void put(Bitmap& bitmap, int x, int y, const Color& color)
		{
			if (x < 0 || y < 0 || x >= bitmap.width || y >= bitmap.height) { return; }
			const std::size_t i = (static_cast<std::size_t>(y) * static_cast<std::size_t>(bitmap.width) + static_cast<std::size_t>(x)) * 4;
			bitmap.rgba[i] = color.r;
			bitmap.rgba[i + 1] = color.g;
			bitmap.rgba[i + 2] = color.b;
			bitmap.rgba[i + 3] = color.a;
		}

		void drawLine(Bitmap& bitmap, const Vector2f& a, const Vector2f& b, const Color& color)
		{
			const int steps = static_cast<int>(apart(a, b));
			const Vector2f way = steps > 0 ? (b - a) * (1.0f / static_cast<float>(steps)) : Vector2f{};
			for (int k = 0; k <= steps; ++k)
			{
				const Vector2f at = a + way * static_cast<float>(k);
				put(bitmap, static_cast<int>(std::lround(at.x)), static_cast<int>(std::lround(at.y)), color);
			}
		}

		void drawOutline(Bitmap& bitmap, const Points& polygon, const Color& color)
		{
			for (std::size_t i = 0; i < polygon.size(); ++i) { drawLine(bitmap, polygon[i], polygon[(i + 1) % polygon.size()], color); }
		}

		// Every pixel whose middle is inside the polygon (its upright sides
		// crossed row by row; corners are whole pixels).
		void fill(Bitmap& bitmap, const Points& polygon, const Color& color)
		{
			std::vector<float> crossings;
			for (int y = 0; y < bitmap.height; ++y)
			{
				const float middle = static_cast<float>(y) + 0.5f;
				crossings.clear();
				for (std::size_t i = 0; i < polygon.size(); ++i)
				{
					const Vector2f& a = polygon[i];
					const Vector2f& b = polygon[(i + 1) % polygon.size()];
					if (a.x == b.x && middle > std::min(a.y, b.y) && middle < std::max(a.y, b.y)) { crossings.push_back(a.x); }
				}
				std::sort(crossings.begin(), crossings.end());
				for (std::size_t k = 0; k + 1 < crossings.size(); k += 2)
				{
					for (int x = static_cast<int>(crossings[k]); x < static_cast<int>(crossings[k + 1]); ++x) { put(bitmap, x, y, color); }
				}
			}
		}

		// One field's frame.
		class Rides
		{
		public:
			Rides(std::vector<Object>& everything, FrameRules& frameRules, std::size_t fieldIndex, float stepTime)
				: objects(everything), rules(frameRules), index(fieldIndex), t(stepTime)
			{
			}

			void play()
			{
				Object& field = objects[index];
				Object::Field* found = rules.parts().fields.find(field.id);
				if (!found) { return; }
				Object::Field& part = *found;
				if (!part.laidOut) { layOut(field, part); }

				bool drawing = false;
				for (std::size_t i = 0; i < objects.size(); ++i)
				{
					Object& rider = objects[i];
					Object::Rider* riding = rules.parts().riders.find(rider.id);
					if (!riding || !field.named(riding->field) || !rules.inPlay(rider)) { continue; }
					if (part.open.size() < 4) { continue; }
					ride(field, part, rider, *riding, i);
					drawing = drawing || !riding->drawing.empty();
				}

				show(field, part, drawing);
			}

			// The lines closed this step: who drew each, and where it closed.
			std::vector<std::pair<std::size_t, Vector2f>> closed;

		private:
			std::vector<Object>& objects;
			FrameRules& rules;
			std::size_t index;
			float t;

			Vector2f corner() const { return objects[index].position + Vector2f{ 0.5f, 0.5f }; }
			Vector2f local(const Vector2f& screen) const { return screen - corner(); }
			Vector2f screen(const Vector2f& point) const { return point + corner(); }

			void layOut(Object& field, Object::Field& part)
			{
				const Vector2f size = field.drawn.picture->size;
				const float right = std::max(1.0f, std::floor(size.x) - 1.0f);
				const float bottom = std::max(1.0f, std::floor(size.y) - 1.0f);
				part.open = { { 0.0f, 0.0f }, { right, 0.0f }, { right, bottom }, { 0.0f, bottom } };
				part.parts.clear();
				part.startArea = areaOf(part.open);
				part.claimed = 0.0f;
				part.laidOut = true;
				rules.liveChanged(field, Name::of("claimed"));
				part.redraw = true;
				for (Object& rider : objects)
				{
					Object::Rider* riding = rules.parts().riders.find(rider.id);
					if (riding && field.named(riding->field)) { stopDrawing(*riding); }
				}
			}

			// Its picture, drawn again when what is claimed has changed or
			// a line is being drawn.
			void show(Object& field, Object::Field& part, bool drawing)
			{
				const Vector2f size = field.drawn.picture->size;
				const int width = static_cast<int>(size.x);
				const int height = static_cast<int>(size.y);
				if (part.redraw)
				{
					clear(part.base, width, height, part.claimedColor);
					fill(part.base, part.open, part.openColor);
					for (const Points& each : part.parts) { drawOutline(part.base, each, part.linesColor); }
					drawOutline(part.base, part.open, part.linesColor);
				}
				const bool shown = field.drawn.picture->kind == ShapeKind::Line && part.picture && field.drawn.bitmap == part.picture;
				if (shown && !part.redraw && !drawing && !part.showsDrawing) { return; }

				rules.resources().redraw(part.picture, [&](Bitmap& picture)
				{
					picture = part.base;
					drawLines(picture, field, part);
				});
				part.redraw = false;
				part.showsDrawing = drawing;

				Picture& kind = field.drawn.picture.edit();
				kind.kind = ShapeKind::Line;
				kind.size = { static_cast<float>(width), static_cast<float>(height) };
				field.drawn.bitmap = part.picture;
				field.drawn.visualDirty = true;
			}

			// The lines its riders are drawing, and how far each has burnt.
			void drawLines(Bitmap& picture, const Object& field, const Object::Field& part)
			{
				for (const Object& rider : objects)
				{
					const Object::Rider* riding = rules.parts().riders.find(rider.id);
					if (!riding || riding->drawing.empty() || !field.named(riding->field)) { continue; }
					float burning = riding->burnt;
					for (std::size_t k = 0; k < riding->drawing.size(); ++k)
					{
						const Vector2f& a = riding->drawing[k];
						const Vector2f& b = k + 1 < riding->drawing.size() ? riding->drawing[k + 1] : riding->at;
						drawLine(picture, a, b, part.drawingColor);
						const float length = apart(a, b);
						if (burning > 0.0f && length > 0.0f)
						{
							const Vector2f head = a + (b - a) * (std::min(burning, length) / length);
							drawLine(picture, a, head, part.fuseColor);
							// Its burning end: a spark a few pixels across.
							if (burning <= length)
							{
								drawLine(picture, head - Vector2f{ 2.0f, 0.0f }, head + Vector2f{ 2.0f, 0.0f }, part.fuseColor);
								drawLine(picture, head - Vector2f{ 0.0f, 2.0f }, head + Vector2f{ 0.0f, 2.0f }, part.fuseColor);
							}
						}
						burning -= length;
					}
				}
			}

			void ride(Object& field, Object::Field& part, Object& rider, Object::Rider& riding, std::size_t riderIndex)
			{
				const Vector2f middle = local(middleOf(rider));

				// Out drawing, unless something else has moved it.
				if (!riding.drawing.empty())
				{
					if (apart(middle, riding.at) <= 1.5f)
					{
						draw(field, part, rider, riding, riderIndex);
						return;
					}
					stopDrawing(riding);
				}

				const Lines lines(part.open, part.parts);
				const Vector2f here = lines.nearest(middle);
				if (riding.walk.mode != Walk::Mode::None)
				{
					steer(field, lines, rider, riding, here);
					return;
				}

				const Drive* drive = rules.parts().drives.find(rider.id);
				float speed = 0.0f;
				std::vector<Direction> held;
				for (const Direction way : { Direction::Up, Direction::Left, Direction::Down, Direction::Right })
				{
					const float step = drive ? drive->moveStep[static_cast<std::size_t>(way)] : 0.0f;
					if (step != 0.0f)
					{
						held.push_back(way);
						speed = std::max(speed, std::abs(step));
					}
				}

				// Along a line the way held, straight on where lines meet,
				// stopping where it can go that way no more.
				if (riding.cornered && std::find(held.begin(), held.end(), *riding.cornered) == held.end()) { riding.cornered.reset(); }
				for (const Direction way : held)
				{
					if (!lines.goes(here, way)) { continue; }
					Vector2f at = here;
					float left = speed * t;
					float went = 0.0f;
					riding.cornered.reset();
					for (int stops = 0; stops < kMostStops && left > 0.0f; ++stops)
					{
						if (!lines.goes(at, way))
						{
							riding.cornered = way;
							break;
						}
						const float next = lines.toNext(at, way);
						const float step = next < 0.0f || next - left > kArrived ? left : next;
						at = at + unit(way) * step;
						if (step == next) { at = snapped(at); }
						went += step;
						left -= step;
					}
					if (!lines.goes(at, way)) { riding.cornered = way; }
					placeAt(rider, at, way, went);
					return;
				}

				// Into the open part: out drawing.
				for (const Direction way : held)
				{
					if (riding.cornered == way) { continue; }
					const Vector2f from = snapped(here);
					const Vector2f ahead = from + unit(way) * 0.5f;
					if (!riding.draws || !lines.covers(from) || lines.covers(ahead) || !inside(part.open, ahead)) { continue; }
					riding.drawing = { from };
					riding.at = from;
					riding.going = way;
					riding.carried = 0.0f;
					draw(field, part, rider, riding, riderIndex);
					return;
				}
				placeAt(rider, here, rider.facing, 0.0f);
			}

			static constexpr int kMostStops = 64;

			// Pixels short of where lines meet or end that count as there:
			// many small steps add up to a little under the way.
			static constexpr float kArrived = 0.02f;

			static Vector2f snapped(const Vector2f& p) noexcept { return { std::round(p.x), std::round(p.y) }; }

			// A <go>, <hunt> or <wander> along the lines, choosing where they
			// meet as a maze walker does at a tile.
			void steer(const Object& field, const Lines& lines, Object& rider, Object::Rider& riding, const Vector2f& here)
			{
				Walk& walk = riding.walk;
				const bool told = riding.heard != walk.orders;
				riding.heard = walk.orders;
				std::vector<int> steps;
				if (!riding.moving || !lines.goes(here, riding.going))
				{
					const std::optional<Direction> way = choose(field, lines, rider, riding, here, false, steps);
					if (!way)
					{
						placeAt(rider, here, rider.facing, 0.0f);
						return;
					}
					riding.going = *way;
					riding.moving = true;
				}
				else if (told && walk.mode == Walk::Mode::Go && walk.wish == opposite(riding.going) && lines.goes(here, walk.wish))
				{
					riding.going = walk.wish;
				}

				Vector2f at = here;
				float left = walk.speed * t;
				float last = 0.0f;
				for (int stops = 0; stops < kMostStops && left > 0.0f; ++stops)
				{
					const float next = lines.toNext(at, riding.going);
					if (next < 0.0f || next - left > kArrived)
					{
						at = at + unit(riding.going) * left;
						last += left;
						break;
					}
					at = snapped(at + unit(riding.going) * next);
					left -= next;
					last = 0.0f;
					const std::optional<Direction> way = choose(field, lines, rider, riding, at, true, steps);
					if (!way)
					{
						riding.moving = false;
						break;
					}
					if (*way != riding.going) { last = 0.0f; }
					riding.going = *way;
				}
				placeAt(rider, at, riding.going, last);
			}

			// Its way from where lines meet, by its <go>, <hunt> or <wander>;
			// none where it stops. Never straight back, unless at a dead end.
			std::optional<Direction> choose(const Object& field, const Lines& lines, const Object& rider, const Object::Rider& riding, const Vector2f& at, bool moving, std::vector<int>& steps)
			{
				const Walk& walk = riding.walk;
				std::vector<Direction> ways;
				for (const Direction way : { Direction::Up, Direction::Left, Direction::Down, Direction::Right })
				{
					if (lines.goes(at, way) && !(moving && way == opposite(riding.going))) { ways.push_back(way); }
				}
				if (ways.empty())
				{
					if (moving && lines.goes(at, opposite(riding.going))) { return opposite(riding.going); }
					return std::nullopt;
				}
				if (walk.mode == Walk::Mode::Go)
				{
					if (std::find(ways.begin(), ways.end(), walk.wish) != ways.end()) { return walk.wish; }
					if (moving && std::find(ways.begin(), ways.end(), riding.going) != ways.end()) { return riding.going; }
					if (!moving) { return ways.front(); }
					return std::nullopt;
				}
				if (walk.mode == Walk::Mode::Wander)
				{
					const auto pick = static_cast<std::size_t>(std::floor(randomBetween(0.0f, static_cast<float>(ways.size()))));
					return ways[std::min(pick, ways.size() - 1)];
				}

				// <hunt>: the way that is fewest pixels along the lines from
				// its target.
				const Object* quarry = walk.hunt.target == words::remembered ? rememberedBy(rules.parts(), rider)
					: nearestInPlay(objects, rider, walk.hunt.target, [this](const Object& other) { return rules.inPlay(other); });
				if (!quarry) { return moving && std::find(ways.begin(), ways.end(), riding.going) != ways.end() ? riding.going : ways.front(); }
				const Vector2f size = field.drawn.picture->size;
				const int width = static_cast<int>(size.x);
				const int height = static_cast<int>(size.y);
				if (steps.empty()) { steps = lines.stepsTo(local(middleOf(*quarry)), width, height); }
				std::optional<Direction> best;
				int fewest = 0;
				for (const Direction way : ways)
				{
					const Vector2f next = snapped(at) + unit(way);
					const int x = static_cast<int>(next.x);
					const int y = static_cast<int>(next.y);
					if (x < 0 || y < 0 || x >= width || y >= height) { continue; }
					const int count = steps[static_cast<std::size_t>(y) * static_cast<std::size_t>(width) + static_cast<std::size_t>(x)];
					if (count >= 0 && (!best || count < fewest))
					{
						best = way;
						fewest = count;
					}
				}
				return best ? best : std::optional<Direction>(ways.front());
			}

			// Out drawing: a pixel at a time the way held, never straight back
			// and never onto its own line; meeting the edge closes it.
			void draw(Object& field, Object::Field& part, Object& rider, Object::Rider& riding, std::size_t riderIndex)
			{
				const Drive* drive = rules.parts().drives.find(rider.id);
				const auto heldWay = [&](Direction way) { return drive ? drive->moveStep[static_cast<std::size_t>(way)] : 0.0f; };
				std::optional<Direction> way;
				if (heldWay(riding.going) != 0.0f) { way = riding.going; }
				else
				{
					for (const Direction each : { Direction::Up, Direction::Left, Direction::Down, Direction::Right })
					{
						if (each != opposite(riding.going) && heldWay(each) != 0.0f)
						{
							way = each;
							break;
						}
					}
				}
				if (!way)
				{
					riding.carried = 0.0f;
					burn(rider, riding, true);
					placeAt(rider, riding.at, riding.going, 0.0f);
					return;
				}
				if (*way != riding.going)
				{
					if (!same(riding.drawing.back(), riding.at)) { riding.drawing.push_back(riding.at); }
					riding.going = *way;
				}

				riding.carried += std::abs(heldWay(*way)) * t;
				const int steps = static_cast<int>(std::floor(riding.carried));
				riding.carried -= static_cast<float>(steps);
				float went = 0.0f;
				bool blocked = false;
				for (int k = 0; k < steps; ++k)
				{
					const Vector2f next = riding.at + unit(riding.going);
					if (crossesOwn(riding, next))
					{
						riding.carried = 0.0f;
						blocked = went == 0.0f;
						break;
					}
					if (onEdge(part.open, next))
					{
						close(field, part, riding, next);
						closed.emplace_back(riderIndex, next);
						rules.liveChanged(field, Name::of("claimed"));
						placeAt(rider, next, riding.going, went + 1.0f);
						return;
					}
					riding.at = next;
					went += 1.0f;
				}
				burn(rider, riding, blocked);
				placeAt(rider, riding.at, riding.going, went);
			}

			static bool crossesOwn(const Object::Rider& riding, const Vector2f& next)
			{
				for (std::size_t k = 0; k < riding.drawing.size(); ++k)
				{
					const Vector2f& to = k + 1 < riding.drawing.size() ? riding.drawing[k + 1] : riding.at;
					if (onLine(next, riding.drawing[k], to)) { return true; }
				}
				return false;
			}

			// The line drawn from where it left the edge to `end` cuts the
			// open part in two: the side with more of what meets the field
			// in it stays open (the larger on a tie); the other is claimed.
			void close(Object& field, Object::Field& part, Object::Rider& riding, const Vector2f& end)
			{
				const Outline edge(part.open);
				const Vector2f start = riding.drawing.front();
				const Place from = edge.nearest(start);
				const Place to = edge.nearest(end);
				const Points turns(riding.drawing.begin() + 1, riding.drawing.end());

				Points one{ start };
				for (const Vector2f& each : edge.cornersBetween(from, to)) { one.push_back(each); }
				one.push_back(end);
				one.insert(one.end(), turns.rbegin(), turns.rend());

				Points two{ end };
				for (const Vector2f& each : edge.cornersBetween(to, from)) { two.push_back(each); }
				two.push_back(start);
				two.insert(two.end(), turns.begin(), turns.end());

				one = tidied(std::move(one));
				two = tidied(std::move(two));
				const int inOne = holding(field, one);
				const int inTwo = holding(field, two);
				const bool keepOne = inOne != inTwo ? inOne > inTwo : areaOf(one) >= areaOf(two);
				part.open = keepOne ? std::move(one) : std::move(two);
				part.parts.push_back(keepOne ? std::move(two) : std::move(one));
				const float share = part.startArea > 0.0f ? (part.startArea - areaOf(part.open)) / part.startArea : 0.0f;
				part.claimed = std::floor(share * 100.0f + 0.0001f);
				part.redraw = true;
				stopDrawing(riding);
			}

			static void stopDrawing(Object::Rider& riding)
			{
				riding.drawing.clear();
				riding.carried = 0.0f;
				riding.burnt = 0.0f;
				riding.fused = false;
			}

			// Standing still out drawing, the fuse burns along the line from
			// its start; moving puts it out.
			void burn(Object& rider, Object::Rider& riding, bool stood)
			{
				if (!(riding.fuseSpeed > 0.0f) || riding.fused) { return; }
				if (!stood)
				{
					riding.burnt = 0.0f;
					return;
				}
				riding.burnt += riding.fuseSpeed * t;
				if (riding.burnt >= drawnLength(riding))
				{
					riding.burnt = drawnLength(riding);
					riding.fused = true;
					rules.liveChanged(rider, Name::of("fused"));
				}
			}

			static float drawnLength(const Object::Rider& riding)
			{
				float length = 0.0f;
				for (std::size_t k = 0; k < riding.drawing.size(); ++k)
				{
					length += apart(riding.drawing[k], k + 1 < riding.drawing.size() ? riding.drawing[k + 1] : riding.at);
				}
				return length;
			}

			// How many in play that meet this field have their middles in the polygon.
			int holding(const Object& field, const Points& polygon)
			{
				int count = 0;
				for (const Object& other : objects)
				{
					if (&other == &field || rules.parts().riders.has(other.id) || !rules.inPlay(other) || !rules.canCollide(other, field)) { continue; }
					if (inside(polygon, local(middleOf(other)))) { ++count; }
				}
				return count;
			}

			// On a line at the end of its step: the move playOneFrame makes
			// next goes along the step's last straight piece to there.
			void placeAt(Object& rider, const Vector2f& point, Direction way, float last)
			{
				const Vector2f along = unit(way);
				rider.position = screen(point) - sizeOf(rider) * 0.5f - along * last;
				rider.velocity = last > 0.0f ? along * (last / t) : Vector2f{};
				if (last > 0.0f)
				{
					rider.facing = way;
					if (rider.turning.hasHeading)
					{
						rider.heading = headingOf(along);
						rider.showHeading();
					}
				}
			}
		};

		Contact contactAt(const Vector2f& point, const Vector2f& normal)
		{
			Contact contact;
			contact.edgeOfSecond = normal.x > 0.0f ? Edge::Right : normal.x < 0.0f ? Edge::Left : normal.y > 0.0f ? Edge::Bottom : Edge::Top;
			contact.time = 1.0f;
			contact.point = point;
			contact.normal = normal;
			return contact;
		}
	}

	void rideFields(std::vector<Object>& objects, FrameRules& rules, float seconds)
	{
		if (rules.parts().fields.size() == 0 || !(seconds > 0.0f)) { return; }
		std::vector<std::pair<std::size_t, std::size_t>> fields;
		std::vector<std::pair<std::size_t, Vector2f>> closed;
		for (std::size_t i = 0; i < objects.size(); ++i)
		{
			if (!rules.parts().fields.has(objects[i].id) || !rules.inPlay(objects[i])) { continue; }
			Rides rides(objects, rules, i, seconds);
			rides.play();
			for (const auto& [rider, point] : rides.closed)
			{
				fields.emplace_back(rider, i);
				closed.emplace_back(rider, point + objects[i].position + Vector2f{ 0.5f, 0.5f });
			}
		}

		// Each line closed is the rider meeting its field.
		for (std::size_t k = 0; k < fields.size(); ++k)
		{
			const auto [rider, field] = fields[k];
			if (rider >= objects.size() || field >= objects.size()) { continue; }
			rules.touched(objects[rider], objects[field], contactAt(closed[k].second, { 0.0f, -1.0f }));
		}
	}

	void meetFieldLines(std::vector<Object>& objects, FrameRules& rules)
	{
		if (rules.parts().fields.size() == 0) { return; }

		// Who touched what: indices, met once everything is found.
		struct Met
		{
			std::size_t who;
			std::size_t what;
			Contact contact;
		};
		std::vector<Met> met;

		for (std::size_t f = 0; f < objects.size(); ++f)
		{
			Object& field = objects[f];
			const Object::Field* part = rules.parts().fields.find(field.id);
			if (!part || !part->laidOut || part->open.size() < 4 || !rules.inPlay(field)) { continue; }
			const Vector2f corner = field.position + Vector2f{ 0.5f, 0.5f };
			const Vector2f size = field.drawn.picture->size;

			for (std::size_t i = 0; i < objects.size(); ++i)
			{
				Object& other = objects[i];
				if (i == f || rules.parts().riders.has(other.id) || !rules.inPlay(other) || !rules.canCollide(other, field)) { continue; }
				const Vector2f middle = middleOf(other) - corner;
				if (middle.x < -0.5f || middle.y < -0.5f || middle.x > size.x || middle.y > size.y) { continue; }

				// Each line of the edge it overlaps puts it back off it; the
				// first across and the first down are touches.
				bool across = false;
				bool down = false;
				for (std::size_t k = 0; k < part->open.size(); ++k)
				{
					const Vector2f& a = part->open[k];
					const Vector2f& b = part->open[(k + 1) % part->open.size()];
					const Vector2f low{ other.position.x - corner.x, other.position.y - corner.y };
					const Vector2f high = low + sizeOf(other);
					const bool upright = a.x == b.x;
					const float lineLow = upright ? std::min(a.y, b.y) - 0.5f : std::min(a.x, b.x) - 0.5f;
					const float lineHigh = upright ? std::max(a.y, b.y) + 0.5f : std::max(a.x, b.x) + 0.5f;
					const float at = upright ? a.x : a.y;
					const float boxLow = upright ? low.x : low.y;
					const float boxHigh = upright ? high.x : high.y;
					const float sideLow = upright ? low.y : low.x;
					const float sideHigh = upright ? high.y : high.x;
					if (!(boxLow < at + 0.5f && boxHigh > at - 0.5f && sideLow < lineHigh && sideHigh > lineLow)) { continue; }

					const float mid = upright ? middle.x : middle.y;
					const float sign = mid > at ? 1.0f : mid < at ? -1.0f : ((upright ? other.velocity.x : other.velocity.y) > 0.0f ? -1.0f : 1.0f);
					const float push = sign > 0.0f ? (at + 0.5f) - boxLow : (at - 0.5f) - boxHigh;
					const Vector2f normal = upright ? Vector2f{ sign, 0.0f } : Vector2f{ 0.0f, sign };
					other.position = other.position + normal * std::abs(push);
					bool& once = upright ? across : down;
					if (!once)
					{
						once = true;
						const Vector2f point = upright ? Vector2f{ at, std::clamp(mid, std::min(a.y, b.y), std::max(a.y, b.y)) } : Vector2f{ std::clamp(mid, std::min(a.x, b.x), std::max(a.x, b.x)), at };
						met.push_back({ i, f, contactAt(point + corner, normal) });
					}
				}

				// Touching a line being drawn is meeting who draws it.
				for (std::size_t r = 0; r < objects.size(); ++r)
				{
					const Object::Rider* riding = rules.parts().riders.find(objects[r].id);
					if (!riding || riding->drawing.empty() || !field.named(riding->field)) { continue; }
					const Vector2f low = other.position - corner;
					const Vector2f high = low + sizeOf(other);
					for (std::size_t k = 0; k < riding->drawing.size(); ++k)
					{
						const Vector2f& a = riding->drawing[k];
						const Vector2f& b = k + 1 < riding->drawing.size() ? riding->drawing[k + 1] : riding->at;
						const bool overlaps = low.x < std::max(a.x, b.x) + 0.5f && high.x > std::min(a.x, b.x) - 0.5f
							&& low.y < std::max(a.y, b.y) + 0.5f && high.y > std::min(a.y, b.y) - 0.5f;
						if (!overlaps) { continue; }
						met.push_back({ i, r, contactAt(riding->at + corner, { 0.0f, -1.0f }) });
						break;
					}
				}
			}
		}

		for (const Met& each : met)
		{
			if (each.who >= objects.size() || each.what >= objects.size()) { continue; }
			rules.touched(objects[each.who], objects[each.what], each.contact);
		}
	}
}
