// package.h
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

#pragma once

#include <cstddef>
#include <filesystem>
#include <optional>
#include <string>
#include <vector>

namespace xge
{
	// A game packed into one .xge file: a zip holding the game's XML at the
	// top and all it needs under assets/, naming nothing outside itself.
	//
	// What is in a package is named by a path through it, as if the package
	// were a folder: "games/volley.xge/assets/images/paddle.jpg". wholeFile
	// reads such a path as it reads any other, and it is what reads a game,
	// its pictures, sounds and fonts, so a packed game is played
	// from the zip with nothing unpacked to disk.

	// Whether a name ends in .xge, in any case of letters.
	bool isPackage(const std::filesystem::path& file);

	// Whether a path goes through a package that is there.
	bool isInPackage(const std::filesystem::path& file);

	// All of a file, on the disk or in a package; none when it is not there or
	// cannot be read. Throws std::runtime_error for a package that is not one,
	// or a file in it that is damaged or larger than kMaxPackedFileBytes.
	constexpr std::size_t kMaxPackedFileBytes = 64u * 1024u * 1024u;
	std::optional<std::string> wholeFile(const std::filesystem::path& file);
	bool fileExists(const std::filesystem::path& file);

	// The game file to read: for a package, the path through it to the one
	// .xml at its top; any other file as given. Throws std::runtime_error for a
	// package with no game or several.
	std::string gameFileIn(const std::string& file);

	// The name in a package of each file it holds, in order.
	std::vector<std::string> filesIn(const std::filesystem::path& package);

	// Where a file is that the game names: beside the game when it is there
	// (a game in a folder of its own, with its own assets/), else as written,
	// from the working directory (the games folder). In a package it is only
	// ever in the package: std::runtime_error, naming it, when it is not.
	std::string assetFor(const std::string& gameFile, const std::string& written);

	// The first picture file an SVG drawing names instead of holding (an
	// <image> whose href is not data:); empty for none.
	std::string fileNamedInSvg(const std::string& svg);

	// One file of a package: its name in it, parts joined by '/', and all of it.
	struct PackedFile
	{
		std::string name;
		std::string bytes;
	};

	// Writes the package, whole or not at all, making its folder when there is
	// none. The same files always make the same bytes. Throws
	// std::runtime_error when it cannot.
	void writePackage(const std::filesystem::path& package, const std::vector<PackedFile>& files);
}
