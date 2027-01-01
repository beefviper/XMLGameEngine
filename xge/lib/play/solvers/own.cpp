// own.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#include "play/solvers/own.h"

#include <algorithm>
#include <cmath>
#include <utility>

namespace xge
{
	namespace
	{
		constexpr double kPi = 3.14159265358979323846;

		// Two this near are looked at, and kept from going into each other
		// before they have: what is fast is not seen too late.
		constexpr double kNear = 4.0;
		// As near as this over one another they lie flush, whatever is beside
		// them: what slides along a row of boxes does not catch on their sides.
		constexpr double kFlush = 0.5;
		// Two may overlap by this much, so that what lies on another keeps
		// touching it.
		constexpr double kOverlap = 0.1;
		// What overlaps more is pushed out no faster than this.
		constexpr double kPushOut = 300.0;
		// Nor is what was pulled from its tie drawn back faster than this.
		constexpr double kPullIn = 3000.0;
		// Firmly: how much of what it is out by comes back in a step.
		constexpr double kShare = 0.2;
		// By places a tie comes back by this much a sweep: all at once it would
		// pull as hard as a <holds> ever allows, for a tenth of a pixel.
		constexpr double kTieShare = 0.1;
		// A push too small to move anything.
		constexpr double kLightly = 1e-9;
		// What is firm needs more room to lie in than what is soft.
		constexpr double kFirmOverlap = 0.5;
		// Slower than this for half a second, a heap goes to sleep.
		constexpr double kStill = 4.0;
		constexpr double kSoonAsleep = 0.5;
		// For two that say nothing of it.
		constexpr double kFriction = 0.5;

		double dot(Spot a, Spot b) noexcept { return a.x * b.x + a.y * b.y; }
		double cross(Spot a, Spot b) noexcept { return a.x * b.y - a.y * b.x; }
		Spot across(double spin, Spot arm) noexcept { return { -spin * arm.y, spin * arm.x }; }
		double lengthOf(Spot way) noexcept { return std::sqrt(dot(way, way)); }

		struct Turn
		{
			double cosine;
			double sine;
			explicit Turn(double angle) noexcept : cosine(std::cos(angle)), sine(std::sin(angle)) {}
			explicit Turn(Spot facing) noexcept : cosine(facing.x), sine(facing.y) {}
			Spot operator()(Spot way) const noexcept { return { cosine * way.x - sine * way.y, sine * way.x + cosine * way.y }; }
			Spot back(Spot way) const noexcept { return { cosine * way.x + sine * way.y, cosine * way.y - sine * way.x }; }
		};

		// A push that gives way like a spring: `bounces` a second, so damped
		// that it never swings back.
		struct Softness
		{
			double speed{};    // of what it is out by, a second
			double mass{ 1.0 };
			double lag{};
		};
		Softness softness(double bounces, double damping, double step) noexcept
		{
			if (bounces <= 0.0) { return {}; }
			const double rate = 2.0 * kPi * bounces;
			const double stiff = 2.0 * damping + step * rate;
			const double give = step * rate * stiff;
			return { rate / stiff, give / (1.0 + give), 1.0 / (1.0 + give) };
		}

		Spot speedAt(const Solid& solid, Spot arm) noexcept { return solid.velocity + across(solid.spin, arm); }

		// A push on the second, and as much back on the first.
		void push(Solid& first, Spot firstArm, Solid& second, Spot secondArm, Spot by) noexcept
		{
			if (!first.asleep)
			{
				first.velocity = first.velocity - by * first.lightness;
				first.spin -= first.turnability * cross(firstArm, by);
			}
			if (!second.asleep)
			{
				second.velocity = second.velocity + by * second.lightness;
				second.spin += second.turnability * cross(secondArm, by);
			}
		}

		double lightnessOf(const Solid& solid) noexcept { return solid.asleep ? 0.0 : solid.lightness; }
		double turnabilityOf(const Solid& solid) noexcept { return solid.asleep ? 0.0 : solid.turnability; }

		// How much speed a push of one that way gives the two between them.
		double giveOf(const Solid& first, Spot firstArm, const Solid& second, Spot secondArm, Spot way) noexcept
		{
			const double one = cross(firstArm, way);
			const double other = cross(secondArm, way);
			return lightnessOf(first) + lightnessOf(second) + turnabilityOf(first) * one * one + turnabilityOf(second) * other * other;
		}

		bool flush(double out) noexcept { return out > -kFlush && out < kFlush; }

		// The side of `shape` that `other` is furthest out of, and how far; but
		// one across the way they are pulled, `down`, that it lies flush with.
		struct Side
		{
			std::size_t from{};
			double out{};
		};
		Side furthestSide(const std::vector<Spot>& shape, const std::vector<Spot>& other, Spot down = {}) noexcept
		{
			Side best{ 0, -1e30 };
			std::optional<Side> lies;
			for (std::size_t k = 0; k < shape.size(); ++k)
			{
				const Spot side = shape[(k + 1) % shape.size()] - shape[k];
				const Spot way = Spot{ side.y, -side.x } * (1.0 / lengthOf(side));
				double least = 1e30;
				for (const Spot& corner : other) { least = std::min(least, dot(corner - shape[k], way)); }
				if (least > best.out) { best = { k, least }; }
				if (flush(least) && std::abs(dot(way, down)) > 0.7) { lies = Side{ k, least }; }
			}
			return lies.value_or(best);
		}

