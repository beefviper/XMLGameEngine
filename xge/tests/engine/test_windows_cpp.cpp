// test_windows_cpp.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What the windows-cpp target (games/generators/windows-cpp/) writes, and what
// it refuses. How a written game plays is checked by building it
// (xge/tests/written/, ctest --test-dir build/generated).

#include "scratch.h"
#include "generate.h"

#include <catch2/catch_test_macros.hpp>

#include <filesystem>
#include <fstream>
#include <optional>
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

	GeneratedProgram write(const fs::path& game, const fs::path& output, std::optional<WaySearch> search = std::nullopt, std::optional<Physics> physics = std::nullopt)
	{
		GenerateRequest request;
		request.search = search;
		request.physics = physics;
		request.gameFile = game;
		request.target = "windows-cpp";
		request.generators = fs::current_path() / "generators";
		request.dataFolder = fs::current_path();
		request.engineFolder = XGE_ENGINE_FOLDER;
		request.output = output;
		return generateGame(request);
	}

	fs::path shipped(const std::string& game) { return fs::current_path() / "descriptions" / (game + ".xml"); }
}

TEST_CASE("windows-cpp writes volley_min, and nothing in it names the engine", "[generate]")
{
	TempFolder folder("xge_test_generate_windows_cpp");
	const GeneratedProgram program = write(shipped("volley_min"), folder.path / "out");
	CHECK(program.files.size() == 8);
	for (const fs::path& file : program.files)
	{
		INFO(file);
		const std::string text = readFile(folder.path / "out" / file);
		CHECK_FALSE(text.empty());
		CHECK(text.find("xge") == std::string::npos);
		CHECK(text.find("XML Game Engine") == std::string::npos);
	}
	// only the verbs it uses
	const std::string verbs = readFile(folder.path / "out/source/verbs.h");
	CHECK(verbs.find("void deflect(") != std::string::npos);
	CHECK(verbs.find("opposite(") == std::string::npos);
}

TEST_CASE("windows-cpp writes volley, with its sounds, its demo and its font", "[generate]")
{
	TempFolder folder("xge_test_generate_windows_cpp_volley");
	const GeneratedProgram program = write(shipped("volley"), folder.path / "out");
	for (const char* file : { "source/sounds.cpp", "source/demo.h", "assets/fonts/tuffy.ttf" })
	{
		INFO(file);
		CHECK(fs::exists(folder.path / "out" / file));
	}
	for (const fs::path& file : program.files)
	{
		INFO(file);
		CHECK(readFile(folder.path / "out" / file).find("xge") == std::string::npos);
	}
}

TEST_CASE("windows-cpp lists each word it cannot write, once, and writes nothing", "[generate]")
{
	TempFolder folder("xge_test_generate_gaps");
	std::string text = readFile(shipped("volley_min"));
	for (const std::string word : { "<bounce />", "<deflect>45</deflect>" })
	{
		text.insert(text.find(word), "<pick class=\"ball\" />");
	}
	std::ofstream(folder.path / "pileless.xml", std::ios::binary) << text;
	std::string said;
	try
	{
		write(folder.path / "pileless.xml", folder.path / "out");
	}
	catch (const GenerateError& error)
	{
		said = error.what();
	}
	CHECK(said.find("windows-cpp cannot write these parts of pileless.xml yet:") != std::string::npos);
	const std::string pick = "\n  <pick> in <collision>";
	CHECK(said.find(pick) != std::string::npos);
	CHECK(said.find(pick) == said.rfind(pick));
	CHECK_FALSE(fs::exists(folder.path / "out"));
}

TEST_CASE("a program holds the search it is asked for in place of the game's, and no other", "[generate]")
{
	TempFolder folder("xge_test_generate_asked");
	const auto holds = [&](const std::string& game, std::optional<WaySearch> search, const std::string& name)
	{
		write(shipped(game), folder.path / "out", search);
		return readFile(folder.path / "out" / "source" / "verbs.h").find(name + "(") != std::string::npos;
	};
	CHECK(holds("sapper", std::nullopt, "breadthFirst"));
	CHECK_FALSE(holds("sapper", std::nullopt, "aStar"));
	CHECK(holds("sapper", WaySearch::AStar, "aStar"));
	CHECK_FALSE(holds("sapper", WaySearch::AStar, "breadthFirst"));
	CHECK(holds("sapper", WaySearch::Shared, "sharedMap"));
	CHECK_FALSE(holds("sapper", WaySearch::Dijkstra, "aStar"));
	CHECK_THROWS_AS(write(shipped("volley_min"), folder.path / "other", std::nullopt, Physics{ Physics::Method::Whole }), GenerateError);
}

TEST_CASE("windows-cpp writes a game that names the methods it writes, and refuses the others", "[generate]")
{
	const auto written = [](const std::string& game, const std::string& before, const std::string& with)
	{
		TempFolder folder("xge_test_generate_methods");
		std::string text = readFile(shipped(game));
		text.replace(text.find(before), before.size(), with);
		std::ofstream(folder.path / "picked.xml", std::ios::binary) << text;
		try { write(folder.path / "picked.xml", folder.path / "out"); }
		catch (const GenerateError& error) { return std::string(error.what()); }
		return std::string();
	};
	CHECK(written("volley_min", "</window>", "</window><physics method=\"swept\" />").empty());
	CHECK(written("volley_min", "</window>", "</window><physics><nearby method=\"grid\"><cell>40</cell></nearby></physics>").empty());
	CHECK(written("volley_min", "</window>", "</window><physics method=\"stepped\"><rate>300</rate></physics>").find("<physics> in <game>: of small steps") != std::string::npos);
	CHECK(written("darkmanor", "54<search />", "54<search method=\"astar\" />").empty());
	CHECK(written("darkmanor", "54<search />", "54<search method=\"dijkstra\" />").empty());
}
