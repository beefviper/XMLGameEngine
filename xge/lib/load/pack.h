// pack.h
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

#pragma once

#include <cstdint>
#include <filesystem>
#include <string>
#include <utility>
#include <vector>

namespace xge
{
	// What packing a game did.
	struct PackReport
	{
		std::vector<std::string> files;                          // each file's name in the package, the game first
		std::vector<std::pair<std::string, std::string>> moved;  // a path the game's file wrote, and what the packed one writes
		std::uintmax_t bytes{ 0 };                               // how large the package is
	};

	// Packs a game file into a .xge (engine/package.h): the game, every
	// picture, sound and font it names, each font's licence, the engine's own
	// font when a text names none, and <game>.txt or readme.txt from
	// beside the game, as readme.txt. The game file itself is not changed.
	// The schema is the engine's and stays out: the packed copy names plain
	// xgedef.xsd.
	//
	// All it names goes under assets/ (packedNames), and where that is another
	// path than the one written, only that path is changed in the packed copy.
	//
	// Throws std::runtime_error, writing nothing, when a file it names is not
	// there, or is a drawing naming pictures of its own.
	PackReport packGame(const std::string& gameFile, const std::filesystem::path& package);

	// Unpacks a package into a new folder of its name beside it, volley/ for
	// volley.xge, or volley2/ when there is a volley already, so nothing is ever
	// written over. Returns the game file in it.
	//
	// Throws std::runtime_error, leaving no folder, when the package cannot be
	// read, the folder cannot be written, or a file in it has a name that would
	// put it anywhere else.
	std::string unpackGame(const std::filesystem::path& package);

	// Where files named by these paths go in a package, one for each, the
	// folders they are in kept:
	//
	//   assets/images/a.png            assets/images/a.png
	//   ../../shared/assets/art/a.png  assets/art/a.png      from its assets/ on
	//   ../../art/enemies/a.png        assets/art/enemies/a.png
	//   sprites/a.png                  assets/sprites/a.png
	//   C:/pictures/art/a.png          assets/a.png          from the folder that all
	//                                                        such whole paths share on
	//
	// Two paths may be given one name: packGame numbers the second.
	std::vector<std::string> packedNames(const std::vector<std::string>& written);
}
