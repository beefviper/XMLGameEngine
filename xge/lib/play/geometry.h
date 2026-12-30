// geometry.h
// XML Game Engine
// author: beefviper
// date: Oct 11, 2026

#pragma once

#include "game/types.h"

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <optional>
#include <string>
#include <vector>

namespace xge
{
	// Where things are, whether they touch, and where a touch or a verb sends
	// them, on plain numbers: a box is a top left and a size, and a velocity is
	// how far a thing goes in a second. Nothing here knows about Object, a
	// game file or a window library.

	struct Box
	{
		Vector2f position;
		Vector2f size;

		float left() const noexcept { return position.x; }
		float top() const noexcept { return position.y; }
		float right() const noexcept { return position.x + size.x; }
		float bottom() const noexcept { return position.y + size.y; }
		Vector2f middle() const noexcept { return position + size * 0.5f; }
	};

	// --- Touching. Every test answers with the edge of its *second* box that
	// the first touched; the first's own edge is opposite() of it.

	// Two boxes overlapping by more than an edge. The edge is the side the
	// first has gone into the least, the one that has only just been touched.
	std::optional<Edge> boxesOverlap(const Box& a, const Box& b) noexcept;

	// The circle that fills the box `circle` (its width the diameter) against
	// a box, by the box's nearest point to the circle's middle: so a ball can
	// pass the corner of a box its own box would clip. With the middle inside
	// the box, the edge is the side nearest to it.
	std::optional<Edge> circleOverlapsBox(const Box& circle, const Box& box) noexcept;

	// Two circles, each filling its box (its width the diameter), closer than
	// their two radii. The edge is the side of the second the first is
	// mostly toward, by the line between their middles.
	std::optional<Edge> circlesOverlap(const Box& a, const Box& b) noexcept;

	// The right test for the shapes: two circles as circles, a circle against
	// the other one's box, whichever way round, or two boxes.
	std::optional<Edge> shapesOverlap(const Box& a, bool aRound, const Box& b, bool bRound) noexcept;

	// When, within one step of motion, two shapes first touch.
	struct SweepHit
	{
		// How far through the step it happens: 0 is the start (they were
		// already touching), 1 is the end of the move.
		float time{};

		// The edge of the second shape that was hit.
		Edge edgeOfSecond{ Edge::Top };

		// Two boxes whose corners meet and no more: the move would take one
		// over the other's corner.
		bool corner{ false };
	};

	// Everything about a touch, worked out once, where it happens (see
	// contactOf), for every rule and verb that answers it to read.
	struct Contact
	{
		// The edge of the second shape that was touched; the first's is the
		// opposite one.
		Edge edgeOfSecond{ Edge::Top };

		// How far through the frame it happened: 0 its start, 1 its end.
		float time{};

		// Where on the screen the two meet.
		Vector2f point;

		// The way out of the second towards the first, one pixel long: across
		// a flat side, straight out of it; at a circle or a corner, along the
		// line through the point they meet.
		Vector2f normal;

		// Where along the touched side of each the point is, from 0 at its
		// left or top end to 1 at its right or bottom end.
		float alongSecond{};
		float alongFirst{};

		// How far into each other they are along the normal; 0 when they
		// have only just met.
		float depth{};
	};

	// The touch between two shapes as they are now, which have just been
	// found touching on that edge of the second, `time` through the frame.
	Contact contactOf(const Box& a, bool aRound, const Box& b, bool bRound, Edge edgeOfSecond, float time) noexcept;

	// One side's view of a touch: its own edge, the way out of what it
	// touched towards itself, and where along the other's side it touched.
	struct Touch
	{
		Edge edge{ Edge::Top };
		Vector2f point;
		Vector2f normal;
		float along{};
		float depth{};
		float time{};
		// Felt through another thing (a <knock> through a floor): that
		// thing's class; null for a touch itself.
		const std::string* through{ nullptr };
	};

	// A touch straight across the middle of that edge of one's own.
	Touch touchAcross(Edge edge) noexcept;

	// The touch as the first or the second of the pair sees it.
	Touch touchOfFirst(const Contact& contact) noexcept;
	Touch touchOfSecond(const Contact& contact) noexcept;

	// The way straight out of a side of a box: up out of its top.
	Vector2f outOf(Edge edge) noexcept;