		std::vector<Spot>& placed(const Solid& solid, std::vector<Spot>& into)
		{
			const Turn turn(solid.angle);
			into.clear();
			for (const Spot& corner : solid.corners) { into.push_back(solid.at + turn(corner)); }
			return into;
		}
	}

	// How two solids touch, or are about to: the way apart and up to two points
	// of it. False when they are further apart than kNear.
	bool OwnSolver::touch(const Solid& first, const Solid& second, Touching& into)
	{
		const auto add = [&](int corner, Spot onFirst, Spot onSecond)
		{
			Point& point = into.point[into.points++];
			point = {};
			point.corner = corner;
			point.fresh = true;
			point.onFirst = Turn(first.angle).back(onFirst - first.at);
			point.onSecond = Turn(second.angle).back(onSecond - second.at);
		};
		into.points = 0;

		static thread_local std::vector<Spot> firstRoom;
		static thread_local std::vector<Spot> secondRoom;

		if (first.corners.empty() && second.corners.empty())
		{
			const Spot apart = second.at - first.at;
			const double far = lengthOf(apart);
			if (far - first.radius - second.radius > kNear) { return false; }
			into.normal = far > 1e-9 ? apart * (1.0 / far) : Spot{ 0.0, -1.0 };
			add(0, first.at + into.normal * first.radius, second.at - into.normal * second.radius);
			return true;
		}

		if (first.corners.empty() || second.corners.empty())
		{
			const bool roundFirst = first.corners.empty();
			const Solid& ball = roundFirst ? first : second;
			const std::vector<Spot>& shape = placed(roundFirst ? second : first, firstRoom);
			const Side side = furthestSide(shape, { ball.at });
			if (side.out - ball.radius > kNear) { return false; }
			const Spot from = shape[side.from];
			const Spot along = shape[(side.from + 1) % shape.size()] - from;
			const double share = std::clamp(dot(ball.at - from, along) / dot(along, along), 0.0, 1.0);
			const Spot nearest = from + along * share;
			const Spot apart = ball.at - nearest;
			const double far = lengthOf(apart);
			// With its middle inside, out of the nearest side.
			const Spot out = side.out > 0.0 && far > 1e-9 ? apart * (1.0 / far) : Spot{ along.y, -along.x } * (1.0 / lengthOf(along));
			if (side.out > 0.0 && far - ball.radius > kNear) { return false; }
			into.normal = roundFirst ? out * -1.0 : out;
			const Spot rim = ball.at - out * ball.radius;
			if (roundFirst) { add(0, rim, nearest); }
			else { add(0, nearest, rim); }
			return true;
		}

		const std::vector<Spot>& one = placed(first, firstRoom);
		const std::vector<Spot>& other = placed(second, secondRoom);
		const Spot pulled = first.movable() ? first.pull : second.pull;
		const double pull = lengthOf(pulled);
		const Spot down = pull > 0.0 ? pulled * (1.0 / pull) : Spot{};
		const Side ofFirst = furthestSide(one, other, down);
		if (ofFirst.out > kNear) { return false; }
		const Side ofSecond = furthestSide(other, one, down);
		if (ofSecond.out > kNear) { return false; }

		// The first's side unless the second's is clearly better, so that two
		// lying flat do not change over from step to step.
		const bool bySecond = ofSecond.out > ofFirst.out + 0.01;
		const std::vector<Spot>& flat = bySecond ? other : one;
		const std::vector<Spot>& met = bySecond ? one : other;
		const std::size_t side = bySecond ? ofSecond.from : ofFirst.from;
		const Spot from = flat[side];
		const Spot whole = flat[(side + 1) % flat.size()] - from;
		const double length = lengthOf(whole);
		const Spot along = whole * (1.0 / length);
		const Spot out{ along.y, -along.x };

		// The side of the other that faces it most, cut to what lies over it.
		std::size_t facing = 0;
		double least = 1e30;
		for (std::size_t k = 0; k < met.size(); ++k)
		{
			const Spot edge = met[(k + 1) % met.size()] - met[k];
			const double faces = dot(Spot{ edge.y, -edge.x } * (1.0 / lengthOf(edge)), out);
			if (faces < least)
			{
				least = faces;
				facing = k;
			}
		}
		const Spot a = met[facing];
		const Spot b = met[(facing + 1) % met.size()];
		const double startsAt = dot(a - from, along);
		const double endsAt = dot(b - from, along);
		if ((startsAt < 0.0 && endsAt < 0.0) || (startsAt > length && endsAt > length)) { return false; }
		const auto cut = [&](double where) { return a + (b - a) * ((where - startsAt) / (endsAt - startsAt)); };
		const Spot ends[2]{ startsAt < 0.0 ? cut(0.0) : startsAt > length ? cut(length) : a, endsAt < 0.0 ? cut(0.0) : endsAt > length ? cut(length) : b };

		into.normal = bySecond ? out * -1.0 : out;
		for (int k = 0; k < 2; ++k)
		{
			const double apart = dot(ends[k] - from, out);
			if (apart > kNear) { continue; }
			const Spot foot = ends[k] - out * apart;
			const int corner = static_cast<int>(((side * 64 + facing) * 2 + (bySecond ? 1 : 0)) * 2) + k;
			if (bySecond) { add(corner, ends[k], foot); }
			else { add(corner, foot, ends[k]); }
		}
		return into.points > 0;
	}

