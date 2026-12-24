// maze.cpp
// XML Game Engine
// author: beefviper
// date: Oct 15, 2026

#include "play/maze.h"

#include "play/geometry.h"
#include "game/random.h"
#include "play/verbs.h"

#include <algorithm>
#include <cmath>
#include <map>
#include <optional>
#include <string>

namespace xge
{
	namespace
	{
		// The four ways in the order a tie between them goes to the first, as
		// the classic maze chases break one: up, left, down, right.
		constexpr Direction ways[]{ Direction::Up, Direction::Left, Direction::Down, Direction::Right };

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

		Vector2f unit(Direction way) noexcept { return stepToward(way, 1.0f); }

		float distanceSquared(const Vector2f& a, const Vector2f& b) noexcept
		{
			const Vector2f apart = a - b;
			return dotOf(apart, apart);
		}

		// A map's tiles, and the objects on each (by index), as this frame
		// finds them.
		using Grid = MazeGrid;

		// One walker's frame.
		class Walker
		{
		public:
			Walker(Object& who, Maze& part, std::vector<Object>& everything, const Grid& map, FrameRules& frameRules, float stepTime)
				: walker(who), maze(part), objects(everything), grid(map), rules(frameRules), t(stepTime)
			{
			}

			void walk()
			{
				Walk& walk = maze.walk;
				const Vector2f size = sizeOf(walker);
				const Vector2f middle = walker.position + size * 0.5f;
				int column = static_cast<int>(std::floor((middle.x - grid.origin.x) / grid.tile.x));
				int row = static_cast<int>(std::floor((middle.y - grid.origin.y) / grid.tile.y));
				const bool onMap = grid.onMap(column, row);
				speed = onMap ? walk.speed * shareAt(column, row) : walk.speed;
				// Upright, it falls at its own speed, to the bottom of the tile
				// it lands on, and one told nothing moves only by falling.
				const bool falling = onMap && (!supported(column, row)
					|| (walker.velocity.y > 0.0f && !ladderAt(column, row) && !ladderAt(column, row + 1)));
				if (upright() && (walk.mode == Walk::Mode::None || falling)) { speed = maze.falling; }

				// Standing still: on a tile, it starts from the middle of it,
				// any way open (a <go>: only the way wished). One off the
				// middle only along that way (the mouse of Crumbs, between two tiles)
				// starts from where it is, and chooses at the next middle.
				if (walker.velocity.x == 0.0f && walker.velocity.y == 0.0f)
				{
					if (!onMap) { return; }
					// Upright and told nothing: it stays where it stopped
					// until nothing holds it up.
					if (walk.mode == Walk::Mode::None && supported(column, row)) { return; }
					const Vector2f tileMiddle = grid.middle(column, row);
					const auto way = choose(column, row, walk.going, false);
					const bool across = way && (*way == Direction::Left || *way == Direction::Right);
					const bool offAlong = way && (across ? middle.y == tileMiddle.y && middle.x != tileMiddle.x
						: middle.x == tileMiddle.x && middle.y != tileMiddle.y);
					if (offAlong)
					{
						walk.chose = false;
						head(*way);
						return;
					}
					walker.position = tileMiddle - size * 0.5f;
					if (way) { setOff(*way, column, row); }
					return;
				}

				const Direction going = directionOf(walker.velocity);
				if (going != walk.going)
				{
					// Turned by something else (a <reverse />): it chooses
					// again at the next tile.
					walk.chose = false;
					walk.going = going;
				}

				// In the middle of its lane.
				const Vector2f lane = grid.middle(column, row);
				if (going == Direction::Left || going == Direction::Right)
				{
					if (row >= 0 && row < grid.rows) { walker.position.y = lane.y - size.y * 0.5f; }
				}
				else if (column >= 0 && column < grid.columns)
				{
					walker.position.x = lane.x - size.x * 0.5f;
				}

				// Pushed back the way it came: at once, wherever it is (upright,
				// not while falling: only across, or on a ladder).
				const bool mayTurnBack = !upright() || going == Direction::Left || going == Direction::Right || (onMap && ladderAt(column, row));
				if (walk.mode == Walk::Mode::Go && walk.wish == opposite(going) && mayTurnBack)
				{
					head(walk.wish);
					walk.chose = false;
					return;
				}

				if (!onMap)
				{
					head(going);
					return;
				}

				// It chooses in the step that would take it to (or past) the
				// middle of the tile, or of the next when it is past this one's.
				constexpr float slack = 0.01f;
				const float reach = speed * t;
				float ahead = (lane.x - middle.x) * unit(going).x + (lane.y - middle.y) * unit(going).y;
				const bool choseHere = walk.chose && walk.chosenColumn == column && walk.chosenRow == row;
				if (choseHere || ahead < -slack)
				{
					column += static_cast<int>(unit(going).x);
					row += static_cast<int>(unit(going).y);
					ahead += std::abs(unit(going).x) * grid.tile.x + std::abs(unit(going).y) * grid.tile.y;
				}
				if (!grid.onMap(column, row) || ahead >= reach - slack)
				{
					head(going);
					return;
				}

				walk.chose = true;
				walk.chosenColumn = column;
				walk.chosenRow = row;

				const auto way = choose(column, row, going, true);
				if (!way)
				{
					// A wall ahead and no way it may take: it stops in the middle.
					walker.position = grid.middle(column, row) - size * 0.5f;
					walker.velocity = {};
					return;
				}

				// A long step passes the middles of the tiles beyond as well,
				// choosing at each.
				Vector2f at = grid.middle(column, row);
				Direction now = *way;
				float left = reach - ahead;
				int atColumn = column;
				int atRow = row;
				for (int passed = 0; passed < kMostTilesAStep; ++passed)
				{
					const Vector2f along = unit(now);
					const float tileLength = std::abs(along.x) * grid.tile.x + std::abs(along.y) * grid.tile.y;
					if (!(tileLength < left - slack)) { break; }
					const int nextColumn = atColumn + static_cast<int>(along.x);
					const int nextRow = atRow + static_cast<int>(along.y);
					if (!grid.onMap(nextColumn, nextRow)) { break; }
					atColumn = nextColumn;
					atRow = nextRow;
					at = grid.middle(atColumn, atRow);
					left -= tileLength;
					walk.chosenColumn = atColumn;
					walk.chosenRow = atRow;
					const auto next = choose(atColumn, atRow, now, true);
					if (!next)
					{
						walker.position = at - size * 0.5f;
						walker.velocity = {};
						return;
					}
					now = *next;
				}

				// Round the corner exactly at the middle: as far back along
				// the new way as the step went before it, so this step's
				// move goes the whole reach and ends `left` past the middle.
				walker.position = at - size * 0.5f - unit(now) * (reach - left);
				head(now);
			}

