// frame.h
// XML Game Engine
// author: beefviper
// date: Oct 12, 2026

#pragma once

#include "engine/resources.h"
#include "game/object.h"
#include "game/parts.h"
#include "game/types.h"
#include "play/bodies.h"
#include "play/geometry.h"
#include "play/nearby.h"
#include "play/physics.h"
#include "play/ripple.h"
#include "play/search.h"
#include "play/solver.h"

#include <array>
#include <cstddef>
#include <cstdint>
#include <map>
#include <optional>
#include <string>
#include <unordered_map>
#include <vector>

namespace xge
{
	// The tiles of a <map>, as play/maze walks them: which objects (by index)
	// stand on each tile, row by row. Fixed for the whole game.
	struct MazeGrid
	{
		Vector2f origin;
		Vector2f tile;
		int columns{};
		int rows{};
		std::vector<std::vector<std::size_t>> at;
		// Whether it has been worked out since the objects last changed.
		bool found{ false };

		void forget() noexcept
		{
			for (auto& tileObjects : at) { tileObjects.clear(); }
			columns = 0;
			rows = 0;
			found = false;
		}

		bool onMap(int column, int row) const noexcept { return column >= 0 && row >= 0 && column < columns && row < rows; }
		Vector2f middle(int column, int row) const noexcept
		{
			return origin + Vector2f{ (static_cast<float>(column) + 0.5f) * tile.x, (static_cast<float>(row) + 0.5f) * tile.y };
		}
	};

	// The length of a step when none is measured: a sixtieth of a second,
	// as xgecli --frames and the tests play.
	inline constexpr float kSixtieth = 1.0f / 60.0f;

	// The longest step a window's loop plays: after a stall (the window
	// dragged, a breakpoint) the game goes on from now with one step this
	// long, rather than leaping through all the time it missed.
	inline constexpr float kLongestStep = 0.25f;

	// A pair of objects in play that a rule answers for and that can touch,
	// or an object and a side of the window it has rules for (`second`
	// none, `j` past the objects: their count plus the edge's index).
	struct MovePair
	{
		Object* first;
		Object* second;
		std::size_t i;
		std::size_t j;
		bool byPicture;
		Edge screenEdge = Edge::Top;
	};

	// What a move in whole numbers (moveWhole) keeps of each object.
	struct WholeThing
	{
		// In 65,536ths of a pixel (play/whole.cpp): a box it touches with,
		// from its place.
		struct Part
		{
			std::int64_t left{}, top{}, right{}, bottom{};
			bool round{ false };
		};
		std::array<std::vector<Part>, 2> parts;   // its hitboxes; its picture
		std::int64_t x{}, y{};                    // where it is
		std::int64_t fromX{}, fromY{};            // where it went on from,
		std::int64_t paceX{}, paceY{};            // how far it goes from there in the frame,
		std::int64_t sumX{}, sumY{};              // that, added up each step
		std::int64_t wentX{}, wentY{};            // in the last step
		bool known{ false };                      // its place and parts are the object's
		bool fractions{ false };                  // it is moved with fractions
		// What its coarse place left out of how far it had gone, for the next
		// frame, if it is still there by then.
		ObjectId restOf{};
		Vector2f restAt;
		std::int64_t restX{}, restY{};
	};

	// What a move in small steps (moveStepped) keeps besides: how far each
	// goes in one, the pairs near enough to meet, and those that have.
	struct StepLists
	{
		struct Met
		{
			std::size_t pair{};
			SweepHit hit;
			int order{};             // by when it touched, near enough to call two at once
			std::int64_t depth{};    // in whole numbers, how far in from the side it met at
		};
		std::vector<Vector2f> step;
		std::vector<Vector2f> went;
		SweepLists pairs;
		std::vector<Met> met;
		std::vector<WholeThing> whole;
	};

	// What a frame's move keeps about each object, and the pairs it sweeps:
	// filled anew every frame, in the same room.
	struct MoveLists
	{
		struct Before
		{
			Vector2f position;
			Vector2f motion;
			Vector2f size;
			float heading{};
		};
		std::vector<char> playing;
		std::vector<Vector2f> origin;
		std::vector<float> since;
		std::vector<float> turnFrom;
		std::vector<int> originDegrees;
		std::vector<Box> reach;
		std::vector<char> fresh;
		std::vector<Before> before;
		std::vector<MovePair> pairs;
		SweepLists sweep;
		StepLists step;