	std::size_t OwnSolver::indexOf(std::uint64_t id) const noexcept
	{
		const auto found = std::lower_bound(known.begin(), known.end(), id, [](const Known& one, std::uint64_t wanted) { return one.id < wanted; });
		return found != known.end() && found->id == id ? found->index : kNone;
	}

	void OwnSolver::forget() noexcept
	{
		touches.clear();
		stood.clear();
		struck.clear();
		standing.clear();
	}

	bool OwnSolver::stands(std::uint64_t id) const noexcept
	{
		return std::find(standing.begin(), standing.end(), id) != standing.end();
	}

	void OwnSolver::wake(std::vector<Solid>& solids, std::uint64_t heap)
	{
		for (Solid& solid : solids)
		{
			if (!solid.asleep || solid.heap != heap) { continue; }
			solid.asleep = false;
			solid.quiet = 0.0;
		}
	}

	// What sleeps wakes when it was moved, pushed or pulled another way, or when
	// what it lies on or is tied to was, or is gone.
	void OwnSolver::wakeDisturbed(std::vector<Solid>& solids, const std::vector<Bond>& bonds)
	{
		for (Solid& solid : solids)
		{
			if (solid.asleep && (solid.disturbed || solid.pull != solid.pullAsleep || solid.velocity != Spot{} || solid.spin != 0.0)) { wake(solids, solid.heap); }
		}
		const auto stirs = [&](std::size_t index)
		{
			if (index == kNone) { return true; }
			const Solid& solid = solids[index];
			if (solid.movable()) { return solid.disturbed; }
			if (solid.velocity != Spot{} || solid.spin != 0.0 || solid.flow != Spot{}) { return true; }
			const auto was = std::lower_bound(stood.begin(), stood.end(), solid.id, [](const Stood& one, std::uint64_t wanted) { return one.id < wanted; });
			return was == stood.end() || was->id != solid.id || was->at != solid.at || was->angle != solid.angle;
		};
		const auto wakeBy = [&](std::uint64_t firstId, std::uint64_t secondId)
		{
			const std::size_t first = indexOf(firstId);
			const std::size_t second = indexOf(secondId);
			if (first != kNone && solids[first].asleep && stirs(second)) { wake(solids, solids[first].heap); }
			if (second != kNone && solids[second].asleep && stirs(first)) { wake(solids, solids[second].heap); }
		};
		for (const Touching& each : touches) { wakeBy(each.firstId, each.secondId); }
		for (const Bond& bond : bonds) { wakeBy(bond.first, bond.second); }
		std::erase_if(touches, [&](const Touching& each)
		{
			const std::size_t first = indexOf(each.firstId);
			const std::size_t second = indexOf(each.secondId);
			return first == kNone || second == kNone || solids[first].placed || solids[second].placed;
		});
	}