		private:
			Object& walker;
			Maze& maze;
			std::vector<Object>& objects;
			const Grid& grid;
			FrameRules& rules;
			// The step's length in seconds.
			float t;
			// The most tile middles one step passes.
			static constexpr int kMostTilesAStep = 64;

			// The nearest in play of that name or group, other than the walker.
			const Object* nearest(Name name) const
			{
				return nearestInPlay(objects, walker, name, [this](const Object& other) { return rules.inPlay(other); });
			}

			// Its speed this frame: what it was told, times the share of a
			// <slow> for the tile it is on.
			float speed{};

			// The share of its speed on this tile: the first of its <slow>s
			// whose class something in play on the tile has, or the whole.
			float shareAt(int column, int row) const
			{
				if (maze.slows.empty()) { return 1.0f; }
				const auto& here = grid.at[static_cast<std::size_t>(row) * static_cast<std::size_t>(grid.columns) + static_cast<std::size_t>(column)];
				for (const MazeSlow& slow : maze.slows)
				{
					for (const std::size_t index : here)
					{
						if (objects[index].objClass == slow.objClass && rules.inPlay(objects[index])) { return slow.share; }
					}
				}
				return 1.0f;
			}

			// Whether a tile holds a wall to this walker: something in play
			// of a wall's class, unless its touches are off (open, like a
			// dug hole, though not to a walker's planning). One with no
			// <collisions> at all is a wall all the same.
			bool blocked(int column, int row) const
			{
				const auto& here = grid.at[static_cast<std::size_t>(row) * static_cast<std::size_t>(grid.columns) + static_cast<std::size_t>(column)];
				for (const std::size_t index : here)
				{
					const Object& other = objects[index];
					for (const MazeWall& wall : maze.walls)
					{
						if (other.objClass == wall.objClass && (wall.sprite.empty() || wall.sprite == walker.lookName()) && (other.collisionsOn || planning || !other.kind->collisionData.written) && rules.inPlay(other))
						{
							return true;
						}
					}
				}
				return false;
			}

