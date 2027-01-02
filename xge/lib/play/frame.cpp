// frame.cpp
// XML Game Engine
// author: beefviper
// date: Oct 12, 2026

#include "play/frame.h"

#include "engine/work.h"
#include "play/collision.h"
#include "play/geometry.h"
#include "play/fields.h"
#include "play/maze.h"
#include "play/moves.h"
#include "play/verbs.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <limits>
#include <memory>
#include <optional>
#include <span>
#include <utility>
#include <vector>

namespace xge
{
	namespace
	{
		// What an object's held keys drive, still for one no key drives.
		const Drive& driveOf(FrameRules& rules, const Object& object)
		{
			static const Drive still{};
			const Drive* drive = rules.parts().drives.find(object.id);
			return drive ? *drive : still;
		}

		// Each object of `objects` that has a part in `store`, with it, in
		// object order: a pass over the few that have it, not over all.
		template <typename Part, typename Work>
		void eachWithPart(std::vector<Object>& objects, FrameRules& rules, Store<Part>& store, Work&& work)
		{
			store.each([&](ObjectId id, Part& part)
			{
				const std::size_t at = rules.parts().at(id);
				if (at < objects.size() && objects[at].id == id) { work(objects[at], part); }
			});
		}

		// What a rate of loss (a <drag>, a <grip>) leaves of a speed over a
		// step: e to the -rate t (infinite: nothing). Worked out once for
		// each rate a step, not for each object.
		class KeptOver
		{
		public:
			explicit KeptOver(float stepT) : t(stepT) {}
			float operator()(float rate)
			{
				if (rate != lastRate)
				{
					lastRate = rate;
					lastKept = std::isinf(rate) ? 0.0f : std::exp(-rate * t);
				}
				return lastKept;
			}

		private:
			float t;
			float lastRate{ -1.0f };
			float lastKept{ 1.0f };
		};

		// Whether something the climber lands on (a class or object one of
		// its <land /> rules names) is under it with its top at `feet`, give
		// or take a couple of pixels (a sloped girder). Under any of it: a
		// ladder can come up through a hole between two pieces of ground.
		bool floorAt(const std::vector<Object>& objects, const Object& climber, float feet, FrameRules& rules)
		{
			for (const auto& rule : climber.kind->collisionData.others)
			{
				if (std::none_of(rule.commands.begin(), rule.commands.end(), [](const Command& command) { return std::holds_alternative<CmdLand>(shapeOf(command)); }))
				{
					continue;
				}
				for (const Object& other : objects)
				{
					if (&other == &climber || !rules.inPlay(other)) { continue; }
					if (!rule.filterClass.empty() && other.objClass != rule.filterClass) { continue; }
					if (!rule.filterObject.empty() && !other.named(rule.filterObject)) { continue; }
					const bool under = climber.position.x < other.position.x + other.size.x && other.position.x < climber.position.x + climber.size.x;
					if (under && std::abs(other.position.y - feet) <= 2.0f)
					{
						return true;
					}
				}
			}
			return false;
		}

		// A <climb>: one on the ground at a ladder (its climbClass under its
		// middle), asked to go up or down, gets on, lined up; on it, it goes
		// the step held, with no pull, and gets off at either end (climbLadder).
		// Pieces stacked one on another, as wide and lined up, are one ladder.
		void applyClimbing(std::vector<Object>& objects, FrameRules& rules, float t)
		{
			eachWithPart(objects, rules, rules.parts().climbs, [&](Object& object, Object::Climb& climb)
			{
				if (climb.climbClass.empty() || !rules.inPlay(object)) { return; }

				const auto isLadder = [&](const Object& other)
					{
						return &other != &object && other.objClass == climb.climbClass && rules.inPlay(other);
					};
				const Box climber{ object.position, object.size };
				const auto ladder = std::find_if(objects.begin(), objects.end(), [&](const Object& other)
					{
						return isLadder(other) && atLadder(climber, { other.position, other.size });
					});

				if (ladder == objects.end())
				{
					object.footing.climbing = false;
					return;
				}

				Box whole{ ladder->position, ladder->size };
				for (bool grew = true; grew;)
				{
					grew = false;
					for (const Object& other : objects)
					{
						if (!isLadder(other) || !(other.size.y > 0.0f) || std::abs(other.position.x - whole.position.x) > 0.5f || std::abs(other.size.x - whole.size.x) > 0.5f) { continue; }
						const Box piece{ other.position, other.size };
						if (std::abs(piece.top() - whole.bottom()) <= 0.5f)
						{
							whole.size.y += piece.size.y;
							grew = true;
						}
						else if (std::abs(piece.bottom() - whole.top()) <= 0.5f)
						{
							whole.position.y -= piece.size.y;
							whole.size.y += piece.size.y;
							grew = true;
						}
					}
				}

				// A player's climb holds at an end with nothing there to
				// stand on (the top of a broken ladder) rather than stepping
				// off into the air; one a rule started lets go anyway.
				const float step = climb.activeClimb[1] - climb.activeClimb[0];
				const bool holding = object.footing.climbing && !climb.climbOnce && step != 0.0f;
				const bool holdTop = holding && step < 0.0f && !floorAt(objects, object, whole.top(), rules);
				const bool holdBottom = holding && step > 0.0f && !floorAt(objects, object, whole.bottom(), rules);
				const bool wasClimbing = object.footing.climbing;
				if (!climbLadder(object.position, object.velocity, object.size, step, t, object.footing.climbing, object.footing.grounded, whole, holdTop, holdBottom))
				{
					return;
				}

				if (!wasClimbing) { object.footing.jumping = false; }
				if (wasClimbing && !object.footing.climbing && climb.climbOnce)
				{
					climb.activeClimb = {};
					climb.climbOnce = false;
				}

				if (!object.footing.climbing)
				{
					const Drive& drive = driveOf(rules, object);
					object.velocity.x = drive.moveStep[static_cast<std::size_t>(Direction::Right)]
						- drive.moveStep[static_cast<std::size_t>(Direction::Left)];
				}
			});
		}