	// Every two near enough to touch, in the order of their ids, each point that
	// met in the last small step going on from the push it had.
	void OwnSolver::findTouches(std::vector<Solid>& solids, const std::vector<Bond>& bonds)
	{
		covers.resize(solids.size());
		for (std::size_t i = 0; i < solids.size(); ++i)
		{
			const Solid& solid = solids[i];
			Spot low = solid.at;
			Spot high = solid.at;
			const Turn turn(facing[i]);
			for (const Spot& corner : solid.corners)
			{
				const Spot at = solid.at + turn(corner);
				low = { std::min(low.x, at.x), std::min(low.y, at.y) };
				high = { std::max(high.x, at.x), std::max(high.y, at.y) };
			}
			const double more = solid.radius + kNear * 0.5;
			covers[i] = { low.x - more, low.y - more, high.x + more, high.y + more };
		}
		if (this->across.size() != solids.size())
		{
			this->across.resize(solids.size());
			for (std::size_t i = 0; i < solids.size(); ++i) { this->across[i] = i; }
		}
		// Nearly in order from the last step.
		std::vector<std::size_t>& order = this->across;
		for (std::size_t k = 1; k < order.size(); ++k)
		{
			const std::size_t moved = order[k];
			std::size_t into = k;
			for (; into > 0 && covers[order[into - 1]].left > covers[moved].left; --into) { order[into] = order[into - 1]; }
			order[into] = moved;
		}

		std::swap(earlier, touches);
		touches.clear();
		const auto still = [&](const Solid& solid) { return !solid.movable() || solid.asleep; };
		for (std::size_t k = 0; k < order.size(); ++k)
		{
			for (std::size_t later = k + 1; later < order.size() && covers[order[later]].left <= covers[order[k]].right; ++later)
			{
				const std::size_t i = std::min(order[k], order[later]);
				const std::size_t j = std::max(order[k], order[later]);
				if (covers[i].top > covers[j].bottom || covers[j].top > covers[i].bottom) { continue; }
				const Solid& first = solids[i];
				const Solid& second = solids[j];
				if (still(first) && still(second)) { continue; }
				if (first.ghost || second.ghost || (first.link && second.link)) { continue; }
				const auto ties = [](const Solid& link, const Solid& other) { return link.link && (link.ties[0] == other.id || link.ties[1] == other.id); };
				if (ties(first, second) || ties(second, first)) { continue; }
				Touching pair;
				if (!touch(first, second, pair)) { continue; }
				pair.firstId = first.id;
				pair.secondId = second.id;
				pair.first = i;
				pair.second = j;
				pair.friction = first.friction && second.friction ? std::min(*first.friction, *second.friction) : first.friction ? *first.friction : second.friction.value_or(kFriction);
				const auto beside = [&](const Solid& walker) { return walker.feet && std::abs(dot(pair.normal, walker.pull)) < 0.5 * lengthOf(walker.pull); };
				if (beside(first) || beside(second)) { pair.friction = 0.0; }
				pair.bounce = std::max(first.bounce, second.bounce);
				pair.settles = std::max(lengthOf(first.pull), lengthOf(second.pull)) * 4.0 / 60.0;
				touches.push_back(pair);
			}
		}
		const auto before = [](const Touching& one, const Touching& other) { return one.firstId != other.firstId ? one.firstId < other.firstId : one.secondId < other.secondId; };
		if (!bonds.empty())
		{
			// What is pinned together overlaps.
			std::erase_if(touches, [&](const Touching& pair)
			{
				return std::any_of(bonds.begin(), bonds.end(), [&](const Bond& bond)
				{
					const bool same = (bond.first == pair.firstId && bond.second == pair.secondId) || (bond.first == pair.secondId && bond.second == pair.firstId);
					return same && bond.kind == Bond::Kind::Pin;
				});
			});
		}
		// Those of sleepers, kept as they were for when they wake.
		for (const Touching& old : earlier)
		{
			const std::size_t i = indexOf(old.firstId);
			const std::size_t j = indexOf(old.secondId);
			if (i == kNone || j == kNone || !still(solids[i]) || !still(solids[j])) { continue; }
			Touching kept = old;
			kept.first = i;
			kept.second = j;
			touches.push_back(kept);
		}
		std::sort(touches.begin(), touches.end(), before);

		for (Touching& pair : touches)
		{
			const auto was = std::lower_bound(earlier.begin(), earlier.end(), pair, before);
			if (was == earlier.end() || was->firstId != pair.firstId || was->secondId != pair.secondId) { continue; }
			pair.before = was->before;
			pair.touched = was->touched;
			for (int k = 0; k < pair.points; ++k)
			{
				for (int old = 0; old < was->points; ++old)
				{
					if (was->point[old].corner != pair.point[k].corner) { continue; }
					pair.point[k].push = was->point[old].push;
					pair.point[k].rub = was->point[old].rub;
					pair.point[k].fresh = was->point[old].fresh && was->point[old].push == 0.0;
				}
			}
		}
	}

	// Each touch and bond begins with the push it ended the last step with: a
	// pile that stood is nearly right at once.
	void OwnSolver::startAgain(std::vector<Solid>& solids, std::vector<Bond>& bonds)
	{
		for (Bond& bond : bonds)
		{
			const std::size_t i = indexOf(bond.first);
			const std::size_t j = indexOf(bond.second);
			if (i == kNone || j == kNone) { continue; }
			const Spot firstArm = Turn(facing[i])(bond.onFirst);
			const Spot secondArm = Turn(facing[j])(bond.onSecond);
			if (bond.kind != Bond::Kind::Pin)
			{
				// Along the way the two lie now, not as they lay.
				const Spot apart = solids[j].at + secondArm - solids[i].at - firstArm;
				const double far = lengthOf(apart);
				if (far > 1e-9) { bond.given = apart * (dot(bond.given, apart) / (far * far)); }
			}
			push(solids[i], firstArm, solids[j], secondArm, bond.given);
		}
		for (Touching& pair : touches)
		{
			Solid& first = solids[pair.first];
			Solid& second = solids[pair.second];
			for (int k = 0; k < pair.points; ++k)
			{
				Point& point = pair.point[k];
				const Spot firstArm = Turn(facing[pair.first])(point.onFirst);
				const Spot secondArm = Turn(facing[pair.second])(point.onSecond);
				point.closing = -dot(speedAt(second, secondArm) - speedAt(first, firstArm), pair.normal);
			}
		}
		for (Touching& pair : touches)
		{
			Solid& first = solids[pair.first];
			Solid& second = solids[pair.second];
			const Spot along{ -pair.normal.y, pair.normal.x };
			for (int k = 0; k < pair.points; ++k)
			{
				const Point& point = pair.point[k];
				push(first, Turn(facing[pair.first])(point.onFirst), second, Turn(facing[pair.second])(point.onSecond), pair.normal * point.push + along * point.rub);
			}
		}
	}

