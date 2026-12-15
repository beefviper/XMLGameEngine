// fullscreen.cpp
// XML Game Engine
// author: beefviper
// date: Dec 15, 2026

#include "verbs/verb.h"
#include "game/game.h"

namespace xge
{
	// <fullscreen />: the window fills the screen, or goes back to a window.
	static Command makeFullscreen(const WrittenCommand&, const ValueEvaluator&)
	{
		return CmdFullscreen{};
	}

	static bool runFullscreen(const CmdFullscreen&, const Doer& doer)
	{
		if (!doer.self) { doer.game().requestFullscreen(); }
		return true;
	}

	static void printFullscreen(std::ostream& o, const CmdFullscreen&)
	{
		o << "fullscreen()";
	}

	extern const Verb fullscreenVerb;
	const Verb fullscreenVerb{
		.name = "fullscreen",
		.forms = { { "<fullscreen />", places::flow, kindOf<CmdFullscreen>() } },
		.make = makeFullscreen,
		.run = runAs<runFullscreen>,
		.print = printAs<printFullscreen>,
	};
}
