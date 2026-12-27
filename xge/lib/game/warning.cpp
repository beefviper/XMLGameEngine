// warning.cpp
// XML Game Engine
// author: beefviper
// date: Dec 27, 2026

#include "game/warning.h"

#include <iostream>
#include <utility>

namespace xge
{
	namespace
	{
		thread_local WarningsTaken* taking = nullptr;
	}

	void warnOf(const std::string& text)
	{
		bool quiet = false;
		for (const WarningsTaken* each = taking; each; each = each->before)
		{
			quiet = quiet || each->quiet;
			each->taker(text);
		}
		if (!quiet) { std::cerr << "warning: " << text << '\n'; }
	}

	WarningsTaken::WarningsTaken(std::function<void(const std::string&)> take, bool quietly) :
		taker(std::move(take)), quiet(quietly), before(taking)
	{
		taking = this;
	}

	WarningsTaken::~WarningsTaken()
	{
		// Not always the last begun: two may end in either order.
		WarningsTaken** at = &taking;
		while (*at != this) { at = &(*at)->before; }
		*at = before;
	}
}