		// The ground: a thing with a <grip> whose middle is over a <surface>
		// (the last in the file's order, of those in play) has that
		// surface's drag and grip this frame in place of its own.
		void findGround(std::vector<Object>& objects, FrameRules& rules)
		{
			const Store<Object::Surface>& kinds = rules.parts().surfaces;
			std::vector<std::pair<const Object*, const Object::Surface*>> surfaces;
			for (auto& object : objects)
			{
				object.ground = { object.motion.drag, object.motion.grip };
				if (kinds.size() == 0) { continue; }
				const Object::Surface* surface = kinds.find(object.id);
				if (!surface) { continue; }
				const Object::Flow* flow = rules.parts().flows.find(object.id);
				object.ground.flows = flow && (flow->speed.x != 0.0f || flow->speed.y != 0.0f);
				if (rules.inPlay(object)) { surfaces.emplace_back(&object, surface); }
			}
			if (surfaces.empty()) { return; }

			for (auto& object : objects)
			{
				if (std::isinf(object.motion.grip) || kinds.has(object.id) || !rules.inPlay(object)) { continue; }
				const Vector2f middle = middleOf(object);
				for (auto ground = surfaces.rbegin(); ground != surfaces.rend(); ++ground)
				{
					const Object& surface = *ground->first;
					const Vector2f size = sizeOf(surface);
					if (middle.x < surface.position.x || middle.y < surface.position.y
						|| middle.x >= surface.position.x + size.x || middle.y >= surface.position.y + size.y)
					{
						continue;
					}
					if (ground->second->drag) { object.ground.drag = *ground->second->drag; }
					if (ground->second->grip) { object.ground.grip = *ground->second->grip; }
					break;
				}
			}
		}

		// What each thing with a <mass> is in: how much of it (its box) is in
		// an <air> or a <water> says how much of that it feels, the heavier the
		// less but for the water's lift; and whose <gravity> its middle is in,
		// the last in the file's order. Asked of where it is halfway through
		// the frame, or what bobs would bob higher and higher.
		void findSurroundings(std::vector<Object>& objects, FrameRules& rules, float seconds)
		{
			Parts& parts = rules.parts();
			if (parts.fluids.size() == 0 && parts.gravities.size() == 0) { return; }
			for (auto& object : objects) { object.around = {}; }

			eachWithPart(objects, rules, parts.fluids, [&](Object& stuff, const Object::Fluid& fluid)
			{
				if (!rules.inPlay(stuff)) { return; }
				const Object::Flow* flow = parts.flows.find(stuff.id);
				const Vector2f size = sizeOf(stuff);
				for (auto& object : objects)
				{
					if (object.motion.mass <= 0.0f || &object == &stuff || !rules.inPlay(object)) { continue; }
					const Vector2f its = sizeOf(object);
					const Vector2f at = object.position + object.velocity * (seconds * 0.5f);
					const float across = std::min(at.x + its.x, stuff.position.x + size.x) - std::max(at.x, stuff.position.x);
					const float down = std::min(at.y + its.y, stuff.position.y + size.y) - std::max(at.y, stuff.position.y);
					if (across <= 0.0f || down <= 0.0f) { continue; }
					const float share = across * down / (its.x * its.y);
					const float rate = fluid.drag * share / object.motion.mass;
					object.around.any = true;
					object.around.drag += rate;
					if (flow) { object.around.push += flow->speed * rate; }
					if (fluid.water && object.motion.density > 0.0f) { object.around.lift += share / object.motion.density; }
				}
			});
			eachWithPart(objects, rules, parts.gravities, [&](Object& zone, const Object::Gravity& gravity)
			{
				if (!rules.inPlay(zone)) { return; }
				const Vector2f size = sizeOf(zone);
				for (auto& object : objects)
				{
					if (object.motion.mass <= 0.0f || &object == &zone || !rules.inPlay(object)) { continue; }
					const Vector2f middle = middleOf(object) + object.velocity * (seconds * 0.5f);
					if (middle.x < zone.position.x || middle.y < zone.position.y || middle.x >= zone.position.x + size.x || middle.y >= zone.position.y + size.y) { continue; }
					object.around.any = true;
					object.around.gravity = gravity.pull;
				}
			});
			// Of several waters over one another, no more than a full one's lift.
			for (auto& object : objects)
			{
				if (object.around.lift > 0.0f) { object.around.lift = std::min(object.around.lift, 1.0f / object.motion.density); }
			}
		}

		// <grip>: what an object's held moves ask for, it goes a part of the way
		// to each frame, so it slides into a walk and out of one. Across,
		// unless a jump holds it; up and down too, when nothing pulls it.
		// With a <heading> it is a wheel's grip instead: each frame its speed
		// across the way it faces loses that share, so it goes where it
		// points and slides when the grip is low (a car on oil).
		void applyGrip(std::vector<Object>& objects, FrameRules& rules, float seconds)
		{
			KeptOver kept(seconds);
			// Close enough to the speed asked for to be it: a twentieth of a
			// pixel a sixtieth of a second.
			const float snap = 0.05f / kSixtieth;
			for (auto& object : objects)
			{
				if (std::isinf(object.motion.grip) || object.footing.climbing || !rules.inPlay(object)) { continue; }

				if (object.turning.hasHeading)
				{
					const Vector2f way = ahead(object.heading);
					const float along = dotOf(object.velocity, way);
					const Vector2f across = object.velocity - way * along;
					object.velocity -= across * (1.0f - kept(object.ground.grip));
					continue;
				}

				const float keeps = kept(object.ground.grip);
				const auto ease = [&](float& velocity, float toward)
				{
					velocity = toward + (velocity - toward) * keeps;
					if (std::abs(toward - velocity) < snap) { velocity = toward; }
				};
				const Vector2f wanted = driveOf(rules, object).wanted();
				if (!object.footing.jumping)
				{
					ease(object.velocity.x, wanted.x);
				}
				if (object.acceleration.y == 0.0f)
				{
					ease(object.velocity.y, wanted.y);
				}
			}
		}

		// How an object is moving, for its <poses>: in the air (a timed hop under
		// way, or nothing under it while something pulls it) rising or
		// falling; on the ground standing, walking, or, with a <grip> below 1,
		// skidding while it slides another way to the one its keys ask for.
		// Thrusting, before any of those, while a held <thrust> or
		// <thrust direction> is on.
		Object::Pose poseOf(const Object& object, const Drive& drive, const Object::Flight* flight)
		{
			if (!drive.thrustAhead.empty()
				|| std::any_of(drive.thrust.begin(), drive.thrust.end(), [](float amount) { return amount != 0.0f; }))
			{
				return Object::Pose::Thrusting;
			}
			if (flight)
			{
				return flight->flown * 2.0 < static_cast<double>(flight->seconds) ? Object::Pose::Rising : Object::Pose::Falling;
			}
			const bool pulled = object.acceleration.y != 0.0f;
			if (pulled && !object.footing.grounded)
			{
				return object.velocity.y < 0.0f ? Object::Pose::Rising : Object::Pose::Falling;
			}
			if (object.velocity.x == 0.0f && (pulled || object.velocity.y == 0.0f)) { return Object::Pose::Standing; }

			const auto& step = drive.moveStep;
			const float wanted = step[static_cast<std::size_t>(Direction::Right)] - step[static_cast<std::size_t>(Direction::Left)];
			const auto sign = [](float value) { return (value > 0.0f) - (value < 0.0f); };
			if (!std::isinf(object.motion.grip) && object.velocity.x != 0.0f && sign(wanted) != sign(object.velocity.x)) { return Object::Pose::Skidding; }
			return Object::Pose::Walking;
		}

