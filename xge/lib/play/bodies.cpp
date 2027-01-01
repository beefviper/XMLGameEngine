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
			if (object.isBody && object.collisionsOn && !object.isAirborne() && rules.inPlay(object)) { objectOf.push_back(i); }
		}
		// Paused: as they were when play goes on.
		if (objectOf.empty()) { return; }
		playing = true;

		const double t = static_cast<double>(seconds);
		std::swap(earlier, solids);
		solids.resize(objectOf.size());
		for (std::size_t s = 0; s < objectOf.size(); ++s)
		{
			Object& object = objects[objectOf[s]];
			Object::Body& body = *parts.find(object.id);
			const std::uint64_t id = idOf(object);
			const auto was = std::find_if(earlier.begin(), earlier.end(), [&](const Solid& each) { return each.id == id; });
			const auto as = std::find_if(left.begin(), left.end(), [&](const Left& each) { return each.id == id; });
			const bool known = was != earlier.end() && as != left.end();

			Solid& solid = solids[s];
			solid = known ? *was : Solid{};
			solid.id = id;
			const bool moved = object.motion.mass > 0.0f;
			const Spot centre = shapeOf(body, static_cast<double>(object.motion.mass), !body.upright, solid);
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
				solid.disturbed = false;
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
			solid.disturbed = putSomewhere;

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

		solver.play(solids, bonds, t);

		left.resize(solids.size());
		for (std::size_t s = 0; s < solids.size(); ++s)
		{
			const Solid& solid = solids[s];
			Object& object = objects[objectOf[s]];
			Object::Body& body = *parts.find(object.id);
			Left& now = left[s];
			now.id = solid.id;
			body.pull = {};
			body.drag = 0.0f;
			body.turned.reset();
			if (!solid.movable()) { continue; }

			Solid shape;
			const Spot centre = shapeOf(body, 1.0, true, shape);
			const Spot middle = solid.at - turned(centre, solid.angle);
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

			body.stands = solver.stands(solid.id);
			object.footing.grounded = body.stands;
			if (body.stands) { object.footing.jumping = false; }
		}
	}

	void Bodies::settle(std::vector<Object>& objects, FrameRules& rules)
	{
		if (!playing) { return; }
		for (std::size_t s = 0; s < solids.size(); ++s)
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

		for (const Strike& strike : solver.strikes())
		{
			const auto objectNumbered = [&](std::uint64_t id)
			{
				const auto found = std::find_if(solids.begin(), solids.end(), [&](const Solid& solid) { return solid.id == id; });
				return &objects[objectOf[static_cast<std::size_t>(found - solids.begin())]];
			};
			Object& first = *objectNumbered(strike.first);
			Object& second = *objectNumbered(strike.second);
			rules.parts().bodies.find(first.id)->struck = static_cast<float>(strike.speed);
			rules.parts().bodies.find(second.id)->struck = static_cast<float>(strike.speed);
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
				const float share = flat ? (contact.point.x - object.position.x) / size.x : (contact.point.y - object.position.y) / size.y;
				return std::clamp(share, 0.0f, 1.0f);
			};
			contact.alongFirst = along(first);
			contact.alongSecond = along(second);
			rules.touched(first, second, contact);
		}
	}
}
