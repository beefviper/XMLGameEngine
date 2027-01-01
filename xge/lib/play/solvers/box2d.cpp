// box2d.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#include "play/solvers/box2d.h"

#include <box2d/box2d.h>

#include <algorithm>
#include <array>
#include <cmath>
#include <cstddef>
#include <stdexcept>
#include <unordered_map>
#include <utility>

namespace xge
{
	namespace
	{
		constexpr double kStepsASecond = 60.0;
		constexpr int kSmallSteps = 4;
		// Box2D thinks in metres: a meter is so many pixels, about a person's half.
		constexpr float kMetre = 32.0f;
		constexpr float kHitFrom = 20.0f;
		constexpr float kFriction = 0.5f;

		// Whether a surface says its friction: its material's number.
		constexpr int kSmooth = 0;
		constexpr int kRough = 1;

		b2Vec2 b2Of(Spot at) noexcept { return { static_cast<float>(at.x), static_cast<float>(at.y) }; }
		Spot spotOf(b2Vec2 at) noexcept { return { static_cast<double>(at.x), static_cast<double>(at.y) }; }

		// Of two that say one, the smaller; else the one that is said.
		float frictionOf(float first, int firstSays, float second, int secondSays)
		{
			if (firstSays == kRough && secondSays == kRough) { return std::min(first, second); }
			if (firstSays == kRough) { return first; }
			return secondSays == kRough ? second : kFriction;
		}
	}

	struct Box2dSolver::World
	{
		struct Known
		{
			std::uint64_t id{};
			b2BodyId body{};
			b2ShapeId shape{};
			// As it was last given to Box2D, to tell it only what changed.
			std::vector<Spot> corners;
			double radius{};
			double lightness{ -1.0 };
			double turnability{ -1.0 };
			Spot at;
			double angle{};
			Spot pull;
			Spot flow;
			std::optional<double> friction;
			double bounce{ -1.0 };
			bool ghost{ false };
			bool link{ false };
			std::uint64_t ties[2]{};
			bool used{ false };
		};
		struct Tied
		{
			Bond as;
			b2JointId joint{};
			bool used{ false };
		};

		b2WorldId id{};
		// Its places do not move: shapes point to them.
		std::unordered_map<std::uint64_t, std::unique_ptr<Known>> known;
		std::vector<Tied> ties;

		World()
		{
			b2SetLengthUnitsPerMeter(kMetre);
			b2WorldDef def = b2DefaultWorldDef();
			def.gravity = { 0.0f, 0.0f };
			def.hitEventThreshold = kHitFrom;
			def.frictionCallback = frictionOf;
			id = b2CreateWorld(&def);
			if (!b2World_IsValid(id)) { throw std::runtime_error("Box2D has no room for another world"); }
			b2World_SetCustomFilterCallback(id, mayTouch, nullptr);
		}
		~World() { b2DestroyWorld(id); }
		World(const World&) = delete;
		World& operator=(const World&) = delete;

		// A link of a rope touches neither other links nor the two it ties.
		static bool mayTouch(b2ShapeId first, b2ShapeId second, void*)
		{
			const auto& one = *static_cast<const Known*>(b2Shape_GetUserData(first));
			const auto& other = *static_cast<const Known*>(b2Shape_GetUserData(second));
			const auto ties = [](const Known& link, const Known& with) { return link.link && (with.link || with.id == link.ties[0] || with.id == link.ties[1]); };
			return !ties(one, other) && !ties(other, one);
		}

