// chipmunk.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#include "play/solvers/chipmunk.h"

#include <chipmunk/chipmunk.h>

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <limits>
#include <numbers>
#include <optional>
#include <unordered_map>
#include <utility>

namespace xge
{
	namespace
	{
		constexpr double kStepsASecond = 120.0;
		constexpr double kFriction = 0.5;
		// At rest this long below this speed, a heap goes to sleep.
		constexpr double kQuietSeconds = 0.5;
		constexpr double kQuietSpeed = 4.0;

		cpVect vectOf(Spot at) noexcept { return cpv(at.x, at.y); }
		Spot spotOf(cpVect at) noexcept { return { at.x, at.y }; }
	}

	struct ChipmunkSolver::World
	{
		struct Known
		{
			std::uint64_t id{};
			cpBody* body{};
			cpShape* shape{};
			// As it was last given to Chipmunk, to tell it only what changed.
			std::vector<Spot> corners;
			double radius{};
			double lightness{};
			double turnability{};
			Spot at;
			double angle{};
			Spot velocity;
			double spin{};
			Spot pull;
			Spot flow;
			std::optional<double> friction;
			double bounce{};
			bool ghost{ false };
			bool feet{ false };
			bool link{ false };
			std::uint64_t ties[2]{};
			bool used{ false };
		};
		struct Tied
		{
			Bond as;
			cpConstraint* joint{};
			bool used{ false };
		};

		cpSpace* space{ cpSpaceNew() };
		// Its places do not move: bodies point to them.
		std::unordered_map<std::uint64_t, std::unique_ptr<Known>> known;
		std::vector<Tied> ties;
		std::vector<Strike>* struck{};

		World()
		{
			cpSpaceSetSleepTimeThreshold(space, kQuietSeconds);
			cpSpaceSetIdleSpeedThreshold(space, kQuietSpeed);
			cpSpaceSetCollisionSlop(space, 0.1);
			cpCollisionHandler* touching = cpSpaceAddDefaultCollisionHandler(space);
			touching->userData = this;
			touching->beginFunc = begins;
			touching->preSolveFunc = meets;
		}
		~World()
		{
			clear();
			cpSpaceFree(space);
		}
		World(const World&) = delete;
		World& operator=(const World&) = delete;

		static Known& of(const cpBody* body) { return *static_cast<Known*>(cpBodyGetUserData(body)); }

		// A link of a rope touches neither other links nor the two it ties.
		static bool mayTouch(const Known& one, const Known& other)
		{
			const auto ties = [](const Known& link, const Known& with) { return link.link && (with.link || with.id == link.ties[0] || with.id == link.ties[1]); };
			return !one.ghost && !other.ghost && !ties(one, other) && !ties(other, one);
		}

		static cpBool begins(cpArbiter* touch, cpSpace*, cpDataPointer world)
		{
			cpBody* first{};
			cpBody* second{};
			cpArbiterGetBodies(touch, &first, &second);
			const Known& one = of(first);
			const Known& other = of(second);
			if (!mayTouch(one, other)) { return cpFalse; }
			const cpVect point = cpArbiterGetPointB(touch, 0);
			const cpVect normal = cpArbiterGetNormal(touch);
			const cpVect closing = cpvsub(cpBodyGetVelocityAtWorldPoint(first, point), cpBodyGetVelocityAtWorldPoint(second, point));
			static_cast<World*>(world)->struck->push_back({ one.id, other.id, spotOf(point), spotOf(cpvneg(normal)), std::max(0.0, cpvdot(closing, normal)) });
			return cpTrue;
		}

