// test_data_folder.cpp
// XML Game Engine
// author: beefviper
// date: Oct 1, 2026
//
// Catch2 tests for xge/lib/engine/folder.cpp: where xgecli and xgegui look
// for the games folder, with descriptions/ and assets/ in it (the working
// directory, the program's folder, the folder above it, and the games/ of each)
// and for a game file and its schema.
//
// Test names must not start with "-" or contain a comma: ctest hands the name to
// Catch2 on its command line, which reads them as an option or a list.

#include "scratch.h"
#include "engine/folder.h"

#include <catch2/catch_test_macros.hpp>

#include <filesystem>
#include <fstream>
#include <string>

using namespace xge;

namespace
{
	namespace fs = std::filesystem;

	// A fresh empty folder under the system temp folder, removed afterwards.
	// Nothing here changes the working directory, so the tests pass the
	// folders to findDataFolder() directly.
	class TempRoot
	{
	public:
		TempRoot() :
			root(fs::weakly_canonical(fs::temp_directory_path()) / scratchName("xge_test_data_folder"))
		{
			fs::remove_all(root);
			fs::create_directories(root);
		}

		~TempRoot()
		{
			fs::remove_all(root);
		}

		const fs::path& path() const { return root; }

		// Makes games/descriptions/ and games/assets/ in the folder.
		void makeData(const fs::path& folder) const
		{
			fs::create_directories(root / folder / "games" / "descriptions");
			fs::create_directories(root / folder / "games" / "assets");
		}

		void touch(const fs::path& file) const
		{
			fs::create_directories((root / file).parent_path());
			std::ofstream(root / file) << "<game />\n";
		}

	private:
		fs::path root;
	};
}

TEST_CASE("the data folder is the games folder of the working directory", "[data_folder]")
{
	TempRoot temp;
	temp.makeData("work");
	fs::create_directories(temp.path() / "program");

	CHECK(findDataFolder(temp.path() / "work", temp.path() / "program") == temp.path() / "work" / "games");
}

TEST_CASE("the data folder is the working directory when it is the games folder", "[data_folder]")
{
	TempRoot temp;
	temp.makeData("work");
	fs::create_directories(temp.path() / "program");

	CHECK(findDataFolder(temp.path() / "work" / "games", temp.path() / "program") == temp.path() / "work" / "games");
}

TEST_CASE("the data folder is the program folder when the working directory has none", "[data_folder]")
{
	TempRoot temp;
	temp.makeData("program");
	fs::create_directories(temp.path() / "elsewhere");

	CHECK(findDataFolder(temp.path() / "elsewhere", temp.path() / "program") == temp.path() / "program" / "games");
}

TEST_CASE("the data folder is one above the program folder, as in a Debug build", "[data_folder]")
{
	TempRoot temp;
	temp.makeData("build");
	fs::create_directories(temp.path() / "build" / "Debug");
	fs::create_directories(temp.path() / "elsewhere");

	// The result is clean, with no trailing "Debug/.."
	CHECK(findDataFolder(temp.path() / "elsewhere", temp.path() / "build" / "Debug") == temp.path() / "build" / "games");
}

TEST_CASE("the working directory is preferred over the program folder", "[data_folder]")
{
	TempRoot temp;
	temp.makeData("work");
	temp.makeData("program");

	CHECK(findDataFolder(temp.path() / "work", temp.path() / "program") == temp.path() / "work" / "games");
}

TEST_CASE("the program folder is preferred over the one above it", "[data_folder]")
{
	TempRoot temp;
	temp.makeData("build");
	temp.makeData("build/Debug");
	fs::create_directories(temp.path() / "elsewhere");

	CHECK(findDataFolder(temp.path() / "elsewhere", temp.path() / "build" / "Debug") == temp.path() / "build" / "Debug" / "games");
}

TEST_CASE("a folder needs both descriptions and assets to be the data folder", "[data_folder]")
{
	TempRoot temp;
	fs::create_directories(temp.path() / "work" / "games" / "descriptions");
	fs::create_directories(temp.path() / "program" / "games" / "assets");

	CHECK(findDataFolder(temp.path() / "work", temp.path() / "program").empty());
}

