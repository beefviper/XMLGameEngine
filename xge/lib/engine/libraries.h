// libraries.h
// XML Game Engine
// author: beefviper
// date: Dec 22, 2026

#pragma once

#include <string>
#include <vector>

namespace xge
{
	// A library this build of the engine is made with: what it is called,
	// its version as its own headers give it (empty for one that comes
	// with the system and gives none), where it lives, and what the
	// engine uses it for.
	struct Library
	{
		std::string name;
		std::string version;
		std::string link;
		std::string use;
	};

	// The libraries built in, the window, sound and XML backends only when
	// they are.
	std::vector<Library> libraries();
}
