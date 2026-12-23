// test_windows_cpp.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What the windows-cpp target (games/generators/windows-cpp/) writes, and what
// it refuses. How a written game plays is checked by building it
// (xge/tests/written/, ctest --test-dir build/written).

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

	GeneratedProgram write(const std::string& game, const fs::path& output)
	{
		GenerateRequest request;
		request.gameFile = fs::current_path() / "descriptions" / (game + ".xml");
		request.target = "windows-cpp";
		request.generators = fs::current_path() / "generators";
		request.dataFolder = fs::current_path();
		request.engineFolder = XGE_ENGINE_FOLDER;
		request.output = output;
		return generateGame(request);
	}
}

TEST_CASE("windows-cpp writes volley_min, and nothing in it names the engine", "[generate]")
{
	TempFolder folder("xge_test_generate_windows_cpp");
	const GeneratedProgram program = write("volley_min", folder.path / "out");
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
	const GeneratedProgram program = write("volley", folder.path / "out");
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
	std::string said;
	try
	{
		write("snake", folder.path / "out");
	}
	catch (const GenerateError& error)
	{
		said = error.what();
	}
	CHECK(said.find("windows-cpp cannot write these parts of snake.xml yet:") != std::string::npos);
	const std::string screens = "<state> in <states>: more than one screen";
	CHECK(said.find(screens) != std::string::npos);
	CHECK(said.find(screens) == said.rfind(screens));
	CHECK_FALSE(fs::exists(folder.path / "out"));
}
