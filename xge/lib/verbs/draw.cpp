// draw.cpp
// XML Game Engine
// author: beefviper
// date: Dec 30, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "game/random.h"
#include "load/check.h"
#include "load/reading.h"
#include "load/spelling.h"

#include <cmath>
#include <memory>
#include <string>
#include <vector>

namespace xge
{
	// <draw random="fen">: On to the next of some random numbers, or back to
	// the one before, so many times.
	static void readDraw(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		WrittenDraw& draw = command.own.emplace<WrittenDraw>();
		draw.random = requireAttribute(node, "random", where);
		const std::string here = where + " > <draw>";
		bool ways = false;
		for (std::unique_ptr<XmlNode> child = node.getFirstChild(); child != nullptr; child = child->getNextSibling())
		{
			const std::string tag = child->getName();
			if (tag == "times") { draw.times = readValue(*child, here); continue; }
			if (tag != "next" && tag != "previous") { fail(here, "unknown <" + tag + ">; expected <next /> or <previous />, and <times>"); }
			if (ways) { fail(here, "goes one way, <next /> or <previous />"); }
			ways = true;
			draw.back = tag == "previous";
		}
	}

	static Command makeDraw(const WrittenCommand& written, const ValueEvaluator& worth)
	{
		const WrittenDraw& draw = ownOf<WrittenDraw>(written);
		constexpr float kMost = 10000.0f;
		const float times = draw.times ? std::round(worth(*draw.times)) : 1.0f;
		return CmdDraw{ Name::of(draw.random), draw.back, times > 0.0f ? static_cast<int>(times < kMost ? times : kMost) : 0 };
	}

	static void checkDraw(const CmdDraw& draw, const Checking& checking)
	{
		std::vector<std::string> names;
		for (const RandomWay& way : checking.randoms)
		{
			if (draw.random == way.name)
			{
				if (draw.back && !way.goesBack()) { throw std::runtime_error(checking.where + ": <draw random=\"" + way.name + "\"> <previous />: only a register and a table go back"); }
				return;
			}
			if (!way.name.empty()) { names.push_back(way.name); }
		}
		throw std::runtime_error(checking.where + ": <draw random=\"" + draw.random + "\">: the game has no <random> of that name" + didYouMean(draw.random.str(), names));
	}

	static bool runDraw(const CmdDraw& draw, const Doer& doer)
	{
		doer.game().drawOn(draw.random.str(), draw.back, draw.times);
		return true;
	}

	static void printDraw(std::ostream& o, const CmdDraw& draw)
	{
		o << "draw(" << draw.random << (draw.back ? ", previous" : ", next");
		if (draw.times != 1) { o << ", " << draw.times << " times"; }
		o << ")";
	}

	extern const Verb drawVerb;
	const Verb drawVerb{
		.name = "draw",
		.forms = { { "<draw random>", places::changes, kindOf<CmdDraw>() } },
		.read = readDraw,
		.make = makeDraw,
		.check = checkAs<checkDraw>,
		.run = runAs<runDraw>,
		.print = printAs<printDraw>,
	};
}