		// Of two that say a friction, the smaller; else the one that is said.
		// Of two bounces, the larger.
		static cpBool meets(cpArbiter* touch, cpSpace*, cpDataPointer)
		{
			cpBody* first{};
			cpBody* second{};
			cpArbiterGetBodies(touch, &first, &second);
			const Known& one = of(first);
			const Known& other = of(second);
			if (!mayTouch(one, other)) { return cpFalse; }
			const cpVect normal = cpArbiterGetNormal(touch);
			const auto clings = [](const Known& walker, cpVect out) { return walker.feet && !(dot(out, walker.pull) < -0.5 * std::hypot(walker.pull.x, walker.pull.y)); };
			double friction = one.friction && other.friction ? std::min(*one.friction, *other.friction) : one.friction.value_or(other.friction.value_or(kFriction));
			if (clings(one, cpvneg(normal)) || clings(other, normal)) { friction = 0.0; }
			cpArbiterSetFriction(touch, friction);
			cpArbiterSetRestitution(touch, std::max(one.bounce, other.bounce));
			const cpVect carried = vectOf(other.flow - one.flow);
			cpArbiterSetSurfaceVelocity(touch, cpvsub(carried, cpvmult(normal, cpvdot(carried, normal))));
			return cpTrue;
		}

		static double dot(cpVect one, Spot other) noexcept { return one.x * other.x + one.y * other.y; }

		static void pulled(cpBody* body, cpVect, cpFloat damping, cpFloat seconds)
		{
			cpBodyUpdateVelocity(body, vectOf(of(body).pull), damping, seconds);
		}

		void drop(Known& it)
		{
			cpSpaceRemoveShape(space, it.shape);
			cpShapeFree(it.shape);
			cpSpaceRemoveBody(space, it.body);
			cpBodyFree(it.body);
		}

		void untie(const Tied& tied)
		{
			if (tied.joint == nullptr) { return; }
			cpSpaceRemoveConstraint(space, tied.joint);
			cpConstraintFree(tied.joint);
		}

		void clear()
		{
			for (const Tied& each : ties) { untie(each); }
			ties.clear();
			for (const auto& [id, each] : known) { drop(*each); }
			known.clear();
		}

		void shape(Known& it, const Solid& solid)
		{
			if (it.shape != nullptr)
			{
				cpSpaceRemoveShape(space, it.shape);
				cpShapeFree(it.shape);
			}
			it.corners = solid.corners;
			it.radius = solid.radius;
			if (solid.corners.empty()) { it.shape = cpCircleShapeNew(it.body, solid.radius, cpvzero); }
			else
			{
				std::vector<cpVect> corners;
				corners.reserve(solid.corners.size());
				for (const Spot corner : solid.corners) { corners.push_back(vectOf(corner)); }
				it.shape = cpPolyShapeNew(it.body, static_cast<int>(corners.size()), corners.data(), cpTransformIdentity, 0.0);
			}
			cpSpaceAddShape(space, it.shape);
		}

