// slide.cpp
// XML Game Engine
// author: beefviper
// date: Nov 10, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/reading.h"

namespace xge
{
	// <slide>: As far as it can go one way over the cells.
	static void readSlide(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		requireAttribute(node, "direction", where);
		if (!node.getFirstChild()) { return; }
		if (!findChild(&node, "columns")) { fail(where + " > <slide>", "holds <" + node.getFirstChild()->getName() + ">; expected a <columns />, or nothing"); }
		if (command.objClass.empty()) { fail(where + " > <slide>", "slides <columns /> of a class; class= names it"); }
		if (command.direction != "left" && command.direction != "right") { fail(where + " > <slide>", "slides <columns /> direction=\"" + command.direction + "\"; a column goes left or right"); }
		command.own.emplace<WrittenSlide>().columns = true;
	}

	static Command makeSlide(const WrittenCommand& written, const ValueEvaluator&)
	{
		return CmdSlide{ directionFromName(written.direction, written.verb), written.objClass, ownOf<WrittenSlide>(written).columns };
	}

	static bool runSlide(const CmdSlide& slide, const Doer& doer)
	{
		Game& game = doer.game();
		if (slide.columns) { return game.cellMaps().slideColumns(slide.objClass, slide.direction); }
		if (!slide.objClass.empty()) { return game.cellMaps().slideClass(slide.objClass, slide.direction); }
		if (doer.self && doer.self->onCells) { game.cellMaps().slideCells(*doer.self, slide.direction); }
		return true;
	}

	static void printSlide(std::ostream& o, const CmdSlide& slide)
	{
		o << "slide." << ((slide.direction == Direction::Up) ? "up" : (slide.direction == Direction::Down) ? "down" : (slide.direction == Direction::Left) ? "left" : "right");
		if (!slide.objClass.empty()) { o << "(" << slide.objClass << (slide.columns ? ", columns)" : ")"); }
	}

	extern const Verb slideVerb;
	const Verb slideVerb{
		.name = "slide",
		.forms = { { "<slide>", places::self, kindOf<CmdSlide>() } },
		.read = readSlide,
		.make = makeSlide,
		.run = runAs<runSlide>,
		.print = printAs<printSlide>,
	};
}