		// After the frame's move: which way each object with a <mirror> is
		// going, and the look each with <poses> takes for how it moves, while
		// it shows one of them (a <become> to another look takes it out of
		// its poses until one brings it back).
		void takePoses(std::vector<Object>& objects, FrameRules& rules)
		{
			for (auto& object : objects)
			{
				if (!object.mirror.on && !object.looks.set->hasPoses) { continue; }
				if (!rules.inPlay(object)) { continue; }

				if (object.mirror.on)
				{
					const auto& step = driveOf(rules, object).moveStep;
					const float wanted = step[static_cast<std::size_t>(Direction::Right)] - step[static_cast<std::size_t>(Direction::Left)];
					if (wanted != 0.0f) { object.mirror.goingLeft = wanted < 0.0f; }
					else if (const Object::Flight* flight = object.airborne ? rules.parts().flights.find(object.id) : nullptr; flight && flight->whole.x != 0.0f) { object.mirror.goingLeft = flight->whole.x < 0.0f; }
					else if (object.velocity.x != 0.0f) { object.mirror.goingLeft = object.velocity.x < 0.0f; }
					object.faceMirror();
				}

				if (!object.looks.set->hasPoses) { continue; }
				const auto& poses = object.looks.set->poses;
				if (std::find(poses.begin(), poses.end(), object.looks.shown) == poses.end()) { continue; }

				const std::size_t look = poses[static_cast<std::size_t>(poseOf(object, driveOf(rules, object), rules.parts().flights.find(object.id)))];
				if (look != object.looks.shown) { object.showLook(look); }
			}
		}

		// How much of what a pull gains a speed this step the move is to go
		// without (Object::Motion::gained): all of it goes by the mean. By euler
		// it still leans that way, so that what stands on something meets it.
		float gainedShare(const Object& object) noexcept
		{
			switch (sumsInUse().pullsOf(object.objClass))
			{
			case Sums::Pulls::Euler: return 2.0f - 2.0f / 1024.0f;
			case Sums::Pulls::Symplectic: return 0.0f;
			default: return 1.0f;
			}
		}

		// A constant pull (<acceleration>, gravity being one with only a y)
		// and held thrust (<thrust direction>) both change an object's velocity,
		// once a frame, before it is moved. Thrust that burns a variable takes
		// 1 off it every frame it is on, and does nothing while the variable
		// is at 0 or below: a ship out of fuel still falls.
		void applyAcceleration(std::vector<Object>& objects, FrameRules& rules, float seconds)
		{
			const float t = seconds;
			KeptOver kept(t);
			for (auto& object : objects)
			{
				object.motion.gained = {};

				// Nothing to do for most things (a wall): looked at before
				// asking whether it is in play.
				const Drive& drive = driveOf(rules, object);
				const bool thrusting = drive.thrust[0] != 0.0f || drive.thrust[1] != 0.0f
					|| drive.thrust[2] != 0.0f || drive.thrust[3] != 0.0f;
				if (!thrusting && !object.turning.hasHeading && !object.around.any && object.ground.drag == 0.0f && object.acceleration.x == 0.0f && object.acceleration.y == 0.0f)
				{
					continue;
				}

				// Held still, as under a pause: the turn it was making stops too.
				if (!rules.inPlay(object))
				{
					object.turning.spin = 0.0f;
					continue;
				}

				// On a ladder nothing pulls it (applyClimbing moves it).
				if (object.footing.climbing) { continue; }

				// A body takes its pull through the frame, with all that pushes
				// it (Bodies::play).
				Object::Body* body = object.isBody && object.motion.mass > 0.0f ? rules.parts().bodies.find(object.id) : nullptr;

				// At rest (Object::Rest): nothing pulls it while it lies
				// where it came to rest, still, on something still there as
				// it was. Anything else wakes it.
				if (Object::Rest* rest = body ? nullptr : rules.parts().rests.find(object.id); rest && object.motion.friction > 0.0f)
				{
					if (rest->settledAge < 1000.0f) { rest->settledAge += seconds; }
					if (rest->resting)
					{
						rest->resting = object.velocity.x == 0.0f && object.velocity.y == 0.0f && object.position == rest->at
							&& std::all_of(rest->on.begin(), rest->on.end(), [&](const Object::Support& support)
								{
									const auto under = std::find_if(objects.begin(), objects.end(), [&](const Object& other) { return other.name == support.name; });
									return under != objects.end() && rules.inPlay(*under) && under->position == support.at
										&& under->heading == support.heading && under->turning.spin == 0.0f;
								});
					}
					if (object.around.any) { rest->resting = false; }
					if (rest->resting) { continue; }
				}

				const Vector2f was = object.velocity;
				const Object::Surroundings& around = object.around;
				Vector2f change = around.gravity.value_or(object.acceleration);
				change = change * (1.0f - around.lift) + around.push;

				// A thruster with no fuel does nothing.
				const auto burnFuel = [&](const Name burn)
				{
					return burn.empty() || rules.burn(object, burn);
				};

				for (std::size_t i = 0; i < drive.thrust.size(); ++i)
				{
					const float amount = drive.thrust[i];
					if (amount == 0.0f) { continue; }

					if (!burnFuel(drive.thrustBurn[i])) { continue; }

					switch (static_cast<Direction>(i))
					{
					case Direction::Up:    change.y -= amount; break;
					case Direction::Down:  change.y += amount; break;
					case Direction::Left:  change.x -= amount; break;
					case Direction::Right: change.x += amount; break;
					}
				}

				// Turning, and thrust along the way the object then faces. A
				// heading is degrees clockwise from straight up.
				if (object.turning.hasHeading)
				{
					const float turn = drive.turn[static_cast<std::size_t>(Direction::Right)]
						- drive.turn[static_cast<std::size_t>(Direction::Left)];
					if (body)
					{
						if (turn != 0.0f) { body->turned = turn; }
					}
					else if (turn != 0.0f)
					{
						object.heading = std::fmod(object.heading + turn * t, 360.0f);
						if (object.heading < 0.0f) { object.heading += 360.0f; }
						object.showHeading();
					}

					// A swing: held, on through its stroke; let go, back. The
					// stroke is half a cosine, still at both ends and fastest half
					// way. The turn is its spin this frame, swept by moveObjects.
					object.turning.spin = 0.0f;
					if (Object::Swing* swing = rules.parts().swings.find(object.id); swing && swing->seconds > 0.0f)
					{
						const float stroke = seconds / swing->seconds;
						const float done = std::clamp(swing->done + (swing->held ? stroke : -stroke), 0.0f, 1.0f);
						if (done != swing->done)
						{
							swing->done = done;
							const float pi = 3.14159265358979323846f;
							const float eased = (1.0f - std::cos(pi * done)) / 2.0f;
							float now = std::fmod(startOf(rules.parts(), object).heading + swing->by * eased, 360.0f);
							if (now < 0.0f) { now += 360.0f; }
							object.turning.spin = turnBetween(object.heading, now);
							object.turning.spinOver = t;
							object.heading = now;
							object.showHeading();
						}
					}

					// A sway: there and back by itself, a sine of its age, so
					// still at both ends and fastest through the middle.
					if (Object::Sway* sway = rules.parts().sways.find(object.id))
					{
						sway->age += seconds;
						const float pi = 3.14159265358979323846f;
						float now = std::fmod(startOf(rules.parts(), object).heading + sway->degrees * std::sin(2.0f * pi * sway->age / sway->seconds), 360.0f);
						if (now < 0.0f) { now += 360.0f; }
						object.turning.spin = turnBetween(object.heading, now);
						object.turning.spinOver = t;
						object.heading = now;
						object.showHeading();
					}

					for (const auto& [action, thrust] : drive.thrustAhead)
					{
						if (burnFuel(thrust.second))
						{
							change += ahead(object.heading) * thrust.first;
						}
					}
				}

				// Drag: what is left of the speed after this step, losing its
				// share each unit of time while the push goes on (the sums are
				// exact for a steady push: v' = a - k v). `gained` is what the
				// sweep takes off the step's end speed to go the step's true
				// way: twice the end speed less the step's mean.
				const float drag = object.ground.drag + around.drag;
				if (body)
				{
					body->pull = change;
					body->drag = drag;
				}
				else if (drag == 0.0f)
				{
					object.velocity += change * t;
					object.motion.gained = (object.velocity - was) * gainedShare(object);
				}
				else if (std::isinf(drag) || !(t > 0.0f))
				{
					object.velocity = std::isinf(drag) ? Vector2f{} : was;
					object.motion.gained = object.velocity * 2.0f;
				}
				else
				{
					// In doubles, as what barely touches the water loses so
					// little that a float would not hold it.
					const auto k = static_cast<double>(drag);
					const auto whole = static_cast<double>(t);
					const double lost = -std::expm1(-k * whole) / k;
					const auto lag = static_cast<float>((whole - lost) / k);
					object.velocity = was * kept(drag) + change * static_cast<float>(lost);
					const Vector2f mean = (was * static_cast<float>(lost) + change * lag) * (1.0f / t);
					object.motion.gained = (object.velocity - mean) * (2.0f * gainedShare(object));
				}
			}
		}

