// bodies.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#include "play/bodies.h"

#include "play/collision.h"
#include "play/frame.h"
#include "play/verbs.h"

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <limits>
#include <stdexcept>

namespace xge
{
	namespace
	{
		constexpr double kDegree = 3.14159265358979323846 / 180.0;

		// How well its feet hold one that stays upright and says no <friction>:
		// it is at its walking speed in an eighth of a second.
		constexpr double kFeet = 2.0;

		std::uint64_t idOf(const Object& object) noexcept { return (static_cast<std::uint64_t>(object.id.index) << 32) | object.id.generation; }

		Spot spotOf(const Vector2f& at) noexcept { return { static_cast<double>(at.x), static_cast<double>(at.y) }; }
		Vector2f vectorOf(const Spot& at) noexcept { return { static_cast<float>(at.x), static_cast<float>(at.y) }; }

		Spot turned(Spot way, double angle) noexcept
		{
			const double cosine = std::cos(angle);
			const double sine = std::sin(angle);
			return { cosine * way.x - sine * way.y, sine * way.x + cosine * way.y };
		}

		// The part of an object that is known to have one.
		template <typename Part>
		Part& partOf(Store<Part>& store, ObjectId id)
		{
			if (Part* part = store.find(id)) { return *part; }
			throw std::logic_error("an object with a <body> or a <tie> has lost it");
		}

		// The shape as the solver has it, round its centre of mass, which is
		// that far from the middle of its picture.
		Spot shapeOf(const Object::Body& body, double mass, bool turns, Solid& solid)
		{
			solid.corners.clear();
			solid.radius = static_cast<double>(body.radius);
			solid.reach = solid.radius;
			solid.lightness = mass > 0.0 ? 1.0 / mass : 0.0;
			if (body.corners.empty())
			{
				solid.turnability = mass > 0.0 && turns && solid.radius > 0.0 ? 2.0 / (mass * solid.radius * solid.radius) : 0.0;
				return {};
			}
			double area = 0.0;
			double turning = 0.0;
			Spot centre;
			for (std::size_t k = 0; k < body.corners.size(); ++k)
			{
				const Spot a = spotOf(body.corners[k]);
				const Spot b = spotOf(body.corners[(k + 1) % body.corners.size()]);
				const double twice = a.x * b.y - a.y * b.x;
				area += twice * 0.5;
				centre = centre + (a + b) * (twice / 6.0);
				turning += twice * (a.x * a.x + a.x * b.x + b.x * b.x + a.y * a.y + a.y * b.y + b.y * b.y) / 12.0;
			}
			centre = centre * (1.0 / area);
			const double each = turning / area - (centre.x * centre.x + centre.y * centre.y);
			solid.turnability = mass > 0.0 && turns ? 1.0 / (mass * each) : 0.0;
			for (const Vector2f& corner : body.corners)
			{
				solid.corners.push_back(spotOf(corner) - centre);
				solid.reach = std::max(solid.reach, std::hypot(solid.corners.back().x, solid.corners.back().y));
			}
			return centre;
		}

		Edge edgeFacing(const Spot& out) noexcept
		{
			if (std::abs(out.y) >= std::abs(out.x)) { return out.y < 0.0 ? Edge::Top : Edge::Bottom; }
			return out.x < 0.0 ? Edge::Left : Edge::Right;
		}
	}