		// For a grid or a sorted list: what could touch as the frame began,
		// and each thing's pairs so far, one linked to the next.
		Nearby nearby;
		std::vector<char> touchable;
		std::vector<std::size_t> lastPair;
		struct Earlier
		{
			std::size_t ofFirst{}, ofSecond{};
		};
		std::vector<Earlier> earlier;
		std::vector<unsigned long long> paired;   // by thing: the last one its pair with was looked up for
		unsigned long long lookups{ 0 };

		// Each <lockstep method="block"> formation: looked for as one thing,
		// numbered after the objects, its way worked out once.
		struct Block
		{
			int lockstep{};
			std::vector<std::size_t> members;
			// The last way worked out for one, and of what.
			bool known{ false };
			Vector2f velocity, riding, gained;
			float share{};
			Vector2f motion;
		};
		std::vector<Block> blocks;
		std::vector<std::size_t> blockOf;      // by object: which block, or none
		std::vector<Box> covers;               // what Nearby looks at: each reach, then each block's
		std::vector<char> stirs;               // and which of those move (Nearby::kMoves)
	};

	// What a game says should happen, asked by playOneFrame as each moment
	// of the frame comes: Game answers from the game file. Everything else
	// (the order, the moving, the sweep, the pull) is playOneFrame's own.
	class FrameRules
	{
	public:
		virtual ~FrameRules() = default;

		// How things are moved and their touches found.
		virtual Physics physics() const noexcept { return {}; }
		// Its <lockstep method="ripple"> formations, by their number.
		std::map<int, Ripple>& rippleRounds() noexcept { return rippling; }
		void join(const Object& object);
		// How the pairs near enough to touch are found.
		virtual NearWay nearWay() const noexcept { return {}; }
		virtual BodyWay bodyWay() const noexcept { return {}; }

		// How every hunter looks for a way through a maze, in place of what
		// its own <search> says; none: as that says.
		virtual std::optional<WaySearch> searching() const noexcept { return std::nullopt; }

		// Whether the object is in play: shown in the current state and not
		// dead. Nothing else is animated, moved, pulled or touched.
		virtual bool inPlay(const Object& object) = 0;

		// Every object's handle and the parts it has (a Store each): what a
		// pass reads of a part few objects have.
		virtual Parts& parts() noexcept = 0;

		// What is in the way of the lights that look by tiles may have moved.
		virtual void lookAgain() {}
		// Whether a light with <past>es that looks by tiles, or by jumps,
		// reaches that point of what is lit, as far as what is in the way goes.
		virtual bool isLitPast(const Object& lamp, const Object& lit, const Vector2f& point) { (void)lamp; (void)lit; (void)point; return true; }

		// The game's pictures: where an object's own picture (a tether's
		// line) is drawn again.
		virtual Resources& resources() noexcept = 0;

		// An animation that plays once has just ended on objects[index], which
		// was showing looks[look] (0 for its one unnamed animation): its
		// <then> commands run, before the timers.
		virtual void animationEnded(std::size_t index, std::size_t look) { (void)index; (void)look; }
		// An animation moved on to its picture `picture`, which has commands
		// of its own: they run, as an object's timer's do.
		virtual void frameCameUp(std::size_t index, std::size_t look, std::size_t picture) { (void)index; (void)look; (void)picture; }

		// The timers that go off this step of `seconds`, before anything
		// moves, so a bomb dropped this step starts falling this step.
		virtual void timers(float seconds) { (void)seconds; }

		// Every object on a path takes this step's share of it.
		virtual void followPaths(float seconds) { (void)seconds; }

		// Every held move on a map with <cells /> takes its next step, if
		// one is due this frame.
		virtual void cellMoves(float seconds) { (void)seconds; }

		// A thruster burns one unit of the object's `variable`; false
		// (and nothing burnt) when there is none left.
		virtual bool burn(Object& object, Name variable)
		{
			(void)object; (void)variable;
			return true;
		}

		// The object, moving, is at or past this edge of the window, before
		// the frame's move: its rules for that edge.
		virtual void atEdge(Object& object, Edge edge) { (void)object; (void)edge; }

		// After the move: whether the object has a stick for this edge that
		// holds right now (it is put back inside even if it stopped moving).
		virtual bool sticksAt(const Object& object, Edge edge) { (void)object; (void)edge; return false; }

