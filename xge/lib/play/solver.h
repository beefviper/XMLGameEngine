// solver.h
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#pragma once

#include <cstddef>
#include <cstdint>
#include <optional>
#include <vector>

namespace xge
{
	// Bodies that stack, topple and hang, on plain numbers: circles and convex
	// shapes, their touches, and ties between them. Nothing here knows about
	// Object or a game file (play/bodies.cpp brings the two together).
	//
	// All touches and ties of a moment are worked out together: each in turn
	// pushes its two until neither goes into the other, and they are gone over
	// many short steps a frame. What overlaps a little is pushed out softly, so
	// a pile does not shake.

	// A place or a way, in pixels, held finer than a Vector2f: a pile that
	// stands for a minute is pushed by less than a float would hold.
	struct Spot
	{
		double x{};
		double y{};

		friend Spot operator+(Spot a, Spot b) noexcept { return { a.x + b.x, a.y + b.y }; }
		friend Spot operator-(Spot a, Spot b) noexcept { return { a.x - b.x, a.y - b.y }; }
		friend Spot operator*(Spot a, double times) noexcept { return { a.x * times, a.y * times }; }
		friend bool operator==(Spot a, Spot b) noexcept = default;
	};

	struct Solid
	{
		// Its own number, the same from frame to frame.
		std::uint64_t id{};

		// Its shape round its centre of mass: the corners of a convex shape,
		// clockwise on the screen, or none and a radius.
		std::vector<Spot> corners;
		double radius{};
		// How far its furthest point is from its centre.
		double reach{};

		// Where its centre is and how it is turned (radians, clockwise on the
		// screen), and how fast both change.
		Spot at;
		double angle{};
		Spot velocity;
		double spin{};

		// One over its mass and over how hard it is to turn: 0 for what
		// nothing moves, or what never turns.
		double lightness{};
		double turnability{};

		// What its speed gains a second.
		Spot pull;
		// What its surface carries along, as a belt does.
		Spot flow;
		std::optional<double> friction;
		double bounce{};
		// Only what it stands on holds it by friction: a walker does not cling
		// to a wall it walks against.
		bool feet{ false };

		// It touches nothing; or is a link of a rope, which touches neither
		// other links nor the two the rope ties.
		bool ghost{ false };
		bool link{ false };
		std::uint64_t ties[2]{};

		// Something but the solver put it where it is, so what it touched is
		// told anew; or gave it its speed, which wakes it too.
		bool placed{ false };
		bool disturbed{ false };

		// At rest until something wakes it, with all it then touched (`heap`).
		bool asleep{ false };
		double quiet{};
		std::uint64_t heap{};
		Spot pullAsleep;

		bool movable() const noexcept { return lightness > 0.0; }
	};

	struct Bond
	{
		enum class Kind
		{
			Pin,      // two places kept together
			Rod,      // two places kept `length` apart
			Limit,    // no further apart than `length`
			Spring    // drawn to `length` apart, `bounces` a second, dying out by `fade`
		};
		Kind kind{ Kind::Pin };
		std::uint64_t first{};
		std::uint64_t second{};
		// Where it is tied on each, from its centre, as it lies unturned.
		Spot onFirst;
		Spot onSecond;
		double length{};
		double bounces{};
		double damping{};

		// The pull it has held this frame: a mass times a gain of speed.
		double pulling{};

		// What it gave in the last small step, where the next one starts.
		Spot given;
	};

	// Two that touched anew, or struck again, this frame.
	struct Strike
	{
		std::uint64_t first{};
		std::uint64_t second{};
		Spot point;
		Spot normal;      // out of the second toward the first
		double speed{};   // how fast they closed
	};

	class Solver
	{
	public:
		// How many small steps a second at least, of one length in a frame.
		static constexpr double kRate = 480.0;

		// Plays `seconds` of the solids and the bonds between them. Solids are
		// known again by their ids; one that is gone wakes what lay on it.
		void play(std::vector<Solid>& solids, std::vector<Bond>& bonds, double seconds);

		// Of the last frame played.
		const std::vector<Strike>& strikes() const noexcept { return struck; }
		// Whether something holds it from below, against its pull.
		bool stands(std::uint64_t id) const noexcept;

		void forget() noexcept;

	private:
		struct Point
		{
			int corner{ -1 };      // which corners met, to know it again
			Spot onFirst;          // from each one's centre, unturned
			Spot onSecond;
			double push{};         // given across the touch, and along it
			double rub{};
			double closing{};      // how fast the two closed as the step began
			bool fresh{ false };
		};
		struct Touching
		{
			std::uint64_t firstId{};
			std::uint64_t secondId{};
			std::size_t first{};
			std::size_t second{};
			Spot normal;           // out of the first toward the second
			double friction{};
			double bounce{};
			double settles{};      // closing slower than this it does not bounce
			int points{};
			Point point[2];
			bool touched{ false };
			bool before{ false };  // they touched in the last frame too
		};
		struct Cover
		{
			double left{}, top{}, right{}, bottom{};
		};

		void wakeDisturbed(std::vector<Solid>& solids, const std::vector<Bond>& bonds);
		void wake(std::vector<Solid>& solids, std::uint64_t heap);
		void findTouches(std::vector<Solid>& solids, const std::vector<Bond>& bonds);
		void startAgain(std::vector<Solid>& solids, std::vector<Bond>& bonds);
		void hold(std::vector<Solid>& solids, std::vector<Bond>& bonds, double step, bool pushOut);
		void bounceOff(std::vector<Solid>& solids);
		void sleep(std::vector<Solid>& solids, const std::vector<Bond>& bonds, double seconds);
		std::size_t indexOf(std::uint64_t id) const noexcept;

		static bool touch(const Solid& first, const Solid& second, Touching& into);

		static constexpr std::size_t kNone = static_cast<std::size_t>(-1);

		struct Known
		{
			std::uint64_t id{};
			std::size_t index{};
		};
		struct Stood
		{
			std::uint64_t id{};
			Spot at;
			double angle{};
		};
		std::vector<Known> known;            // by id
		std::vector<Stood> stood;            // what nothing moves, as the last frame left it
		std::vector<Touching> touches;       // by the two ids
		std::vector<Touching> earlier;
		std::vector<std::size_t> across;     // the solids by their left sides
		std::vector<Cover> covers;
		std::vector<std::size_t> heapOf;
		std::vector<Strike> struck;
		std::vector<std::uint64_t> standing;
		std::uint64_t heaps{ 0 };
		double lastStep{};
		bool backward{ false };
	};
}
