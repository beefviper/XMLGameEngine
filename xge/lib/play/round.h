// round.h
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#pragma once

#include "game/types.h"
#include "play/chasing.h"
#include "play/geometry.h"

#include <cstddef>
#include <optional>
#include <string_view>
#include <utility>
#include <variant>
#include <vector>

namespace xge
{
	// How a chaser finds its way round what it avoids (<avoid method="...">).
	enum class AvoidWay
	{
		Field,     // over tiles, by one map of ways that all who chase the same share
		Corners,   // from corner to corner of what is in the way: the shortest there is
		Mesh       // through the open ground cut into a few boxes, then pulled tight
	};

	inline constexpr std::pair<std::string_view, AvoidWay> kAvoidNames[]{
		{ "field", AvoidWay::Field }, { "corners", AvoidWay::Corners }, { "mesh", AvoidWay::Mesh } };

	// What every chaser does in a game loaded from now on, whatever its file
	// says (xgecli --avoid); none: as each <avoid> says.
	std::optional<AvoidWay> givenAvoid() noexcept;
	void giveAvoid(std::optional<AvoidWay> way) noexcept;

	// What one that walks freely has in its way in a window, each box grown by
	// half the walker, so that the walker itself can be looked at as a point.
	class Obstacles
	{
	public:
		Obstacles(Vector2f window, Vector2f walker);

		// Takes what is in the way now: whether that is another thing than before.
		bool take(std::vector<Box> now);

		const std::vector<Box>& grown() const noexcept { return boxes; }
		bool clear(Vector2f from, Vector2f to) const noexcept;
		// Somewhere it can stand: inside the window and in no box.
		bool open(Vector2f at) const noexcept;
		// The nearest such place to one inside a box (pushed into it, or a
		// quarry closer to it than the walker can come); itself when it is open.
		Vector2f nearestOpen(Vector2f at) const noexcept;
		Vector2f low() const noexcept { return half; }
		Vector2f high() const noexcept { return window - half; }

	private:
		Vector2f window;
		Vector2f half;
		std::vector<Box> boxes;
	};

	// A visibility graph: a point at each outward corner of what is in the way,
	// joined to every other it sees. A* over the lines gives the shortest way.
	class CornerGround
	{
	public:
		CornerGround(Vector2f window, Vector2f walker, float bend);

		void blockedBy(std::vector<Box> boxes);
		std::optional<Vector2f> toward(Vector2f from, Vector2f to) const;
		// The whole way, both ends with it; empty when none leads there.
		std::vector<Vector2f> way(Vector2f from, Vector2f to) const;

	private:
		struct Line { std::size_t to{}; float length{}; };
		struct Corner
		{
			Vector2f place;
			Vector2f outward;   // 1 or -1 each way, off its box
			std::vector<Line> lines;
		};

		Obstacles obstacles;
		float bend;
		std::vector<Corner> corners;

		bool goesPast(const Corner& corner, Vector2f way) const noexcept;
	};

	// A navigation mesh: the open ground cut upright into boxes at the sides of
	// what is in the way. A* from box to box, by the doorways between them, and
	// the way pulled tight through those.
	class MeshGround
	{
	public:
		MeshGround(Vector2f window, Vector2f walker, float bend);

		void blockedBy(std::vector<Box> boxes);
		std::optional<Vector2f> toward(Vector2f from, Vector2f to) const;
		std::vector<Vector2f> way(Vector2f from, Vector2f to) const;

	private:
		struct Doorway { std::size_t to{}; float x{}; float top{}; float bottom{}; };
		struct Piece
		{
			float left{};
			float top{};
			float right{};
			float bottom{};
			std::vector<Doorway> doorways;
		};

		Obstacles obstacles;
		float bend;
		std::vector<Piece> pieces;

		void cut();
		std::optional<std::size_t> pieceAt(Vector2f at) const noexcept;
	};

	// Where to head for the next place of a way so as to go round each corner
	// in a curve. A circle as wide each way as the bend lies in every corner,
	// its edge on the corner itself; who would cut one goes along its tangent.
	Vector2f bentRound(Vector2f from, Vector2f next, float bend, const Obstacles& obstacles);
	// The same for the place itself that it is going to; none when that is straight on.
	std::optional<Vector2f> straightOrBent(Vector2f from, Vector2f to, float bend, const Obstacles& obstacles);

	using RoundGround = std::variant<OpenGround, CornerGround, MeshGround>;
}
