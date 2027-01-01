// round.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#include "play/round.h"

#include "engine/work.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <functional>
#include <limits>
#include <queue>

namespace xge
{
	namespace
	{
		std::optional<AvoidWay> given;

		constexpr float kFar = std::numeric_limits<float>::max();
		constexpr std::size_t kNone = std::numeric_limits<std::size_t>::max();

		constexpr float kHalfRootTwo = 0.70710678f;
		// Near enough on a circle's edge, and just beside a corner.
		constexpr float kHair = 0.01f;
		constexpr float kBeside = 0.1f;

		// What is still to be looked at, the one the shortest way may go by first.
		using Reached = std::pair<float, std::size_t>;
		using Nearest = std::priority_queue<Reached, std::vector<Reached>, std::greater<>>;

		// A way that goes along with no more than it needs: to somewhere
		// inside a box it ends at the edge, and then goes on in.
		std::vector<Vector2f> withEnds(Vector2f from, const std::vector<Vector2f>& way, Vector2f to)
		{
			if (way.empty()) { return {}; }
			std::vector<Vector2f> whole{ from };
			for (const Vector2f at : way) { if (at != whole.back()) { whole.push_back(at); } }
			if (whole.back() != to) { whole.push_back(to); }
			return whole;
		}
	}

	std::optional<AvoidWay> givenAvoid() noexcept { return given; }
	void giveAvoid(std::optional<AvoidWay> way) noexcept { given = way; }

	Obstacles::Obstacles(Vector2f size, Vector2f walker) : window(size), half(walker * 0.5f) {}

	bool Obstacles::take(std::vector<Box> now)
	{
		for (Box& box : now)
		{
			box.position -= half;
			box.size += half * 2.0f;
		}
		if (sameBoxes(now, boxes)) { return false; }
		boxes = std::move(now);
		return true;
	}

	bool Obstacles::clear(Vector2f from, Vector2f to) const noexcept
	{
		return std::none_of(boxes.begin(), boxes.end(), [&](const Box& box) { return lineMeets(box, from, to); });
	}

	bool Obstacles::open(Vector2f at) const noexcept
	{
		return at.x >= low().x && at.y >= low().y && at.x <= high().x && at.y <= high().y
			&& std::none_of(boxes.begin(), boxes.end(), [&](const Box& box) { return isInside(box, at); });
	}

	Vector2f Obstacles::nearestOpen(Vector2f at) const noexcept
	{
		// Out of one box may be into the next; a few are enough for any
		// corner that a thing can be pushed into.
		for (int tries = 0; tries < 4; ++tries)
		{
			const auto in = std::find_if(boxes.begin(), boxes.end(), [&](const Box& box) { return isInside(box, at); });
			if (in == boxes.end()) { return at; }
			const std::array<Vector2f, 4> sides{ { { in->left(), at.y }, { in->right(), at.y }, { at.x, in->top() }, { at.x, in->bottom() } } };
			const auto isBetter = [&](Vector2f one, Vector2f other)
			{
				const bool oneOpen = open(one);
				return oneOpen == open(other) ? lengthOf(one - at) < lengthOf(other - at) : oneOpen;
			};
			at = *std::min_element(sides.begin(), sides.end(), isBetter);
		}
		return at;
	}