	void Bodies::play(std::vector<Object>& objects, FrameRules& rules, float seconds)
	{
		playing = false;
		Store<Object::Body>& parts = rules.parts().bodies;
		if (parts.size() == 0 || !(seconds > 0.0f)) { return; }

		objectOf.clear();
		for (std::size_t i = 0; i < objects.size(); ++i)
		{
			const Object& object = objects[i];
			if (object.isBody && !object.isAirborne() && rules.inPlay(object)) { objectOf.push_back(i); }
		}
		// Paused: as they were when play goes on.
		if (objectOf.empty()) { return; }
		playing = true;

		const double t = static_cast<double>(seconds);
		std::swap(earlier, solids);
		solids.resize(objectOf.size());
		centres.resize(objectOf.size());
		for (std::size_t s = 0; s < objectOf.size(); ++s)
		{
			Object& object = objects[objectOf[s]];
			Object::Body& body = partOf(parts, object.id);
			const std::uint64_t id = idOf(object);
			const auto was = std::find_if(earlier.begin(), earlier.end(), [&](const Solid& each) { return each.id == id; });
			const auto as = std::find_if(left.begin(), left.end(), [&](const Left& each) { return each.id == id; });
			const bool known = was != earlier.end() && as != left.end();

			Solid& solid = solids[s];
			solid = known ? *was : Solid{};
			solid.id = id;
			const bool moved = object.motion.mass > 0.0f;
			const Spot centre = shapeOf(body, static_cast<double>(object.motion.mass), !body.upright, solid);
			centres[s] = centre;
			solid.ghost = !object.collisionsOn;
			solid.bounce = static_cast<double>(body.bounce);
			solid.friction = body.rough ? std::optional<double>(static_cast<double>(object.motion.friction)) : std::nullopt;
			solid.feet = body.upright;
			if (body.upright && !body.rough) { solid.friction = kFeet; }
			const Object::Flow* flow = object.ground.flows ? rules.parts().flows.find(object.id) : nullptr;
			solid.flow = flow ? spotOf(flow->speed) : Spot{};

			const auto placeAt = [&](const Vector2f& middle, float heading)
			{
				solid.angle = static_cast<double>(heading) * kDegree;
				solid.at = spotOf(middle) + turned(centre, solid.angle);
			};

			if (!moved)
			{
				// By its own ways; what it touches feels how it goes.
				solid.placed = solid.disturbed = false;
				const Vector2f now = middleOf(object);
				Vector2f before = now;
				if (object.turning.spin != 0.0f && object.turning.hasPivot)
				{
					const float from = object.heading - object.turning.spin;
					before = object.pivotOnScreen() - turnedBy(object.turning.pivotFromMiddle, from);
				}
				placeAt(before, object.heading - object.turning.spin);
				solid.velocity = spotOf(now - before + sweptMotion(object, seconds)) * (1.0 / t);
				solid.spin = static_cast<double>(object.turning.spin) * kDegree / t;
				continue;
			}

			const bool putSomewhere = !known || object.position != as->position || object.heading != as->heading;
			if (putSomewhere) { placeAt(middleOf(object), object.heading); }
			solid.placed = solid.disturbed = putSomewhere;

			// One that walks goes at its keys' speed by pushing off what it
			// stands on, and in the air straight away.
			const Drive* drive = body.upright ? rules.parts().drives.find(object.id) : nullptr;
			Vector2f velocity = object.velocity;
			if (drive)
			{
				const float walks = drive->moveStep[static_cast<std::size_t>(Direction::Right)] - drive->moveStep[static_cast<std::size_t>(Direction::Left)];
				if (!body.stands) { velocity.x = walks; }
				else if (known) { velocity.x = as->velocity.x; }
				solid.flow.x -= static_cast<double>(walks);
				if (walks != 0.0f) { solid.disturbed = true; }
			}
			if (!known || velocity != as->velocity || body.spin != as->spin)
			{
				solid.velocity = spotOf(velocity);
				solid.spin = static_cast<double>(body.spin) * kDegree;
				solid.disturbed = true;
			}
			if (body.turned)
			{
				solid.spin = static_cast<double>(*body.turned) * kDegree;
				solid.disturbed = true;
			}
			solid.pull = spotOf(body.pull);
			if (body.drag > 0.0f && !(solid.asleep && !solid.disturbed))
			{
				const double drag = static_cast<double>(body.drag);
				const double keeps = std::isinf(body.drag) ? 0.0 : std::exp(-drag * t);
				solid.velocity = solid.velocity * keeps;
				solid.spin *= keeps;
				solid.pull = std::isinf(body.drag) ? Spot{} : solid.pull * ((1.0 - keeps) / (drag * t));
			}
		}

		const std::size_t bodies = solids.size();
		tieThem(objects, rules, t);
		if (!solver) { solver = makeSolver(rules.bodyWay()); }
		solver->play(solids, bonds, t);
		readTies(rules, bodies);

		left.resize(bodies);
		for (std::size_t s = 0; s < bodies; ++s)
		{
			const Solid& solid = solids[s];
			Object& object = objects[objectOf[s]];
			Object::Body& body = partOf(parts, object.id);
			Left& now = left[s];
			now.id = solid.id;
			body.pull = {};
			body.drag = 0.0f;
			body.turned.reset();
			if (!solid.movable()) { continue; }

			const Spot middle = solid.at - turned(centres[s], solid.angle);
			const float heading = object.turning.hasHeading ? static_cast<float>(std::fmod(std::fmod(solid.angle / kDegree, 360.0) + 360.0, 360.0)) : object.heading;
			now.position = vectorOf(middle) - sizeOf(object) * 0.5f;
			now.velocity = vectorOf(solid.velocity);
			now.spin = static_cast<float>(solid.spin / kDegree);
			now.heading = heading >= 360.0f ? 0.0f : heading;

			// So that the frame's move takes it there.
			const Vector2f way = now.position - object.position;
			object.velocity = now.velocity;
			object.motion.gained = (now.velocity - way * (1.0f / seconds)) * 2.0f;
			if (object.turning.hasHeading)
			{
				object.turning.spin = turnBetween(object.heading, now.heading);
				object.turning.spinOver = seconds;
				object.heading = now.heading;
				object.showHeading();
			}
			body.spin = now.spin;

			object.atRest = solid.asleep;
			body.resting = solid.asleep ? 1.0f : 0.0f;
			body.stands = solver->stands(solid.id);
			object.footing.grounded = body.stands;
			if (body.stands) { object.footing.jumping = false; }
		}
	}

