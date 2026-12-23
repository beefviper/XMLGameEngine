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
	// font when a text names none, the schema, and <game>.txt or readme.txt from
	// beside the game, as readme.txt. The game file itself is not changed.
	//
	// All it names goes under assets/ (packedNames), and where that is another
	// path than the one written, only that path is changed in the packed copy.
	//
	// Throws std::runtime_error, writing nothing, when a file it names is not
	// there, or is a drawing naming pictures of its own.
	PackReport packGame(const std::string& gameFile, const std::filesystem::path& package);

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