	Vector2f bentRound(Vector2f from, Vector2f next, float bend, const Obstacles& obstacles)
	{
		const Vector2f way = next - from;
		const float length = lengthOf(way);
		if (bend <= 0.0f || length <= 0.0f) { return next; }
		const Vector2f ahead = way * (1.0f / length);

		// Of the circles the straight line cuts, the tangent that turns furthest
		// off it, to the side on which the line passes the first of them.
		struct Tangent { float off{}; float length{}; };
		Tangent toLeft;
		Tangent toRight;
		bool goesRight = false;
		float nearest = kFar;
		for (const Box& box : obstacles.grown())
		{
			for (const Vector2f out : { Vector2f{ -1.0f, -1.0f }, Vector2f{ 1.0f, -1.0f }, Vector2f{ 1.0f, 1.0f }, Vector2f{ -1.0f, 1.0f } })
			{
				const Vector2f corner{ out.x < 0.0f ? box.left() : box.right(), out.y < 0.0f ? box.top() : box.bottom() };
				const Vector2f middle = corner - out * (bend * kHalfRootTwo);
				const Vector2f toMiddle = middle - from;
				const float along = toMiddle.x * ahead.x + toMiddle.y * ahead.y;
				const float across = ahead.x * toMiddle.y - ahead.y * toMiddle.x;
				if (along <= 0.0f || std::abs(across) >= bend - kHair || lengthOf(next - middle) < bend - kHair) { continue; }
				const float reached = along - std::sqrt(bend * bend - across * across);
				const Vector2f beside{ out.x * kBeside, -out.y * kBeside };
				if (reached >= length || !obstacles.open(corner + beside) || !obstacles.open(corner - beside)) { continue; }
				const float apart = lengthOf(toMiddle);
				const float off = std::asin(std::min(1.0f, bend / apart)) - std::asin(std::min(1.0f, std::abs(across) / apart));
				const bool isRight = across <= 0.0f;
				Tangent& widest = isRight ? toRight : toLeft;
				if (off > widest.off) { widest = { off, std::sqrt(std::max(0.0f, apart * apart - bend * bend)) }; }
				if (reached < nearest)
				{
					nearest = reached;
					goesRight = isRight;
				}
			}
		}

		const Tangent& tangent = goesRight ? toRight : toLeft;
		if (tangent.off <= 0.0f) { return next; }
		const float sine = std::sin(goesRight ? tangent.off : -tangent.off);
		const float cosine = std::cos(tangent.off);
		const Vector2f turned{ ahead.x * cosine - ahead.y * sine, ahead.x * sine + ahead.y * cosine };
		const Vector2f bent = from + turned * std::max(tangent.length, bend * 0.5f);
		return obstacles.open(bent) && obstacles.clear(from, bent) ? bent : next;
	}

	// Nowhere else than where it is going: none.
	std::optional<Vector2f> straightOrBent(Vector2f from, Vector2f to, float bend, const Obstacles& obstacles)
	{
		const Vector2f bent = bentRound(from, to, bend, obstacles);
		return bent == to ? std::nullopt : std::optional(bent);
	}

	// --- From corner to corner.

	CornerGround::CornerGround(Vector2f window, Vector2f walker, float bendOver) : obstacles(window, walker), bend(bendOver) {}

	// The shortest way goes on past a corner along one of its two sides, never
	// straight off it or into it.
	bool CornerGround::goesPast(const Corner& corner, Vector2f way) const noexcept
	{
		return corner.outward.x * way.x * corner.outward.y * way.y <= 0.0f;
	}

	void CornerGround::blockedBy(std::vector<Box> boxes)
	{
		if (!obstacles.take(std::move(boxes))) { return; }

		corners.clear();
		for (const Box& box : obstacles.grown())
		{
			for (const Vector2f outward : { Vector2f{ -1.0f, -1.0f }, Vector2f{ 1.0f, -1.0f }, Vector2f{ -1.0f, 1.0f }, Vector2f{ 1.0f, 1.0f } })
			{
				const Vector2f place{ outward.x < 0.0f ? box.left() : box.right(), outward.y < 0.0f ? box.top() : box.bottom() };
				if (obstacles.open(place)) { corners.push_back({ place, outward, {} }); }
			}
		}
		for (std::size_t one = 0; one < corners.size(); ++one)
		{
			for (std::size_t other = 0; other < one; ++other)
			{
				const Vector2f way = corners[other].place - corners[one].place;
				if (!goesPast(corners[one], way) || !goesPast(corners[other], way) || !obstacles.clear(corners[one].place, corners[other].place)) { continue; }
				corners[one].lines.push_back({ other, lengthOf(way) });
				corners[other].lines.push_back({ one, lengthOf(way) });
			}
		}
	}