	// Moves `a` by moveA and `b` by moveB over one step and finds the first
	// moment they touch, if they do at all, so a small or fast thing cannot
	// pass straight through a thin one between two frames. Two that already
	// overlap are a hit at time 0; two that merely touch and are moving apart
	// are not a hit.
	std::optional<SweepHit> sweepShapes(const Box& a, bool aRound, const Vector2f& moveA, const Box& b, bool bRound, const Vector2f& moveB) noexcept;

	// A first look before a sweep: the box a box covers over a whole step
	// (from where it starts to where it ends, with half a pixel to spare all
	// round), and whether two such meet. Two that do not can never touch in
	// that step; most pairs in a busy frame are far apart and stop here. A
	// box covered over part of the step is inside the one for all of it.
	Box sweptBox(const Box& box, const Vector2f& move) noexcept;
	inline bool boxesMeet(const Box& a, const Box& b) noexcept
	{
		return a.left() <= b.right() && b.left() <= a.right() && a.top() <= b.bottom() && b.top() <= a.bottom();
	}

	// Whether the point local (measured from the box's top left) is inside the
	// shape: a box, or the circle that fills it.
	bool solidShapeAt(const Vector2f& size, bool round, const Vector2f& local) noexcept;

	// Whether any pixel of the screen, taken at its middle, is solid in both
	// things where both cover it. solidA and solidB are asked about a point
	// measured from their own box's top left (see solidShapeAt; a picture
	// answers from its pixels).
	template <typename SolidA, typename SolidB>
	bool pixelsOverlapAt(const Box& a, SolidA solidA, const Box& b, SolidB solidB)
	{
		// Only the stretch of screen both of them cover needs looking at.
		const int left = static_cast<int>(std::floor(std::max(a.left(), b.left())));
		const int top = static_cast<int>(std::floor(std::max(a.top(), b.top())));
		const int right = static_cast<int>(std::ceil(std::min(a.right(), b.right())));
		const int bottom = static_cast<int>(std::ceil(std::min(a.bottom(), b.bottom())));

		for (int y = top; y < bottom; ++y)
		{
			for (int x = left; x < right; ++x)
			{
				const Vector2f point{ static_cast<float>(x) + 0.5f, static_cast<float>(y) + 0.5f };
				if (solidA(point - a.position) && solidB(point - b.position))
				{
					return true;
				}
			}
		}

		return false;
	}

	// The pixels of one thing round a point: how many are solid, their middle,
	// and the way they lie (found by pixelContactAt).
	struct PixelSpread
	{
		float count{};
		Vector2f middle;
		Vector2f along{ 1.0f, 0.0f };  // the way they stretch furthest, one pixel long
		float stretch{};                // how much further they stretch that way than across (1: not at all)
		float reach{};                  // how far they spread that way (a standard deviation, in pixels)
	};

	// Of the solid pixels of a thing within `radius` of `point` (solid
	// answering points measured from its box's top left): how they lie.
	template <typename Solid>
	PixelSpread pixelSpreadAt(const Box& box, Solid solid, const Vector2f& point, int radius)
	{
		PixelSpread spread;
		Vector2f sum;
		std::vector<Vector2f> found;
		for (int dy = -radius; dy <= radius; ++dy)
		{
			for (int dx = -radius; dx <= radius; ++dx)
			{
				if (dx * dx + dy * dy > radius * radius) { continue; }
				const Vector2f at{ std::floor(point.x) + static_cast<float>(dx) + 0.5f, std::floor(point.y) + static_cast<float>(dy) + 0.5f };
				const Vector2f local = at - box.position;
				if (local.x < 0 || local.y < 0 || local.x >= box.size.x || local.y >= box.size.y || !solid(local)) { continue; }
				found.push_back(at);
				sum += at;
			}
		}
		spread.count = static_cast<float>(found.size());
		if (found.empty()) { return spread; }
		spread.middle = sum * (1.0f / spread.count);

		float xx = 0.0f;
		float yy = 0.0f;
		float xy = 0.0f;
		for (const Vector2f& at : found)
		{
			const Vector2f d = at - spread.middle;
			xx += d.x * d.x;
			yy += d.y * d.y;
			xy += d.x * d.y;
		}
		xx /= spread.count;
		yy /= spread.count;
		xy /= spread.count;

		// The two ways the pixels spread (the eigenvalues of their spread), and
		// the angle of the wider one.
		const float half = (xx + yy) / 2.0f;
		const float apart = std::sqrt(((xx - yy) / 2.0f) * ((xx - yy) / 2.0f) + xy * xy);
		const float angle = 0.5f * std::atan2(2.0f * xy, xx - yy);
		spread.along = { std::cos(angle), std::sin(angle) };
		// A pixel is a square, not a point: a twelfth of a pixel each way.
		constexpr float pixel = 1.0f / 12.0f;
		spread.stretch = (half + apart + pixel) / (half - apart + pixel);
		spread.reach = std::sqrt(half + apart);
		return spread;
	}

