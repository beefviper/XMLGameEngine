// test_cli.cpp
// XML Game Engine
// author: beefviper
// date: Oct 1, 2026
//
// Catch2 tests for xgecli's command line (xge/cli/source/cli.cpp): the options
// and their short, attached and long forms, the backend names, the errors, and
// the order a game file is looked for in.
//
// Test names must not start with "-" or contain a comma: ctest hands the name to
// Catch2 on its command line, which reads them as an option or a list.

#include "file_text.h"
#include "random_keys.h"
#include "scratch.h"
#include "cli.h"
#include "generate.h"
#include "engine/engine.h"
#include "game/game.h"
#include "load/xml.h"
#include "load/xsd.h"
#include "picture/color.h"
#include "picture/image.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <cstdlib>

#include <filesystem>
#include <algorithm>
#include <fstream>
#include <memory>
#include <sstream>
#include <string>
#include <utility>
#include <vector>

using namespace xge;

namespace
{
	using Args = std::vector<std::string>;

	// Runs the body with the working directory set to a fresh empty one, and
	// puts it back afterwards.
	class TempWorkingDirectory
	{
	public:
		TempWorkingDirectory() :
			previous(std::filesystem::current_path()),
			directory(std::filesystem::temp_directory_path() / scratchName("xge_test_cli"))
		{
			std::filesystem::remove_all(directory);
			std::filesystem::create_directories(directory);
			std::filesystem::current_path(directory);
		}

		~TempWorkingDirectory()
		{
			std::filesystem::current_path(previous);
			std::filesystem::remove_all(directory);
		}

		static void touch(const std::filesystem::path& file)
		{
			if (file.has_parent_path())
			{
				std::filesystem::create_directories(file.parent_path());
			}
			std::ofstream(file) << "<game />\n";
		}

	private:
		std::filesystem::path previous;
		std::filesystem::path directory;
	};
}

TEST_CASE("no arguments means volley with the default backends", "[cli]")
{
	const CliOptions options = parseCommandLine({});

	CHECK(options.game == "volley");
	CHECK(options.window == WindowBackend::SFML3);
	CHECK(options.xml == XmlBackend::Xerces);
	CHECK(options.audio == AudioBackend::SFML3);
	CHECK_FALSE(options.showHelp);
}

TEST_CASE("a single bare argument is the game", "[cli]")
{
	CHECK(parseCommandLine({ "brickbat" }).game == "brickbat");
	CHECK(parseCommandLine({ "volley.xml" }).game == "volley.xml");
	CHECK(parseCommandLine({ "some/dir/volley.xml" }).window == WindowBackend::SFML3);
}

TEST_CASE("the game option names the game in its short and attached and long forms", "[cli]")
{
	CHECK(parseCommandLine({ "-g", "volley" }).game == "volley");
	CHECK(parseCommandLine({ "-gbrickbat" }).game == "brickbat");
	CHECK(parseCommandLine({ "--game", "embers.xml" }).game == "embers.xml");
}