		// Makes the hops queued by hop.*() actions. A hop is a step, not a
		// slide: the object is simply somewhere else, one step away, before
		// this frame's collisions are worked out, so it is judged by where it
		// lands and not by what it would have brushed past on the way (being
		// somewhere new, it counts as having moved). A hop that would take it
		// out of the window is refused.
		void applyHops(std::vector<Object>& objects, const WindowDesc& window, FrameRules& rules, float seconds)
		{
			const Vector2f windowSize{ window.width, window.height };

			for (auto& object : objects)
			{
				// Whatever last frame's collisions said, this frame's start
				// over: what it rides, and whether it stands on something.
				object.riding = {};
				object.fromFlow = std::numeric_limits<float>::infinity();
				object.footing.grounded = false;

				// A jump under way goes on by this step's share of it, and a
				// step it ends inside lands it at its end; the step it lands,
				// it counts as having moved, so it meets whatever it landed on.
				if (Object::Flight* flight = object.airborne ? rules.parts().flights.find(object.id) : nullptr)
				{
					const double whole = static_cast<double>(flight->seconds);
					double flown = flight->flown + static_cast<double>(seconds);
					if (flown >= whole - static_cast<double>(kTimeSlack)) { flown = whole; }
					if (rules.inPlay(object))
					{
						const float share = static_cast<float>((flown - flight->flown) / whole);
						const Vector2f target = object.position + flight->whole * share;
						if (insideWindow({ target, object.size }, windowSize)) { object.position = target; }
					}
					flight->flown = flown;
					const bool landed = flown >= whole;

					// An arc: drawn up off its way and back down, highest
					// halfway, on the ground again as it lands.
					if (flight->arc > 0.0f)
					{
						const float t = static_cast<float>(flown / whole);
						object.altitude = landed ? 0.0f : 4.0f * flight->arc * t * (1.0f - t);
					}
					if (landed)
					{
						rules.parts().flights.remove(object.id);
						object.airborne = false;
					}
				}

				if (object.hopPending.x == 0 && object.hopPending.y == 0)
				{
					continue;
				}

				const Vector2f target = object.position + object.hopPending;
				object.hopPending = {};

				if (!rules.inPlay(object)) { continue; }

				if (insideWindow({ target, object.size }, windowSize))
				{
					object.position = target;
				}
			}
		}

		// The object of that name, or null.
		Object* named(std::vector<Object>& objects, const std::string& name)
		{
			const auto found = std::find_if(objects.begin(), objects.end(), [&](const Object& object) { return object.name == name; });
			return found == objects.end() ? nullptr : &*found;
		}

		// What is carried goes the way its carrier goes this frame, lent the
		// carrier's motion as a ride is, so it is swept and meets what is on
		// the way (a key reaching a gate). One of the two out of play, and it
		// is put down.
		void lendCarried(std::vector<Object>& objects, FrameRules& rules)
		{
			if (rules.parts().carries.size() == 0) { return; }
			for (auto& carrier : objects)
			{
				Object::Carry* carry = rules.parts().carries.find(carrier.id);
				if (!carry || carry->what.empty()) { continue; }

				Object* item = named(objects, carry->what);
				const bool there = item && carrier.isVisible && item->isVisible;
				const int playing = there ? rules.inPlay(carrier) + rules.inPlay(*item) : 0;
				if (there && playing == 0) { continue; } // paused: still held when play goes on
				if (playing < 2)
				{
					carry->what.clear();
					continue;
				}

				if (carrier.isBody && item->isBody && item->motion.mass > 0.0f) { continue; } // pinned (Bodies)
				item->riding = motionOf(carrier, 1.0f) - item->velocity;
			}
		}