		void take(const Solid& solid)
		{
			std::unique_ptr<Known>& place = known[solid.id];
			const bool isNew = !place;
			if (isNew)
			{
				place = std::make_unique<Known>();
				place->id = solid.id;
				place->body = solid.movable() ? cpBodyNew(1.0, 1.0) : cpBodyNewKinematic();
				cpBodySetUserData(place->body, place.get());
				if (solid.movable()) { cpBodySetVelocityUpdateFunc(place->body, pulled); }
				cpSpaceAddBody(space, place->body);
			}
			Known& it = *place;
			it.used = true;
			const bool changed = it.friction != solid.friction || it.bounce != solid.bounce || it.flow != solid.flow || it.pull != solid.pull || it.ghost != solid.ghost;
			it.friction = solid.friction;
			it.bounce = solid.bounce;
			it.flow = solid.flow;
			it.pull = solid.pull;
			it.ghost = solid.ghost;
			it.feet = solid.feet;
			it.link = solid.link;
			it.ties[0] = solid.ties[0];
			it.ties[1] = solid.ties[1];

			const bool moved = isNew || (solid.movable() ? solid.placed : it.at != solid.at || it.angle != solid.angle);
			if (moved)
			{
				cpBodySetPosition(it.body, vectOf(solid.at));
				cpBodySetAngle(it.body, solid.angle);
			}
			if (isNew || it.radius != solid.radius || it.corners != solid.corners) { shape(it, solid); }
			else if (moved) { cpSpaceReindexShapesForBody(space, it.body); }

			if (!solid.movable())
			{
				// One that stands still is still to Chipmunk too: what lies on
				// one that moves never sleeps.
				const bool still = solid.velocity == Spot{} && solid.spin == 0.0;
				const cpBodyType type = still ? CP_BODY_TYPE_STATIC : CP_BODY_TYPE_KINEMATIC;
				if (cpBodyGetType(it.body) != type) { cpBodySetType(it.body, type); }
				if (!still)
				{
					cpBodySetVelocity(it.body, vectOf(solid.velocity));
					cpBodySetAngularVelocity(it.body, solid.spin);
				}
				else if (moved || changed) { cpBodyActivateStatic(it.body, nullptr); }
				it.at = solid.at;
				it.angle = solid.angle;
				return;
			}
			if (it.lightness != solid.lightness || it.turnability != solid.turnability)
			{
				it.lightness = solid.lightness;
				it.turnability = solid.turnability;
				cpBodySetMass(it.body, 1.0 / solid.lightness);
				cpBodySetMoment(it.body, solid.turnability > 0.0 ? 1.0 / solid.turnability : std::numeric_limits<double>::infinity());
			}
			if (isNew || it.velocity != solid.velocity) { cpBodySetVelocity(it.body, vectOf(solid.velocity)); }
			if (isNew || it.spin != solid.spin) { cpBodySetAngularVelocity(it.body, solid.spin); }
			if (solid.disturbed || changed) { cpBodyActivate(it.body); }
		}

		static bool same(const Bond& one, const Bond& other)
		{
			return one.kind == other.kind && one.first == other.first && one.second == other.second && one.onFirst == other.onFirst && one.onSecond == other.onSecond
				&& one.length == other.length && one.bounces == other.bounces && one.damping == other.damping;
		}

		// How light the two are together, pulled along the line between their
		// tied places: what turns `bounces` a second into a stiffness.
		static double lightnessAlong(const Known& one, const Bond& bond, const Known& other)
		{
			const cpVect from = cpBodyLocalToWorld(one.body, vectOf(bond.onFirst));
			const cpVect to = cpBodyLocalToWorld(other.body, vectOf(bond.onSecond));
			const cpVect along = cpvnormalize(cpvsub(to, from));
			const auto turned = [&](const Known& it, cpVect at)
			{
				const double arm = cpvcross(cpvsub(at, cpBodyGetPosition(it.body)), along);
				return it.lightness + it.turnability * arm * arm;
			};
			return turned(one, from) + turned(other, to);
		}

		cpConstraint* join(const Bond& bond) const
		{
			if (!known.contains(bond.first) || !known.contains(bond.second)) { return nullptr; }
			const Known& one = *known.at(bond.first);
			const Known& other = *known.at(bond.second);
			const cpVect onFirst = vectOf(bond.onFirst);
			const cpVect onSecond = vectOf(bond.onSecond);
			cpConstraint* joint{};
			switch (bond.kind)
			{
			case Bond::Kind::Pin:
				joint = cpPivotJointNew2(one.body, other.body, onFirst, onSecond);
				break;
			case Bond::Kind::Rod:
				joint = cpPinJointNew(one.body, other.body, onFirst, onSecond);
				cpPinJointSetDist(joint, bond.length);
				break;
			case Bond::Kind::Limit:
				joint = cpSlideJointNew(one.body, other.body, onFirst, onSecond, 0.0, bond.length);
				break;
			case Bond::Kind::Spring:
			{
				const double rate = 2.0 * std::numbers::pi * bond.bounces;
				const double light = lightnessAlong(one, bond, other);
				const double mass = light > 0.0 ? 1.0 / light : 0.0;
				joint = cpDampedSpringNew(one.body, other.body, onFirst, onSecond, bond.length, mass * rate * rate, 2.0 * mass * bond.damping * rate);
				break;
			}
			}
			// Two that are tied still touch, unless they are pinned.
			cpConstraintSetCollideBodies(joint, bond.kind == Bond::Kind::Pin ? cpFalse : cpTrue);
			cpSpaceAddConstraint(space, joint);
			cpBodyActivate(one.body);
			cpBodyActivate(other.body);
			return joint;
		}