	// Where two pixel-tested things that touch meet, and the way the
	// surface there faces, out of the second towards the first: the
	// surface is whichever of the two lies flattest round the point (a line
	// drawn, a wall's side), the other only telling which way out is. False
	// when no pixels of the two meet, or nothing faces any way (a point
	// on a point); the box's answer stands then.
	template <typename SolidA, typename SolidB>
	bool pixelContactAt(const Box& a, SolidA solidA, const Box& b, SolidB solidB, Vector2f& point, Vector2f& normal)
	{
		// Where they meet: the middle of the pixels solid in both, or, as they
		// only just touch, of the first's pixels beside one of the second's.
		const int left = static_cast<int>(std::floor(std::max(a.left(), b.left()))) - 1;
		const int top = static_cast<int>(std::floor(std::max(a.top(), b.top()))) - 1;
		const int right = static_cast<int>(std::ceil(std::min(a.right(), b.right()))) + 1;
		const int bottom = static_cast<int>(std::ceil(std::min(a.bottom(), b.bottom()))) + 1;
		const auto solidIn = [](const Box& box, auto& solid, const Vector2f& at)
		{
			const Vector2f local = at - box.position;
			return local.x >= 0 && local.y >= 0 && local.x < box.size.x && local.y < box.size.y && solid(local);
		};
		Vector2f both;
		float bothCount = 0.0f;
		Vector2f beside;
		float besideCount = 0.0f;
		for (int y = top; y < bottom; ++y)
		{
			for (int x = left; x < right; ++x)
			{
				const Vector2f at{ static_cast<float>(x) + 0.5f, static_cast<float>(y) + 0.5f };
				if (!solidIn(a, solidA, at)) { continue; }
				if (solidIn(b, solidB, at)) { both += at; bothCount += 1.0f; continue; }
				if (bothCount > 0.0f) { continue; }
				for (const Vector2f& step : { Vector2f{ 1, 0 }, Vector2f{ -1, 0 }, Vector2f{ 0, 1 }, Vector2f{ 0, -1 } })
				{
					if (solidIn(b, solidB, at + step)) { beside += at; besideCount += 1.0f; break; }
				}
			}
		}
		if (bothCount > 0.0f) { point = both * (1.0f / bothCount); }
		else if (besideCount > 0.0f) { point = beside * (1.0f / besideCount); }
		else { return false; }

		constexpr int radius = 4;
		const PixelSpread first = pixelSpreadAt(a, solidA, point, radius);
		const PixelSpread second = pixelSpreadAt(b, solidB, point, radius);
		const Vector2f apart = first.middle - second.middle;

		// The surface lies flat across the point, both ways along it: it faces
		// across itself. Nothing does (a corner, the end of a line, a point on
		// a point): out of the second's middle there towards the first's.
		constexpr float flat = 1.5f;
		const PixelSpread& surface = second.stretch >= first.stretch ? second : first;
		const Vector2f off = point - surface.middle;
		const bool across = std::abs(dotOf(off, surface.along)) < 0.5f * surface.reach;
		Vector2f out;
		if (surface.stretch < flat || surface.count < 3.0f || !across)
		{
			if (lengthOf(apart) < 0.01f) { return false; }
			out = apart;
		}
		else
		{
			out = { -surface.along.y, surface.along.x };
			const float side = dotOf(out, apart);
			if (std::abs(side) < 0.0001f) { return false; }
			if (side < 0.0f) { out = out * -1.0f; }
		}
		normal = out * (1.0f / lengthOf(out));
		return true;
	}