		// Whether a rule of a's answers to b, or one of b's to a. Asked only
		// of two that can touch at all (both colliding, neither in the air,
		// not one lockstep block). The answer may depend only on what an
		// object keeps for the whole game (its name, class, groups and rules):
		// playOneFrame asks once for each two objects and remembers it (see
		// partners).
		virtual bool canCollide(const Object& a, const Object& b) { (void)a; (void)b; return false; }

		// For each object, a number shared by those canCollide answers alike
		// against anything, so that two of them are asked about once (a maze
		// of dots). Empty: every object its own.
		virtual std::vector<std::size_t> answerGroups(const std::vector<Object>& objects) { (void)objects; return {}; }

		// Whether the object has any rule for touching others at all: two
		// with none never answer each other, so canCollide is not asked.
		virtual bool hasRules(const Object& object) { (void)object; return true; }

		// Whether two that can collide touch by their whole pictures, a
		// hitbox of either aside: a pair whose rules stand on, stop at or
		// bounce off each other. Asked with canCollide, once a pair.
		virtual bool touchesByPicture(const Object& a, const Object& b) { (void)a; (void)b; return false; }

		// a and b have met during the move (contact.edgeOfSecond is the edge
		// of b that was hit, so a's is the opposite one; the rest of the
		// contact is where and how): both their rules for it.
		virtual void touched(Object& a, Object& b, const Contact& contact) { (void)a; (void)b; (void)contact; }

		// A live number of the object's own (a field's `claimed`) has a new
		// value: what shows it is shown again.
		virtual void liveChanged(Object& object, Name part) { (void)object; (void)part; }

		// After everything has moved and what is carried is held: what
		// follows something (update="live") worked out again.
		virtual void follow() {}

		// After everything has moved: the state's conditions.
		virtual void conditions() {}

		// For each object, the later ones (by index) a rule of either answers
		// to (canCollide), asked once for the whole game rather than for every
		// two objects every frame: most pairs (a wall and a wall) never can.
		// Asked again when `objects` is a different list.
		const std::vector<std::vector<std::size_t>>& partners(const std::vector<Object>& objects);
		// Beside each of partners' lists, whether that pair touches by its
		// pictures (touchesByPicture); good once partners has been asked.
		const std::vector<std::vector<char>>& partnersByPicture() const noexcept { return pictureLists; }

		// The same of two alone, asked the first time they are near.
		enum class Answer : char { None, Touches, ByPicture };
		Answer answerFor(const std::vector<Object>& objects, std::size_t i, std::size_t j);

		// The room the frame's move works in, kept from frame to frame.
		MoveLists& moveLists() noexcept { return roomToMove; }
		// What finds ways through a maze, and the maps it has kept.
		Searcher& searcher() noexcept { return finder; }
		// What works out how its bodies stack, topple and hang.
		Bodies& bodies() noexcept { return heaps; }

		// The tiles of the <map> named `map` (empty when there is none),
		// found once for the whole game: a map's pieces never move from
		// their tiles.
		const MazeGrid& mazeGrid(const std::vector<Object>& objects, const std::string& map);

		// Objects have joined or left the list: partners and mazeGrid are
		// worked out again when next asked, even for a list at the same
		// place and of the same size.
		void forgetPartners(void) noexcept { keptFor = nullptr; }

	private:
		// What partners and mazeGrid found, for the list `keptFor` (forgotten
		// when asked about another).
		void keepFor(const std::vector<Object>& objects);
		const Object* keptFor{ nullptr };
		std::size_t keptCount{ 0 };
		bool partnersFound{ false };
		// A list an object, by its place; the last ones empty when there were
		// more objects before.
		std::vector<std::vector<std::size_t>> partnerLists;
		std::vector<std::vector<char>> pictureLists;
		std::unordered_map<std::uint64_t, Answer> answersKept;
		// The answers partners finds, by a pair of groups answered alike.
		std::vector<signed char> answered;
		std::map<std::string, MazeGrid> mazeGrids;
		MoveLists roomToMove;
		std::map<int, Ripple> rippling;
		Searcher finder;
		Bodies heaps;
	};

	// Plays one frame of a game, in the one order every game runs in:
	// animations, timers, paths, climbing, pull and thrust, the window edges
	// (before the move), the move (hops, then every pair that can touch swept
	// through the frame and met in the order they meet), sticks, what is
	// carried put where it is held, conditions.
	void playOneFrame(std::vector<Object>& objects, const WindowDesc& window, FrameRules& rules, float seconds);
}