		static void shape(Known& it, const Solid& solid)
		{
			if (b2Shape_IsValid(it.shape)) { b2DestroyShape(it.shape, false); }
			it.corners = solid.corners;
			it.radius = solid.radius;
			b2ShapeDef def = b2DefaultShapeDef();
			def.userData = &it;
			def.updateBodyMass = false;
			def.enableContactEvents = true;
			def.enableHitEvents = true;
			def.filter.maskBits = solid.ghost ? 0 : B2_DEFAULT_MASK_BITS;
			if (solid.corners.empty())
			{
				const b2Circle circle{ { 0.0f, 0.0f }, static_cast<float>(solid.radius) };
				it.shape = b2CreateCircleShape(it.body, &def, &circle);
			}
			else
			{
				// It knows no more than eight corners.
				std::array<b2Vec2, B2_MAX_POLYGON_VERTICES> corners{};
				const std::size_t count = std::min(solid.corners.size(), corners.size());
				for (std::size_t k = 0; k < count; ++k) { corners[k] = b2Of(solid.corners[k * solid.corners.size() / count]); }
				const b2Hull hull = b2ComputeHull(corners.data(), static_cast<int>(count));
				if (hull.count == 0) { throw std::runtime_error("Box2D cannot use a body this small or flat"); }
				const b2Polygon polygon = b2MakePolygon(&hull, 0.0f);
				it.shape = b2CreatePolygonShape(it.body, &def, &polygon);
			}
			it.ghost = solid.ghost;
			it.bounce = -1.0;
			it.lightness = -1.0;
		}

		void take(const Solid& solid)
		{
			std::unique_ptr<Known>& place = known[solid.id];
			const bool isNew = !place;
			if (isNew)
			{
				place = std::make_unique<Known>();
				place->id = solid.id;
				b2BodyDef def = b2DefaultBodyDef();
				def.type = solid.movable() ? b2_dynamicBody : b2_kinematicBody;
				def.position = b2Of(solid.at);
				def.rotation = b2MakeRot(static_cast<float>(solid.angle));
				place->body = b2CreateBody(id, &def);
			}
			Known& it = *place;
			it.used = true;
			it.link = solid.link;
			it.ties[0] = solid.ties[0];
			it.ties[1] = solid.ties[1];
			if (isNew || it.ghost != solid.ghost || it.radius != solid.radius || it.corners != solid.corners) { shape(it, solid); }
			if (it.bounce != solid.bounce || it.friction != solid.friction || it.flow != solid.flow)
			{
				it.bounce = solid.bounce;
				it.friction = solid.friction;
				it.flow = solid.flow;
				b2SurfaceMaterial material = b2DefaultSurfaceMaterial();
				material.friction = static_cast<float>(solid.friction.value_or(static_cast<double>(kFriction)));
				material.restitution = static_cast<float>(solid.bounce);
				material.userMaterialId = solid.friction ? kRough : kSmooth;
				// Said of the one below: one that walks is the one above.
				material.tangentSpeed = static_cast<float>(solid.movable() ? solid.flow.x : -solid.flow.x);
				b2Shape_SetSurfaceMaterial(it.shape, material);
			}
			if (!solid.movable())
			{
				if (isNew || it.at != solid.at || it.angle != solid.angle)
				{
					b2Body_SetTransform(it.body, b2Of(solid.at), b2MakeRot(static_cast<float>(solid.angle)));
					it.at = solid.at;
					it.angle = solid.angle;
				}
				b2Body_SetLinearVelocity(it.body, b2Of(solid.velocity));
				b2Body_SetAngularVelocity(it.body, static_cast<float>(solid.spin));
				return;
			}
			if (it.lightness != solid.lightness || it.turnability != solid.turnability)
			{
				it.lightness = solid.lightness;
				it.turnability = solid.turnability;
				// First: it weighs the body anew by its shape.
				b2Body_SetFixedRotation(it.body, !(solid.turnability > 0.0));
				b2MassData mass{};
				mass.mass = static_cast<float>(1.0 / solid.lightness);
				mass.rotationalInertia = solid.turnability > 0.0 ? static_cast<float>(1.0 / solid.turnability) : 0.0f;
				b2Body_SetMassData(it.body, mass);
			}
			if (solid.placed) { b2Body_SetTransform(it.body, b2Of(solid.at), b2MakeRot(static_cast<float>(solid.angle))); }
			const b2Vec2 velocity = b2Of(solid.velocity);
			const b2Vec2 was = b2Body_GetLinearVelocity(it.body);
			if (velocity.x != was.x || velocity.y != was.y) { b2Body_SetLinearVelocity(it.body, velocity); }
			if (static_cast<float>(solid.spin) != b2Body_GetAngularVelocity(it.body)) { b2Body_SetAngularVelocity(it.body, static_cast<float>(solid.spin)); }
			if (solid.disturbed || it.pull != solid.pull) { b2Body_SetAwake(it.body, true); }
			it.pull = solid.pull;
		}

