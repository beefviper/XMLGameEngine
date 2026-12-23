// folder.h
// XML Game Engine
// author: beefviper
// date: Oct 1, 2026

#pragma once

#include <filesystem>
#include <optional>
#include <string>

namespace xge
{
	// Where the games folder is, for every program, so they look alike: it is
	// made the working directory, as games name their assets relative to it.

	// The folder the running program is in, or an empty path if the system
	// does not say.
	std::filesystem::path programDirectory();

	// The games folder: the first folder with both a descriptions/ and an
	// assets/ folder in it, looking at the working directory, the program's
	// own folder and the folder above that, each itself and then its games/.
	// An empty path if none has one. The result is a clean absolute path.
	std::filesystem::path findDataFolder(const std::filesystem::path& workingDirectory,
		const std::filesystem::path& programDirectory);

	// Looks for the folder as above (from the current working directory and
	// programDirectory()) and, if found, makes it the working directory, so the
	// program can be started from anywhere. Returns the folder, or an empty
	// path, and changes nothing, when there is none. A game named by a relative
	// path has to be found (see locateGameFile) before this is called.
	std::filesystem::path enterDataFolder();

	// A game name or path from the user with the extension it needs: a name
	// with none gets ".xml" ("volley" is "volley.xml"); anything else is as given.
	std::filesystem::path gameFileGiven(const std::string& game);

	// A game file: as given, else its file name in the working directory,
	// else in gamesDirectory.
	std::optional<std::filesystem::path> locateGameFile(const std::string& game,
		const std::filesystem::path& gamesDirectory);

	// A file's whole text, and a file made to hold `text`: written beside it
	// and moved into its place, so one that cannot be written whole (a full
	// disk, the program stopped) leaves what was there. Each throws
	// std::runtime_error, naming the file, when it cannot.
	std::string fileText(const std::filesystem::path& file);
	void replaceFile(const std::filesystem::path& file, const std::string& text);

	// Where what a game <keeps> lasts between runs (Engine::keepIn):
	// saves/<game>.xml, in the working directory (the games folder).
	std::filesystem::path keptFileFor(const std::filesystem::path& gameFile);

	// The schema a game file names (its xsi:noNamespaceSchemaLocation),
	// relative to the game's folder: there when it is there, else a file of
	// that name in the game's folder or the nearest folder above it, else, for
	// xgedef.xsd, the working directory's (the games folder). A game
	// names ../xgedef.xsd: the schema sits in the games folder, in the
	// repository and in output/<config> alike (assets.cmake).
	// The path as named when it is found nowhere. A packed game is checked
	// against the games folder's, the engine's own, and against the one in its
	// package only when there is none.
	std::filesystem::path findSchema(const std::filesystem::path& gameFile, const std::string& schemaLocation);
}
