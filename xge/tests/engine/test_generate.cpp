// test_generate.cpp
// XML Game Engine
// author: beefviper
// date: Oct 5, 2026
//
// Catch2 tests for xgecli --generate (xge/cli/source/generate.cpp):
// what it does for any target, on small ones each test writes into a scratch
// folder. What a target writes is in its own test (test_web_js.cpp).

#include "scratch.h"
#include "generate.h"

#include <catch2/catch_test_macros.hpp>

#include <filesystem>
#include <fstream>
#include <sstream>
#include <string>

using namespace xge;

namespace
{
	namespace fs = std::filesystem;

	// A fresh empty folder for one test's output, removed afterwards.
	class TempFolder
	{
	public:
		explicit TempFolder(const std::string& name) :
			path(fs::temp_directory_path() / scratchName(name))
		{
			fs::remove_all(path);
			fs::create_directories(path);
		}

		~TempFolder()
		{
			std::error_code ignored;
			fs::remove_all(path, ignored);
		}

		TempFolder(const TempFolder&) = delete;
		TempFolder& operator=(const TempFolder&) = delete;

		fs::path path;
	};

	std::string readFile(const fs::path& file)
	{
		std::ifstream in(file, std::ios::binary);
		std::stringstream text;
		text << in.rdbuf();
		return text.str();
	}

	// A target that writes one file: the window's name and the function the
	// game is written as.
	void writeTitleTarget(const fs::path& generators)
	{
		fs::create_directories(generators / "title");
		std::ofstream(generators / "title/generate.xsl")
			<< "<xsl:stylesheet version=\"1.0\" xmlns:xsl=\"http://www.w3.org/1999/XSL/Transform\""
			   " xmlns:exsl=\"http://exslt.org/common\" extension-element-prefixes=\"exsl\">"
			   "<xsl:param name=\"function\" />"
			   "<xsl:template match=\"/\">"
			   "<exsl:document href=\"source/title.txt\" method=\"text\">"
			   "<xsl:value-of select=\"game/window/@name\" /> <xsl:value-of select=\"$function\" />"
			   "</exsl:document>"
			   "<generated><file path=\"source/title.txt\" /></generated>"
			   "</xsl:template></xsl:stylesheet>";
	}

	// A target whose stylesheet stops.
	void writeStoppingTarget(const fs::path& generators)
	{
		fs::create_directories(generators / "stops");
		std::ofstream(generators / "stops/generate.xsl")
			<< "<xsl:stylesheet version=\"1.0\" xmlns:xsl=\"http://www.w3.org/1999/XSL/Transform\">"
			   "<xsl:template match=\"/\"><xsl:message terminate=\"yes\">cannot</xsl:message></xsl:template></xsl:stylesheet>";
	}

	// The tests run in the games folder beside the test program, with the
	// games and their assets in it; the engine's lib/ is in xge/ in the
	// repository (XGE_ENGINE_FOLDER, targets.cmake).
	GenerateRequest requestFor(const fs::path& game, const fs::path& generators, const std::string& target, const fs::path& output)
	{
		GenerateRequest request;
		request.gameFile = game;
		request.target = target;
		request.generators = generators;
		request.dataFolder = fs::current_path();
		request.engineFolder = XGE_ENGINE_FOLDER;
		request.output = output;
		return request;
	}
}

TEST_CASE("every target named has its stylesheets beside the games", "[generate]")
{
	for (const std::string& target : generateTargets())
	{
		INFO(target);
		CHECK(fs::exists(fs::path("generators") / target / "generate.xsl"));
	}
}

TEST_CASE("a target's generate.xsl writes the program's files, given the function the game is written as", "[generate]")
{
	TempFolder folder("xge_test_generate_title");
	writeTitleTarget(folder.path / "generators");

	const GeneratedProgram program = generateGame(requestFor(fs::current_path() / "descriptions/volley_min.xml", folder.path / "generators", "title", folder.path / "out"));
	REQUIRE(program.files.size() == 1);
	CHECK(program.files[0] == fs::path("source/title.txt"));
	CHECK(readFile(folder.path / "out/source/title.txt").find("volleyMinGame") != std::string::npos);
}

TEST_CASE("a game the engine will not load is not generated, and the folder made for it goes", "[generate]")
{
	TempFolder folder("xge_test_generate_broken");
	const fs::path generators = folder.path / "generators";
	writeTitleTarget(generators);
	writeStoppingTarget(generators);
	std::ofstream(folder.path / "broken.xml") << "<game><window name=\"Broken\">";

	CHECK_THROWS_AS(generateGame(requestFor(folder.path / "broken.xml", generators, "title", folder.path / "out")), GenerateError);
	CHECK_FALSE(fs::exists(folder.path / "out"));

	CHECK_THROWS_AS(generateGame(requestFor(fs::current_path() / "descriptions/volley.xml", generators, "amiga-asm", folder.path / "other")), GenerateError);
	CHECK_FALSE(fs::exists(folder.path / "other"));

	// a stylesheet that stops leaves no half a program behind
	CHECK_THROWS_AS(generateGame(requestFor(fs::current_path() / "descriptions/volley.xml", generators, "stops", folder.path / "stopped")), GenerateError);
	CHECK_FALSE(fs::exists(folder.path / "stopped"));
}

TEST_CASE("the function a game is written as is named for its file", "[generate]")
{
	CHECK(gameFunctionName("descriptions/volley_min.xml") == "volleyMinGame");
	CHECK(gameFunctionName("descriptions/prismfall2.xml") == "prismfall2Game");
	CHECK(gameFunctionName("3d-volley.xml") == "n3dVolleyGame");
}