	std::size_t Bodies::solidOf(std::uint64_t id) const noexcept
	{
		const auto found = std::find_if(solids.begin(), solids.end(), [&](const Solid& solid) { return solid.id == id; });
		return found == solids.end() ? kNone : static_cast<std::size_t>(found - solids.begin());
	}

	// A place on it, from its centre as it lies unturned, on the screen.
	Spot Bodies::placeOn(const Solid& solid, Spot way) const noexcept { return solid.at + turned(way, solid.angle); }

	// Every tie in play and everything carried, as the solver's bonds, with a
	// rope's links after the bodies.
	void Bodies::tieThem(std::vector<Object>& objects, FrameRules& rules, double seconds)
	{
		bonds.clear();
		tiesInPlay.clear();
		for (std::vector<Laid>* each : { &ties, &carried })
		{
			for (Laid& laid : *each) { laid.used = false; }
		}
		const std::size_t bodies = solids.size();
		for (std::size_t i = 0; i < objects.size(); ++i)
		{
			const Object& object = objects[i];
			if (!object.isTie) { continue; }
			Object::Tie& tie = partOf(rules.parts().ties, object.id);
			tie.touchedAt.reset();
			auto laid = std::find_if(ties.begin(), ties.end(), [&](const Laid& each) { return each.by == object.id; });
			if (!rules.inPlay(object))
			{
				if (laid != ties.end()) { laid->used = true; }
				continue;
			}

			const auto tooFar = [&](const Laid& one)
			{
				// Put somewhere else, both ends are tied again there.
				if (tie.parted || one.links.empty()) { return false; }
				const std::size_t from = solidOf(one.first);
				const std::size_t to = solidOf(one.second);
				if (from == kNone || to == kNone) { return false; }
				const double piece = static_cast<double>(one.length) / tie.links;
				const Spot start = placeOn(solids[from], one.onFirst) - one.links.front().at;
				const Spot end = placeOn(solids[to], one.onSecond) - one.links.back().at;
				return std::max(std::hypot(start.x, start.y), std::hypot(end.x, end.y)) > 2.0 * piece + 20.0;
			};
			if (laid == ties.end() || tie.tied == 0.0f || tooFar(*laid))
			{
				if (tie.parted && laid == ties.end()) { continue; }
				if (!tie.parted)
				{
					// The first of that name, and the nearest to it of the other.
					const Object::Tether& names = partOf(rules.parts().tethers, object.id);
					std::size_t from = kNone;
					std::size_t to = kNone;
					for (std::size_t s = 0; s < bodies && from == kNone; ++s)
					{
						if (objects[objectOf[s]].named(names.from)) { from = s; }
					}
					double nearest = 0.0;
					for (std::size_t s = 0; s < bodies && from != kNone; ++s)
					{
						if (s == from || !objects[objectOf[s]].named(names.to)) { continue; }
						const Spot way = solids[s].at - solids[from].at;
						const double far = std::hypot(way.x, way.y);
						if (to == kNone || far < nearest)
						{
							to = s;
							nearest = far;
						}
					}
					if (from == kNone || to == kNone)
					{
						tie.lies.clear();
						continue;
					}
					if (laid == ties.end()) { laid = ties.insert(ties.end(), Laid{}); }
					laid->by = object.id;
					lay(*laid, tie, object, objects, names.thickness, from, to);
					stir(*laid);
					tie.tied = 1.0f;
					tie.gap = kNone;
				}
			}
			laid->used = true;
			if (tie.cut && !tie.parted) { part(*laid, tie); }

			const std::size_t from = solidOf(laid->first);
			const std::size_t to = solidOf(laid->second);
			if ((from == kNone || to == kNone) && !tie.parted)
			{
				tie.parted = true;
				tie.tied = 0.0f;
				tie.pulling = 0.0f;
			}
			for (Solid& link : laid->links)
			{
				link.ghost = !object.collisionsOn;
				// Left alone, a rope comes to hang still.
				constexpr double kStills = 3.0;
				if (!link.asleep) { link.velocity = link.velocity * std::exp(-kStills * seconds); }
				solids.push_back(link);
				objectOf.push_back(i);
			}
			bonds.insert(bonds.end(), laid->bonds.begin(), laid->bonds.end());
			tiesInPlay.push_back(laid->by);
		}
		pinCarried(objects, rules);
		for (std::vector<Laid>* each : { &ties, &carried })
		{
			for (const Laid& laid : *each)
			{
				if (!laid.used) { stir(laid); }
			}
			std::erase_if(*each, [](const Laid& laid) { return !laid.used; });
		}
	}

