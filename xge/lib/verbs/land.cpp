// land.cpp
// XML Game Engine
// author: beefviper
// date: Nov 10, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "play/geometry.h"
#include "play/verbs.h"

#include <cmath>

namespace xge
{
	// <land>: Comes to rest on what it fell onto.
	static Command makeLand(const WrittenCommand&, const ValueEvaluator&)
	{
		return CmdLand{};
	}

	// Coming down onto the top of `other` (its own bottom edge touched, not
	// going up): it stands there. Put on the top, its fall stopped, on the
	// ground until the next frame's landing is worked out; a jump ends, and
	// the keys held now decide the way across. Any other touch does nothing,
	// so a platform can be jumped up through and walked past, and nothing
	// lands while it climbs. Touching by pixels, the top is where the drawn
	// pixels meet (a hill's slope, a crater's floor), not the picture's box:
	// coming down onto pixels facing up, it is lifted out by as deep as it
	// went in.
	static void landOnto(Object& object, const Drive* drive, const Object& other, const Touch& touch)
	{
		const bool byPixels = object.kind->collisionData.type == CollisionType::Pixel || other.kind->collisionData.type == CollisionType::Pixel;
		if (byPixels)
		{
			// By the way the pixels face, not the box's edge: inside a hill's
			// box, the nearest side of the box says nothing.
			constexpr float kFacingUp = -0.5f;
			if (touch.normal.y > kFacingUp || object.footing.climbing || object.velocity.y < 0.0f) { return; }
			object.position.y -= touch.depth;
			object.velocity.y = 0.0f;
		}
		else if (!landOn(object.position, object.velocity, sizeOf(object), { other.position, sizeOf(other) }, touch.edge, object.footing.climbing))
		{
			return;
		}

		object.footing.grounded = true;

		if (object.footing.jumping)
		{
			object.footing.jumping = false;
			// One with a <grip> that is not at once slides on from the speed it
			// landed at, and one that no key drives goes on as it went.
			if (drive && std::isinf(object.motion.grip))
			{
				object.velocity.x = drive->moveStep[static_cast<std::size_t>(Direction::Right)]
					- drive->moveStep[static_cast<std::size_t>(Direction::Left)];
			}
		}
	}

	static bool runLand(const CmdLand&, const Doer& doer)
	{
		if (doer.self && doer.touch) { landOnto(*doer.self, doer.game().parts().drives.find(doer.self->id), *doer.other, *doer.touch); }
		return true;
	}

	static void printLand(std::ostream& o, const CmdLand&)
	{
		o << "land()";
	}

	extern const Verb landVerb;
	const Verb landVerb{
		.name = "land",
		.forms = { { "<land />", places::touch, kindOf<CmdLand>() } },
		.make = makeLand,
		.run = runAs<runLand>,
		.print = printAs<printLand>,
	};
}