	// Goes over every bond and touch once, the other way round each time so that
	// a pile does not lean the way it is gone over.
	void OwnSolver::hold(std::vector<Solid>& solids, std::vector<Bond>& bonds, double step, Pass pass)
	{
		const bool pushOut = pass != Pass::Undo;
		const Softness firm{ kShare / step };
		const double overlap = pass == Pass::Firm ? kFirmOverlap : kOverlap;
		const Softness out = pass == Pass::Firm ? firm : softness(std::min(60.0, 0.25 / step), 10.0, step);
		const Softness tied = pass == Pass::Firm ? firm : softness(std::min(60.0, 0.25 / step), 2.0, step);

		const auto holdBond = [&](Bond& bond)
		{
			const std::size_t i = indexOf(bond.first);
			const std::size_t j = indexOf(bond.second);
			if (i == kNone || j == kNone) { return; }
			Solid& first = solids[i];
			Solid& second = solids[j];
			const Spot firstArm = Turn(facing[i])(bond.onFirst);
			const Spot secondArm = Turn(facing[j])(bond.onSecond);
			const Spot apart = second.at + secondArm - first.at - firstArm;
			const Spot speeds = speedAt(second, secondArm) - speedAt(first, firstArm);

			if (bond.kind == Bond::Kind::Pin)
			{
				const double one = lightnessOf(first) + lightnessOf(second);
				const double a = one + turnabilityOf(first) * firstArm.y * firstArm.y + turnabilityOf(second) * secondArm.y * secondArm.y;
				const double b = -turnabilityOf(first) * firstArm.x * firstArm.y - turnabilityOf(second) * secondArm.x * secondArm.y;
				const double d = one + turnabilityOf(first) * firstArm.x * firstArm.x + turnabilityOf(second) * secondArm.x * secondArm.x;
				const double whole = a * d - b * b;
				if (!(whole > 0.0)) { return; }
				const Softness soft = pushOut ? tied : Softness{};
				const Spot back = apart * soft.speed;
				const Spot wrong = speeds + back * std::min(1.0, kPullIn / std::max(lengthOf(back), 1e-9));
				const Spot by{ -soft.mass * (d * wrong.x - b * wrong.y) / whole - soft.lag * bond.given.x, -soft.mass * (a * wrong.y - b * wrong.x) / whole - soft.lag * bond.given.y };
				bond.given = bond.given + by;
				push(first, firstArm, second, secondArm, by);
				return;
			}

			const double far = lengthOf(apart);
			if (far < 1e-9) { return; }
			const Spot way = apart * (1.0 / far);
			const double give = giveOf(first, firstArm, second, secondArm, way);
			if (!(give > 0.0)) { return; }
			const double wrong = far - bond.length;
			const double had = dot(bond.given, way);
			double now = had;
			if (bond.kind == Bond::Kind::Spring)
			{
				// It is soft all the time: nothing of it is taken off again.
				if (!pushOut) { return; }
				const Softness soft = softness(bond.bounces, bond.damping, step);
				now = had - soft.mass * (dot(speeds, way) + soft.speed * wrong) / give - soft.lag * had;
			}
			else
			{
				const bool slack = bond.kind == Bond::Kind::Limit && wrong < 0.0;
				const Softness soft = pushOut && !slack ? tied : Softness{};
				const double speed = slack ? wrong / step : std::clamp(soft.speed * wrong, -kPullIn, kPullIn);
				now = had - soft.mass * (dot(speeds, way) + speed) / give - soft.lag * had;
				if (bond.kind == Bond::Kind::Limit) { now = std::min(now, 0.0); }
			}
			bond.given = way * now;
			push(first, firstArm, second, secondArm, way * (now - had));
		};

		const auto holdTouch = [&](Touching& pair)
		{
			Solid& first = solids[pair.first];
			Solid& second = solids[pair.second];
			if (!(lightnessOf(first) + lightnessOf(second) > 0.0)) { return; }
			const Spot along{ -pair.normal.y, pair.normal.x };
			const Turn turnFirst(facing[pair.first]);
			const Turn turnSecond(facing[pair.second]);
			for (int k = 0; k < pair.points; ++k)
			{
				Point& point = pair.point[k];
				const Spot firstArm = turnFirst(point.onFirst);
				const Spot secondArm = turnSecond(point.onSecond);
				const double apart = dot(second.at + secondArm - first.at - firstArm, pair.normal);
				Softness soft;
				double speed = 0.0;
				if (apart > 0.0) { speed = apart / step; }
				else if (pushOut)
				{
					soft = out;
					speed = std::max(soft.speed * std::min(0.0, apart + overlap), -kPushOut);
				}
				const double closing = dot(speedAt(second, secondArm) - speedAt(first, firstArm), pair.normal);
				const double had = point.push;
				point.push = std::max(0.0, had - soft.mass * (closing + speed) / giveOf(first, firstArm, second, secondArm, pair.normal) - soft.lag * had);
				push(first, firstArm, second, secondArm, pair.normal * (point.push - had));

				const double slides = dot(speedAt(second, secondArm) + second.flow - speedAt(first, firstArm) - first.flow, along);
				const double rubbed = point.rub;
				const double most = pair.friction * point.push;
				point.rub = std::clamp(rubbed - slides / giveOf(first, firstArm, second, secondArm, along), -most, most);
				push(first, firstArm, second, secondArm, along * (point.rub - rubbed));
			}
		};

		if (backward)
		{
			for (auto bond = bonds.rbegin(); bond != bonds.rend(); ++bond) { holdBond(*bond); }
			for (auto pair = touches.rbegin(); pair != touches.rend(); ++pair) { holdTouch(*pair); }
		}
		else
		{
			for (Bond& bond : bonds) { holdBond(bond); }
			for (Touching& pair : touches) { holdTouch(pair); }
		}
	}