	std::vector<Vector2f> CornerGround::way(Vector2f start, Vector2f end) const
	{
		const Vector2f from = obstacles.nearestOpen(start);
		const Vector2f to = obstacles.nearestOpen(end);
		if (obstacles.clear(from, to)) { return withEnds(start, { from, to }, end); }

		std::vector<float> lengths(corners.size(), kFar);
		std::vector<std::size_t> before(corners.size(), kNone);
		std::vector<char> done(corners.size(), 0);
		Nearest open;
		for (std::size_t i = 0; i < corners.size(); ++i)
		{
			if (!goesPast(corners[i], corners[i].place - from) || !obstacles.clear(from, corners[i].place)) { continue; }
			lengths[i] = lengthOf(corners[i].place - from);
			open.push({ lengths[i] + lengthOf(to - corners[i].place), i });
		}
		float shortest = kFar;
		std::size_t last = kNone;
		std::size_t looked = 0;
		while (!open.empty() && open.top().first < shortest)
		{
			const std::size_t at = open.top().second;
			open.pop();
			if (done[at]) { continue; }
			done[at] = 1;
			++looked;
			const float whole = lengths[at] + lengthOf(to - corners[at].place);
			if (whole < shortest && obstacles.clear(corners[at].place, to))
			{
				shortest = whole;
				last = at;
			}
			for (const Line& line : corners[at].lines)
			{
				const float further = lengths[at] + line.length;
				if (further >= lengths[line.to]) { continue; }
				lengths[line.to] = further;
				before[line.to] = at;
				open.push({ further + lengthOf(to - corners[line.to].place), line.to });
			}
		}
		countWork(Deed::Tiles, looked);
		if (last == kNone) { return {}; }

		std::vector<Vector2f> way{ to };
		for (; last != kNone; last = before[last]) { way.push_back(corners[last].place); }
		way.push_back(from);
		std::reverse(way.begin(), way.end());
		return withEnds(start, way, end);
	}

	std::optional<Vector2f> CornerGround::toward(Vector2f from, Vector2f to) const
	{
		if (obstacles.clear(from, to)) { return straightOrBent(from, to, bend, obstacles); }
		const std::vector<Vector2f> ways = way(from, to);
		if (ways.size() < 3) { return std::nullopt; }
		return bentRound(from, ways[1], bend, obstacles);
	}

	// --- From box to box of the open ground.

	MeshGround::MeshGround(Vector2f window, Vector2f walker, float bendOver) : obstacles(window, walker), bend(bendOver) { cut(); }

	void MeshGround::blockedBy(std::vector<Box> boxes)
	{
		if (obstacles.take(std::move(boxes))) { cut(); }
	}

	// Upright strips from each side of a box to the next; in each, what is open
	// from top to bottom. A piece goes on into the next strip while it is as high.
	void MeshGround::cut()
	{
		pieces.clear();
		std::vector<float> sides{ obstacles.low().x, obstacles.high().x };
		for (const Box& box : obstacles.grown())
		{
			for (const float side : { box.left(), box.right() })
			{
				if (side > obstacles.low().x && side < obstacles.high().x) { sides.push_back(side); }
			}
		}
		std::sort(sides.begin(), sides.end());
		sides.erase(std::unique(sides.begin(), sides.end()), sides.end());

		std::vector<std::size_t> lastStrip;
		for (std::size_t strip = 0; strip + 1 < sides.size(); ++strip)
		{
			const float left = sides[strip];
			const float right = sides[strip + 1];
			std::vector<std::pair<float, float>> shut;
			for (const Box& box : obstacles.grown()) { if (box.left() <= left && box.right() >= right) { shut.push_back({ box.top(), box.bottom() }); } }
			shut.push_back({ obstacles.high().y, kFar });
			std::sort(shut.begin(), shut.end());

			std::vector<std::size_t> thisStrip;
			float top = obstacles.low().y;
			for (const auto& [above, below] : shut)
			{
				if (above > top)
				{
					const auto same = std::find_if(lastStrip.begin(), lastStrip.end(), [&, from = top, to = above](std::size_t piece) { return pieces[piece].top == from && pieces[piece].bottom == to; });
					if (same != lastStrip.end()) { pieces[*same].right = right; }
					else { pieces.push_back({ left, top, right, above, {} }); }
					thisStrip.push_back(same != lastStrip.end() ? *same : pieces.size() - 1);
				}
				top = std::max(top, below);
			}
			for (const std::size_t one : lastStrip)
			{
				for (const std::size_t other : thisStrip)
				{
					const float from = std::max(pieces[one].top, pieces[other].top);
					const float to = std::min(pieces[one].bottom, pieces[other].bottom);
					if (one == other || from >= to) { continue; }
					pieces[one].doorways.push_back({ other, left, from, to });
					pieces[other].doorways.push_back({ one, left, from, to });
				}
			}
			lastStrip = std::move(thisStrip);
		}
	}

	std::optional<std::size_t> MeshGround::pieceAt(Vector2f at) const noexcept
	{
		for (std::size_t i = 0; i < pieces.size(); ++i)
		{
			const Piece& piece = pieces[i];
			if (at.x >= piece.left && at.x <= piece.right && at.y >= piece.top && at.y <= piece.bottom) { return i; }
		}
		return std::nullopt;
	}