		b2BodyId bodyOf(std::uint64_t solid) const { return known.at(solid)->body; }

		static bool same(const Bond& one, const Bond& other)
		{
			return one.kind == other.kind && one.first == other.first && one.second == other.second && one.onFirst == other.onFirst && one.onSecond == other.onSecond
				&& one.length == other.length && one.bounces == other.bounces && one.damping == other.damping;
		}

		b2JointId join(const Bond& bond) const
		{
			if (!known.contains(bond.first) || !known.contains(bond.second)) { return b2_nullJointId; }
			if (bond.kind == Bond::Kind::Pin)
			{
				b2RevoluteJointDef def = b2DefaultRevoluteJointDef();
				def.bodyIdA = bodyOf(bond.first);
				def.bodyIdB = bodyOf(bond.second);
				def.localAnchorA = b2Of(bond.onFirst);
				def.localAnchorB = b2Of(bond.onSecond);
				return b2CreateRevoluteJoint(id, &def);
			}
			b2DistanceJointDef def = b2DefaultDistanceJointDef();
			def.bodyIdA = bodyOf(bond.first);
			def.bodyIdB = bodyOf(bond.second);
			def.localAnchorA = b2Of(bond.onFirst);
			def.localAnchorB = b2Of(bond.onSecond);
			def.length = static_cast<float>(bond.length);
			def.collideConnected = true;
			if (bond.kind == Bond::Kind::Limit)
			{
				// A spring with no strength, so that only its end holds.
				def.enableSpring = true;
				def.enableLimit = true;
				def.minLength = 0.0f;
				def.maxLength = def.length;
			}
			else if (bond.kind == Bond::Kind::Spring)
			{
				def.enableSpring = true;
				def.hertz = static_cast<float>(bond.bounces);
				def.dampingRatio = static_cast<float>(bond.damping);
			}
			return b2CreateDistanceJoint(id, &def);
		}

		void tie(const std::vector<Bond>& bonds)
		{
			for (Tied& each : ties) { each.used = false; }
			std::vector<Tied> now;
			now.reserve(bonds.size());
			for (const Bond& bond : bonds)
			{
				const auto as = std::find_if(ties.begin(), ties.end(), [&](const Tied& each) { return !each.used && same(each.as, bond) && b2Joint_IsValid(each.joint); });
				if (as != ties.end()) { as->used = true; }
				now.push_back({ bond, as != ties.end() ? as->joint : join(bond), true });
			}
			for (const Tied& each : ties)
			{
				if (!each.used && b2Joint_IsValid(each.joint)) { b2DestroyJoint(each.joint); }
			}
			ties = std::move(now);
		}

		void tell(std::vector<Strike>& struck) const
		{
			const auto idOf = [](b2ShapeId shape) { return static_cast<const Known*>(b2Shape_GetUserData(shape))->id; };
			const auto note = [&](b2ShapeId first, b2ShapeId second, b2Vec2 point, b2Vec2 normal, double speed)
			{
				if (!b2Shape_IsValid(first) || !b2Shape_IsValid(second)) { return; }
				const Strike strike{ idOf(first), idOf(second), spotOf(point), spotOf(normal) * -1.0, speed };
				const auto as = std::find_if(struck.begin(), struck.end(), [&](const Strike& each) { return each.first == strike.first && each.second == strike.second; });
				if (as == struck.end()) { struck.push_back(strike); }
				else if (as->speed < speed) { *as = strike; }
			};
			const b2ContactEvents events = b2World_GetContactEvents(id);
			for (int k = 0; k < events.hitCount; ++k)
			{
				const b2ContactHitEvent& hit = events.hitEvents[k];
				note(hit.shapeIdA, hit.shapeIdB, hit.point, hit.normal, static_cast<double>(hit.approachSpeed));
			}
			for (int k = 0; k < events.beginCount; ++k)
			{
				const b2ContactBeginTouchEvent& begin = events.beginEvents[k];
				note(begin.shapeIdA, begin.shapeIdB, begin.manifold.points[0].point, begin.manifold.normal, 0.0);
			}
		}
	};