	// Every tie begins anew, and a spring pulls, once a step: places know no
	// softness.
	void OwnSolver::springs(std::vector<Solid>& solids, std::vector<Bond>& bonds, double step)
	{
		for (Bond& bond : bonds)
		{
			const std::size_t i = indexOf(bond.first);
			const std::size_t j = indexOf(bond.second);
			// Between two at rest it pulls as it did.
			if (i == kNone || j == kNone || !(lightnessOf(solids[i]) + lightnessOf(solids[j]) > 0.0)) { continue; }
			bond.given = {};
			if (bond.kind != Bond::Kind::Spring) { continue; }
			Solid& first = solids[i];
			Solid& second = solids[j];
			const Spot firstArm = Turn(facing[i])(bond.onFirst);
			const Spot secondArm = Turn(facing[j])(bond.onSecond);
			const Spot apart = second.at + secondArm - first.at - firstArm;
			const double far = lengthOf(apart);
			if (far < 1e-9) { continue; }
			const Spot way = apart * (1.0 / far);
			const double give = giveOf(first, firstArm, second, secondArm, way);
			if (!(give > 0.0)) { continue; }
			const Softness soft = softness(bond.bounces, bond.damping, step);
			bond.given = way * (-soft.mass * (dot(speedAt(second, secondArm) - speedAt(first, firstArm), way) + soft.speed * (far - bond.length)) / give);
			push(first, firstArm, second, secondArm, bond.given);
		}
	}

	// Moves the two of every bond and touch, once, until it is right, and what
	// slides back by as much as friction holds. What it gave is kept as the push
	// that would have done it.
	void OwnSolver::putRight(std::vector<Solid>& solids, std::vector<Bond>& bonds, double step)
	{
		const auto shift = [](Solid& first, Spot firstArm, Solid& second, Spot secondArm, Spot by)
		{
			if (!first.asleep)
			{
				first.at = first.at - by * first.lightness;
				first.angle -= first.turnability * cross(firstArm, by);
			}
			if (!second.asleep)
			{
				second.at = second.at + by * second.lightness;
				second.angle += second.turnability * cross(secondArm, by);
			}
		};
		const auto holdBond = [&](Bond& bond)
		{
			const std::size_t i = indexOf(bond.first);
			const std::size_t j = indexOf(bond.second);
			if (bond.kind == Bond::Kind::Spring || i == kNone || j == kNone) { return; }
			Solid& first = solids[i];
			Solid& second = solids[j];
			const Spot firstArm = Turn(first.angle)(bond.onFirst);
			const Spot secondArm = Turn(second.angle)(bond.onSecond);
			const Spot apart = second.at + secondArm - first.at - firstArm;
			const double far = lengthOf(apart);
			const double wrong = bond.kind == Bond::Kind::Pin ? far : far - bond.length;
			if (far < 1e-9 || (bond.kind == Bond::Kind::Limit && wrong < 0.0)) { return; }
			const Spot way = apart * (1.0 / far);
			const double give = giveOf(first, firstArm, second, secondArm, way);
			if (!(give > 0.0)) { return; }
			const Spot by = way * (-kTieShare * std::clamp(wrong, -kPullIn * step, kPullIn * step) / give);
			bond.given = bond.given + by * (1.0 / step);
			shift(first, firstArm, second, secondArm, by);
		};
		const auto holdTouch = [&](Touching& pair)
		{
			Solid& first = solids[pair.first];
			Solid& second = solids[pair.second];
			if (!(lightnessOf(first) + lightnessOf(second) > 0.0)) { return; }
			const Spot along{ -pair.normal.y, pair.normal.x };
			for (int turn = 0; turn < pair.points; ++turn)
			{
				Point& point = pair.point[backward ? pair.points - 1 - turn : turn];
				const Spot firstArm = Turn(first.angle)(point.onFirst);
				const Spot secondArm = Turn(second.angle)(point.onSecond);
				const double apart = dot(second.at + secondArm - first.at - firstArm, pair.normal);
				if (apart >= 0.0) { continue; }
				const double by = std::min(-apart, kPushOut * step) / giveOf(first, firstArm, second, secondArm, pair.normal);
				shift(first, firstArm, second, secondArm, pair.normal * by);
				point.push += by / step;

				const auto wentAt = [&](const Solid& solid, std::size_t index, Spot on, Spot arm)
				{
					return solid.at + arm - stepped[index].at - Turn(stepped[index].angle)(on);
				};
				const Spot slid = wentAt(second, pair.second, point.onSecond, Turn(second.angle)(point.onSecond)) + second.flow * step
					- wentAt(first, pair.first, point.onFirst, Turn(first.angle)(point.onFirst)) - first.flow * step;
				const double rubbed = point.rub * step;
				const double most = pair.friction * point.push * step;
				const double back = std::clamp(rubbed - dot(slid, along) / giveOf(first, firstArm, second, secondArm, along), -most, most) - rubbed;
				shift(first, firstArm, second, secondArm, along * back);
				point.rub += back / step;
			}
		};

		if (backward)
		{
			for (auto pair = touches.rbegin(); pair != touches.rend(); ++pair) { holdTouch(*pair); }
			for (auto bond = bonds.rbegin(); bond != bonds.rend(); ++bond) { holdBond(*bond); }
		}
		else
		{
			for (Bond& bond : bonds) { holdBond(bond); }
			for (Touching& pair : touches) { holdTouch(pair); }
		}
	}

	// Which way each faces is asked of it often, and sines cost much.
	void OwnSolver::face(const std::vector<Solid>& solids)
	{
		facing.clear();
		for (const Solid& solid : solids) { facing.push_back({ std::cos(solid.angle), std::sin(solid.angle) }); }
	}