			// Seen from the side, with ladders.
			bool upright() const noexcept { return !maze.ladders.empty(); }

			bool ladderAt(int column, int row) const
			{
				if (!grid.onMap(column, row)) { return false; }
				const auto& here = grid.at[static_cast<std::size_t>(row) * static_cast<std::size_t>(grid.columns) + static_cast<std::size_t>(column)];
				for (const std::size_t index : here)
				{
					const Object& other = objects[index];
					if (std::find(maze.ladders.begin(), maze.ladders.end(), other.objClass) != maze.ladders.end() && rules.inPlay(other)) { return true; }
				}
				return false;
			}

			// Something of a <stand> class, other than the walker, whose
			// middle is on that tile: walkers move, so they are looked for
			// where they are now.
			bool standAt(int column, int row) const
			{
				if (maze.stands.empty()) { return false; }
				for (const Object& other : objects)
				{
					if (&other == &walker || std::find(maze.stands.begin(), maze.stands.end(), other.objClass) == maze.stands.end() || !rules.inPlay(other)) { continue; }
					const Vector2f middle = middleOf(other);
					if (static_cast<int>(std::floor((middle.x - grid.origin.x) / grid.tile.x)) == column
						&& static_cast<int>(std::floor((middle.y - grid.origin.y) / grid.tile.y)) == row)
					{
						return true;
					}
				}
				return false;
			}

			// Held up on this tile: on a ladder, or over a ladder, a wall,
			// something it stands on, or the bottom of the map.
			bool supported(int column, int row) const
			{
				if (!upright() || ladderAt(column, row) || !grid.onMap(column, row + 1)) { return true; }
				return blocked(column, row + 1) || ladderAt(column, row + 1) || standAt(column, row + 1);
			}

			// Whether a step that way from this tile may be taken at all:
			// onto the map and no wall. Upright, a walker held up by
			// nothing only falls, goes up only on a ladder, and down only
			// on or over one.
			bool canStep(int column, int row, Direction way) const
			{
				const Vector2f step = unit(way);
				const int nextColumn = column + static_cast<int>(step.x);
				const int nextRow = row + static_cast<int>(step.y);
				if (!grid.onMap(nextColumn, nextRow) || blocked(nextColumn, nextRow)) { return false; }
				if (!upright()) { return true; }
				if (!supported(column, row)) { return way == Direction::Down; }
				if (way == Direction::Up) { return ladderAt(column, row); }
				if (way == Direction::Down) { return ladderAt(column, row) || ladderAt(column, row + 1); }
				return true;
			}

			// The way it may take from this tile: `moving` that way (a stopped
			// walker has none), never back (upright, back as well), and off
			// the map only straight on (upright, never).
			bool open(int column, int row, Direction way, Direction going, bool moving) const
			{
				if (moving && way == opposite(going) && !upright()) { return false; }
				const Vector2f step = unit(way);
				const int nextColumn = column + static_cast<int>(step.x);
				const int nextRow = row + static_cast<int>(step.y);
				if (!grid.onMap(nextColumn, nextRow)) { return !upright() && moving && way == going; }
				return canStep(column, row, way);
			}

			// Where its target is, for a <hunt>; none when what it hunts is
			// not in play.
			std::optional<Vector2f> target() const
			{
				const CmdHunt& hunt = maze.walk.hunt;
				const Object* quarry = nearest(hunt.target);
				if (!quarry) { return std::nullopt; }

				const Vector2f there = middleOf(*quarry);
				if (!hunt.retreatTo.empty() && distanceSquared(middleOf(walker), there) < hunt.retreatWithin * grid.tile.x * hunt.retreatWithin * grid.tile.x)
				{
					if (const Object* corner = nearest(hunt.retreatTo)) { return middleOf(*corner); }
				}

				Vector2f point = there + unit(quarry->facing) * (hunt.ahead * grid.tile.x);
				if (!hunt.partner.empty())
				{
					if (const Object* partner = nearest(hunt.partner))
					{
						point = point * 2.0f - middleOf(*partner);
					}
				}
				return point;
			}