	std::vector<Vector2f> MeshGround::way(Vector2f start, Vector2f end) const
	{
		const auto inWindow = [&](Vector2f at) { return Vector2f{ std::clamp(at.x, obstacles.low().x, std::max(obstacles.low().x, obstacles.high().x)), std::clamp(at.y, obstacles.low().y, std::max(obstacles.low().y, obstacles.high().y)) }; };
		const Vector2f from = obstacles.nearestOpen(inWindow(start));
		const Vector2f to = obstacles.nearestOpen(inWindow(end));
		if (obstacles.clear(from, to)) { return withEnds(start, { from, to }, end); }
		const auto first = pieceAt(from);
		const auto last = pieceAt(to);
		if (!first || !last) { return {}; }

		// Through each doorway where a straight line to the end would be
		// nearest to going, which need not be where the tight way goes.
		struct Entered { float length{ kFar }; Vector2f at; std::size_t from{ kNone }; Doorway by; bool done{}; };
		std::vector<Entered> entered(pieces.size());
		Nearest open;
		entered[*first].length = 0.0f;
		entered[*first].at = from;
		open.push({ lengthOf(to - from), *first });
		std::size_t looked = 0;
		while (!open.empty() && !entered[*last].done)
		{
			const std::size_t at = open.top().second;
			open.pop();
			Entered& here = entered[at];
			if (here.done) { continue; }
			here.done = true;
			++looked;
			for (const Doorway& doorway : pieces[at].doorways)
			{
				Entered& next = entered[doorway.to];
				const Vector2f ahead = to - here.at;
				const float straight = (doorway.x - here.at.x) * ahead.x > 0.0f ? here.at.y + ahead.y * std::min(1.0f, (doorway.x - here.at.x) / ahead.x) : here.at.y;
				const Vector2f through{ doorway.x, std::clamp(straight, doorway.top, doorway.bottom) };
				const float length = here.length + lengthOf(through - here.at);
				if (next.done || length >= next.length) { continue; }
				next = { length, through, at, doorway, false };
				open.push({ length + lengthOf(to - through), doorway.to });
			}
		}
		countWork(Deed::Tiles, looked);
		if (!entered[*last].done) { return {}; }

		// Each doorway's two posts as one goes through it, left and right.
		struct Posts { Vector2f left; Vector2f right; };
		std::vector<Posts> posts{ { to, to } };
		for (std::size_t at = *last; at != *first; at = entered[at].from)
		{
			const Doorway& by = entered[at].by;
			const Vector2f top{ by.x, by.top };
			const Vector2f bottom{ by.x, by.bottom };
			const bool goesRight = pieces[at].left == by.x;
			posts.push_back(goesRight ? Posts{ top, bottom } : Posts{ bottom, top });
		}
		posts.push_back({ from, from });
		std::reverse(posts.begin(), posts.end());

		// Pulled tight: what can be gone to straight narrows with each doorway,
		// and where that closes the way turns about the post it closes on.
		std::vector<Vector2f> way{ from };
		std::size_t leftAt = 0;
		std::size_t rightAt = 0;
		Posts seen{ from, from };
		for (std::size_t i = 1; i < posts.size(); ++i)
		{
			const Vector2f apex = way.back();
			const Posts next = posts[i];
			if (crossOf(seen.right - apex, next.right - apex) <= 0.0f)
			{
				if (apex == seen.right || crossOf(seen.left - apex, next.right - apex) > 0.0f)
				{
					seen.right = next.right;
					rightAt = i;
				}
				else
				{
					way.push_back(seen.left);
					i = rightAt = leftAt;
					seen = { way.back(), way.back() };
					continue;
				}
			}
			if (crossOf(seen.left - apex, next.left - apex) >= 0.0f)
			{
				if (apex == seen.left || crossOf(seen.right - apex, next.left - apex) < 0.0f)
				{
					seen.left = next.left;
					leftAt = i;
				}
				else
				{
					way.push_back(seen.right);
					i = leftAt = rightAt;
					seen = { way.back(), way.back() };
					continue;
				}
			}
		}
		if (way.back() != to) { way.push_back(to); }
		return withEnds(start, way, end);
	}

	std::optional<Vector2f> MeshGround::toward(Vector2f from, Vector2f to) const
	{
		if (obstacles.clear(from, to)) { return straightOrBent(from, to, bend, obstacles); }
		const std::vector<Vector2f> ways = way(from, to);
		if (ways.size() < 3) { return std::nullopt; }
		return bentRound(from, ways[1], bend, obstacles);
	}
}