	// Two that were moved apart do not fly apart for it.
	void OwnSolver::keepTogether(std::vector<Solid>& solids)
	{
		for (const Touching& pair : touches)
		{
			Solid& first = solids[pair.first];
			Solid& second = solids[pair.second];
			for (int k = 0; k < pair.points; ++k)
			{
				const Point& point = pair.point[k];
				if (!(point.push > 0.0)) { continue; }
				const Spot firstArm = Turn(facing[pair.first])(point.onFirst);
				const Spot secondArm = Turn(facing[pair.second])(point.onSecond);
				const double parting = dot(speedAt(second, secondArm) - speedAt(first, firstArm), pair.normal);
				if (parting > 0.0) { push(first, firstArm, second, secondArm, pair.normal * (-parting / giveOf(first, firstArm, second, secondArm, pair.normal))); }
			}
		}
	}

	// What struck in this step: told, and sent back by its bounce.
	void OwnSolver::bounceOff(std::vector<Solid>& solids)
	{
		for (Touching& pair : touches)
		{
			Solid& first = solids[pair.first];
			Solid& second = solids[pair.second];
			if (!(lightnessOf(first) + lightnessOf(second) > 0.0)) { continue; }
			for (int k = 0; k < pair.points; ++k)
			{
				Point& point = pair.point[k];
				if (!(point.push > 0.0)) { continue; }
				const bool lands = point.fresh;
				point.fresh = false;
				const bool begins = !pair.touched && !pair.before;
				pair.touched = true;
				if (!lands || (!begins && point.closing <= pair.settles)) { continue; }

				const Spot firstArm = Turn(facing[pair.first])(point.onFirst);
				const Spot secondArm = Turn(facing[pair.second])(point.onSecond);
				Strike strike{ pair.firstId, pair.secondId, second.at + secondArm, pair.normal * -1.0, std::max(0.0, point.closing) };
				const auto told = std::find_if(struck.begin(), struck.end(), [&](const Strike& each) { return each.first == strike.first && each.second == strike.second; });
				if (told == struck.end()) { struck.push_back(strike); }
				else if (told->speed < strike.speed) { *told = strike; }

				if (!(pair.bounce > 0.0) || point.closing <= pair.settles) { continue; }
				const double now = -dot(speedAt(second, secondArm) - speedAt(first, firstArm), pair.normal);
				const double had = point.push;
				point.push = std::max(0.0, had + (now + pair.bounce * point.closing) / giveOf(first, firstArm, second, secondArm, pair.normal));
				push(first, firstArm, second, secondArm, pair.normal * (point.push - had));
				// It flies off: it does not start the next step held down.
				point.push = 0.0;
				point.rub = 0.0;
			}
		}
	}

	// All that touch or are tied make a heap, which sleeps once every one of it
	// has been still for a while. What nothing moves joins no two.
	void OwnSolver::sleep(std::vector<Solid>& solids, const std::vector<Bond>& bonds, double seconds)
	{
		heapOf.resize(solids.size());
		for (std::size_t i = 0; i < solids.size(); ++i) { heapOf[i] = i; }
		const auto rootOf = [&](std::size_t i)
		{
			while (heapOf[i] != i) { i = heapOf[i] = heapOf[heapOf[i]]; }
			return i;
		};
		const auto join = [&](std::size_t i, std::size_t j)
		{
			if (i == kNone || j == kNone || !solids[i].movable() || !solids[j].movable()) { return; }
			const std::size_t one = rootOf(i);
			const std::size_t other = rootOf(j);
			heapOf[std::max(one, other)] = std::min(one, other);
		};
		for (const Touching& pair : touches)
		{
			if (pair.points > 0 && (pair.point[0].push > 0.0 || (pair.points > 1 && pair.point[1].push > 0.0))) { join(pair.first, pair.second); }
		}
		for (const Bond& bond : bonds) { join(indexOf(bond.first), indexOf(bond.second)); }

		for (Solid& solid : solids)
		{
			if (!solid.movable() || solid.asleep) { continue; }
			const bool still = lengthOf(solid.velocity) < kStill && std::abs(solid.spin) * solid.reach < kStill;
			solid.quiet = still ? solid.quiet + seconds : 0.0;
		}
		std::vector<double> least(solids.size(), 1e30);
		for (std::size_t i = 0; i < solids.size(); ++i)
		{
			if (!solids[i].movable()) { continue; }
			double& quiet = least[rootOf(i)];
			quiet = std::min(quiet, solids[i].quiet);
		}
		const std::uint64_t firstHeap = heaps + 1;
		for (std::size_t i = 0; i < solids.size(); ++i)
		{
			Solid& solid = solids[i];
			if (!solid.movable() || solid.asleep || least[rootOf(i)] < kSoonAsleep) { continue; }
			solid.asleep = true;
			solid.velocity = {};
			solid.spin = 0.0;
			solid.pullAsleep = solid.pull;
			solid.heap = firstHeap + rootOf(i);
			heaps = std::max(heaps, solid.heap);
		}
	}