		// After the move: what is carried is put exactly where it is held
		// (the carrier may have been stopped on the way, or hopped), and
		// what was put down can be picked up again once the two are apart.
		void holdCarried(std::vector<Object>& objects, FrameRules& rules)
		{
			if (rules.parts().carries.size() == 0) { return; }
			for (auto& carrier : objects)
			{
				Object::Carry* carry = rules.parts().carries.find(carrier.id);
				if (!carry) { continue; }
				if (!carry->what.empty())
				{
					Object* item = named(objects, carry->what);
					if (item && !(carrier.isBody && item->isBody && item->motion.mass > 0.0f))
					{
						if (carrier.turning.hasHeading)
						{
							// Round its pivot as it turns, going as fast as
							// that point of it: let go, it flies off so.
							const Vector2f middle = carrier.pivotOnScreen() + turnedBy(carry->fromPivot, carrier.heading - carry->heading);
							item->position = middle - sizeOf(*item) * 0.5f;
							item->velocity = carrier.velocityAt(middle);
						}
						else
						{
							item->position = carrier.position + carry->offset;
						}
					}
				}

				if (!carry->dropped.empty())
				{
					const Object* item = named(objects, carry->dropped);
					if (!item || !boxesOverlap({ carrier.position, sizeOf(carrier) }, { item->position, sizeOf(*item) }))
					{
						carry->dropped.clear();
					}
				}
			}
		}

		// <pull>: toward the middle of the nearest of each, that much speed a
		// frame. <seek>: the way it goes turned toward the nearest of its
		// target, and its heading with it.
		void pullAndSeek(std::vector<Object>& objects, FrameRules& rules, float t)
		{
			const auto inPlay = [&](const Object& other) { return rules.inPlay(other); };
			eachWithPart(objects, rules, rules.parts().pulls, [&](Object& object, const Object::Pull& part)
			{
				const Object::Pull* pull = &part;
				if (!rules.inPlay(object)) { return; }

				const Vector2f middle = middleOf(object);
				const auto pulledAt = [&](const Vector2f& place)
				{
					Vector2f gains;
					for (const auto& [name, strength] : pull->toward)
					{
						const Object* toward = nearestInPlay(objects, object, name, inPlay);
						if (!toward) { continue; }
						if (const auto way = wayTo(place, middleOf(*toward))) { gains += *way * (strength * t); }
					}
					return gains;
				};
				const Vector2f gains = pulledAt(middle);
				if (Object::Body* body = object.isBody && object.motion.mass > 0.0f ? rules.parts().bodies.find(object.id) : nullptr)
				{
					if (t > 0.0f) { body->pull += gains * (1.0f / t); }
					return;
				}
				object.velocity += gains;
				object.motion.gained += gains * gainedShare(object);
				if (!pull->toward.empty() && sumsInUse().pullsOf(object.objClass) == Sums::Pulls::Verlet)
				{
					// The pull where the step ends, were nothing touched on the
					// way: the speed gains the mean of the two, and the move
					// stays what the first gave it.
					const Vector2f more = pulledAt(middle + sweptMotion(object, t)) - gains;
					object.velocity += more * 0.5f;
					object.motion.gained += more;
				}

				if (pull->seek.empty()) { return; }
				const Object* target = nearestInPlay(objects, object, pull->seek, inPlay);
				if (!target) { return; }
				const Vector2f before = object.velocity;
				object.velocity = turnedToward(object.velocity, middleOf(*target) - middle, pull->seekRate * t);
				if (object.turning.hasHeading && (object.velocity.x != before.x || object.velocity.y != before.y))
				{
					object.heading = headingOf(object.velocity);
					object.showHeading();
				}
			});
		}

		// <altitude>: what is in the air rises by its rise, which falls by its
		// fall each second; at the ground it stops there, sent back up with
		// its bounce's share of how fast it came down (none, once that is
		// less than a frame's fall, frames never counted shorter than a
		// sixtieth, so it comes to rest).
		void riseAndFall(std::vector<Object>& objects, FrameRules& rules, float seconds)
		{
			const float t = seconds;
			eachWithPart(objects, rules, rules.parts().alofts, [&](Object& object, const Object::Aloft& part)
			{
				const Object::Aloft* aloft = &part;
				if (!aloft->has || !rules.inPlay(object)) { return; }
				// A constant fall: the altitude goes by the mean of the rise
				// before and after, or as the game's <pulls> say.
				const float fall = aloft->fall * t;
				object.altitude += (object.rise - fall * (1.0f - gainedShare(object) * 0.5f)) * t;
				object.rise -= fall;
				if (object.altitude > 0.0f) { return; }
				object.altitude = 0.0f;
				if (object.rise < 0.0f)
				{
					const float up = -object.rise * aloft->bounce;
					object.rise = up > aloft->fall * std::max(kSixtieth, t) ? up : 0.0f;
				}
			});
		}

		// A <shadow> is kept under what casts it, on the ground, and shown
		// while that is.
		void castShadows(std::vector<Object>& objects, FrameRules& rules)
		{
			if (rules.parts().alofts.size() == 0) { return; }
			for (auto& shadow : objects)
			{
				const Object::Aloft* aloft = rules.parts().alofts.find(shadow.id);
				if (!aloft || aloft->shadowOf.empty()) { continue; }
				const Object* caster = named(objects, aloft->shadowOf);
				if (!caster) { continue; }
				shadow.position = caster->position + sizeOf(*caster) * 0.5f - sizeOf(shadow) * 0.5f;
				shadow.isVisible = caster->isVisible;
			}
		}