TEST_CASE("a long option needs a space and not an equals sign", "[cli]")
{
	CHECK_THROWS_AS(parseCommandLine({ "--game=volley" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--gamevolley" }), CliError);
}

TEST_CASE("the game options fail with no game", "[cli]")
{
	CHECK_THROWS_AS(parseCommandLine({ "-g" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--game" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "-g", "-w", "sdl2" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "-g", "" }), CliError);
}

TEST_CASE("the window option picks the window library", "[cli]")
{
	CHECK(parseCommandLine({ "-w", "sfml3" }).window == WindowBackend::SFML3);
	CHECK(parseCommandLine({ "-wraylib" }).window == WindowBackend::Raylib);
	CHECK(parseCommandLine({ "--window", "sdl2" }).window == WindowBackend::SDL2);
	CHECK(parseCommandLine({ "-w", "SDL2" }).window == WindowBackend::SDL2);
	CHECK(parseCommandLine({ "-wopengl" }).window == WindowBackend::OpenGL);
	CHECK(parseCommandLine({ "--window", "OpenGL" }).window == WindowBackend::OpenGL);
}

TEST_CASE("the xml option picks the XML library", "[cli]")
{
	CHECK(parseCommandLine({ "-x", "xerces" }).xml == XmlBackend::Xerces);
	CHECK(parseCommandLine({ "-xtinyxml2" }).xml == XmlBackend::TinyXml2);
	CHECK(parseCommandLine({ "--xml", "pugixml" }).xml == XmlBackend::PugiXml);
	CHECK(parseCommandLine({ "-x", "RapidXml" }).xml == XmlBackend::RapidXml);
}

TEST_CASE("the audio option picks the sound library, or none", "[cli]")
{
	CHECK(parseCommandLine({ "-a", "sfml3" }).audio == AudioBackend::SFML3);
	CHECK(parseCommandLine({ "-araylib" }).audio == AudioBackend::Raylib);
	CHECK(parseCommandLine({ "--audio", "sdl2" }).audio == AudioBackend::SDL2);
	CHECK(parseCommandLine({ "-a", "None" }).audio == AudioBackend::None);
	CHECK_THROWS_AS(parseCommandLine({ "-a" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--audio", "openal" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "-anone", "-asdl2" }), CliError);

	const CliOptions all = parseCommandLine({ "-wraylib", "brickbat", "--audio", "raylib", "-xpugixml" });
	CHECK(all.game == "brickbat");
	CHECK(all.window == WindowBackend::Raylib);
	CHECK(all.audio == AudioBackend::Raylib);
	CHECK(all.xml == XmlBackend::PugiXml);
}

TEST_CASE("all three options together in any order and either form", "[cli]")
{
	const CliOptions attached = parseCommandLine({ "-gvolley", "-wsdl2", "-xtinyxml2" });
	CHECK(attached.game == "volley");
	CHECK(attached.window == WindowBackend::SDL2);
	CHECK(attached.xml == XmlBackend::TinyXml2);

	const CliOptions spaced = parseCommandLine({ "-x", "pugixml", "-w", "raylib", "-g", "brickbat" });
	CHECK(spaced.game == "brickbat");
	CHECK(spaced.window == WindowBackend::Raylib);
	CHECK(spaced.xml == XmlBackend::PugiXml);

	const CliOptions mixed = parseCommandLine({ "--xml", "rapidxml", "-wsfml3", "embers" });
	CHECK(mixed.game == "embers");
	CHECK(mixed.window == WindowBackend::SFML3);
	CHECK(mixed.xml == XmlBackend::RapidXml);
}

TEST_CASE("a bare game can come with options", "[cli]")
{
	const CliOptions options = parseCommandLine({ "-wsdl2", "brickbat" });

	CHECK(options.game == "brickbat");
	CHECK(options.window == WindowBackend::SDL2);
	CHECK(options.xml == XmlBackend::Xerces);
}

TEST_CASE("a missing or unknown backend is an error", "[cli]")
{
	CHECK_THROWS_AS(parseCommandLine({ "-w" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--xml" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "-w", "-x", "xerces" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "-wmetal" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--xml", "expat" }), CliError);
}

TEST_CASE("unknown options and repeats are errors", "[cli]")
{
	CHECK_THROWS_AS(parseCommandLine({ "-q" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--verbose" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "-hx" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "-wsdl2", "-wraylib" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "-xtinyxml2", "--xml", "pugixml" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "brickbat" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "-g", "brickbat" }), CliError);
}

TEST_CASE("backend names read back the way the options take them", "[cli]")
{
	CHECK(windowBackendName(WindowBackend::SFML3) == "sfml3");
	CHECK(windowBackendName(WindowBackend::Raylib) == "raylib");
	CHECK(windowBackendName(WindowBackend::SDL2) == "sdl2");
	CHECK(windowBackendName(WindowBackend::OpenGL) == "opengl");
	CHECK(xmlBackendName(XmlBackend::Xerces) == "xerces");
	CHECK(xmlBackendName(XmlBackend::TinyXml2) == "tinyxml2");
	CHECK(xmlBackendName(XmlBackend::PugiXml) == "pugixml");
	CHECK(xmlBackendName(XmlBackend::RapidXml) == "rapidxml");
	CHECK(audioBackendName(AudioBackend::SFML3) == "sfml3");
	CHECK(audioBackendName(AudioBackend::Raylib) == "raylib");
	CHECK(audioBackendName(AudioBackend::SDL2) == "sdl2");
	CHECK(audioBackendName(AudioBackend::None) == "none");
}

TEST_CASE("generate needs a known target and output needs generate", "[cli]")
{
	CHECK_THROWS_AS(parseCommandLine({ "--generate" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--generate", "amiga-asm" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "-o", "out" }), CliError);
	// -g is still the game, not generate.
	CHECK(parseCommandLine({ "-g", "volley" }).generate.empty());
	CHECK(parseCommandLine({}).generate.empty());
	CHECK(parseCommandLine({ "--generate", "windows-cpp" }).generate == "windows-cpp");
	CHECK(parseCommandLine({ "volley", "--generate", "web-js" }).generate == "web-js");
}

TEST_CASE("record writes the game played into the game file, once and not when generating", "[cli][demo]")
{
	CHECK_FALSE(parseCommandLine({ "swarmdive" }).record);
	CHECK(parseCommandLine({ "swarmdive", "--record" }).record);
	CHECK(parseCommandLine({ "-g", "swarmdive", "--record" }).record);
	CHECK_THROWS_AS(parseCommandLine({ "-r" }), CliError); // long form only, as --generate
	CHECK(parseCommandLine({ "--record", "swarmdive" }).game == "swarmdive");
	CHECK_THROWS_AS(parseCommandLine({ "--record", "--record" }), CliError);
	CHECK(usageText().find("--record") != std::string::npos);
}

TEST_CASE("make-demo takes any number of games, and nothing else that plays", "[cli][demo]")
{
	CHECK_FALSE(parseCommandLine({ "volley" }).makeDemo);
	const CliOptions several = parseCommandLine({ "brickbat", "crumbs", "--make-demo" });
	CHECK(several.makeDemo);
	CHECK(several.games == std::vector<std::string>{ "brickbat", "crumbs" });
	CHECK(parseCommandLine({ "--make-demo" }).games.empty());
	CHECK_THROWS_AS(parseCommandLine({ "--make-demo", "--make-demo" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--make-demo", "--record" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--make-demo", "--frames", "60" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--make-demo", "-w", "sdl2" }), CliError);
	CHECK(usageText().find("--make-demo") != std::string::npos);
}

TEST_CASE("computer gives the first seat to the computer, in a game that is played", "[cli][computer]")
{
	CHECK_FALSE(parseCommandLine({ "brickbat" }).computer);
	CHECK(parseCommandLine({ "brickbat", "--computer" }).computer);
	CHECK(parseCommandLine({ "brickbat", "--computer", "--frames", "600" }).computer);
	CHECK(parseCommandLine({ "brickbat", "--computer", "--record" }).record);
	CHECK_THROWS_AS(parseCommandLine({ "brickbat", "--computer", "--computer" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "brickbat", "--computer", "--check" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--computer", "--make-demo" }), CliError);
	CHECK(usageText().find("--computer") != std::string::npos);
}

TEST_CASE("check takes any number of games, and nothing that plays", "[cli][check]")
{
	CHECK_FALSE(parseCommandLine({ "volley" }).check);
	const CliOptions none = parseCommandLine({ "--check" });
	CHECK(none.check);
	CHECK(none.games.empty());
	const CliOptions several = parseCommandLine({ "volley", "lilyrun", "--check", "-x", "tinyxml2" });
	CHECK(several.check);
	CHECK(several.games == std::vector<std::string>{ "volley", "lilyrun" });
	CHECK(several.xml == XmlBackend::TinyXml2);

	CHECK_THROWS_AS(parseCommandLine({ "-c" }), CliError); // long form only
	CHECK_THROWS_AS(parseCommandLine({ "--check", "--check" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--check", "--record" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--check", "-w", "sdl2" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--check", "-a", "none" }), CliError);
	CHECK(usageText().find("--check") != std::string::npos);
}

TEST_CASE("test names the games whose tests are played, and goes with what a test can use", "[cli][tests]")
{
	const CliOptions one = parseCommandLine({ "volley", "--test", "--seed", "3", "--step", "0.02" });
	CHECK(one.test);
	CHECK(one.seed == 3u);
	REQUIRE(one.step);
	CHECK(*one.step == 0.02f);
	CHECK(parseCommandLine({ "--test" }).games.empty());
	CHECK(parseCommandLine({ "--test", "volley", "lilyrun" }).games.size() == 2);

	CHECK_THROWS_AS(parseCommandLine({ "-t" }), CliError); // long form only
	CHECK_THROWS_AS(parseCommandLine({ "--test", "--test" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--test", "--check" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--test", "--frames", "10" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--test", "-w", "none" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--test", "volley.xge" }), CliError);
	CHECK(usageText().find("--test") != std::string::npos);
}

TEST_CASE("check loads each game as for play and says ok or what is wrong", "[cli][check]")
{
	const std::filesystem::path broken = scratchName("descriptions/check_broken.xml");
	{
		std::ifstream in("descriptions/volley.xml");
		std::string text = fileText(in);
		text.replace(text.find("<width>1280</width>"), 19, "<width>0</width>");
		std::ofstream(broken) << text;
	}

	std::ostringstream out;
	CHECK(checkGames({ "descriptions/volley.xml", broken.string(), "descriptions/lilyrun.xml" }, XmlBackend::TinyXml2, out) == 1);
	const std::string said = out.str();
	CHECK(said.find("volley.xml: ok\n") != std::string::npos);
	CHECK(said.find("lilyrun.xml: ok\n") != std::string::npos);
	CHECK(said.find(broken.filename().string() + ": ") != std::string::npos);
	INFO(said);
	CHECK(said.find("width") != std::string::npos);
	CHECK(said.find("Loading file") == std::string::npos);
	std::filesystem::remove(broken);

	// With no game, every one in the folder.
	const std::vector<std::string> all = gameFilesIn("descriptions");
	CHECK(all.size() > 50);
	CHECK(std::is_sorted(all.begin(), all.end()));
}

TEST_CASE("frames plays with no window and no sound and seed fixes the numbers", "[cli][frames]")
{
	const CliOptions played = parseCommandLine({ "volley", "--frames", "600", "--seed", "1" });
	CHECK(played.frames == 600);
	REQUIRE(played.seed);
	CHECK(*played.seed == 1u);
	CHECK(played.window == WindowBackend::None);
	CHECK(played.audio == AudioBackend::None);
	CHECK(parseCommandLine({ "volley", "--frames", "1", "-w", "none", "-a", "none" }).frames == 1);
	CHECK(parseCommandLine({ "volley" }).frames == 0);
	CHECK_FALSE(parseCommandLine({ "volley" }).seed);
	CHECK(parseCommandLine({ "volley", "--seed", "0" }).seed == 0u); // a seed alone plays in a window

	CHECK_THROWS_AS(parseCommandLine({ "--frames" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--frames", "0" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--frames", "ten" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--frames", "10", "--frames", "10" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--seed", "-1" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--seed", "1", "--seed", "2" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--frames", "10", "--record" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--frames", "10", "--check" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--seed", "1", "--check" }), CliError);
	CHECK(usageText().find("--frames") != std::string::npos);
	CHECK(usageText().find("--seed") != std::string::npos);
}

TEST_CASE("physics picks how things move, and measure asks for what it took", "[cli][stepped][work]")
{
	CHECK_FALSE(parseCommandLine({ "volley" }).physics);
	CHECK(parseCommandLine({ "volley", "--physics", "swept" }).physics->method == Physics::Method::Swept);
	const CliOptions stepped = parseCommandLine({ "volley", "--physics", "stepped" });
	CHECK(stepped.physics->method == Physics::Method::Stepped);
	CHECK(stepped.physics->rate == 200.0f);
	CHECK(parseCommandLine({ "volley", "--physics-rate", "400", "--physics", "stepped" }).physics->rate == 400.0f);
	CHECK(parseCommandLine({ "volley", "--physics", "whole", "--physics-rate", "400" }).physics->method == Physics::Method::Whole);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--physics", "guessed" }), CliError);
	CHECK(parseCommandLine({ "volley", "--physics", "whole", "--physics-fraction", "8" }).physics->fraction == 8);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--physics", "whole", "--physics-fraction", "17" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--physics", "stepped", "--physics-fraction", "8" }), CliError);
	CHECK_FALSE(parseCommandLine({ "volley" }).sums.directions);
	CHECK(parseCommandLine({ "volley", "--directions", "64" }).sums.directions == 64);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--directions", "30" }), CliError);
	CHECK(parseCommandLine({ "volley", "--distances", "rough" }).sums.distances == Sums::Distances::Rough);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--distances", "guessed" }), CliError);
	CHECK_FALSE(parseCommandLine({ "volley" }).nearWay);
	CHECK(parseCommandLine({ "volley", "--nearby", "grid" }).nearWay->method == NearWay::Method::Grid);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--nearby", "guessed" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--nearby", "grid", "--nearby", "sorted" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--physics-rate", "400" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--physics", "stepped", "--physics-rate", "0" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--physics", "stepped", "--physics", "swept" }), CliError);

	CHECK_FALSE(parseCommandLine({ "volley" }).search);
	CHECK(parseCommandLine({ "crumbs", "--search", "astar" }).search == WaySearch::AStar);
	CHECK_THROWS_AS(parseCommandLine({ "crumbs", "--search", "luck" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "crumbs", "--search", "shared", "--search", "shared" }), CliError);

	CHECK_FALSE(parseCommandLine({ "volley" }).lookahead);
	CHECK(parseCommandLine({ "reversi", "--lookahead", "playouts" }).lookahead == Lookahead::Playouts);
	CHECK_THROWS_AS(parseCommandLine({ "reversi", "--lookahead", "luck" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "reversi", "--lookahead", "minimax", "--lookahead", "minimax" }), CliError);

	CHECK_FALSE(parseCommandLine({ "volley" }).chase);
	CHECK(parseCommandLine({ "skyshield", "--chase", "meet" }).chase == ChaseWay::Meet);
	CHECK_THROWS_AS(parseCommandLine({ "skyshield", "--chase", "luck" }), CliError);
	CHECK(parseCommandLine({ "skyshield", "--avoid", "mesh" }).avoid == AvoidWay::Mesh);
	CHECK_THROWS_AS(parseCommandLine({ "skyshield", "--avoid", "luck" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "skyshield", "--chase", "four", "--chase", "four" }), CliError);

	CHECK_FALSE(parseCommandLine({ "volley" }).sight);
	CHECK(parseCommandLine({ "slyfoot", "--sight", "shadows" }).sight == SightWay::Shadows);
	CHECK_THROWS_AS(parseCommandLine({ "slyfoot", "--sight", "mirrors" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "slyfoot", "--sight", "line", "--sight", "line" }), CliError);

	CHECK_FALSE(parseCommandLine({ "volley" }).darkness);
	CHECK(parseCommandLine({ "stilllife", "--darkness", "dither" }).darkness == DarkWay::Dither);
	CHECK_THROWS_AS(parseCommandLine({ "stilllife", "--darkness", "gloomy" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "stilllife", "--darkness", "bands", "--darkness", "bands" }), CliError);

	CHECK_FALSE(parseCommandLine({ "volley" }).entry);
	CHECK(parseCommandLine({ "volley", "--entry", "panel" }).entry == EntryWay::Panel);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--entry", "spoken" }), CliError);
	CHECK(parseCommandLine({ "volley", "--menu", "turned" }).menu == MenuWay::Turned);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--menu", "spun" }), CliError);
	CHECK_FALSE(parseCommandLine({ "volley" }).particles);
	CHECK(parseCommandLine({ "volley", "--particles", "table" }).particles == ParticleWay::Table);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--particles", "few" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--particles", "off", "--particles", "off" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--particles", "off", "--generate", "web-js" }), CliError);

	CHECK_FALSE(parseCommandLine({ "volley" }).screen);
	CHECK(parseCommandLine({ "swarmdive", "--screen", "lines" }).screen == DrawWay::Lines);
	CHECK_THROWS_AS(parseCommandLine({ "swarmdive", "--screen", "paper" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "swarmdive", "--screen", "whole", "--screen", "whole" }), CliError);

	CHECK_FALSE(parseCommandLine({ "volley" }).view);
	CHECK(parseCommandLine({ "crumbs", "--view", "isometric" }).view == ViewWay::Isometric);
	CHECK_THROWS_AS(parseCommandLine({ "crumbs", "--view", "sideways" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "crumbs", "--view", "fronts", "--view", "fronts" }), CliError);

	CHECK_FALSE(parseCommandLine({ "volley" }).measure);
	CHECK(parseCommandLine({ "volley", "--measure" }).measure);
	CHECK(parseCommandLine({ "volley", "--measure-to", "work.csv" }).measure);
	CHECK(parseCommandLine({ "volley", "--playtest", "1", "--measure" }).measure);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--test", "--measure" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--check", "--measure" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--playtest", "1", "--measure-to", "work.csv" }), CliError);
	for (const char* option : { "--physics", "--physics-rate", "--measure", "--measure-to" }) { CHECK(usageText().find(option) != std::string::npos); }
}

TEST_CASE("how a game moves in time is picked by --pulls, --speeds, --time and --time-rate", "[cli][moving_in_time]")
{
	const CliOptions none = parseCommandLine({ "volley" });
	CHECK_FALSE(none.sums.pulls);
	CHECK_FALSE(none.sums.wholeSpeeds);
	CHECK_FALSE(none.time.method);
	CHECK_FALSE(none.time.rate);
	CHECK(parseCommandLine({ "volley", "--pulls", "euler" }).sums.pulls == Sums::Pulls::Euler);
	CHECK(parseCommandLine({ "volley", "--speeds", "pixels" }).sums.wholeSpeeds == true);
	CHECK(parseCommandLine({ "volley", "--time", "frames" }).time.method == TimeWay::Method::Frames);
	CHECK(parseCommandLine({ "volley", "--time-rate", "15" }).time.rate == 15);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--pulls", "runge" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--time-rate", "3" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--time-rate", "1001" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--time", "ticks", "--time", "passed" }), CliError);
}

TEST_CASE("step sets the length of each step frames plays, and framerate a window's most frames a second", "[cli][frames]")
{
	CHECK_FALSE(parseCommandLine({ "volley", "--frames", "10" }).step);
	CHECK(parseCommandLine({ "volley", "--frames", "10", "--step", "0.1" }).step == 0.1f);
	CHECK(parseCommandLine({ "volley", "--framerate", "8" }).framerate == 8);
	CHECK(parseCommandLine({ "volley" }).framerate == 0);

	CHECK_THROWS_AS(parseCommandLine({ "volley", "--step", "0.1" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--frames", "10", "--step", "0" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--frames", "10", "--step", "1" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--frames", "10", "--step", "fast" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--frames", "10", "--step", "0.1", "--step", "0.1" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--framerate", "0" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--frames", "10", "--framerate", "30" }), CliError);
	CHECK(usageText().find("--step") != std::string::npos);
	CHECK(usageText().find("--framerate") != std::string::npos);

	// Ten steps of a tenth: a second, as sixty of a sixtieth are.
	const std::filesystem::path file = std::filesystem::temp_directory_path() / scratchName("xge_step_dump.xml");
	std::ostringstream out;
	CHECK(playFrames("descriptions/volley.xml", parseCommandLine({ "volley", "--frames", "10", "--step", "0.1", "--dump", file.string() }), out) == EXIT_SUCCESS);
	const std::string text = [&] { std::ifstream in(file); return fileText(in); }();
	CHECK(text.find("<frame>10</frame>\n    <seconds>1</seconds>") != std::string::npos);
	std::error_code ignored;
	std::filesystem::remove(file, ignored);
}

TEST_CASE("frames plays the game to the end and says how far it got", "[cli][frames]")
{
	const CliOptions options = parseCommandLine({ "volley", "--frames", "600", "--seed", "1", "-x", "tinyxml2" });
	std::ostringstream out;
	CHECK(playFrames("descriptions/volley.xml", options, out) == EXIT_SUCCESS);
	INFO(out.str());
	CHECK(out.str().find("played 600 frames of volley.xml") != std::string::npos);

	// A game that will not load is a message and a failure.
	const std::filesystem::path broken = scratchName("descriptions/frames_broken.xml");
	{
		std::ifstream in("descriptions/volley.xml");
		std::string text = fileText(in);
		text.replace(text.find("<width>1280</width>"), 19, "<width>0</width>");
		std::ofstream(broken) << text;
	}
	std::ostringstream failed;
	CHECK(playFrames(broken.string(), options, failed) == EXIT_FAILURE);
	std::filesystem::remove(broken);
	INFO(failed.str());
	CHECK(failed.str().rfind("Error: ", 0) != std::string::npos);
	CHECK(failed.str().find("width") != std::string::npos);
}

TEST_CASE("keys takes a file and goes with neither seed nor record", "[cli][frames]")
{
	CHECK(parseCommandLine({ "volley", "--keys", "play.xml" }).keys == "play.xml");
	CHECK(parseCommandLine({ "volley", "--keys", "play.xml", "--frames", "10" }).frames == 10);
	CHECK_THROWS_AS(parseCommandLine({ "--keys" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--keys", "a.xml", "--keys", "b.xml" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--keys", "a.xml", "--seed", "1" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--keys", "a.xml", "--record" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "--keys", "a.xml", "--check" }), CliError);
	CHECK(usageText().find("--keys") != std::string::npos);
}

namespace
{
	// Every object's name, place and numbers, a line each: what two games
	// played alike have alike.
	std::string everything(Game& game)
	{
		std::ostringstream out;
		out << game.getCurrentState().name << '\n';
		for (const Object& object : game.getCurrentObjects())
		{
			out << object.name << ' ' << object.position.x << ' ' << object.position.y;
			for (const auto& [name, value] : object.variable) { out << ' ' << name << '=' << value; }
			out << '\n';
		}
		return out.str();
	}
}

using Catch::Approx;

TEST_CASE("keys plays back what record recorded and ends the same", "[cli][frames][demo]")
{
	// Ten seconds of Volley played and recorded, keys pressed between frames
	// as a window would report them.
	WrittenDemo recording;
	std::string atEnd;
	float paddleAtEnd = 0;
	{
		Game game{ readGame("descriptions/volley.xml", XmlBackend::TinyXml2) };
		Engine engine(game, WindowBackend::None, AudioBackend::None);
		engine.record();
		const std::vector<std::pair<int, KeyChange>> keys = {
			{ 10, { KeyCode::Num1, true } }, { 14, { KeyCode::Num1, false } },
			{ 60, { KeyCode::W, true } }, { 200, { KeyCode::W, false } },
			{ 250, { KeyCode::S, true } }, { 420, { KeyCode::S, false } },
			{ 450, { KeyCode::W, true } }, { 590, { KeyCode::W, false } },
		};
		std::size_t next = 0;
		for (int frame = 0; frame < 600; ++frame)
		{
			for (; next < keys.size() && keys[next].first == frame; ++next)
			{
				if (keys[next].second.pressed) { engine.handleKeyPressed(keys[next].second.key); }
				else { engine.handleKeyReleased(keys[next].second.key); }
			}
			engine.input(); engine.update(xge::kSixtieth);
		}
		recording = engine.recorded();
		atEnd = everything(game);
		paddleAtEnd = game.object("paddle1").position.y;
	}
	REQUIRE(recording.seconds == Approx(10));
	REQUIRE(recording.keys.size() == 8);
	CHECK(recording.keys[2].seconds == Approx(1));

	// Written into a copy of the game, as --record writes it, and read back.
	const std::filesystem::path recorded = scratchName("descriptions/keys_recorded.xml");
	{
		std::ifstream in("descriptions/volley.xml");
		std::ofstream(recorded) << withDemo(fileText(in), recording);
	}
	for (const XmlBackend xml : XmlDocumentFactory::availableBackends())
	{
		INFO(XmlDocumentFactory::name(xml));
		const WrittenDemo read = readDemo(recorded.string(), xml);
		CHECK(read.seed == recording.seed);
		CHECK(read.seconds == Approx(10));
		CHECK(read.keys.size() == 8);
	}

	// Played back, it ends where the recording did.
	{
		Game game{ readGame("descriptions/volley.xml", XmlBackend::TinyXml2) };
		Engine engine(game, WindowBackend::None, AudioBackend::None);
		engine.replay(readDemo(recorded.string(), XmlBackend::TinyXml2));
		for (int frame = 0; frame < 600; ++frame) { engine.input(); engine.update(xge::kSixtieth); }
		CHECK(everything(game) == atEnd);
	}

	// On other steps, uneven ones from 9 to 24 ms, each key still lands at
	// its own time: the paddle, moved only by them, ends where it did.
	{
		Game game{ readGame("descriptions/volley.xml", XmlBackend::TinyXml2) };
		Engine engine(game, WindowBackend::None, AudioBackend::None);
		engine.replay(readDemo(recorded.string(), XmlBackend::TinyXml2));
		const float steps[] = { 0.009f, 0.017f, 0.024f, 0.013f, 0.021f };
		float played = 0;
		for (int frame = 0; played < 10.0f - 0.0001f; ++frame)
		{
			const float step = std::min(steps[frame % 5], 10.0f - played);
			engine.input(); engine.update(step);
			played += step;
		}
		CHECK(game.object("paddle1").position.y == Approx(paddleAtEnd).margin(0.01));
	}

	// The keys made the difference: the same seed with none ends elsewhere.
	{
		Game game{ readGame("descriptions/volley.xml", XmlBackend::TinyXml2) };
		Engine engine(game, WindowBackend::None, AudioBackend::None);
		WrittenDemo noKeys = recording;
		noKeys.keys.clear();
		engine.replay(noKeys);
		for (int frame = 0; frame < 600; ++frame) { engine.input(); engine.update(xge::kSixtieth); }
		CHECK(everything(game) != atEnd);
	}

	// And by the command line, from a file that is only the <demo>.
	const std::filesystem::path alone = scratchName("descriptions/keys_alone.xml");
	{
		const std::string game = withDemo("<game>\n</game>\n", recording);
		std::ofstream(alone) << game.substr(game.find("<demo>"), game.find("</demo>") + 7 - game.find("<demo>")) << '\n';
	}
	std::ostringstream out;
	CHECK(playFrames("descriptions/volley.xml", parseCommandLine({ "volley", "--frames", "600", "--keys", alone.string() }), out) == EXIT_SUCCESS);
	INFO(out.str());
	CHECK(out.str().find("played 600 frames") != std::string::npos);

	// A file with no <demo> says so.
	std::ostringstream none;
	CHECK(playFrames("descriptions/volley.xml", parseCommandLine({ "volley", "--frames", "10", "--keys", "descriptions/checkers.xml" }), none) == EXIT_FAILURE);
	CHECK(none.str().find("has no <demo>") != std::string::npos);

	std::filesystem::remove(recorded);
	std::filesystem::remove(alone);
}

TEST_CASE("describe writes the state and every object in play as XML", "[cli][dump]")
{
	Game game{ readGame("descriptions/volley.xml", XmlBackend::TinyXml2) };
	Engine engine(game, WindowBackend::None, AudioBackend::None);
	engine.handleKeyPressed(KeyCode::Num1);
	engine.handleKeyReleased(KeyCode::Num1);
	for (int frame = 0; frame < 60; ++frame) { engine.input(); engine.update(xge::kSixtieth); }

	std::ostringstream out;
	game.describe(out, 60, 1.0);
	const std::string said = out.str();
	INFO(said);
	CHECK(said.rfind("<moment>\n  <frame>60</frame>\n  <seconds>1</seconds>\n  <state name=\"playing\" />\n", 0) == 0);
	for (const std::string name : { "playing.ball", "playing.paddle1", "playing.paddle2" })
	{
		const Object& object = game.object(name);
		std::ostringstream position;
		position << "<position><x>" << object.position.x << "</x><y>" << object.position.y << "</y></position>";
		const auto at = said.find("<object name=\"" + name + "\"");
		REQUIRE(at != std::string::npos);
		CHECK(said.find(position.str(), at) == said.find("<position>", at));
	}
	CHECK(said.find("class=\"paddle\" group=\"playing.paddles\"") != std::string::npos);
	CHECK(said.find("<variable name=\"score\">0</variable>") != std::string::npos);
	CHECK(said.find("playing.title") == std::string::npos); // not in play
	CHECK(said.substr(said.size() - 10) == "</moment>\n");
}

TEST_CASE("dump writes what frames played into a file its schema passes", "[cli][dump]")
{
	CHECK(parseCommandLine({ "volley", "--frames", "10", "--dump", "d.xml" }).dump == "d.xml");
	CHECK(parseCommandLine({ "volley", "--frames", "10", "--dump", "d.xml", "--dump-every", "5" }).dumpEvery == 5);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--dump", "d.xml" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--frames", "10", "--dump-every", "5" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--frames", "10", "--dump", "d.xml", "--dump-every", "0" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--frames", "10", "--dump", "a.xml", "--dump", "b.xml" }), CliError);
	CHECK(usageText().find("--dump-every") != std::string::npos);

	const std::filesystem::path file = std::filesystem::temp_directory_path() / scratchName("xge_dump.xml");
	std::ostringstream out;
	CHECK(playFrames("descriptions/volley.xml", parseCommandLine({ "volley", "--frames", "100", "--seed", "3", "--dump", file.string(), "--dump-every", "30" }), out) == EXIT_SUCCESS);
	const std::string text = [&] { std::ifstream in(file); return fileText(in); }();
	INFO(text);
	CHECK(text.find("<frame>30</frame>") != std::string::npos);
	CHECK(text.find("<frame>60</frame>") != std::string::npos);
	CHECK(text.find("<frame>90</frame>") != std::string::npos);
	CHECK(text.find("<frame>100</frame>") != std::string::npos);
	CHECK(text.find("<frame>120</frame>") == std::string::npos);
	CHECK(text.find("<frame>60</frame>\n    <seconds>1</seconds>") != std::string::npos);
	CHECK(text.find("<object name=\"playing.ball\"") == std::string::npos); // still on the title
	CHECK(text.find("<state name=\"title\" />") != std::string::npos);

	// Every library reads it; Xerces checks it against games/xgedump.xsd
	// as it loads, and the others' own checker does the same.
	for (const XmlBackend xml : XmlDocumentFactory::availableBackends())
	{
		INFO(XmlDocumentFactory::name(xml));
		std::unique_ptr<XmlDocument> document = XmlDocumentFactory::create(xml);
		REQUIRE(document->load(file.string()));
		XsdLiteValidator validator;
		REQUIRE(validator.loadSchema("xgedump.xsd", xml));
		const bool valid = validator.validate(*document->getRootElement());
		INFO(validator.getErrorMessage());
		CHECK(valid);
	}

	// A dump the schema does not allow does not load with Xerces: the check
	// above is a real one.
	if (XmlDocumentFactory::available(XmlBackend::Xerces))
	{
		std::string wrong = text;
		wrong.replace(wrong.find("<frame>30</frame>"), 17, "<frame>thirty</frame>");
		std::ofstream(file, std::ios::trunc) << wrong;
		CHECK_FALSE(XmlDocumentFactory::create(XmlBackend::Xerces)->load(file.string()));
	}
	std::filesystem::remove(file);
}

namespace
{
	// A third of the games load with `xml`, so that ctest runs the parts
	// side by side. Xerces checks against the schema itself; the others
	// with the engine's own checker (load/xsd.h), which reads less of XSD.
	void loadsWith(XmlBackend xml, std::size_t part)
	{
		if (!XmlDocumentFactory::available(xml)) { SKIP(XmlDocumentFactory::name(xml) << " is not built in"); }
		// Not the scratch files other cases are writing at the same moment.
		const std::vector<std::string> all = played::shippedGames(gameFilesIn("descriptions"));
		REQUIRE(all.size() > 50);
		std::ostringstream out;
		const int failed = checkGames(played::share(all, part, 3), xml, out);
		INFO(out.str());
		CHECK(failed == 0);
	}
}

TEST_CASE("every game loads with Xerces, part 1 of 3", "[.long][cli][check]") { loadsWith(XmlBackend::Xerces, 1); }
TEST_CASE("every game loads with Xerces, part 2 of 3", "[.long][cli][check]") { loadsWith(XmlBackend::Xerces, 2); }
TEST_CASE("every game loads with Xerces, part 3 of 3", "[.long][cli][check]") { loadsWith(XmlBackend::Xerces, 3); }
TEST_CASE("every game loads with TinyXML2, part 1 of 3", "[.long][cli][check]") { loadsWith(XmlBackend::TinyXml2, 1); }
TEST_CASE("every game loads with TinyXML2, part 2 of 3", "[.long][cli][check]") { loadsWith(XmlBackend::TinyXml2, 2); }
TEST_CASE("every game loads with TinyXML2, part 3 of 3", "[.long][cli][check]") { loadsWith(XmlBackend::TinyXml2, 3); }
TEST_CASE("every game loads with PugiXML, part 1 of 3", "[.long][cli][check]") { loadsWith(XmlBackend::PugiXml, 1); }
TEST_CASE("every game loads with PugiXML, part 2 of 3", "[.long][cli][check]") { loadsWith(XmlBackend::PugiXml, 2); }
TEST_CASE("every game loads with PugiXML, part 3 of 3", "[.long][cli][check]") { loadsWith(XmlBackend::PugiXml, 3); }
TEST_CASE("every game loads with RapidXML, part 1 of 3", "[.long][cli][check]") { loadsWith(XmlBackend::RapidXml, 1); }
TEST_CASE("every game loads with RapidXML, part 2 of 3", "[.long][cli][check]") { loadsWith(XmlBackend::RapidXml, 2); }
TEST_CASE("every game loads with RapidXML, part 3 of 3", "[.long][cli][check]") { loadsWith(XmlBackend::RapidXml, 3); }

TEST_CASE("the help options ask for the usage", "[cli]")
{
	CHECK(parseCommandLine({ "-h" }).showHelp);
	CHECK(parseCommandLine({ "--help" }).showHelp);
	CHECK(usageText().find("--game") != std::string::npos);
	CHECK(usageText().find("--generate") != std::string::npos);
}

TEST_CASE("a bare name gets .xml and is found in the working directory", "[cli]")
{
	TempWorkingDirectory work;
	TempWorkingDirectory::touch("volley.xml");

	CHECK(findGameFile("volley") == "volley.xml");
	CHECK(findGameFile("volley.xml") == "volley.xml");
}

TEST_CASE("a game is found in the games directory last", "[cli]")
{
	TempWorkingDirectory work;
	TempWorkingDirectory::touch("games/descriptions/brickbat.xml");

	CHECK(std::filesystem::path(findGameFile("brickbat")) == std::filesystem::path("games") / "descriptions" / "brickbat.xml");
	CHECK(std::filesystem::path(findGameFile("brickbat.xml")) == std::filesystem::path("games") / "descriptions" / "brickbat.xml");
}

TEST_CASE("the working directory wins over the games directory", "[cli]")
{
	TempWorkingDirectory work;
	TempWorkingDirectory::touch("volley.xml");
	TempWorkingDirectory::touch("games/descriptions/volley.xml");

	CHECK(findGameFile("volley") == "volley.xml");
}

TEST_CASE("a path as given wins over the working and games directories", "[cli]")
{
	TempWorkingDirectory work;
	TempWorkingDirectory::touch("mine/volley.xml");
	TempWorkingDirectory::touch("volley.xml");
	TempWorkingDirectory::touch("games/descriptions/volley.xml");

	CHECK(std::filesystem::path(findGameFile("mine/volley.xml")) == std::filesystem::path("mine") / "volley.xml");
	CHECK(std::filesystem::path(findGameFile("mine/volley")) == std::filesystem::path("mine") / "volley.xml");
}

TEST_CASE("a path that is not there falls back to the file name", "[cli]")
{
	TempWorkingDirectory work;
	TempWorkingDirectory::touch("volley.xml");
	TempWorkingDirectory::touch("games/descriptions/brickbat.xml");

	CHECK(findGameFile("nowhere/volley.xml") == "volley.xml");
	CHECK(std::filesystem::path(findGameFile("nowhere/brickbat.xml")) == std::filesystem::path("games") / "descriptions" / "brickbat.xml");
}

TEST_CASE("a game that is nowhere is an error naming the file", "[cli]")
{
	TempWorkingDirectory work;

	CHECK_THROWS_AS(findGameFile("missing"), CliError);

	try
	{
		findGameFile("missing");
	}
	catch (const CliError& error)
	{
		CHECK(std::string(error.what()).find("missing.xml") != std::string::npos);
	}
}

TEST_CASE("picture draws the last frame frames played into a PNG", "[cli][picture]")
{
	CHECK(parseCommandLine({ "volley", "--frames", "10", "--picture", "p.png" }).picture == "p.png");
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--picture", "p.png" }), CliError);
	CHECK_THROWS_AS(parseCommandLine({ "volley", "--frames", "10", "--picture", "a.png", "--picture", "b.png" }), CliError);
	CHECK(usageText().find("--picture") != std::string::npos);

	const std::filesystem::path file = std::filesystem::temp_directory_path() / scratchName("xge_picture.png");
	std::ostringstream out;
	REQUIRE(playFrames("descriptions/volley.xml", parseCommandLine({ "volley", "--frames", "30", "--seed", "1", "--picture", file.string() }), out) == EXIT_SUCCESS);

	// Read back, it is Volley's window: its size times its scale, its
	// background in the corner, and something drawn on it.
	Game game{ readGame("descriptions/volley.xml", XmlBackend::Xerces) };
	const WindowDesc& window = game.getWindowDesc();
	const std::shared_ptr<const Bitmap> picture = std::make_shared<const Bitmap>(readPictureFile(file.string()));
	const int scale = std::max(1, window.scale);
	CHECK(picture->width == static_cast<int>(window.width) * scale);
	CHECK(picture->height == static_cast<int>(window.height) * scale);
	REQUIRE(picture->rgba.size() >= 4);
	const Color background = colorFromName(window.background);
	CHECK(picture->rgba[0] == background.r);
	CHECK(picture->rgba[1] == background.g);
	CHECK(picture->rgba[2] == background.b);
	std::size_t drawn = 0;
	for (std::size_t at = 0; at + 3 < picture->rgba.size(); at += 4)
	{
		if (picture->rgba[at] != background.r || picture->rgba[at + 1] != background.g || picture->rgba[at + 2] != background.b) { ++drawn; }
	}
	CHECK(drawn > 100);
	std::filesystem::remove(file);
}