	void OwnSolver::play(std::vector<Solid>& solids, std::vector<Bond>& bonds, double seconds)
	{
		struck.clear();
		standing.clear();
		known.clear();
		for (std::size_t i = 0; i < solids.size(); ++i) { known.push_back({ solids[i].id, i }); }
		std::sort(known.begin(), known.end(), [](const Known& one, const Known& other) { return one.id < other.id; });
		wakeDisturbed(solids, bonds);
		for (Touching& pair : touches)
		{
			pair.before = (pair.point[0].push > 0.0 || (pair.points > 1 && pair.point[1].push > 0.0));
			pair.touched = false;
		}
		for (Bond& bond : bonds) { bond.pulling = 0.0; }

		const int steps = std::max(1, static_cast<int>(std::ceil(rate * seconds - 1e-6)));
		const double step = seconds / steps;
		if (!(step > 0.0)) { return; }
		if (lastStep > 0.0 && lastStep != step)
		{
			// A push is for so long a step.
			const double share = step / lastStep;
			for (Touching& pair : touches)
			{
				for (Point& point : pair.point)
				{
					point.push *= share;
					point.rub *= share;
				}
			}
			for (Bond& bond : bonds) { bond.given = bond.given * share; }
		}
		lastStep = step;

		for (int k = 0; k < steps; ++k)
		{
			face(solids);
			findTouches(solids, bonds);

			// One that is hit wakes, and what it lies with.
			for (std::size_t t = 0; t < touches.size(); ++t)
			{
				const Touching& pair = touches[t];
				const Solid& first = solids[pair.first];
				const Solid& second = solids[pair.second];
				if (first.asleep == second.asleep) { continue; }
				const Solid& sleeper = first.asleep ? first : second;
				const Solid& other = first.asleep ? second : first;
				if (!other.movable() && other.velocity == Spot{} && other.spin == 0.0) { continue; }
				for (int p = 0; p < pair.points; ++p)
				{
					const Spot apart = second.at + Turn(second.angle)(pair.point[p].onSecond) - first.at - Turn(first.angle)(pair.point[p].onFirst);
					if (dot(apart, pair.normal) < kOverlap)
					{
						wake(solids, sleeper.heap);
						break;
					}
				}
			}

			for (Solid& solid : solids)
			{
				if (solid.movable() && !solid.asleep) { solid.velocity = solid.velocity + solid.pull * step; }
			}
			const auto move = [&]
			{
				for (Solid& solid : solids)
				{
					if (solid.asleep) { continue; }
					solid.at = solid.at + solid.velocity * step;
					solid.angle += solid.spin * step;
				}
				face(solids);
			};
			if (method == BodyMethod::ByPlace)
			{
				springs(solids, bonds, step);
				for (Touching& pair : touches)
				{
					if (!(lightnessOf(solids[pair.first]) + lightnessOf(solids[pair.second]) > 0.0)) { continue; }
					for (Point& point : pair.point) { point.push = point.rub = 0.0; }
				}
				std::vector<Bond> none;
				startAgain(solids, none);
				stepped.clear();
				for (const Solid& solid : solids) { stepped.push_back({ solid.id, solid.at, solid.angle }); }
				move();
				for (int sweep = 0; sweep < kSweeps; ++sweep)
				{
					putRight(solids, bonds, step);
					backward = !backward;
				}
				for (std::size_t i = 0; i < solids.size(); ++i)
				{
					Solid& solid = solids[i];
					if (!solid.movable() || solid.asleep) { continue; }
					solid.velocity = (solid.at - stepped[i].at) * (1.0 / step);
					solid.spin = (solid.angle - stepped[i].angle) / step;
				}
				face(solids);
				keepTogether(solids);
			}
			else if (method == BodyMethod::Rounds)
			{
				startAgain(solids, bonds);
				for (int round = 0; round < kRounds; ++round)
				{
					hold(solids, bonds, step, Pass::Firm);
					backward = !backward;
				}
				move();
			}
			else
			{
				startAgain(solids, bonds);
				hold(solids, bonds, step, Pass::Soft);
				backward = !backward;
				move();
				hold(solids, bonds, step, Pass::Undo);
				if (k % 2 == 1) { backward = !backward; }
			}
			bounceOff(solids);
			for (Bond& bond : bonds) { bond.pulling += lengthOf(bond.given) / step / steps; }
		}
		if (method == BodyMethod::ByPlace)
		{
			// Two that lie on each other need not be apart by the last step: they
			// touch all the same.
			for (Touching& pair : touches)
			{
				if (pair.touched && pair.point[0].push == 0.0) { pair.point[0].push = kLightly; }
			}
		}

		for (const Touching& pair : touches)
		{
			const auto heldUp = [&](const Solid& solid, Spot out)
			{
				if (solid.movable() && dot(out, solid.pull) < -0.5 * lengthOf(solid.pull)) { standing.push_back(solid.id); }
			};
			if (!pair.touched && !pair.before) { continue; }
			if (!(pair.point[0].push > 0.0) && !(pair.points > 1 && pair.point[1].push > 0.0)) { continue; }
			heldUp(solids[pair.first], pair.normal * -1.0);
			heldUp(solids[pair.second], pair.normal);
		}
		sleep(solids, bonds, seconds);
		for (Solid& solid : solids) { solid.placed = solid.disturbed = false; }

		stood.clear();
		for (const Known& each : known)
		{
			const Solid& solid = solids[each.index];
			if (!solid.movable()) { stood.push_back({ solid.id, solid.at, solid.angle }); }
		}
	}
}