	// The side of the second thing that something moving by `relative`
	// against it comes in through, by whichever way it is mostly going.
	Edge edgeFromMotion(const Vector2f& relative) noexcept;

	// After the boxes of two pixel-tested things have been found to touch at
	// `boxTime` through a step (sweepShapes), walks the rest of the step, half
	// a pixel of the longer way at a time, until touchesAt(time) says the
	// pixels themselves touch, then narrows it down; the hit's edge comes from
	// the motion. `relative` is the first's move less the second's.
	template <typename TouchesAt>
	std::optional<SweepHit> firstPixelHit(const Vector2f& relative, float boxTime, TouchesAt touchesAt)
	{
		const float reach = std::max(std::abs(relative.x), std::abs(relative.y)) * (1.0f - boxTime);
		const int steps = std::max(1, static_cast<int>(std::ceil(reach / 0.5f)));

		float previous = boxTime;
		for (int i = 0; i <= steps; ++i)
		{
			const float time = boxTime + (1.0f - boxTime) * static_cast<float>(i) / static_cast<float>(steps);

			if (touchesAt(time))
			{
				// Somewhere between the last look (clear) and this one.
				float low = previous;
				float high = time;
				for (int refine = 0; refine < 8 && i > 0; ++refine)
				{
					const float middle = (low + high) / 2;
					if (touchesAt(middle)) { high = middle; } else { low = middle; }
				}

				return SweepHit{ high, edgeFromMotion(relative) };
			}

			previous = time;
		}

		return std::nullopt;
	}

	// When, within one step, two things first touch, whatever they are tested
	// by: two already touching are a hit at 0, by their shapes, and, when
	// `pixels` (either is tested pixel by pixel), by their pixels too, solidA
	// and solidB saying which are solid (see pixelsOverlapAt); otherwise the
	// sweep of their shapes, and, with pixels, the walk on from where their
	// boxes first meet to where pixels of both do (firstPixelHit).
	template <typename SolidA, typename SolidB>
	std::optional<SweepHit> sweepThings(const Box& a, bool aRound, SolidA solidA, const Vector2f& moveA,
		const Box& b, bool bRound, SolidB solidB, const Vector2f& moveB, bool pixels)
	{
		if (const std::optional<Edge> edge = shapesOverlap(a, aRound, b, bRound))
		{
			if (!pixels || pixelsOverlapAt(a, solidA, b, solidB))
			{
				return SweepHit{ 0.0f, *edge };
			}
		}

		const std::optional<SweepHit> boxHit = sweepShapes(a, aRound, moveA, b, bRound, moveB);

		// The boxes never touched: nor did any pixels. They did, and pixels are
		// what counts: they may yet not, or only later in the step.
		if (!boxHit || !pixels)
		{
			return boxHit;
		}

		return firstPixelHit(moveA - moveB, boxHit->time, [&](float time)
			{
				return pixelsOverlapAt(Box{ a.position + moveA * time, a.size }, solidA, Box{ b.position + moveB * time, b.size }, solidB);
			});
	}

	// What a sweep says of a pair through what is left of a frame: when it
	// first touches (`hit`), or that it does not; `far` when it cannot touch
	// at all until a reaction changes one of the two (they are too far apart).
	struct PairSweep
	{
		std::optional<SweepHit> hit;
		bool far{ false };
	};

	// The pairs of a frame whose touches are still looked for, as one that
	// moves things keeps them: the far ones sleep until a reaction changes
	// one of their two. Handed on from frame to frame, so that the lists are
	// made once.
	struct SweepLists
	{
		std::vector<std::size_t> awake;   // in the order the pairs were given
		std::vector<char> asleep;
		// Every pair each thing is in: pairsOf[first[thing]] to
		// pairsOf[first[thing + 1]].
		std::vector<std::size_t> first;
		std::vector<std::size_t> pairsOf;
		std::vector<std::size_t> filled;
		std::vector<std::size_t> changed; // the things the last reaction changed
		std::vector<std::size_t> woken;   // the pairs it woke, in order
		std::vector<std::size_t> merged;