	Box2dSolver::Box2dSolver() : world(std::make_unique<World>()) {}
	Box2dSolver::~Box2dSolver() = default;

	void Box2dSolver::forget() noexcept
	{
		world->ties.clear();
		for (const auto& [id, each] : world->known) { b2DestroyBody(each->body); }
		world->known.clear();
		struck.clear();
	}

	void Box2dSolver::play(std::vector<Solid>& solids, std::vector<Bond>& bonds, double seconds)
	{
		struck.clear();
		for (const auto& [id, each] : world->known) { each->used = false; }
		for (const Solid& solid : solids) { world->take(solid); }
		std::erase_if(world->known, [](const auto& each)
		{
			if (!each.second->used) { b2DestroyBody(each.second->body); }
			return !each.second->used;
		});
		world->tie(bonds);

		const int steps = std::max(1, static_cast<int>(std::ceil(seconds * kStepsASecond - 1e-4)));
		for (Bond& bond : bonds) { bond.pulling = 0.0; }
		for (int step = 0; step < steps; ++step)
		{
			for (const Solid& solid : solids)
			{
				if (solid.movable()) { b2Body_ApplyForceToCenter(world->bodyOf(solid.id), b2Of(solid.pull * (1.0 / solid.lightness)), false); }
			}
			b2World_Step(world->id, static_cast<float>(seconds / steps), kSmallSteps);
			world->tell(struck);
			for (std::size_t k = 0; k < bonds.size(); ++k)
			{
				if (!b2Joint_IsValid(world->ties[k].joint)) { continue; }
				const b2Vec2 force = b2Joint_GetConstraintForce(world->ties[k].joint);
				bonds[k].pulling += static_cast<double>(b2Length(force)) / steps;
			}
		}

		for (Solid& solid : solids)
		{
			solid.placed = solid.disturbed = false;
			if (!solid.movable()) { continue; }
			const b2BodyId body = world->bodyOf(solid.id);
			solid.at = spotOf(b2Body_GetPosition(body));
			solid.angle = static_cast<double>(b2Rot_GetAngle(b2Body_GetRotation(body)));
			solid.velocity = spotOf(b2Body_GetLinearVelocity(body));
			solid.spin = static_cast<double>(b2Body_GetAngularVelocity(body));
			solid.asleep = !b2Body_IsAwake(body);
		}
	}

	bool Box2dSolver::stands(std::uint64_t id) const noexcept
	{
		const auto at = world->known.find(id);
		if (at == world->known.end()) { return false; }
		const World::Known& it = *at->second;
		std::array<b2ContactData, 16> contacts{};
		const int count = b2Body_GetContactData(it.body, contacts.data(), static_cast<int>(contacts.size()));
		const double pull = std::hypot(it.pull.x, it.pull.y);
		for (int k = 0; k < count; ++k)
		{
			const b2ContactData& contact = contacts[static_cast<std::size_t>(k)];
			const Spot away = spotOf(contact.manifold.normal) * (B2_ID_EQUALS(contact.shapeIdB, it.shape) ? 1.0 : -1.0);
			if (contact.manifold.pointCount > 0 && -(away.x * it.pull.x + away.y * it.pull.y) > 0.5 * pull) { return true; }
		}
		return false;
	}
}