		void tie(const std::vector<Bond>& bonds)
		{
			for (Tied& each : ties) { each.used = false; }
			std::vector<Tied> now;
			now.reserve(bonds.size());
			for (const Bond& bond : bonds)
			{
				const auto as = std::find_if(ties.begin(), ties.end(), [&](const Tied& each) { return !each.used && same(each.as, bond); });
				if (as != ties.end()) { as->used = true; }
				now.push_back({ bond, as != ties.end() ? as->joint : nullptr, true });
			}
			for (const Tied& each : ties)
			{
				if (!each.used) { untie(each); }
			}
			for (Tied& each : now)
			{
				if (each.joint == nullptr) { each.joint = join(each.as); }
			}
			ties = std::move(now);
		}

		// A body takes its ties along when it goes.
		void untieWhatIsGone()
		{
			std::erase_if(ties, [this](const Tied& each)
			{
				const bool gone = each.joint == nullptr || !known.at(each.as.first)->used || !known.at(each.as.second)->used;
				if (gone) { untie(each); }
				return gone;
			});
		}
	};

	ChipmunkSolver::ChipmunkSolver() : world(std::make_unique<World>()) { world->struck = &struck; }
	ChipmunkSolver::~ChipmunkSolver() = default;

	void ChipmunkSolver::forget() noexcept
	{
		world->clear();
		struck.clear();
	}

	void ChipmunkSolver::play(std::vector<Solid>& solids, std::vector<Bond>& bonds, double seconds)
	{
		struck.clear();
		for (const auto& [id, each] : world->known) { each->used = false; }
		for (const Solid& solid : solids) { world->take(solid); }
		world->untieWhatIsGone();
		std::erase_if(world->known, [this](const auto& each)
		{
			if (!each.second->used) { world->drop(*each.second); }
			return !each.second->used;
		});
		world->tie(bonds);

		const int steps = std::max(1, static_cast<int>(std::ceil(seconds * kStepsASecond - 1e-4)));
		const double step = seconds / steps;
		for (Bond& bond : bonds) { bond.pulling = 0.0; }
		for (int k = 0; k < steps && step > 0.0; ++k)
		{
			cpSpaceStep(world->space, step);
			for (std::size_t at = 0; at < bonds.size(); ++at)
			{
				if (world->ties[at].joint != nullptr) { bonds[at].pulling += cpConstraintGetImpulse(world->ties[at].joint) / step / steps; }
			}
		}

		for (Solid& solid : solids)
		{
			solid.placed = solid.disturbed = false;
			if (!solid.movable()) { continue; }
			World::Known& it = *world->known.at(solid.id);
			solid.at = spotOf(cpBodyGetPosition(it.body));
			solid.angle = cpBodyGetAngle(it.body);
			solid.asleep = cpBodyIsSleeping(it.body) != cpFalse;
			solid.velocity = it.velocity = solid.asleep ? Spot{} : spotOf(cpBodyGetVelocity(it.body));
			solid.spin = it.spin = solid.asleep ? 0.0 : cpBodyGetAngularVelocity(it.body);
		}
	}

	bool ChipmunkSolver::stands(std::uint64_t id) const noexcept
	{
		const auto at = world->known.find(id);
		if (at == world->known.end()) { return false; }
		struct Look
		{
			Spot pull;
			bool held{ false };
		};
		Look look{ at->second->pull, false };
		cpBodyEachArbiter(at->second->body, [](cpBody*, cpArbiter* touch, void* looks)
		{
			Look& its = *static_cast<Look*>(looks);
			// Out of this body, toward what it touches.
			const cpVect toward = cpArbiterGetNormal(touch);
			if (World::dot(toward, its.pull) > 0.5 * std::hypot(its.pull.x, its.pull.y)) { its.held = true; }
		}, &look);
		return look.held;
	}
}