		// What is <dark> is drawn only where a <light> of something in play
		// reaches some part of it, and, for a light with <past>es, where the
		// line from the light to that part crosses nothing in play of those
		// classes; an unseen one, from the first time it is lit.
		void lightAndDark(std::vector<Object>& objects, FrameRules& rules)
		{
			struct Light
			{
				const Object* object;
				Vector2f middle;
				float reach;
				// What else is said of it (null: nothing).
				const Object::Lamp* lamp;
				// What it does not shine through, in play and in reach, with boxes.
				std::vector<std::pair<const Object*, Box>> blockers;
			};
			std::vector<Light> lights;
			bool anyDark = false;
			for (const auto& object : objects)
			{
				anyDark = anyDark || object.dark.kind != Object::Darkness::None;
				if (object.light > 0.0f && rules.inPlay(object))
				{
					lights.push_back({ &object, object.position + sizeOf(object) * 0.5f, object.light, rules.parts().lamps.find(object.id), {} });
				}
			}
			if (!anyDark) { return; }
			const auto byTiles = [](const Light& light) { return light.lamp && light.lamp->shines.way != SightWay::Line; };
			if (std::any_of(lights.begin(), lights.end(), byTiles)) { rules.lookAgain(); }

			// Each light's blockers, gathered once a frame: those of its
			// <past> classes in play within its reach.
			for (Light& light : lights)
			{
				if (!light.lamp || light.lamp->shines.past.empty() || byTiles(light)) { continue; }
				const Box reach{ light.middle - Vector2f{ light.reach, light.reach }, Vector2f{ light.reach, light.reach } * 2.0f };
				for (const Object& other : objects)
				{
					if (&other == light.object) { continue; }
					const Box box{ other.position, sizeOf(other) };
					if (!boxesMeet(reach, box) || !rules.inPlay(other)) { continue; }
					if (std::find(light.lamp->shines.past.begin(), light.lamp->shines.past.end(), other.objClass) == light.lamp->shines.past.end()) { continue; }
					light.blockers.emplace_back(&other, box);
				}
			}

			// Whether a blocker of the light, other than the lit one, lies
			// across the line from the light to `point`.
			const auto blocked = [](const Light& light, const Object& lit, const Vector2f& point)
			{
				const Box line = sweptBox({ light.middle, {} }, point - light.middle);
				countWork(Deed::Sights, light.blockers.size());
				for (const auto& [other, box] : light.blockers)
				{
					if (other == &lit || !boxesMeet(line, box)) { continue; }
					if (lineCrosses(light.middle, point, *other)) { return true; }
				}
				return false;
			};

			// Whether that way is within its <angle>.
			const auto shinesToward = [](const Object& object, const Object::Lamp& lamp, const Vector2f& way)
			{
				if (lamp.shines.angle >= 360.0f || way == Vector2f{}) { return true; }
				const float faces = object.turning.hasHeading ? object.heading : headingOf(stepToward(object.facing, 1.0f));
				return std::abs(turnBetween(faces, headingOf(way))) <= lamp.shines.angle * 0.5f;
			};

			for (auto& object : objects)
			{
				if (object.dark.kind == Object::Darkness::None || !rules.inPlay(object)) { continue; }
				const Vector2f size = sizeOf(object);
				const bool lit = std::any_of(lights.begin(), lights.end(), [&](const Light& light)
					{
						const float x = std::clamp(light.middle.x, object.position.x, object.position.x + size.x);
						const float y = std::clamp(light.middle.y, object.position.y, object.position.y + size.y);
						if ((x - light.middle.x) * (x - light.middle.x) + (y - light.middle.y) * (y - light.middle.y) > light.reach * light.reach) { return false; }
						if (!light.lamp) { return true; }
						// Its nearest part, a pixel in toward its middle, so a
						// neighbour it only touches does not stand in the way.
						const Vector2f middle = object.position + size * 0.5f;
						const Vector2f in = middle - Vector2f{ x, y };
						const float far = lengthOf(in);
						const Vector2f point = far > 1.0f ? Vector2f{ x, y } + in * (1.0f / far) : middle;
						if (!shinesToward(*light.object, *light.lamp, point - light.middle)) { return false; }
						return byTiles(light) ? rules.isLitPast(*light.object, object, point) : !blocked(light, object, point);
					});
				if (object.dark.kind == Object::Darkness::Unseen)
				{
					object.dark.seen = object.dark.seen || lit;
					object.dark.hidden = !object.dark.seen;
				}
				else
				{
					object.dark.hidden = !lit;
				}
			}
		}

		// A <tie> is drawn where the solver left it, a line from link to link,
		// less the piece that parted.
		void drawTies(std::vector<Object>& objects, FrameRules& rules)
		{
			eachWithPart(objects, rules, rules.parts().ties, [&](Object& object, Object::Tie& tie)
			{
				Object::Tether* const drawnBy = rules.parts().tethers.find(object.id);
				if (!drawnBy || tie.kind == Object::Tie::Kind::Pin) { return; }
				Object::Tether& line = *drawnBy;
				const float half = static_cast<float>(line.thickness) * 0.5f;
				Vector2f corner = tie.lies.empty() ? object.position : tie.lies.front();
				for (const Vector2f& at : tie.lies) { corner = { std::min(corner.x, at.x), std::min(corner.y, at.y) }; }
				corner = { std::floor(corner.x - half), std::floor(corner.y - half) };
				object.position = corner;

				static thread_local std::vector<Vector2f> lies;
				lies.clear();
				for (const Vector2f& at : tie.lies) { lies.push_back({ std::round(at.x - corner.x - half), std::round(at.y - corner.y - half) }); }
				if (line.drawn.get() && object.drawn.bitmap == line.drawn && lies == tie.drawnAs && tie.gap == tie.drawnGap) { return; }
				tie.drawnAs = lies;
				tie.drawnGap = tie.gap;

				static thread_local std::vector<LineSegment> pieces;
				pieces.clear();
				for (std::size_t k = 0; k + 1 < lies.size(); ++k)
				{
					if (k == tie.gap) { continue; }
					LineSegment piece;
					piece.x1 = lies[k].x;
					piece.y1 = lies[k].y;
					piece.x2 = lies[k + 1].x;
					piece.y2 = lies[k + 1].y;
					piece.color = line.color;
					piece.thickness = line.thickness;
					pieces.push_back(piece);
				}
				rules.resources().redraw(line.drawn, [&](Bitmap& bitmap)
				{
					if (!pieces.empty())
					{
						rasterizeLines(bitmap, pieces);
						return;
					}
					bitmap.width = 1;
					bitmap.height = 1;
					bitmap.rgba.assign(4, 0);
				});
				object.size = { static_cast<float>(line.drawn->width), static_cast<float>(line.drawn->height) };
				object.drawn.picture.edit().kind = ShapeKind::Line;
				object.drawn.picture.edit().size = object.size;
				object.drawn.bitmap = line.drawn;
				object.drawn.visualDirty = true;
			});
		}