	// What a body carries, if that is a body too, swings from where they touched.
	void Bodies::pinCarried(const std::vector<Object>& objects, FrameRules& rules)
	{
		if (rules.parts().carries.size() == 0) { return; }
		const std::size_t bodies = centres.size();
		for (std::size_t s = 0; s < bodies; ++s)
		{
			const Object& carrier = objects[objectOf[s]];
			const Object::Carry* carry = rules.parts().carries.find(carrier.id);
			if (!carry || carry->what.empty()) { continue; }
			std::size_t item = 0;
			while (item < bodies && objects[objectOf[item]].name != carry->what) { ++item; }
			if (item == bodies || !solids[item].movable()) { continue; }

			auto laid = std::find_if(carried.begin(), carried.end(), [&](const Laid& each) { return each.by == carrier.id && each.second == solids[item].id; });
			if (laid == carried.end())
			{
				laid = carried.insert(carried.end(), Laid{});
				laid->by = carrier.id;
				laid->first = solids[s].id;
				laid->second = solids[item].id;
				Bond pin;
				pin.kind = Bond::Kind::Pin;
				pin.first = solids[s].id;
				pin.second = solids[item].id;
				const Spot at = spotOf(carry->touchedAt);
				pin.onFirst = turned(at - solids[s].at, -solids[s].angle);
				pin.onSecond = turned(at - solids[item].at, -solids[item].angle);
				laid->bonds.push_back(pin);
				stir(*laid);
			}
			laid->used = true;
			bonds.insert(bonds.end(), laid->bonds.begin(), laid->bonds.end());
		}
	}

	// The two are tied anew, or no longer: what slept so wakes.
	void Bodies::stir(const Laid& laid)
	{
		for (const std::uint64_t id : { laid.first, laid.second })
		{
			if (const std::size_t solid = solidOf(id); solid != kNone && solids[solid].movable()) { solids[solid].disturbed = true; }
		}
	}

	// Takes the piece nearest to the cut out of a rope, or the middle one; what
	// else ties lets go whole.
	void Bodies::part(Laid& laid, Object::Tie& tie)
	{
		stir(laid);
		tie.parted = true;
		tie.tied = 0.0f;
		tie.pulling = 0.0f;
		tie.gap = 0;
		if (laid.links.empty())
		{
			laid.bonds.clear();
			return;
		}
		tie.gap = laid.links.size() / 2;
		if (tie.cutAt && tie.lies.size() == laid.links.size() + 2)
		{
			float nearest = std::numeric_limits<float>::infinity();
			for (std::size_t k = 0; k + 1 < tie.lies.size(); ++k)
			{
				const float far = lengthOf((tie.lies[k] + tie.lies[k + 1]) * 0.5f - *tie.cutAt);
				if (far >= nearest) { continue; }
				nearest = far;
				tie.gap = k;
			}
		}
		// The first bond is the one from end to end.
		laid.bonds.erase(laid.bonds.begin() + 1 + static_cast<std::ptrdiff_t>(tie.gap));
		laid.bonds.erase(laid.bonds.begin());
	}