		// All awake: each pair names its things by index, .i and .j, of `things` in all.
		template <typename Pair>
		void begin(const std::vector<Pair>& pairs, std::size_t things)
		{
			awake.resize(pairs.size());
			for (std::size_t p = 0; p < pairs.size(); ++p) { awake[p] = p; }
			asleep.assign(pairs.size(), 0);

			first.assign(things + 1, 0);
			for (const Pair& pair : pairs)
			{
				++first[pair.i + 1];
				++first[pair.j + 1];
			}
			for (std::size_t thing = 0; thing < things; ++thing) { first[thing + 1] += first[thing]; }
			pairsOf.resize(first.back());
			filled.assign(first.begin(), first.end() - 1);
			for (std::size_t p = 0; p < pairs.size(); ++p)
			{
				pairsOf[filled[pairs[p].i]++] = p;
				pairsOf[filled[pairs[p].j]++] = p;
			}
		}

		// So many pairs, all awake, whose things are known elsewhere.
		void beginLinked(std::size_t pairs)
		{
			awake.resize(pairs);
			for (std::size_t p = 0; p < pairs; ++p) { awake[p] = p; }
			asleep.assign(pairs, 0);
		}

		// Those `stays` does not hold for sleep.
		template <typename Stays>
		void keepAwake(Stays stays)
		{
			std::size_t kept = 0;
			for (const std::size_t p : awake)
			{
				if (stays(p)) { awake[kept++] = p; }
				else { asleep[p] = 1; }
			}
			awake.resize(kept);
		}

		// The pair has reacted: it is out for the rest of the frame.
		void done(std::size_t p) { awake.erase(std::find(awake.begin(), awake.end(), p)); }

		// What the reaction changed may now meet what it was far from.
		void wake();
		// The `woken` are awake again, among the others by comesBefore.
		template <typename Before>
		void rouse(Before comesBefore)
		{
			if (woken.empty()) { return; }
			std::sort(woken.begin(), woken.end(), comesBefore);
			merged.resize(awake.size() + woken.size());
			std::merge(awake.begin(), awake.end(), woken.begin(), woken.end(), merged.begin(), comesBefore);
			awake.swap(merged);
			std::sort(woken.begin(), woken.end());
		}
		bool isWoken(std::size_t p) const { return std::binary_search(woken.begin(), woken.end(), p); }
	};

	// One frame's move, as the engine plays it (playOneFrame): not in one
	// jump, but from touch to touch. Of `pairs`, the two things in each that
	// may touch, in order (each pair names its things by index, .i and .j,
	// of `things` in all), sweep(pair, left) says when, through what is left
	// of the frame, they would first touch (none: they would not, or sit
	// this out); the earliest anywhere is found, advanceTo(played) moves
	// everything to that far through the frame (0 its start, 1 its end),
	// react(pair, edgeOfSecond, played, changed) runs that pair's rules and
	// adds to `changed` every thing it moved, turned, resized, showed or
	// hid, and the rest of the frame carries on from there with whatever
	// velocities the rules left behind. A ball that hits a brick a third of
	// the way through its move spends the other two thirds heading back.
	// Each pair reacts at most once a frame, which also bounds the loop; on a
	// tie the pair first in `pairs` goes first, though a touch along a side
	// goes before one at a corner: of two tiles side by side, the one a
	// walker is under stops it, and then the corner of the next is not in
	// its way. react is also told how far
	// through the frame the touch came (`played`, as advanceTo was).
	//
	// A pair found far apart is not swept again until a reaction changes one
	// of its two (what is left of the frame only gets shorter), so a busy
	// frame with many reactions sweeps only the pairs near each other again.
	template <typename Pair, typename Sweep, typename Advance, typename React, typename Wake>
	void playFrame(const std::vector<Pair>& pairs, SweepLists& lists, Sweep sweep, Advance advanceTo, React react, Wake wake)
	{
		float played = 0.0f;
		for (std::size_t reactions = 0; reactions <= pairs.size() && played < 1.0f; ++reactions)
		{
			const float left = 1.0f - played;

			std::optional<std::size_t> next;
			SweepHit nextHit;
			lists.keepAwake([&](std::size_t p)
			{
				const PairSweep swept = sweep(pairs[p], left);
				if (swept.far) { return false; }
				if (swept.hit && (!next || swept.hit->time < nextHit.time || (swept.hit->time == nextHit.time && nextHit.corner && !swept.hit->corner)))
				{
					next = p;
					nextHit = *swept.hit;
				}
				return true;
			});

			if (!next)
			{
				break;
			}

			const float step = nextHit.time * left;
			played += step;
			advanceTo(played);
			lists.done(*next);

			lists.changed.clear();
			react(pairs[*next], nextHit.edgeOfSecond, played, lists.changed);
			wake(1.0f - played);
		}

		advanceTo(1.0f);
	}

