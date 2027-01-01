// solver.h
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#pragma once

#include <cstddef>
#include <cstdint>
#include <memory>
#include <optional>
#include <string_view>
#include <utility>
#include <vector>

namespace xge
{
	// Bodies that stack, topple and hang, on plain numbers: circles and convex
	// shapes, their touches, and ties between them. Nothing here knows about
	// Object or a game file (play/bodies.cpp brings the two together).
	//
	// Any Solver plays them. Our own (solvers/own.h) is the usual one and the
	// only one a game is written out with; beside it stand libraries, to see
	// what ours ought to do and to cost (xgecli --bodies).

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
		virtual ~Solver() = default;

		// Plays `seconds` of the solids and the bonds between them. Solids are
		// known again by their ids; one that is gone wakes what lay on it.
		virtual void play(std::vector<Solid>& solids, std::vector<Bond>& bonds, double seconds) = 0;

		// Of the last frame played.
		virtual const std::vector<Strike>& strikes() const noexcept = 0;
		// Whether something holds it from below, against its pull.
		virtual bool stands(std::uint64_t id) const noexcept = 0;

		virtual void forget() noexcept = 0;
	};

	// Which solver plays a game's bodies.
	enum class BodyMethod
	{
		Steps,     // speeds made right softly, once or twice in each of many small steps
		Rounds,    // speeds made right firmly, round after round in one big step
		ByPlace,   // places made right, and each speed what its place then went by
		Box2D,
		Chipmunk
	};

	// A game's <physics><bodies>.
	struct BodyWay
	{
		BodyMethod method{ BodyMethod::Steps };
		// At least so many steps a second; 0: as its method is usually played.
		double rate{ 0.0 };
	};

	// Those a game can name: the libraries are no part of the language.
	inline constexpr std::pair<std::string_view, BodyMethod> kBodyNames[]{
		{ "steps", BodyMethod::Steps }, { "rounds", BodyMethod::Rounds }, { "places", BodyMethod::ByPlace } };

	// Those and the libraries built into this program, by their names.
	std::vector<std::pair<std::string_view, BodyMethod>> bodyMethods();
	std::unique_ptr<Solver> makeSolver(const BodyWay& way);

	// What every game made from now on is played by, whatever its file says
	// (xgecli --bodies).
	std::optional<BodyMethod> givenBodies() noexcept;
	void giveBodies(std::optional<BodyMethod> method) noexcept;
}