	// What the solver made of the ties: where they lie, and how hard they are
	// pulled; one pulled harder than it holds parts in the next frame.
	void Bodies::readTies(FrameRules& rules, std::size_t bodies)
	{
		std::size_t link = bodies;
		std::size_t bond = 0;
		for (const ObjectId id : tiesInPlay)
		{
			Laid& laid = *std::find_if(ties.begin(), ties.end(), [&](const Laid& each) { return each.by == id; });
			Object::Tie& tie = partOf(rules.parts().ties, laid.by);
			for (Solid& one : laid.links) { one = solids[link++]; }
			for (Bond& one : laid.bonds) { one = bonds[bond++]; }
			tie.lies.clear();
			if (laid.bonds.empty()) { continue; }

			const std::size_t from = solidOf(laid.first);
			const std::size_t to = solidOf(laid.second);
			const auto endAt = [&](std::size_t solid, Spot way, std::size_t nearest) { return vectorOf(solid != kNone ? placeOn(solids[solid], way) : laid.links[nearest].at); };
			tie.lies.push_back(endAt(from, laid.onFirst, 0));
			for (const Solid& one : laid.links) { tie.lies.push_back(vectorOf(one.at)); }
			tie.lies.push_back(endAt(to, laid.onSecond, laid.links.size() - 1));

			if (tie.parted) { continue; }
			// The pull it passes on, its own weight left out.
			double pulling = laid.bonds.front().pulling;
			if (!laid.links.empty()) { pulling += std::min(laid.bonds[1].pulling, laid.bonds.back().pulling); }
			tie.pulling = static_cast<float>(pulling);
			if (tie.holds > 0.0f && tie.pulling > tie.holds) { tie.cut = true; }
		}
		for (; bond < bonds.size(); ++bond)
		{
			for (Laid& laid : carried)
			{
				if (laid.first == bonds[bond].first && laid.second == bonds[bond].second) { laid.bonds.front() = bonds[bond]; }
			}
		}
	}