		// A <tether> is a line from one object's middle to another's, drawn
		// again after the move wherever the two have got to; its own position
		// and size follow it, so what it touches is where it is now. It is in
		// play while both ends are (an end may be a copy not made yet).
		void drawTethers(std::vector<Object>& objects, FrameRules& rules)
		{
			if (rules.parts().tethers.size() == 0) { return; }
			for (auto& tether : objects)
			{
				Object::Tether* ends = rules.parts().tethers.find(tether.id);
				if (!ends || ends->from.empty() || tether.isTie) { continue; }

				const Object* from = named(objects, ends->from);
				const Object* to = named(objects, ends->to);
				tether.isVisible = from && to && from->isVisible && to->isVisible;
				if (!tether.isVisible) { continue; }

				const Vector2f a = from->position + sizeOf(*from) * 0.5f;
				const Vector2f b = to->position + sizeOf(*to) * 0.5f;
				const float half = static_cast<float>(ends->thickness) * 0.5f;
				const Vector2f corner{ std::floor(std::min(a.x, b.x) - half), std::floor(std::min(a.y, b.y) - half) };

				LineSegment line;
				line.x1 = a.x - corner.x - half;
				line.y1 = a.y - corner.y - half;
				line.x2 = b.x - corner.x - half;
				line.y2 = b.y - corner.y - half;
				line.color = ends->color;
				line.thickness = ends->thickness;

				tether.position = corner;
				// A line is drawn from pixel to pixel: moved by less, it is the
				// same picture.
				const Vector2f lineFrom{ std::round(line.x1), std::round(line.y1) };
				const Vector2f lineTo{ std::round(line.x2), std::round(line.y2) };
				if (ends->drawn.get() && tether.drawn.bitmap == ends->drawn && lineFrom == ends->drawnFrom && lineTo == ends->drawnTo) { continue; }

				rules.resources().redraw(ends->drawn, [&](Bitmap& bitmap) { rasterizeLines(bitmap, std::span<const LineSegment>(&line, 1)); });
				ends->drawnFrom = lineFrom;
				ends->drawnTo = lineTo;
				tether.size = { static_cast<float>(ends->drawn->width), static_cast<float>(ends->drawn->height) };
				tether.drawn.picture.edit().kind = ShapeKind::Line;
				tether.drawn.picture.edit().size = tether.size;
				tether.drawn.bitmap = ends->drawn;
				tether.drawn.visualDirty = true;
			}
		}

		// Plays one frame of movement, by the game's way of doing it.
		void moveObjects(std::vector<Object>& all, const WindowDesc& window, FrameRules& rules, float seconds)
		{
			applyHops(all, window, rules, seconds);
			lendCarried(all, rules);

			const Physics physics = rules.physics();
			rules.bodies().play(all, rules, seconds);
			{
				FrameMoves frame(all, window, rules, seconds);
				switch (physics.method)
				{
				case Physics::Method::Swept:   moveSwept(frame); break;
				case Physics::Method::Stepped: moveStepped(frame, physics.rate); break;
				case Physics::Method::Whole:   moveWhole(frame, physics); break;
				}
			}
			rules.bodies().settle(all, rules);
		}
	}

	void FrameRules::keepFor(const std::vector<Object>& objects)
	{
		if (keptFor == objects.data() && keptCount == objects.size()) { return; }
		keptFor = objects.data();
		keptCount = objects.size();
		partnersFound = false;
		answersKept.clear();
		for (auto& [map, grid] : mazeGrids) { grid.forget(); }
	}

	const std::vector<std::vector<std::size_t>>& FrameRules::partners(const std::vector<Object>& objects)
	{
		keepFor(objects);
		if (!partnersFound)
		{
			// Only a pair with a rule between them is asked about: one with
			// rules against every later object, one without against the later
			// ones that have rules.
			std::vector<char> asks(objects.size());
			std::vector<std::size_t> askers;
			for (std::size_t i = 0; i < objects.size(); ++i)
			{
				asks[i] = hasRules(objects[i]) ? 1 : 0;
				if (asks[i]) { askers.push_back(i); }
			}

			// Emptied, not remade: a game that spawns asks this often.
			if (partnerLists.size() < objects.size())
			{
				partnerLists.resize(objects.size());
				pictureLists.resize(objects.size());
			}
			for (auto& list : partnerLists) { list.clear(); }
			for (auto& list : pictureLists) { list.clear(); }

			// Objects answered alike are asked about once a pair of groups,
			// the answer kept in a table (while it stays small).
			const std::vector<std::size_t> alike = answerGroups(objects);
			std::vector<std::size_t> numbers = alike;
			std::sort(numbers.begin(), numbers.end());
			numbers.erase(std::unique(numbers.begin(), numbers.end()), numbers.end());
			const std::size_t groups = numbers.size();
			std::vector<std::size_t> group(alike.size());
			for (std::size_t i = 0; i < alike.size(); ++i)
			{
				group[i] = static_cast<std::size_t>(std::lower_bound(numbers.begin(), numbers.end(), alike[i]) - numbers.begin());
			}
			const bool table = !alike.empty() && groups <= 2048;
			answered.assign(table ? groups * groups : 0, -1);
			const auto canMeet = [&](std::size_t i, std::size_t j)
			{
				if (!table) { return canCollide(objects[i], objects[j]); }
				signed char& answer = answered[group[i] * groups + group[j]];
				if (answer < 0)
				{
					answer = canCollide(objects[i], objects[j]) ? 1 : 0;
					answered[group[j] * groups + group[i]] = answer;
				}
				return answer == 1;
			};

			for (std::size_t i = 0; i < objects.size(); ++i)
			{
				const auto ask = [&](std::size_t j)
				{
					if (canMeet(i, j))
					{
						partnerLists[i].push_back(j);
						pictureLists[i].push_back(touchesByPicture(objects[i], objects[j]) ? 1 : 0);
					}
				};
				if (asks[i])
				{
					for (std::size_t j = i + 1; j < objects.size(); ++j) { ask(j); }
				}
				else
				{
					for (auto later = std::upper_bound(askers.begin(), askers.end(), i); later != askers.end(); ++later) { ask(*later); }
				}
			}
			partnersFound = true;
		}
		return partnerLists;
	}

	FrameRules::Answer FrameRules::answerFor(const std::vector<Object>& objects, std::size_t i, std::size_t j)
	{
		keepFor(objects);
		const auto [kept, isNew] = answersKept.try_emplace((static_cast<std::uint64_t>(i) << 32) | j, Answer::None);
		if (isNew && (hasRules(objects[i]) || hasRules(objects[j])) && canCollide(objects[i], objects[j]))
		{
			kept->second = touchesByPicture(objects[i], objects[j]) ? Answer::ByPicture : Answer::Touches;
		}
		return kept->second;
	}