			// Its way from this tile, by its <go>, <hunt> or <wander>; none
			// when it stops. A hunter or wanderer at a dead end turns round.
			std::optional<Direction> choose(int column, int row, Direction going, bool moving) const
			{
				const Walk& walk = maze.walk;
				// Upright and held up by nothing: it falls, whatever it was told.
				if (upright() && !supported(column, row))
				{
					if (canStep(column, row, Direction::Down)) { return Direction::Down; }
					return std::nullopt;
				}
				if (walk.mode == Walk::Mode::None) { return std::nullopt; }
				if (walk.mode == Walk::Mode::Go)
				{
					if (open(column, row, walk.wish, going, moving)) { return walk.wish; }
					if (moving && open(column, row, going, going, moving)) { return going; }
					return std::nullopt;
				}

				std::vector<Direction> choices;
				for (const Direction way : ways)
				{
					if (open(column, row, way, going, moving)) { choices.push_back(way); }
				}
				if (choices.empty())
				{
					if (moving && open(column, row, opposite(going), going, false)) { return opposite(going); }
					return std::nullopt;
				}

				if (walk.mode == Walk::Mode::Wander)
				{
					const auto count = static_cast<float>(choices.size());
					const auto pick = static_cast<std::size_t>(std::floor(randomBetween(0.0f, count)));
					return choices[std::min(pick, choices.size() - 1)];
				}

				const std::optional<Vector2f> point = target();
				if (!point)
				{
					for (const Direction way : choices)
					{
						if (moving && way == going) { return way; }
					}
					return choices.front();
				}

				if (walk.hunt.search)
				{
					if (const std::optional<Direction> way = searched(column, row, choices, *point)) { return way; }
				}

				std::optional<Direction> best;
				float bestDistance = 0.0f;
				for (const Direction way : choices)
				{
					const Vector2f step = unit(way);
					const float distance = distanceSquared(grid.middle(column + static_cast<int>(step.x), row + static_cast<int>(step.y)), *point);
					if (!best || distance < bestDistance)
					{
						best = way;
						bestDistance = distance;
					}
				}
				return best;
			}

			// <search />: of the choices, the one whose next tile is fewest
			// steps from the target's tile (on the map, the nearest tile to
			// it); none when no choice leads there.
			std::optional<Direction> searched(int column, int row, const std::vector<Direction>& choices, const Vector2f& point) const
			{
				const int toColumn = std::clamp(static_cast<int>(std::floor((point.x - grid.origin.x) / grid.tile.x)), 0, grid.columns - 1);
				const int toRow = std::clamp(static_cast<int>(std::floor((point.y - grid.origin.y) / grid.tile.y)), 0, grid.rows - 1);
				Walk& walk = maze.walk;
				const std::size_t tiles = static_cast<std::size_t>(grid.columns) * static_cast<std::size_t>(grid.rows);
				if (upright())
				{
					// One way only (a fall, a ladder's top), and holes open
					// and close: worked out afresh, backwards from the target.
					walk.searchSteps = stepsBack(toColumn, toRow);
					walk.searchColumn = -1;
				}
				else if (walk.searchColumn != toColumn || walk.searchRow != toRow || walk.searchSteps.size() != tiles)
				{
					walk.searchSteps = mazeDistances(grid.columns, grid.rows, toColumn, toRow, [this](int c, int r) { return blocked(c, r); });
					walk.searchColumn = toColumn;
					walk.searchRow = toRow;
				}

				std::optional<Direction> best;
				int fewest = 0;
				for (const Direction way : choices)
				{
					const Vector2f step = unit(way);
					const int nextColumn = column + static_cast<int>(step.x);
					const int nextRow = row + static_cast<int>(step.y);
					if (!grid.onMap(nextColumn, nextRow)) { continue; }
					const int steps = walk.searchSteps[static_cast<std::size_t>(nextRow) * static_cast<std::size_t>(grid.columns) + static_cast<std::size_t>(nextColumn)];
					if (steps >= 0 && (!best || steps < fewest))
					{
						best = way;
						fewest = steps;
					}
				}
				return best;
			}

			// Searching, an untouchable wall is still a wall: a hunter
			// plans over the maze as it was built, and falls into a hole.
			mutable bool planning{ false };