TEST_CASE("no data folder gives an empty path", "[data_folder]")
{
	TempRoot temp;
	fs::create_directories(temp.path() / "work");

	CHECK(findDataFolder(temp.path() / "work", temp.path() / "program").empty());
	CHECK(findDataFolder(temp.path() / "work", {}).empty());
}

TEST_CASE("the program folder is a folder that exists", "[data_folder]")
{
	const fs::path program = programDirectory();

	REQUIRE_FALSE(program.empty());
	CHECK(fs::is_directory(program));
}

TEST_CASE("a game name with no extension gets xml added", "[data_folder]")
{
	CHECK(gameFileGiven("volley") == fs::path("volley.xml"));
	CHECK(gameFileGiven("volley.xml") == fs::path("volley.xml"));
	CHECK(gameFileGiven("games/volley") == fs::path("games") / "volley.xml");
	CHECK(gameFileGiven("mine.txt") == fs::path("mine.txt"));
}

TEST_CASE("a game is found in the games directory", "[data_folder]")
{
	TempRoot temp;
	temp.touch("data/games/descriptions/volley.xml");

	const auto found = locateGameFile("volley", temp.path() / "data" / "games" / "descriptions");

	REQUIRE(found.has_value());
	CHECK(*found == temp.path() / "data" / "games" / "descriptions" / "volley.xml");
	CHECK(locateGameFile("volley.xml", temp.path() / "data" / "games" / "descriptions").has_value());
}

TEST_CASE("a game given by path is found as given", "[data_folder]")
{
	TempRoot temp;
	temp.touch("mine/custom.xml");
	temp.touch("data/games/descriptions/custom.xml");

	// As given wins over the same name in the games directory.
	const auto found = locateGameFile((temp.path() / "mine" / "custom.xml").string(), temp.path() / "data" / "games" / "descriptions");

	REQUIRE(found.has_value());
	CHECK(*found == temp.path() / "mine" / "custom.xml");
}

TEST_CASE("a game given by a wrong folder is found by its file name in the games directory", "[data_folder]")
{
	TempRoot temp;
	temp.touch("data/games/descriptions/brickbat.xml");

	const auto found = locateGameFile("nowhere/brickbat.xml", temp.path() / "data" / "games" / "descriptions");

	REQUIRE(found.has_value());
	CHECK(*found == temp.path() / "data" / "games" / "descriptions" / "brickbat.xml");
}

TEST_CASE("a game that is nowhere is not found", "[data_folder]")
{
	TempRoot temp;
	fs::create_directories(temp.path() / "data" / "games" / "descriptions");

	CHECK_FALSE(locateGameFile("missing", temp.path() / "data" / "games" / "descriptions").has_value());
	CHECK_FALSE(locateGameFile("missing", temp.path() / "no_such_folder").has_value());
}

TEST_CASE("a game's schema is found where the game names it", "[data_folder]")
{
	TempRoot temp;
	temp.touch("games/xgedef.xsd");
	temp.touch("xgedef.xsd");
	temp.touch("games/descriptions/volley.xml");

	CHECK(findSchema(temp.path() / "games/descriptions/volley.xml", "../xgedef.xsd") == temp.path() / "games/descriptions/../xgedef.xsd");
}

TEST_CASE("a game's schema is found by its file name in a folder above the game", "[data_folder]")
{
	// A game named with an old path, or kept in a folder of its own: the
	// nearest schema of that name above it.
	TempRoot temp;
	temp.touch("output/games/xgedef.xsd");
	temp.touch("output/games/descriptions/mine/volley.xml");

	CHECK(findSchema(temp.path() / "output/games/descriptions/mine/volley.xml", "../../xge/xgedef.xsd") == temp.path() / "output/games/xgedef.xsd");
}

TEST_CASE("a game's schema that is nowhere is the path the game names", "[data_folder]")
{
	TempRoot temp;
	temp.touch("games/descriptions/volley.xml");

	CHECK(findSchema(temp.path() / "games/descriptions/volley.xml", "../../xge/nothere.xsd") == temp.path() / "games/descriptions/../../xge/nothere.xsd");
}