	const MazeGrid& FrameRules::mazeGrid(const std::vector<Object>& objects, const std::string& map)
	{
		keepFor(objects);
		MazeGrid& grid = mazeGrids[map];
		if (grid.found) { return grid; }
		grid.found = true;
		for (std::size_t i = 0; i < objects.size(); ++i)
		{
			const Object& object = objects[i];
			const Object::MapPlace& place = mapOf(parts(), object);
			if (place.name != map) { continue; }
			if (grid.columns == 0)
			{
				grid.origin = place.origin;
				grid.tile = place.tile;
				grid.columns = place.columns;
				grid.rows = place.rows;
				grid.at.resize(static_cast<std::size_t>(grid.columns) * static_cast<std::size_t>(grid.rows));
			}
			if (grid.onMap(place.column, place.row))
			{
				grid.at[static_cast<std::size_t>(place.row) * static_cast<std::size_t>(grid.columns) + static_cast<std::size_t>(place.column)].push_back(i);
			}
		}
		return grid;
	}

	// A picture that changes with time (an <animation>) counts this step
	// whether or not the object is moving; only what is in play does, so a
	// pause or a menu holds it where it was.
	static void advanceAnimations(std::vector<Object>& objects, FrameRules& rules, float seconds)
	{
		// Those whose once animation ended, by index and the look it was:
		// their <then> may spawn, and the list of objects grow.
		std::vector<std::pair<std::size_t, std::size_t>> ended;
		// Those whose animation moved on to a picture with commands of its own:
		// by index, the look and the picture.
		std::vector<std::array<std::size_t, 3>> cameUp;
		for (std::size_t i = 0; i < objects.size(); ++i)
		{
			Object& object = objects[i];
			// Just loaded or reset: where it is now is its place, not a move.
			if (object.placed) { object.remember(); }

			// Each picture the step passes, its commands in turn; an
			// animation that ends stops there, its <then> run once.
			bool passed = false;
			for (float owed = seconds; owed > kTimeSlack && !object.animation.frames.shows().bitmaps.empty() && rules.inPlay(object);)
			{
				const std::size_t was = object.looks.shown;
				const Object::AnimationStep moved = object.advanceAnimation(owed);
				if (moved == Object::AnimationStep::Stayed) { break; }
				passed = true;
				if (moved == Object::AnimationStep::Ended) { ended.emplace_back(i, was); break; }
				if (object.hasFrameCommands(was, object.animation.index)) { cameUp.push_back({ i, was, object.animation.index }); }
			}
			// A stepped one moves this step only if its picture changed: by
			// what its velocity covered since it last did.
			if (object.animation.frames.shows().stepped && rules.inPlay(object))
			{
				object.animation.since += seconds;
				object.animation.shareBefore = object.animation.share;
				object.animation.share = 0.0f;
				if (passed)
				{
					object.animation.share = object.animation.since;
					object.animation.since = 0.0f;
				}
			}
			if (object.blink > 0.0f && rules.inPlay(object)) { object.blink = std::max(0.0f, object.blink - seconds); }
		}
		for (const auto& [index, look] : ended) { rules.animationEnded(index, look); }
		for (const auto& [index, look, picture] : cameUp) { rules.frameCameUp(index, look, picture); }
	}

	// The window's sides, for what jumps rather than moves (the rest meet
	// them in the sweep): independent per object, order doesn't matter.
	static void meetEdgesWithoutSweep(std::vector<Object>& objects, const WindowDesc& window, FrameRules& rules)
	{
		for (auto& object : objects)
		{
			// A piece of a cell map meets its map's edges by its moves.
			if (object.collisionsOn && !object.onCells && !sweptAtEdges(object) && isMoving(object) && rules.inPlay(object))
			{
				for (const Edge edge : { Edge::Top, Edge::Bottom, Edge::Left, Edge::Right })
				{
					if (touchesScreenEdge(object, window, edge))
					{
						rules.atEdge(object, edge);
					}
				}
			}
	}
	}

	// The edge rules run only for an object that is moving, so on their own
	// they let a stuck object end the frame poking out past the wall (and
	// stay there once it stopped).
	static void stickAtEdges(std::vector<Object>& objects, const WindowDesc& window, FrameRules& rules)
	{
		for (auto& object : objects)
		{
			if (object.collisionsOn && rules.inPlay(object))
			{
				for (const Edge edge : { Edge::Top, Edge::Bottom, Edge::Left, Edge::Right })
				{
					if (touchesScreenEdge(object, window, edge) && rules.sticksAt(object, edge))
					{
						stickInside(object.position, object.velocity, object.size, { window.width, window.height }, edge);
					}
				}
			}
	}
	}

	// How everything ended up, to tell next frame what has moved.
	static void rememberWhereAll(std::vector<Object>& objects)
	{
		for (auto& object : objects) { object.remember(); }
	}

	void playOneFrame(std::vector<Object>& objects, const WindowDesc& window, FrameRules& rules, float seconds)
	{
		{
			const Timed timed(Stage::Animations);
			if (!rules.rippleRounds().empty()) { moveRipples(objects, rules, seconds); }
			advanceAnimations(objects, rules, seconds);
		}
		{
			const Timed timed(Stage::Timers);
			rules.timers(seconds);
		}
		{
			const Timed timed(Stage::Paths);
			rules.followPaths(seconds);
			rules.cellMoves(seconds);
		}
		{
			const Timed timed(Stage::Mazes);
			// Who walks a maze chooses its way, now that a path may have let it go.
			walkMazes(objects, rules, seconds);
			// Who rides a field's lines takes its step along them, or draws.
			rideFields(objects, rules, seconds);
		}
		{
			const Timed timed(Stage::Ground);
			applyClimbing(objects, rules, seconds);
			findGround(objects, rules);
			findSurroundings(objects, rules, seconds);
		}
		{
			const Timed timed(Stage::Pulls);
			applyGrip(objects, rules, seconds);
			applyAcceleration(objects, rules, seconds);
			pullAndSeek(objects, rules, seconds);
			riseAndFall(objects, rules, seconds);
		}
		{
			const Timed timed(Stage::Moves);
			meetEdgesWithoutSweep(objects, window, rules);
			// Movement and object-against-object collisions are one job, so that
			// a fast or small object cannot jump over a thin one between frames.
			moveObjects(objects, window, rules, seconds);
			meetFieldLines(objects, rules);
		}
		{
			const Timed timed(Stage::Carried);
			stickAtEdges(objects, window, rules);
			holdCarried(objects, rules);
			rules.follow();
		}
		{
			const Timed timed(Stage::Pictures);
			drawTethers(objects, rules);
			drawTies(objects, rules);
			castShadows(objects, rules);
			lightAndDark(objects, rules);
			takePoses(objects, rules);
		}
		{
			const Timed timed(Stage::Conditions);
			// A condition that puts something elsewhere has moved it.
			rememberWhereAll(objects);
			rules.conditions();
		}
	}
}
