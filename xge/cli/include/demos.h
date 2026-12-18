// demos.h
// XML Game Engine
// author: beefviper
// date: Dec 18, 2026

#pragma once

#include "load/xml.h"

#include <ostream>
#include <string>
#include <vector>

namespace xge
{
	// --make-demo: makes each game's attract-mode <demo> by playing it, with
	// no window and no sound. Thirty seconds of keys are built a second at a
	// time: each second is the first of a few random tries that, played on,
	// keeps the game going with no life lost a few seconds later; when no
	// try works, the second before is tried again. The demo goes into the
	// game file (withDemo), and the title gets a timer that plays it after
	// ten seconds. The same game always gets the same demo: the random
	// numbers start from its name. Writes a line a game to `out`; gives back
	// the program's exit code.
	int makeDemos(const std::vector<std::string>& files, XmlBackend xml, std::ostream& out);
}