	// Ties the two: a pin at one point of both, the rest as long as they are
	// apart unless the length is written; a longer rope hangs in between.
	void Bodies::lay(Laid& laid, const Object::Tie& tie, const Object& object, const std::vector<Object>& objects, int thickness, std::size_t from, std::size_t to)
	{
		const Solid& first = solids[from];
		const Solid& second = solids[to];
		laid.first = first.id;
		laid.second = second.id;
		laid.links.clear();
		laid.bonds.clear();

		Bond bond;
		bond.first = first.id;
		bond.second = second.id;
		bond.onFirst = (tie.onFrom ? spotOf(*tie.onFrom) : Spot{}) - centres[from];
		bond.onSecond = (tie.onTo ? spotOf(*tie.onTo) : Spot{}) - centres[to];
		const Spot start = placeOn(first, bond.onFirst);
		const Spot end = placeOn(second, bond.onSecond);
		laid.onFirst = bond.onFirst;
		laid.onSecond = bond.onSecond;
		if (tie.kind == Object::Tie::Kind::Pin)
		{
			bond.kind = Bond::Kind::Pin;
			// Where one is written the other is held there, and by the
			// second's middle when neither is.
			if (!tie.onFrom) { bond.onFirst = turned(end - first.at, -first.angle); }
			else if (!tie.onTo) { bond.onSecond = turned(start - second.at, -second.angle); }
			laid.bonds.push_back(bond);
			return;
		}

		const Spot way = end - start;
		const double far = std::hypot(way.x, way.y);
		const double length = tie.length > 0.0f ? static_cast<double>(tie.length) : far;
		laid.length = static_cast<float>(length);
		bond.length = length;
		if (tie.kind != Object::Tie::Kind::Rope || tie.links == 1)
		{
			bond.kind = tie.kind == Object::Tie::Kind::Rod ? Bond::Kind::Rod : tie.kind == Object::Tie::Kind::Spring ? Bond::Kind::Spring : Bond::Kind::Limit;
			bond.bounces = static_cast<double>(tie.bounces);
			bond.damping = static_cast<double>(tie.damping);
			laid.bonds.push_back(bond);
			return;
		}

		const Object& one = objects[objectOf[from]];
		const Object& other = objects[objectOf[to]];
		const double heavier = static_cast<double>(std::max(one.motion.mass, other.motion.mass));
		// A rope weighs next to nothing beside what hangs on it, unless it says.
		constexpr double kLighter = 50.0;
		const double mass = object.motion.mass > 0.0f ? static_cast<double>(object.motion.mass) / tie.links : heavier > 0.0 ? heavier / kLighter : 1.0;
		const Vector2f ownPull = object.acceleration != Vector2f{} ? object.acceleration : other.motion.mass >= one.motion.mass ? other.acceleration : one.acceleration;
		const Spot pull = spotOf(ownPull);
		const double strength = std::hypot(pull.x, pull.y);
		// Longer than the two are apart, it starts bent the way it is pulled.
		const Spot down = strength > 0.0 ? pull * (1.0 / strength) : Spot{ 0.0, 1.0 };
		const Spot bend = (start + end) * 0.5 + down * std::sqrt(std::max(0.0, length * length - far * far) * 0.25);

		const double piece = length / tie.links;
		for (int k = 1; k < tie.links; ++k)
		{
			const double along = 2.0 * k / tie.links;
			Solid link;
			// Apart from every object's: those count up from nothing.
			link.id = idOf(object) | (static_cast<std::uint64_t>(k) << 56);
			link.at = along < 1.0 ? start + (bend - start) * along : bend + (end - bend) * (along - 1.0);
			link.radius = thickness * 0.5;
			link.reach = link.radius;
			link.lightness = 1.0 / mass;
			link.velocity = (first.velocity * (1.0 - along * 0.5)) + second.velocity * (along * 0.5);
			link.pull = pull;
			if (object.motion.friction > 0.0f) { link.friction = static_cast<double>(object.motion.friction); }
			link.link = true;
			link.ties[0] = first.id;
			link.ties[1] = second.id;
			link.disturbed = true;
			laid.links.push_back(link);
		}
		for (int k = 0; k < tie.links; ++k)
		{
			Bond join;
			join.kind = Bond::Kind::Limit;   // it draws, and does not push
			join.length = piece;
			join.first = k == 0 ? first.id : laid.links[static_cast<std::size_t>(k) - 1].id;
			join.second = k + 1 == tie.links ? second.id : laid.links[static_cast<std::size_t>(k)].id;
			if (k == 0) { join.onFirst = bond.onFirst; }
			if (k + 1 == tie.links) { join.onSecond = bond.onSecond; }
			laid.bonds.push_back(join);
		}
		// And the two no further apart than all of it, however heavy the one.
		bond.kind = Bond::Kind::Limit;
		laid.bonds.insert(laid.bonds.begin(), bond);
	}
	void Bodies::settle(std::vector<Object>& objects, FrameRules& rules)
	{
		if (!playing) { return; }
		for (std::size_t s = 0; s < left.size(); ++s)
		{
			if (!solids[s].movable()) { continue; }
			Object& object = objects[objectOf[s]];
			// Near enough to be there but for rounding.
			constexpr float kRounding = 0.01f;
			if (object.velocity != left[s].velocity || lengthOf(object.position - left[s].position) > kRounding) { continue; }
			if (std::abs(turnBetween(object.heading, left[s].heading)) > kRounding) { continue; }
			object.position = left[s].position;
			object.heading = left[s].heading;
			object.turning.spin = 0.0f;
		}

		for (const Strike& strike : solver->strikes())
		{
			const auto objectNumbered = [&](std::uint64_t id)
			{
				Object& object = objects[objectOf[solidOf(id)]];
				if (Object::Body* body = rules.parts().bodies.find(object.id)) { body->struck = static_cast<float>(strike.speed); }
				if (Object::Tie* tie = rules.parts().ties.find(object.id)) { tie->touchedAt = vectorOf(strike.point); }
				return &object;
			};
			Object& first = *objectNumbered(strike.first);
			Object& second = *objectNumbered(strike.second);
			if (!rules.inPlay(first) || !rules.inPlay(second) || !rules.canCollide(first, second)) { continue; }

			Contact contact;
			contact.edgeOfSecond = edgeFacing(strike.normal);
			contact.time = 1.0f;
			contact.point = vectorOf(strike.point);
			contact.normal = vectorOf(strike.normal);
			const auto along = [&](const Object& object)
			{
				const Vector2f size = sizeOf(object);
				const bool flat = contact.edgeOfSecond == Edge::Top || contact.edgeOfSecond == Edge::Bottom;
				const float share = flat ? (contact.point.x - object.position.x) / std::max(size.x, 1.0f) : (contact.point.y - object.position.y) / std::max(size.y, 1.0f);
				return std::clamp(share, 0.0f, 1.0f);
			};
			contact.alongFirst = along(first);
			contact.alongSecond = along(second);
			rules.touched(first, second, contact);
		}
	}
}