			// The fewest steps from each tile to the target's, by the steps
			// canStep allows: out from the target, each tile whose step
			// leads onto one already reached. -1 where there is no way.
			std::vector<int> stepsBack(int toColumn, int toRow) const
			{
				planning = true;
				const auto at = [this](int c, int r) { return static_cast<std::size_t>(r) * static_cast<std::size_t>(grid.columns) + static_cast<std::size_t>(c); };
				std::vector<int> steps(static_cast<std::size_t>(grid.columns) * static_cast<std::size_t>(grid.rows), -1);
				std::vector<std::pair<int, int>> reached;
				reached.reserve(steps.size());
				reached.emplace_back(toColumn, toRow);
				steps[at(toColumn, toRow)] = 0;
				for (std::size_t next = 0; next < reached.size(); ++next)
				{
					const auto [column, row] = reached[next];
					for (const Direction way : ways)
					{
						const Vector2f step = unit(way);
						const int c = column - static_cast<int>(step.x);
						const int r = row - static_cast<int>(step.y);
						if (!grid.onMap(c, r) || steps[at(c, r)] >= 0 || blocked(c, r) || !canStep(c, r, way)) { continue; }
						steps[at(c, r)] = steps[at(column, row)] + 1;
						reached.emplace_back(c, r);
					}
				}
				planning = false;
				return steps;
			}

			// Going that way at its speed, facing it.
			void head(Direction way)
			{
				walker.velocity = unit(way) * speed;
				maze.walk.going = way;
				face(way);
			}

			void setOff(Direction way, int column, int row)
			{
				maze.walk.chose = true;
				maze.walk.chosenColumn = column;
				maze.walk.chosenRow = row;
				head(way);
			}

			void face(Direction way)
			{
				walker.facing = way;
				if (walker.turning.hasHeading)
				{
					walker.heading = headingOf(unit(way));
					walker.showHeading();
				}
			}
		};
	}

	std::vector<int> mazeDistances(int columns, int rows, int toColumn, int toRow, const std::function<bool(int, int)>& blocked)
	{
		std::vector<int> steps(static_cast<std::size_t>(std::max(0, columns)) * static_cast<std::size_t>(std::max(0, rows)), -1);
		const auto at = [columns](int column, int row) { return static_cast<std::size_t>(row) * static_cast<std::size_t>(columns) + static_cast<std::size_t>(column); };
		if (toColumn < 0 || toRow < 0 || toColumn >= columns || toRow >= rows) { return steps; }

		// Out from the target a step at a time: each tile first reached is
		// as few steps away as it can be.
		std::vector<std::pair<int, int>> reached;
		reached.reserve(steps.size());
		reached.emplace_back(toColumn, toRow);
		steps[at(toColumn, toRow)] = 0;
		for (std::size_t next = 0; next < reached.size(); ++next)
		{
			const auto [column, row] = reached[next];
			for (const Direction way : ways)
			{
				const Vector2f step = unit(way);
				const int c = column + static_cast<int>(step.x);
				const int r = row + static_cast<int>(step.y);
				if (c < 0 || r < 0 || c >= columns || r >= rows || steps[at(c, r)] >= 0 || blocked(c, r)) { continue; }
				steps[at(c, r)] = steps[at(column, row)] + 1;
				reached.emplace_back(c, r);
			}
		}
		return steps;
	}

	void startGo(Walk& walk, const CmdGo& go)
	{
		walk.mode = Walk::Mode::Go;
		walk.speed = go.speed;
		walk.wish = go.direction;
		++walk.orders;
	}

	void startHunt(Walk& walk, const CmdHunt& hunt)
	{
		walk.mode = Walk::Mode::Hunt;
		walk.speed = hunt.speed;
		walk.hunt = hunt;
		walk.searchColumn = -1;
		++walk.orders;
	}

	void startWander(Walk& walk, const CmdWander& wander)
	{
		walk.mode = Walk::Mode::Wander;
		walk.speed = wander.speed;
		++walk.orders;
	}

	void walkMazes(std::vector<Object>& objects, FrameRules& rules, float t)
	{
		if (rules.parts().mazes.size() == 0) { return; }
		for (Object& object : objects)
		{
			Maze* maze = rules.parts().mazes.find(object.id);
			if (!maze || (maze->walk.mode == Walk::Mode::None && maze->ladders.empty()) || rules.parts().onPaths.has(object.id) || object.isAirborne() || !rules.inPlay(object))
			{
				continue;
			}

			const Grid& grid = rules.mazeGrid(objects, maze->map);
			if (grid.at.empty() || !(grid.tile.x > 0.0f) || !(grid.tile.y > 0.0f)) { continue; }

			Walker(object, *maze, objects, grid, rules, t).walk();
		}
	}
}
