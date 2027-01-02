// burst.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"

#include <algorithm>
#include <memory>
#include <stdexcept>
#include <string>

namespace xge
{
	// <burst particle="spark" />: as many of those as one burst throws, from
	// the middle of the thing running it, or of each that object= names.
	static void readBurst(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		WrittenBurst& burst = command.own.emplace<WrittenBurst>();
		burst.particle = requireAttribute(node, "particle", where);
		for (std::unique_ptr<XmlNode> child = node.getFirstChild(); child != nullptr; child = child->getNextSibling())
		{
			const std::string tag = child->getName();
			if (tag != "across" && tag != "under") { fail(where + " > <burst>", "unknown <" + tag + ">; expected <across /> or <under />"); }
			(tag == "across" ? burst.across : burst.under) = true;
		}
	}

	static Command makeBurst(const WrittenCommand& written, const ValueEvaluator&)
	{
		const WrittenBurst& own = ownOf<WrittenBurst>(written);
		return CmdBurst{ written.object, Name::of(own.particle), own.across, own.under };
	}

	static void checkBurst(const CmdBurst& burst, const Checking& checking)
	{
		if (!burst.target.empty()) { checkObject(checking, burst.target, "<burst>", "object or group"); }
		checkParticle(checking.particles, burst.particle, checking.where + ": <burst particle=\"" + burst.particle + "\" />");
	}

	static bool runBurst(const CmdBurst& burst, const Doer& doer)
	{
		Game& game = doer.game();
		if (burst.target.empty())
		{
			if (doer.self) { game.burst(*doer.self, burst.particle, { burst.across, burst.under }); }
			return true;
		}
		for (Object& object : game.getCurrentObjects())
		{
			if (object.named(burst.target) && game.isShown(object)) { game.burst(object, burst.particle, { burst.across, burst.under }); }
		}
		return true;
	}

	// Bare, it is about the object running it; with object=, about those named.
	static std::size_t formOfBurst(const Command& command)
	{
		return std::get<CmdBurst>(command).target.empty() ? 0 : 1;
	}

	static void printBurst(std::ostream& o, const CmdBurst& burst)
	{
		o << "burst(" << burst.particle << (burst.target.empty() ? "" : ", " + burst.target) << ")";
	}

	extern const Verb burstVerb;
	const Verb burstVerb{
		.name = "burst",
		.forms = { { "<burst />", places::self, kindOf<CmdBurst>() }, { "<burst object>", places::changes, kindOf<CmdBurst>() } },
		.formOf = formOfBurst,
		.read = readBurst,
		.make = makeBurst,
		.check = checkAs<checkBurst>,
		.run = runAs<runBurst>,
		.print = printAs<printBurst>,
	};
}