	// --- The window's edges.

	// Whether the thing has gone past that edge of a window `window` big,
	// which is when its rules about the edge run.
	bool pastWindowEdge(const Box& thing, const Vector2f& window, Edge edge) noexcept;

	// How far through `move` (0 to 1) a thing not yet past that edge first
	// meets that side of the window, going out; none when the move does not
	// take it there.
	std::optional<float> timeToWindowEdge(const Box& thing, const Vector2f& move, const Vector2f& window, Edge edge) noexcept;

	// Whether all of the box is inside the window: where a hop may land.
	bool insideWindow(const Box& at, const Vector2f& window) noexcept;

	// --- What the verbs do. `edge` is always the thing's own edge that was
	// touched (of itself, at the window, or against another thing).

	// <bounce /> off a screen edge: heading away from that edge, at `share`
	// of the speed it came at (along that way only); one already heading
	// away keeps on.
	Vector2f bounced(const Vector2f& velocity, Edge edge, float share = 1.0f) noexcept;

	// <deflect>: away from `other` at the same speed, at an angle set by where
	// it hit. How far the mover's middle is from the middle of the touched
	// side, as a share of half that side's length (-1 at one end, 1 at the
	// other, held there past the ends), times maxDegrees, is the angle away
	// from straight back out, towards the end it hit nearer to: off a Volley
	// paddle's top half the ball goes back up, off its bottom half down.
	Vector2f deflected(const Vector2f& velocity, const Box& mover, const Box& other, Edge edge, float maxDegrees) noexcept;

	// <knock>: two things meeting along `way` (one pixel long, from the
	// first towards the second), going at those velocities, with those
	// masses (0: one that does not move), share out what they carry along
	// that line as things that bounce `bounce` (0 to 1) do; across it each
	// keeps its own. None when they are not coming together. Closing slower
	// than `settle`, they do not bounce at all (a share up to 1): what lies
	// on a surface under its own pull settles there instead of hopping (see
	// settleSpeed).
	struct Knocked
	{
		Vector2f first;
		Vector2f second;
	};
	std::optional<Knocked> knockedApart(const Vector2f& first, float firstMass, const Vector2f& second, float secondMass, const Vector2f& way, float bounce, float settle = 0.0f) noexcept;

	// How slowly something pulled by `acceleration` must meet a surface
	// lying across `way` (from it into the surface) to settle on it rather
	// than bounce: as fast as four frames of its pull into that surface. A
	// ball resting on a slope only ever meets it that slowly; one meeting a
	// surface its pull does not press it into (a walker meeting a wall)
	// always bounces. A frame is `step` seconds, and never counted shorter
	// than a sixtieth.
	float settleSpeed(const Vector2f& acceleration, const Vector2f& way, float step) noexcept;

	// Whether `thing` rests against that side of `base`: up to a pixel
	// from it, and overlapping it along it (a walker standing on a floor
	// tile rests against its top).
	bool restsAgainst(const Box& thing, const Box& base, Edge side) noexcept;

	// What carries it out through that edge of its own stops; the rest of
	// its velocity is kept.
	void stopGoingOut(Vector2f& velocity, Edge edge) noexcept;

	// <stick />: pushed back inside the window on the touched edge's own axis,
	// losing only the velocity carrying it into the edge; the other way it
	// keeps going, so a thing pressed against the floor still slides.
	void stickInside(Vector2f& position, Vector2f& velocity, const Vector2f& size, const Vector2f& window, Edge edge) noexcept;

	// <wrap />: once the thing has gone right off the window through that
	// edge, and is still heading that way, in again from the opposite side,
	// one window and one of its own sizes along, so things spaced along a lane
	// stay spaced. Until it has gone completely it slides out as normal.
	void wrapAround(Vector2f& position, const Vector2f& size, const Vector2f& heading, const Vector2f& window, Edge edge) noexcept;

	// <land />: coming down onto the top of `other` (its own bottom edge
	// touched, not going up, not on a ladder) it stands there: put on the top,
	// its fall stopped, and the answer is yes. Any other touch does nothing,
	// so a platform can be walked past and jumped up through.
	bool landOn(Vector2f& position, Vector2f& velocity, const Vector2f& size, const Box& other, Edge edge, bool climbing) noexcept;

	// <jump>: the speed up that, under a pull of `pull` a second, rises
	// `height`: v * v = 2 * pull * height.
	float jumpSpeed(float pull, float height) noexcept;

	// A distance one of the four ways: a <hop>'s whole way.
	Vector2f stepToward(Direction direction, float distance) noexcept;

	// The way of the four nearest to `way`: the axis it goes further along.
	Direction directionOf(const Vector2f& way) noexcept;

	// The way from one point to another, one pixel long; none at the point.
	std::optional<Vector2f> wayTo(const Vector2f& from, const Vector2f& to) noexcept;

	// Of the eight ways (across, up or down, or a true diagonal), one pixel
	// long, the one `apart` lies along to within `within` pixels: straight
	// across when it is that near level, up or down when that near above or
	// below, a diagonal when its two halves differ by no more. None when it
	// lies along none, or is no way at all.
	std::optional<Vector2f> linedUp(const Vector2f& apart, float within) noexcept;

	// A <heading> (degrees clockwise from straight up) as a way one pixel
	// long, and back.
	Vector2f ahead(float heading) noexcept;
	// The same whatever table the game has.
	Vector2f exactlyAhead(float heading) noexcept;
	float headingOf(const Vector2f& way) noexcept;

	// How far to turn from one heading to another by the shorter way:
	// from -180 up to 180 degrees, clockwise more.
	float turnBetween(float from, float to) noexcept;

	// <seek>: `velocity` turned toward `way` by at most `degrees`, at the
	// same speed. Still, it stays still.
	Vector2f turnedToward(const Vector2f& velocity, const Vector2f& way, float degrees) noexcept;

	// <chase>: straight from `from` at `to` at `speed`, or, within stopWithin
	// of it, still. A step of `t` that would take it nearer goes only as far
	// as stopWithin. The way it set off, one pixel long, if it did.
	std::optional<Vector2f> chase(const Vector2f& from, const Vector2f& to, float speed, float stopWithin, float t, Vector2f& velocity) noexcept;

	// Whether a climber is at a ladder: its middle over it, and its feet
	// between the ladder's top and bottom (half a pixel either way).
	bool atLadder(const Box& climber, const Box& ladder) noexcept;

	// One step at a ladder (<climb>), `step` the speed the keys held climb
	// at (up below 0), `t` the step's length. Off it, it gets on only from
	// the ground, lined up with the ladder's middle. On it, its feet stay
	// between the ends; at an end, going on, it gets off unless it holds
	// there (`holdTop`, `holdBottom`: nothing to stand on). The step is its
	// velocity, so it touches what it passes. The answer is whether it was
	// on the ladder this frame (`climbing` says whether it still is).
	bool climbLadder(Vector2f& position, Vector2f& velocity, const Vector2f& size, float step, float t, bool& climbing, bool grounded, const Box& ladder,
		bool holdTop, bool holdBottom) noexcept;

	// --- Shots (<fire>), at the projectile's own speed.

	struct Shot
	{
		Vector2f position;
		Vector2f velocity;
	};

	// Along an aim (one pixel long), from the shooter's middle, just clear of it.
	Shot shotAlong(const Box& shooter, const Vector2f& shotSize, const Vector2f& aim, float speed) noexcept;

	// Along a heading, from the shooter's middle, out by half its longer side.
	Shot shotAhead(const Box& shooter, const Vector2f& shotSize, float heading, float speed) noexcept;

	// From the shooter's top, the shot's middle over the shooter's, so a thin
	// shot leaves the middle of the gun (the shot keeps its own velocity).
	Vector2f shotFromTop(const Box& shooter, const Vector2f& shotSize) noexcept;

	// --- Paths (<paths>, <follow>).

	// A leg from here to `chord` away that turns through `bend` degrees on
	// the way (clockwise more; 0 straight), as an arc of a circle: how long
	// it is, and where `fraction` of the way along it is, from its start.
	float legLength(const Vector2f& chord, float bend) noexcept;
	Vector2f alongLeg(const Vector2f& chord, float bend, float fraction) noexcept;
}
