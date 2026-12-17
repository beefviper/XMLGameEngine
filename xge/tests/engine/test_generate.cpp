// test_generate.cpp
// XML Game Engine
// author: beefviper
// date: Oct 5, 2026
//
// Catch2 tests for xgecli --generate (xge/cli/source/generate.cpp, running the
// stylesheets in games/generators/engine-cpp): the program it writes is the game
// file as a tree of C++ data, a main() that plays it with the engine's Game and
// Engine on SFML, and the engine's files copied in unchanged, its reader among
// them but no XML library and none of the other libraries. That it plays as
// the file does, frame by frame, is in test_generated_games.cpp, which
// compiles it. The windows-cpp target (games/generators/windows-cpp) writes
// volley_min, volley, brickbat, cometrun, embers, hedgehop, lilyrun, prismfall,
// snake, crates, doubles, minefield, subhunt, mossworm, junkstorm, nightwings,
// rockfall, flaklanes, coralkeep, skyshield, snowhouse, sparring, cueball,
// tankduel, speedway, puttpark, baseline, touchdown, threekeys, vinerun,
// robothalls, darkmanor, hivebreaker, cubehop, swarmdive, cannonhill,
// dockside, crumbs, voiddrift, pinball, scaffold, cellarpests and fivedice,
// web-js the same
// as a page of plain JavaScript each, and web-asm what engine-cpp does for a
// web page.

#include "scratch.h"
#include "game/game.h"
#include "load/xml.h"
#include "xml/document.h"
#include "generate.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <filesystem>
#include <fstream>
#include <map>
#include <memory>
#include <regex>
#include <set>
#include <sstream>
#include <string>
#include <vector>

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

	// The tests run in the games folder beside the test program, with the
	// games, their assets and the generators in it; the engine's lib/ is in
	// xge/ in the repository (XGE_ENGINE_FOLDER, targets.cmake).
	GenerateRequest requestFor(const fs::path& game, const fs::path& output, const std::string& target = "engine-cpp")
	{
		GenerateRequest request;
		request.gameFile = game;
		request.target = target;
		request.generators = fs::current_path() / "generators";
		request.dataFolder = fs::current_path();
		request.engineFolder = XGE_ENGINE_FOLDER;
		request.output = output;
		return request;
	}

	std::size_t count(const std::string& text, const std::string& part)
	{
		std::size_t found = 0;
		for (std::size_t at = text.find(part); at != std::string::npos; at = text.find(part, at + part.size()))
		{
			++found;
		}
		return found;
	}
}

TEST_CASE("generating volley_min writes the game as a tree of data, a main that runs the engine on it, and the engine's own files", "[generate]")
{
	TempFolder folder("xge_test_generate_volley_min");
	const GeneratedProgram program = generateGame(requestFor(fs::current_path() / "descriptions/volley_min.xml", folder.path / "out"));
	const fs::path out = folder.path / "out";

	for (const char* file : { "source/volley_min.cpp", "source/main.cpp", "CMakeLists.txt", "README.md", ".gitignore" })
	{
		INFO(file);
		CHECK(fs::exists(out / file));
	}
	CHECK(program.assets.empty());

	// main plays the game with the engine's Game and Engine, on SFML's window and sound
	const std::string main = readFile(out / "source/main.cpp");
	CHECK(main.rfind("// main.cpp\n// XML Game Engine\n// author: beefviper\n// date: ", 0) == 0);
	CHECK(main.find("xge::GameData volleyMinGame();") != std::string::npos);
	CHECK(main.find("xge::Game game{ volleyMinGame() };") != std::string::npos);
	CHECK(main.find("std::make_unique<xge::SFMLWindow>(game.getWindowDesc())") != std::string::npos);
	CHECK(main.find("audio = std::make_unique<xge::SFMLAudio>();") != std::string::npos);
	CHECK(main.find("engine.run();") != std::string::npos);

	// the game is the file as a tree, read by the engine's own reader
	const std::string data = readFile(out / "source/volley_min.cpp");
	CHECK(data.rfind("// volley_min.cpp\n// XML Game Engine\n", 0) == 0);
	CHECK(data.find("#include \"load/xml.h\"\n#include \"xml/tree.h\"") != std::string::npos);
	CHECK(data.find("xge::GameData volleyMinGame()\n{\n\treturn xge::readGame(*xge::viewOfTree(file));\n}") != std::string::npos);
	CHECK(data.find("{ { \"name\", \"ball\" } }") != std::string::npos);
	CHECK(data.find("{ \"sprite\", ") != std::string::npos);
	CHECK(data.find("\tconst TreeElement file{ \"game\", ") != std::string::npos);

	// the build compiles the engine's files beside them, with the engine's warnings
	const std::string cmake = readFile(out / "CMakeLists.txt");
	CHECK(cmake.find("\tsource/volley_min.cpp\n") != std::string::npos);
	CHECK(cmake.find("\tengine/game/game.cpp\n") != std::string::npos);
	CHECK(cmake.find("\tengine/engine/engine.cpp\n") != std::string::npos);
	CHECK(cmake.find("\tengine/load/xml.cpp\n") != std::string::npos);
	CHECK(cmake.find("\tengine/xml/tree.cpp\n") != std::string::npos);
	CHECK(cmake.find("game_parts") == std::string::npos);
	CHECK(cmake.find("-Wall -Wextra -Wpedantic -Wshadow -Wconversion") != std::string::npos);
}

TEST_CASE("a generated program carries the engine's files unchanged, its reader among them, and no XML library or library choosing", "[generate]")
{
	TempFolder folder("xge_test_generate_engine_files");
	const GeneratedProgram program = generateGame(requestFor(fs::current_path() / "descriptions/volley.xml", folder.path / "out"));
	const fs::path engine = folder.path / "out/engine";

	std::set<std::string> copied;
	for (const fs::path& file : program.files)
	{
		const std::string path = file.generic_string();
		if (!path.starts_with("engine/"))
		{
			continue;
		}
		INFO(path);
		// The path inside engine/ is the one inside xge/lib/ and the one the
		// files include each other by ("game/game.h").
		const std::string name = path.substr(7);
		CHECK(readFile(engine / name) == readFile(fs::path(XGE_ENGINE_FOLDER) / "lib" / name));
		copied.insert(name);
	}
	REQUIRE(copied.count("engine/engine.cpp") == 1);
	REQUIRE(copied.count("game/game.cpp") == 1);
	REQUIRE(copied.count("window/window.cpp") == 1);
	// The engine's reader comes, with the node it reads through and the tree
	// the game is written as, but no XML library and nothing that opens a file.
	for (const char* reader : { "xml/document.h", "xml/tree.cpp", "load/reading.cpp", "load/merge.cpp", "load/xml.cpp" })
	{
		INFO(reader);
		CHECK(copied.count(reader) == 1);
	}
	for (const char* left : { "load/file.cpp", "xml/document.cpp", "xml/pugixml.cpp", "xml/tinyxml2.cpp", "xml/xerces.cpp", "xml/rapidxml.cpp", "load/xsd.h", "window/factory.cpp", "audio/audio.cpp", "engine/backends.cpp",
		"window/raylib.h", "window/sdl2.h", "window/opengl.h", "audio/raylib.h", "audio/sdl2.h", "engine/folder.h" })
	{
		INFO(left);
		CHECK(copied.count(left) == 0);
		CHECK_FALSE(fs::exists(engine / left));
	}

	// Every file a copied file includes is copied too, so the program builds
	// from them alone.
	for (const std::string& name : copied)
	{
		std::istringstream lines(readFile(engine / name));
		for (std::string line; std::getline(lines, line);)
		{
			if (line.rfind("#include \"", 0) != 0)
			{
				continue;
			}
			const std::string included = line.substr(10, line.find('"', 10) - 10);
			INFO(name << " includes " << included);
			CHECK(copied.count(included) == 1);
		}
	}
}

TEST_CASE("a generated program copies the font and pictures its game uses", "[generate]")
{
	TempFolder folder("xge_test_generate_assets");
	const GeneratedProgram program = generateGame(requestFor(fs::current_path() / "descriptions/prismfall2.xml", folder.path / "out"));
	const std::set<fs::path> assets(program.assets.begin(), program.assets.end());
	CHECK(assets.count("assets/tuffy.ttf") == 1);
	CHECK(assets.count("assets/prismsheet.svg") == 1);
	CHECK(fs::exists(folder.path / "out/assets/prismsheet.svg"));
}

TEST_CASE("web-asm writes the game as engine-cpp does, played on the page's canvas and Web Audio, built by Emscripten into one page", "[generate]")
{
	TempFolder folder("xge_test_generate_web");
	const GeneratedProgram program = generateGame(requestFor(fs::current_path() / "descriptions/volley.xml", folder.path / "out", "web-asm"));
	const fs::path out = folder.path / "out";

	for (const char* file : { "source/volley.cpp", "source/main.cpp", "source/page.html", "CMakeLists.txt", "README.md", ".gitignore" })
	{
		INFO(file);
		CHECK(fs::exists(out / file));
	}

	// the same tree of data engine-cpp writes
	TempFolder engineCpp("xge_test_generate_web_engine_cpp");
	generateGame(requestFor(fs::current_path() / "descriptions/volley.xml", engineCpp.path / "out"));
	CHECK(readFile(out / "source/volley.cpp") == readFile(engineCpp.path / "out/source/volley.cpp"));

	// played by a frame each time the browser draws, on the page's window and sound
	const std::string main = readFile(out / "source/main.cpp");
	CHECK(main.rfind("// main.cpp\n// XML Game Engine\n// author: beefviper\n// date: ", 0) == 0);
	CHECK(main.find("std::make_unique<xge::WebWindow>(game.getWindowDesc()), std::make_unique<xge::WebAudio>()") != std::string::npos);
	CHECK(main.find("emscripten_set_main_loop(frame, 0, 0);") != std::string::npos);
	CHECK(readFile(out / "source/page.html").find("{{{ SCRIPT }}}") != std::string::npos);

	// the engine's files with the page's window and sound in place of SFML's
	std::set<std::string> copied;
	for (const fs::path& file : program.files)
	{
		const std::string path = file.generic_string();
		if (path.starts_with("engine/")) { copied.insert(path.substr(7)); }
	}
	for (const char* web : { "window/web.cpp", "audio/web.cpp", "engine/engine.cpp", "load/xml.cpp" })
	{
		INFO(web);
		CHECK(copied.count(web) == 1);
	}
	for (const char* left : { "window/sfml.cpp", "audio/sfml.cpp" })
	{
		INFO(left);
		CHECK(copied.count(left) == 0);
	}

	// one page with everything in it
	const std::string cmake = readFile(out / "CMakeLists.txt");
	CHECK(cmake.find("\tengine/window/web.cpp\n") != std::string::npos);
	CHECK(cmake.find("-sSINGLE_FILE=1") != std::string::npos);
	CHECK(cmake.find("--embed-file=${CMAKE_CURRENT_SOURCE_DIR}/assets@/assets") != std::string::npos);
	CHECK(cmake.find("SFML") == std::string::npos);
}

TEST_CASE("the game file is written as a tree, an entry for each element", "[generate]")
{
	TempFolder folder("xge_test_generate_tree");
	const fs::path file = fs::current_path() / "descriptions/prismfall.xml";
	generateGame(requestFor(file, folder.path / "out"));
	const std::string data = readFile(folder.path / "out/source/prismfall.cpp");

	// An entry is { "name", attributes or nullptr, count, ... }; an attribute
	// is { "name", "value" }, so the second field tells them apart.
	const std::regex entry(R"(\{ "[^"]*", (nullptr|a\w+), \d+, )");
	const auto written = static_cast<std::size_t>(std::distance(std::sregex_iterator(data.begin(), data.end(), entry), std::sregex_iterator()));

	std::unique_ptr<XmlDocument> document = XmlDocumentFactory::create(XmlBackend::PugiXml);
	REQUIRE(document->load(file.string()));
	std::size_t elements = 0;
	const auto tally = [&](const auto& self, const XmlNode& node) -> void
	{
		++elements;
		for (std::unique_ptr<XmlNode> child = node.getFirstChild(); child != nullptr; child = child->getNextSibling()) { self(self, *child); }
	};
	tally(tally, *document->getRootElement());
	REQUIRE(elements > 500);
	CHECK(written == elements);
}

TEST_CASE("a game the engine will not load is not generated, and the folder made for it goes", "[generate]")
{
	TempFolder folder("xge_test_generate_broken");
	fs::create_directories(folder.path);
	std::ofstream(folder.path / "broken.xml") << "<game><window name=\"Broken\">";

	CHECK_THROWS_AS(generateGame(requestFor(folder.path / "broken.xml", folder.path / "out")), GenerateError);
	CHECK_FALSE(fs::exists(folder.path / "out"));

	CHECK_THROWS_AS(generateGame(requestFor(fs::current_path() / "descriptions/volley.xml", folder.path / "other", "amiga-asm")), GenerateError);
	CHECK_FALSE(fs::exists(folder.path / "other"));

	// a stylesheet that stops leaves no half a program behind
	fs::create_directories(folder.path / "generators/stops");
	std::ofstream(folder.path / "generators/stops/generate.xsl")
		<< "<xsl:stylesheet version=\"1.0\" xmlns:xsl=\"http://www.w3.org/1999/XSL/Transform\">"
		   "<xsl:template match=\"/\"><xsl:message terminate=\"yes\">cannot</xsl:message></xsl:template></xsl:stylesheet>";
	GenerateRequest stops = requestFor(fs::current_path() / "descriptions/volley.xml", folder.path / "stopped", "stops");
	stops.generators = folder.path / "generators";
	CHECK_THROWS_AS(generateGame(stops), GenerateError);
	CHECK_FALSE(fs::exists(folder.path / "stopped"));
}

TEST_CASE("the function a game is written as is named for its file", "[generate]")
{
	CHECK(gameFunctionName("descriptions/volley_min.xml") == "volleyMinGame");
	CHECK(gameFunctionName("descriptions/prismfall2.xml") == "prismfall2Game");
	CHECK(gameFunctionName("3d-volley.xml") == "n3dVolleyGame");
}

TEST_CASE("windows-cpp names no parameter or local as one of the game's constants", "[.long][generate]")
{
	// main.cpp takes in the game's namespace whole, so a parameter named as a
	// constant hides it: MSVC warns (C4459), GCC and Clang do not
	const std::regex constant(R"(constexpr \S+ (\w+) =)");
	for (const std::string game : { "volley_min", "volley", "brickbat", "cometrun", "embers", "hedgehop", "lilyrun", "prismfall", "snake", "crates", "doubles", "minefield", "subhunt", "mossworm", "junkstorm", "nightwings", "rockfall", "flaklanes", "coralkeep", "skyshield", "snowhouse", "sparring", "cueball", "tankduel", "speedway", "puttpark", "baseline", "touchdown", "threekeys", "vinerun", "robothalls", "darkmanor", "hivebreaker", "cubehop", "swarmdive", "cannonhill", "dockside", "crumbs", "voiddrift", "pinball", "scaffold", "cellarpests", "fivedice" })
	{
		INFO(game);
		TempFolder folder("xge_test_generate_windows_cpp_names_" + game);
		const fs::path written = folder.path / "out" / "source";
		generateGame(requestFor(fs::current_path() / ("descriptions/" + game + ".xml"), folder.path / "out", "windows-cpp"));
		const std::string header = readFile(written / (game + ".h"));
		for (auto found = std::sregex_iterator(header.begin(), header.end(), constant); found != std::sregex_iterator(); ++found)
		{
			const std::string name = (*found)[1];
			const std::regex declared(R"(\b(float|int|bool|auto|sf::\w+|std::\w+)&?\s+)" + name + R"(\s*[,)=;{(])");
			for (const std::string& file : { std::string("main.cpp"), game + ".cpp" })
			{
				INFO(file << " declares " << name);
				const std::string code = readFile(written / file);
				CHECK_FALSE(std::regex_search(code, declared));
			}
		}
	}
}

TEST_CASE("windows-cpp writes volley_min, volley, brickbat, cometrun, embers, hedgehop, lilyrun, prismfall, snake, crates, doubles, minefield, subhunt, mossworm, junkstorm, nightwings, rockfall, flaklanes, coralkeep, skyshield, snowhouse, sparring, cueball, tankduel, speedway, puttpark, baseline, touchdown, threekeys, vinerun, robothalls, darkmanor, hivebreaker, cubehop, swarmdive, cannonhill, dockside, crumbs, voiddrift, pinball, scaffold, cellarpests and fivedice as stand-alone SFML games", "[generate]")
{
	for (const std::string game : { "volley_min", "volley", "brickbat", "cometrun", "embers", "hedgehop", "lilyrun", "prismfall", "snake", "crates", "doubles", "minefield", "subhunt", "mossworm", "junkstorm", "nightwings", "rockfall", "flaklanes", "coralkeep", "skyshield", "snowhouse", "sparring", "cueball", "tankduel", "speedway", "puttpark", "baseline", "touchdown", "threekeys", "vinerun", "robothalls", "darkmanor", "hivebreaker", "cubehop", "swarmdive", "cannonhill", "dockside", "crumbs", "voiddrift", "pinball", "scaffold", "cellarpests", "fivedice" })
	{
		INFO(game);
		TempFolder folder("xge_test_generate_windows_cpp_" + game);
		const fs::path out = folder.path / "out";
		generateGame(requestFor(fs::current_path() / ("descriptions/" + game + ".xml"), out, "windows-cpp"));
		const std::vector<std::string> sources{ game + ".h", game + ".cpp", "main.cpp" };

		// it stands alone: SFML and nothing of the engine, nowhere named
		const std::string build = readFile(out / "CMakeLists.txt");
		CHECK(build.find("SFML::Graphics") != std::string::npos);
		CHECK_FALSE(fs::exists(out / "engine"));
		for (const std::string& file : { "source/" + sources[0], "source/" + sources[1], std::string("source/main.cpp"), std::string("CMakeLists.txt"), std::string("README.md") })
		{
			INFO(file);
			const std::string text = readFile(out / file);
			CHECK(text.find("xge") == std::string::npos);
			CHECK(text.find("XML Game Engine") == std::string::npos);
		}
		CHECK(fs::exists(out / "LICENSE"));
	}

	// volley's words are drawn in the engine's font, copied beside it, and its
	// sounds need SFML's audio
	TempFolder folder("xge_test_generate_windows_cpp_volley_parts");
	generateGame(requestFor(fs::current_path() / "descriptions/volley.xml", folder.path / "out", "windows-cpp"));
	CHECK(fs::exists(folder.path / "out/assets/tuffy.ttf"));
	CHECK(readFile(folder.path / "out/CMakeLists.txt").find("SFML::Audio") != std::string::npos);
}

TEST_CASE("a target's prepare.xsl reshapes the game before it is written: windows-cpp's makes groups in groups plain", "[generate]")
{
	// lilyrun's river holds logs and lily pads, each with its kinds: written
	// out, it is one list of logs with a look for each kind and each lily pad look
	TempFolder folder("xge_test_generate_windows_cpp_prepare");
	generateGame(requestFor(fs::current_path() / "descriptions/lilyrun.xml", folder.path / "out", "windows-cpp"));
	const std::string header = readFile(folder.path / "out/source/lilyrun.h");
	CHECK(header.find("\tstruct Log : Thing\n\t{\n\t\tenum class Look { Logrow2, Logrow4, Logrow5, Lilyrow3Up, Lilyrow3Under, Lilyrow6 };") != std::string::npos);
	CHECK(header.find("float lookTime{ 0 };") != std::string::npos);
	CHECK(header.find("\tstruct Hazard : Thing\n\t{\n\t\tenum class Look { Truckrow8, Carrow9, Carrow10, Carrow11, Carrow12 };") != std::string::npos);
}

TEST_CASE("windows-cpp lists every part of a game it has no words for yet, then stops", "[generate]")
{
	TempFolder folder("xge_test_generate_windows_cpp_stops");
	try
	{
		generateGame(requestFor(fs::current_path() / "descriptions/prismfall2.xml", folder.path / "out", "windows-cpp"));
		FAIL("prismfall2.xml was written");
	}
	catch (const GenerateError& error)
	{
		const std::string what = error.what();
		INFO(what);
		CHECK(what.find("windows-cpp cannot write these parts of prismfall2.xml yet; use engine-cpp for this game:\n") != std::string::npos);
		// the whole list, a line each and each once, with the object it is in
		CHECK(what.find("\n  <svg> in <sprite> (object 'beam')") != std::string::npos);
		CHECK(what.find("\n  <svg> in <sprite> (group 'shards')") != std::string::npos);
		CHECK(count(what, "\n  a <remaining> other than of a grid") == 1);
		// a long list comes through whole (libxslt hands it over in one piece)
		CHECK(what.find("\n  <svg> in <sprite> (object 'shatter')") != std::string::npos);
	}
	CHECK_FALSE(fs::exists(folder.path / "out"));
}

TEST_CASE("web-js writes volley_min, volley, brickbat, cometrun, embers, hedgehop, lilyrun, prismfall, snake, crates, doubles, minefield, subhunt, mossworm, junkstorm, nightwings, rockfall, flaklanes, coralkeep, skyshield, snowhouse, sparring, cueball, tankduel, speedway, puttpark, baseline, touchdown, threekeys, vinerun, robothalls, darkmanor, hivebreaker, cubehop, swarmdive, cannonhill, dockside, crumbs, voiddrift, pinball, scaffold, cellarpests and fivedice as one page of plain JavaScript each that names nothing of the engine", "[generate]")
{
	// a line or two of each, in the page's own words
	const std::map<std::string, std::vector<std::string>> lines{
		{ "volley_min", {
			"const margin = 30;",
			"function startBall() {",
			"let paddle2 = { position: { x: windowWidth - margin - width, y: windowHeight / 2 - height / 2 }",
			"case \"KeyW\": wHeld = pressed; break;",
			"if (wHeld) { paddle1.velocity.y -= step; }",
			"if (ball.position.x < 0 || ball.position.x > windowWidth - ball.size.x) { ball = startBall(); }",
			"if (touching(ball, other)) { deflect(ball, other, 45); }",
			"requestAnimationFrame(playFrame);" } },
		{ "volley", {
			"let computer = { look: \"easy\", level: 1 };",
			"let screens = [\"title\"];",
			"if (code === \"Digit1\" || code === \"Numpad1\") { people = 1; screens.push(\"playing\"); }",
			"if (code === \"Space\") { keep(); newGame(); }",
			"if (people < 2) { seat2 = computerHolds(); }",
			"\t\tpaddle2.score += 1;\n\t\tplay(\"score\");\n\t\tball = startBall();",
			"ball.velocity.x *= 1.3;",
			"if (paddle1.score >= 11 || paddle2.score >= 11) { screens.push(\"over\"); }",
			"localStorage.setItem(\"volley-kept\"",
			"case \"paused\": drawPlaying(); drawPaused(); break;" } },
		{ "brickbat", {
			"<script type=\"module\">",
			"let wall = startWall();",
			"addBricks(bricks, \"gold\", top + 2 * line, 5, \"gold\");",
			"lost: { hertz: 440, seconds: 0.5, wave: \"triangle\", to: 110, volume: 0.4 },",
			"\tfor (const cell of [...wall]) {\n\t\tif (touching(ball, cell)) {\n\t\t\tbounce(ball, cell);",
			"wall.splice(wall.indexOf(cell), 1);",
			"else if (wall.length === 0) {",
			"\t\tplayer.look = \"half\";\n\t\tplayer.size.x = paddle / 2;",
			"mouse((event.clientX - area.left) * windowWidth / area.width);",
			"for (const cell of wall) { box(cell.position.x, cell.position.y, cell.size.x, cell.size.y, brickColors[cell.look]); }" } },
		{ "cometrun", {
			"const rocketsPicture = [\"..*..\", \".***.\", \".*b*.\"",
			"const rowSpeeds = [90, -150, 120, -60, 90,",
			"for (const thing of [clock, rocket1, rocket2, ...comets]) {",
			"if (comet.velocity.x < 0 && comet.position.x + comet.size.x <= 0) { comet.position.x += windowWidth + comet.size.x; }",
			"\tfor (const rocket of [rocket1, rocket2]) {\n\t\tfor (const comet of comets) {\n\t\t\tif (touchingPixels(rocket, rocketsPicture, comet)) {",
			"rocket.position = { ...rocket.start };",
			"\tif (screen() === \"over\") {\n\t\t// the over screen's own tests, the first that holds\n\t\tif (rocket1.score > rocket2.score) { winner.look = \"player1\"; }",
			"smash: { hertz: 1200, seconds: 0.4, wave: \"noise\", to: 80, volume: 0.4 },",
			"text(winnerText, { ...banner, size: 80 }," } },
		{ "embers", {
			"\t{ wave: 2, upto: 50, pace: 180, drop: 0.6, fall: 180, points: 2 },",
			"function wave() { return waves[waveAt]; }",
			"function startWave(at) {\n\twaveAt = at;\n\timp = startImp();\n}",
			"\twhile (imp.untilFire <= 0) {\n\t\tif (embers.length < 10) {\n\t\t\tembers.push({",
			"imp.velocity = { x: -imp.velocity.x, y: -imp.velocity.y };",
			"\t\t\tif (pail.look === \"two\") {\n\t\t\t\tpail.look = \"one\";\n\t\t\t\tpail.size.y = 15;",
			"embers.splice(embers.indexOf(ember), 1);",
			"else if (waveAt < 7 && pail.score >= wave().upto) {",
			"const pailColors = { rest: \"rgb(192, 192, 192)\", letters: { b: \"cyan\" } };",
			"const frame = Math.floor(ember.age / 0.1) % 2;",
			"text(\"SCORE \" + String(pail.score)," } },
		{ "hedgehop", {
			"addTraffics(traffics, \"lane2\", { x: 150, y: 2 * cell + 11 }, { x: 88, y: 28 }, -90, 2, 400 + 44 - 88);",
			"function addTraffics(traffics, look, first, size, speed, count, gap) {",
			"let untilTick = 1;",
			"\twhile (untilTick <= 0) {\n\t\tclock.seconds -= 1;\n\t\tuntilTick += 1;\n\t}",
			"if (code === \"KeyW\") { up(hedgehog1); }",
			"if (pad === 2 && button === \"up\") { up(hedgehog2); }",
			"function up(hedgehog) {\n\tif (hedgehog.position.y - cell < 0) { return; }\n\thedgehog.position.y -= cell;\n\tplay(\"hop\");\n}",
			"\t\tfor (const one of traffic) {\n\t\t\tif (touching(hedgehog, one)) {\n\t\t\t\thedgehog.position.y += cell;",
			"hit: { volume: 0.25, parts: [",
			"for (const part of sound.parts ?? [sound]) {",
			"\t\"lane9\": { rows: lane9Picture, colors: { rest: \"white\", letters: { k: \"black\" } } }," } },
		{ "lilyrun", {
			"addLogs(logs, \"lilyrow3-up\", { x: 60, y: 3 * cell + 8 }, { x: 80, y: 32 }, -96, 4, (windowWidth + 80) / 4 - 80);",
			"look, lookTime: 0 });",
			"\t\tif (log.look === \"lilyrow3-up\" && log.lookTime >= 3.5) {\n\t\t\tlog.look = \"lilyrow3-under\";\n\t\t\tlog.lookTime = 0;",
			"\tif (duckling.inPlay) {\n\t\tconst ducklingBody = inset(duckling, 6, 4);\n\t\tif (!touchingAny(ducklingBody, nests)) {",
			"\t\t\t\tduckling.position.x += log.velocity.x * elapsed;\n\t\t\t\tduckling.position.y += log.velocity.y * elapsed;\n\t\t\t\tif (log.look === \"lilyrow3-under\") { drown(); }",
			"function lose() {\n\tif (!duckling.inPlay) { return; }\n\tif (splats.length >= 1) { return; }\n\tsplats.push({",
			"\tfor (const splash of [...splashes]) {\n\t\tif (splash.age >= 1.6) {\n\t\t\tduckling.lives -= 1;\n\t\t\tduckling.inPlay = true;",
			"clock = { time: time };",
			"if (nest.look === \"home\") { pixels(nestsHomePicture,",
			"if (duckling.inPlay) { pixels(ducklingPicture,",
			"pixels(splat.age < 0.4 ? squashedPicture : haloPicture," } },
		{ "prismfall", {
			"const rowLooks = [\"diamond\", \"ring\", \"cross\", \"cross\"];",
			"untilFire: between(1.5, 20) });",
			"\twhile (shardTime >= pace.beat) {\n\t\tshardTime -= pace.beat;\n\t\tshardFrame = (shardFrame + 1) % 4;\n\t\tplay(shardSounds[shardFrame]);",
			"beams = beams.filter((beam) => !(beam.position.y < 0 ||",
			"cutHole(pylon, beam, 9, 0.5);",
			"if (lens.inPlay && touching(spark, inset(lens, 5, 10, 5, 0))) {",
			"for (const shard of shards) { shard.velocity.x *= 1.25; }",
			"if (shards.length === 0) {",
			"else if (shards.some((shard) => shard.position.y >= pylontop - 40)) {",
			"else if (shards.length <= pace.next) {",
			"pixels(shardFrame % 2 === 1 ? ringBPicture : ringAPicture,",
			"const frame = Math.floor(crackedTime / 0.12) % 2;" } },
		{ "snake", {
			"\t\"#.....ooo@............f........#\",",
			"function go(way, speed) {\n\tif (body.length > 0 && same(body[0], { column: head.spot.column + way.column, row: head.spot.row + way.row })) { return; }",
			"\tif (contains(food, next)) {\n\t\thead.growing += 1;",
			"food = food.filter((spot) => !same(spot, next));\n\t\tconst spot = freeSpot(next);\n\t\tif (spot) { food.push(spot); }",
			"function inBody(spot) {\n\tconst end = head.growing > 0 ? body.length : body.length - 1;",
			"\tif (untilRight !== null) {\n\t\tuntilRight -= elapsed;",
			"\t\twhile (head.wait <= 0) {\n\t\t\thead.wait += head.every;\n\t\t\tstepHead();",
			"for (const spot of food) { discOnField(spot, cell / 2 - 2, \"red\"); }" } },
		{ "crates", {
			"const rooms = [\n\t{\n\t\tboard: [\n\t\t\t\"########\",",
			"const rows = room().board;",
			"case \"$\": crates.push({ spot, look: \"crate\", home: 0 }); break;",
			"\tconst crate = crates.find((one) => same(one.spot, next));\n\tif (crate) {\n\t\tif (shoveCrate(crate, way)) { play(\"push\"); }\n\t\tlook(crate);\n\t\tif (same(crate.spot, next)) { return false; }",
			"crate.home = spots.filter((spot) => same(spot, crate.spot)).length;",
			"({ crates, worker, status } = history.pop());",
			"\tcase \"playing\": {\n\t\tconst before = structuredClone({ crates, worker, status });",
			"if (code === \"KeyU\" || code === \"Backspace\") { undo(); return; }",
			"if (code === \"KeyR\") { startRoom(roomAt); status.moves = 0; }",
			"if (roomAt < 3 && crates.every((crate) => crate.home >= 1)) {",
			"function workerLeft() {\n\tif (!stepWorker({ column: -1, row: 0 })) { return; }",
			"for (const crate of crates) { boxOnBoard(crate.spot, cell - 6, cell - 6, crate.look === \"home\" ? " } },
		{ "doubles", {
			"// The board, empty as it starts: its tiles come as the game goes.\nconst boardColumns = 4;",
			"function slideTiles(way) {\n\ttiles.sort((a, b) => (b.spot.column - a.spot.column) * way.column + (b.spot.row - a.spot.row) * way.row);",
			"\t\t\t\tif (met.value !== tile.value || contains(made, next) || contains(made, tile.spot)) { break; }\n\t\t\t\ttile.value += met.value;",
			"\ttiles = tiles.filter((tile) => tile.value !== 0);\n\treturn moved;",
			"tile.pairs = tiles.filter((one) => one.value === tile.value && Math.abs(one.spot.column - tile.spot.column) + Math.abs(one.spot.row - tile.spot.row) === 1).length;",
			"\t\t\tlet spot = freeSpot();\n\t\t\tif (spot) { tiles.push({ spot, value: 2, pairs: 0 }); }\n\t\t\tspot = freeSpot();",
			"function next() {\n\tconst spot = freeSpot();\n\tif (spot) { tiles.push({ spot, value: 2, pairs: 0 }); }\n\tfor (const tile of tiles) { count(tile); }",
			"else if (tiles.length === 16 && tiles.reduce((sum, tile) => sum + tile.pairs, 0) === 0) {",
			"function statusLeft() {\n\tif (!slideTiles({ column: -1, row: 0 })) { return; }\n\tnext();",
			"for (const tile of tiles) { textOnBoard(tile.spot, String(tile.value), number); }" } },
		{ "minefield", {
			"function touching(a, b) { return !same(a, b) && Math.abs(a.column - b.column) <= 1 && Math.abs(a.row - b.row) <= 1; }",
			"case \"#\": squares.push({ spot, look: \"closed\", open: 0, mine: 0, near: 0 }); break;",
			"square.near = mines.filter((mine) => touching(mine, square.spot)).length;",
			"for (const other of squares) { if (touching(other.spot, square.spot)) { open(other); } }",
			"if (square.mine === 1) { if (square.look === \"closed\") { square.look = \"mine\"; } }",
			"function cursorOpen() {\n\tconst square = squares.find((one) => same(one.spot, cursor));\n\tif (square) { open(square); }",
			"function click(button, pressed) {",
			"\t\tif (button === \"right\") { cursorFlag(); }",
			"function mouse(at) {\n\tif (screen() !== \"playing\") { return; }\n\tconst column = Math.floor((at.x - pointerPosition.x) / pointerTile.x);",
			"if (mines.length < 10) {\n\t\tconst spot = freeSpot();",
			"const flagStyle = { size: 32, color: ",
			"function drawSquare(square) {\n\tswitch (square.look) {",
			"case \"flag\": textOnField(square.spot, \"F\", flagStyle); break;",
			"text(\"flags \" + String(status.flags) + \" of 10\", hud, " } },
		{ "subhunt", {
			"addSubs(subs, \"lane3\", { x: -10, y: 350 }, 150, 2, 340, 60);",
			"untilSpawn: between(3, 9), start: { x: first.x + column * (size.x + gap), y: first.y } });",
			"let subsOut = []; // subs out of play, until revealed",
			"\t\tif (subsOut.length > 0) {\n\t\t\tconst sub = subsOut.shift();\n\t\t\tsub.position = { ...sub.start };\n\t\t\tsub.untilSpawn = between(3, 9);\n\t\t\tsubs.push(sub);",
			"\t\twhile (sub.untilSpawn <= 0) {\n\t\t\tif (mines.length < 6) {\n\t\t\t\tmines.push({",
			"const sub = subs.find((each) => touchingPixels(each, subsPicture, barrel));",
			"\t\t\tsubsOut.push(sub);\n\t\t\tsubs.splice(subs.indexOf(sub), 1);",
			"\tif (barrels.length >= 6) { return; }\n\tbarrels.push({\n\t\tposition: { x: boat.position.x + 6 - 6, y: boat.position.y + 12 },",
			"\t\t{ hertz: 0, seconds: 1.4 },",
			"if (audio && (!music || audio.currentTime >= music.end)) { music = play(\"sonar\"); }",
			"\tkeepMusic();" } },
		{ "mossworm", {
			"// The field, a cell a letter: x stones, - line, @ heads, o bodies.",
			"worms.push({ segments: [spot], look: \"falling\", way: { column: 0, row: 0 }, going: false, every: 0, wait: 0 });",
			"function segmentLook(worm, segment) { return segment === 0 ? worm.look : \"body\"; }",
			"\tif (next.column < 0 || next.column >= fieldColumns) {\n\t\tif (look === \"rising\") { rise(worm); }",
			"\telse if (met) {\n\t\tblocked = true;",
			"\t\tconst other = met.worm;\n\t\tconst otherLook = segmentLook(other, met.segment);",
			"\tconst behind = { ...worm, segments: worm.segments.slice(at.segment + 1) };",
			"\tcutWorm(at);\n\tremoveSegment(at);\n\tstones.push({ spot, look: \"whole\" });",
			"for (const worm of worms) { start(worm); }",
			"\t\tconst stone = stones.find((each) => touchingCell(seed, each.spot));",
			"\t\tconst at = wormTouching(seed);\n\t\tif (at) {\n\t\t\thitWorm(at);",
			"\t\tgardener.position.x -= gardener.velocity.x * elapsed;",
			"else if (worms.length === 0) {",
			"const frame = caughtTime < 0.12 ? 0 : caughtTime < 0.24 ? 1 :",
			"frame === 5 ? wreckDColors : wreckColors);",
			"for (const worm of worms) { drawWorm(worm); }" } },
		{ "junkstorm", {
			"{ row1: 60, row2: 140, points: 30, junkLook: \"wave2\", junkSize: { x: 24, y: 21 }, junkVelocity: { x: 120, y: 60 } },",
			"\treturn spots.map((spot) => ({\n\t\tposition: spot,\n\t\tvelocity: { ...wave().junkVelocity },",
			"\t\tuntilFire: between(drop - 1, drop + 2),",
			"\tjunk = startJunk();",
			"let fuel = { level: full };",
			"cover.position.x = barleft + barwidth * Math.ceil(fuel.level) / full;",
			"\tif (fuel.level > 0) {\n\t\tfuel.level -= elapsed;\n\t\tif (fuel.level <= 0) { lose(); }",
			"for (const zap of zaps) { zap.position.x = player.position.x + 16.5; }",
			"\tif (player.inPlay) {\n\t\tplayer.position.x += player.velocity.x * elapsed;",
			"\t\t\tjunk.splice(junk.indexOf(piece), 1);",
			"player.score += Math.ceil(fuel.level) * 10;",
			"\t\tconst drawing = junkDrawings[piece.look];" } },
		{ "nightwings", {
			"\tcase 1: wave2Moths = startWave2Moths(); break;",
			"\tuntilWave1MothsPicture -= elapsed;",
			"\t\t\tmoth.velocity = { x: -moth.velocity.x, y: -moth.velocity.y };",
			"\t\t\tfor (let i = 0; i < 2 && mothlings.length < 8; ++i) {",
			"\t\t\telse if (moth.look === \"full\") {",
			"else if (waveAt === 1 && wave2Moths.length === 0 && mothlings.length === 0) {",
			"\t\tplayer.lives = Math.min(6, player.lives + 1);",
			"\t\tconst drawing = mothDrawings[moth.look];" } },
		{ "rockfall", {
			"\t\trocks.push({ position: { x: x + column * (size.x + gap), y: 0 }, velocity: { x: 0, y: 0 }, size: { ...size }, look, worth, start: { x: x + column * (size.x + gap), y: 0 } });\n\t\tstartRock(rocks.at(-1));",
			"function startRock(rock) {\n\tif (rock.look === \"boulders\") {\n\t\trock.position = { x: rock.start.x, y: between(-600, -40) };",
			"\tburr.velocity = { x: 0, y: between(90, 150) };",
			"\t\tfor (const burr of burrs) { burr.look = burr.look === \"a\" ? \"b\" : \"a\"; }",
			"\t\t\tcart.score = Math.max(0, cart.score - rock.worth / 2);\n\t\t\tstartRock(rock);",
			"\t\tfor (const rock of rocks) {\n\t\t\tif (touching(cartBody, rock)) { lose(); }",
			"\t\t\tif (rock.worth === 10) {" } },
		{ "flaklanes", {
			"\t\theading: 0, // degrees clockwise from straight up",
			"\t\tconst biplane = fliersOut.find((out) => out.look === \"biplanes\");",
			"function left(gun) {\n\tgun.heading = 315;\n}",
			"\tconst way = { x: sine(gun1.heading), y: -cosine(gun1.heading) }; // the way it points",
			"\t\tvelocity: { x: way.x * shellspeed, y: way.y * shellspeed },",
			"\t\tif (code === \"KeyW\") { fireGun1(); }",
			"\tif (status.time <= 0) {",
			"\tturned(gunsPicture, gun2.position.x + gun2.size.x / 2, gun2.position.y + gun2.size.y / 2, 27, 27, gun2.heading, { rest: \"white\", letters: {} });" } },
		{ "coralkeep", {
			"function revealRaider(lane) {",
			"\tif (raiders.filter((each) => each.lane === lane).length >= 3) { return; }",
			"\t\tif (raider.lane === \"lane1\" && raider.position.x > windowWidth - raider.size.x) {\n\t\t\traiders.splice(at, 1);\n\t\t\trevealRaider(\"lane2\");\n\t\t\tcontinue;",
			"\t\tif (raider.lane !== \"lane4\") { continue; }",
			"\t\tif (waveAt < 2) { revealRaider(\"lane1\"); }",
			"\tlabel.look = wave().labelLook;",
			"\tconst way = { x: sine(45), y: -cosine(45) }; // the way it points",
			"function fireRightpost() {" } },
		{ "skyshield", {
			"\treturn Array.from({ length: wave().meteorsCount }, () => startMeteor({}));",
			"\tmeteor.heading = 180; // degrees clockwise from straight up",
			"\t\ttower.aim = wayTo(tower, sight) ?? tower.aim;",
			"\t\t\tconst chased = wayToNearest(meteor, hamlets);",
			"\t\t\t\tmeteor.heading = headingOf(chased);",
			"\t\tvelocity: { x: tower.aim.x * flarespeed, y: tower.aim.y * flarespeed },",
			"\t\tconst hamlet = hamlets.find((each) => touching(meteor, each));",
			"\tif (flares.length >= 2) { line(tower.position.x + tower.size.x / 2, tower.position.y + tower.size.y / 2, flares[1].position.x + flares[1].size.x / 2, flares[1].position.y + flares[1].size.y / 2, \"yellow\"); }" } },
		{ "snowhouse", {
			"let houseOut = startHouse(); // house waiting, a cell at a time, until revealed",
			"\t\tconst share = Math.min(elapsed, pim.airTime) / hoptime;",
			"\t\t\t\t\tfor (const kin of ice) { if (kin.kind === floe.kind) { kin.look = \"blue\"; } }",
			"\tstartNight((nightAt + 1) % nights.length);",
			"\tif (pim.airTime > 0) { return; }",
			"\tconst gull1Frame = Math.floor(gull1.age / 0.2) % 2;" } },
		{ "sparring", {
			"function jab(boxer) {\n\tboxer.look = \"jab\";\n\tboxer.age = 0;",
			"\t\tif (code === \"KeyW\" && boxer1.look === \"guard\") { jab(boxer1); }",
			"\tif (boxer1.look === \"jab\" && boxer1.age >= 0.33) { boxer1.look = \"guard\"; }",
			"\tconst boxer1FistOut = boxer1.look === \"jab\" && boxer1.age >= 0.06 && boxer1.age < 0.21;",
			"\tconst boxer2FistOnBoxer1Body = boxer2FistOut && touching(boxer2Fist, boxer1Body);",
			"\t\telse if (boxer2FistOnBoxer1Body && boxer1.look === \"guard\") {\n\t\t\tboxer2.points += 1;",
			"const boxer2Colors = { rest: \"white\", letters: { m: \"rgb(192, 192, 192)\", e: \"cyan\", g: \"rgb(255, 165, 0)\", t: \"rgb(0, 255, 0)\" } };" } },
		{ "cueball", {
			"function touchingAnyRound(thing, list) { return list.some((one) => touchingRound(thing, one)); }",
			"\tfor (const thing of [cueball, ...rack]) {\n\t\tconst kept = Math.pow(0.5, elapsed / cloth);",
			"\t\tif (touchingAnyRound(ball, pockets)) {\n\t\t\tplayer.score += 1;",
			"\t\t\track.splice(at, 1);\n\t\t\tcontinue;",
			"\t\tfor (let next = at + 1; next < rack.length; ++next) {\n\t\t\tconst other = rack[next];",
			"\t\tknock(cue, 0, cueball, 1);",
			"\tfor (const ball of rack) { disc(ball, ballColors[ball.look]); }" } },
		{ "tankduel", {
			"function speedUp(thing, amount) {\n\tthing.velocity.x += sine(thing.heading) * amount;",
			"\tif (wHeld || pad1UpHeld) { speedUp(tank1, drive * elapsed); }",
			"\tif (aHeld || pad1LeftHeld) { tank1.heading -= turnrate * elapsed; }",
			"function engineSounding() {\n\treturn screen() === \"playing\" && (wHeld || pad1UpHeld",
			"\tkeepEngine();",
			"\t\tif (touchingAny(shell1, walls)) { shell1s.splice(shell1s.indexOf(shell1), 1); }",
			"\t\t\tknock(tank2, 1, shell1, 1);",
			"\tconst clear = Math.min((tank1.size.x + 4) / 2 / Math.abs(way.x), (tank1.size.y + 4) / 2 / Math.abs(way.y)); // just clear of tank1" } },
		{ "speedway", {
			"\tconst p1Ground = groundUnder(p1, { drag: tarmac, grip: hold });",
			"\tgrip(p1, p1.heading, p1Ground.grip, elapsed);",
			"\tcase \"o\": return { drag: 2.3, grip: 0.57 }; // oil",
			"\tfollow(cpu1, outerPath, elapsed);",
			"\t\tlegLeft: { ...outerPath.legs[0] }, // how far it has still to go on that leg",
			"\tif (sHeld || pad1DownHeld) { speedUp(p1, (0 - brake) * elapsed); }",
			"\t\t\tbounce(p1, wall, 0.4);",
			"\t\tknock(p1, 1, p2, 1, 0.5);",
			"\tdrawTrack();" } },
		{ "puttpark", {
			"\t\t{ from: { x: 680, y: 200 }, to: { x: 720, y: 240 } },",
			"\tcup.position = { ...hole().cupPosition };",
			"\tif (spaceHeld && arrow.look === \"ready\") { arrow.power += charge * elapsed; arrow.power = Math.min(arrow.power, most); }",
			"\tif (!pressed) {\n\t\tswitch (screen()) {\n\t\tcase \"playing\":\n\t\t\tif (code === \"Space\" && arrow.look === \"ready\") { putt(); }",
			"\t\tif (touchingWall(ball, wall)) {\n\t\t\tbounceOff(ball, awayFrom(wall, ball), 0.8);",
			"\t\t\tbounceOff(ball, awayFrom(post, ball), 1.3);",
			"\t\t\tbounce(ball, cushion, 0.4);",
			"\t\tstartHole(Math.min(holeAt + 1, holes.length - 1));",
			"\tif (ball.position.x < 0) { if (ball.velocity.x < 0) { ball.velocity.x *= -0.8; } }",
			"\tfor (const wall of course) { thickLine(wall.from, wall.to, courseThickness, \"rgb(139, 69, 19)\"); }" } },
		{ "baseline", {
			"\t\taltitude: 60, // how high it is over the ground",
			"\t\trise: 180, // how fast it goes up",
			"\tball.altitude += (ball.rise - 900 * elapsed / 2) * elapsed;",
			"\t\tball.rise = up > 900 / 60 ? up : 0;",
			"\tshadow.position.x = ball.position.x + ball.size.x / 2 - shadow.size.x / 2;",
			"\tfor (const racket of [cpu, player]) {",
			"\t\tif (ball.altitude < reach) {",
			"\telse if (player.points >= 4 && cpu.points >= 4) { cpu.points = 3; player.points = 3; }",
			"\tthickLine({ x: 150, y: 80 }, { x: 650, y: 80 }, 2, \"white\");",
			"\tdisc(ball, \"yellow\", ball.altitude);",
			"\ttext(wordOf([\"CPU\", \"P2\"], (people - 1)) + \" \" + String(cpu.games) + \" \" + wordOf([\"LOVE\", \"15\", \"30\", \"40\", \"AD\"], cpu.points), score, 10, 10);" } },
		{ "touchdown", {
			"\t{ from: { x: 130.5, y: 470.5 }, to: { x: 164.5, y: 470.5 }, thickness: 3 }",
			"\t\tpull: { x: 0, y: gravity }, // how much faster it goes each second, that way",
			"\tif (upHeld || wHeld) { if (pod.fuel > 0) { speedUp(pod, thrustpower * elapsed); pod.fuel = Math.max(0, pod.fuel - 60 * elapsed); } }",
			"\tif (leftHeld || aHeld) { pod.heading = (pod.heading - turnrate * elapsed + 360) % 360; }",
			"\tconst podLines = placed(podDrawing, middleOf(pod), pod.heading);",
			"\t\tfor (const pad of [pad5Lines, pad2Lines, pad3Lines]) {",
			"\t\t\t\t\tpod.velocity = { x: 0, y: 0 }; pod.pull = { x: 0, y: 0 };",
			"\t\tif (landedTime >= 2.5) {",
			"\treturn screen() === \"playing\" && ((upHeld || wHeld) && pod.inPlay && pod.fuel > 0);",
			"\t\tfor (const stroke of placed(scrapDrawing, piece.position)) { thickLine(stroke.from, stroke.to, stroke.thickness, \"white\"); }",
			"\ttext(\"FUEL \" + String(Math.trunc(pod.fuel)), hud, windowWidth - margin - 160, margin);" } },
		{ "threekeys", {
			"\tif (hero.carried) { hero.carried.room = to; }",
			"\tkeepToRoom(sword, sword.room === room);",
			"\tcase \"suntower\": return \"meadow\";",
			"\tcase \"crypt\": return 96;",
			"\t\tif (hero.inPlay && touching(eastexit, hero)) { going = roomEast(); }",
			"\t\tif (moon.inPlay && touchingPixels(moon, towersPicture, hero)) {",
			"\t\t\t\tif (hero.carried !== item && hero.dropped !== item) {",
			"\tif (hero.dropped && !touching(hero, hero.dropped)) { hero.dropped = null; } // walked off",
			"\tif (going !== room) { goTo(going); } // through a way out",
			"\tif (room === \"meadow\") {\n\t\tif (distance(lump, hero) < 160 && lump.awake === 0) {",
			"\thero.dropped = hero.carried;\n\thero.carried = null;",
			"room === \"meadow\" ? \"rgb(34, 139, 34)\" : (room === \"moontower\" || room === \"crypt\") ? \"rgb(192, 192, 192)\" : \"rgb(230, 180, 30)\");" } },
		{ "vinerun", {
			"\tif (aHeld || leftHeld) { if (!ivy.jumping) { ivy.velocity.x -= run; } }",
			"\tif (wHeld || upHeld) { ivy.climb -= climbstep; }",
			"\t\tconst at = [ladder].find((each) => each.inPlay && atLadder(ivy, each)); // the ladder it is at",
			"{ if (!ivy.climbing && landOn(ivy, ground, elapsed)) { ivy.grounded = true; ivy.jumping = false; } }",
			"\tivy.velocity.y = -Math.sqrt(2 * ivy.pull.y * jumpheight);",
			"\t\tif (ivy.inPlay && hippos1.look === \"open\" && touching(hippos1, ivy)) { lose(); }",
			"\t\thippos1.untilOpen -= elapsed;",
			"\tif (treasureScreen2.inPlay) {",
			"\t\tfor (let column = 0; column < 20; ++column) { pixels(vinesPicture, 0 + 32 * column, 44 + 32 * row, 32, 32, vinesColors); }",
			"text(\"find the four relics before time runs out\", { size: 26, color: \"white\" }," } },
		{ "robothalls", {
			"\tif (!robot.inPlay || !sees(robot, player)) { return; }",
			"\tconst aim = linedUp(robot, player, 8);",
			"\tif (walls.some(wall => crosses(from, to, wall))) { return false; }",
			"\t\tif (robots.some(robot => robot.inPlay && touching(player, robot))) { lose(); }",
			"\t\tif (touchingAny(bullet, walls)) { bullets.splice(bullets.indexOf(bullet), 1); }",
			"\t\t\tif (other !== robot && other.inPlay && touching(robot, other)) { destroyed(robot); destroyed(other); }",
			"\t\tconst bulletAt = bullets.findIndex(bullet => touching(robot, bullet));",
			"\trobots = robots.filter(robot => robot.inPlay);",
			"robotColors[robot.kind]);" } },
		{ "darkmanor", {
			"\tif (ratFloor1.inPlay) { walk(ratFloor1, 54, player, elapsed); }",
			"\tif (mothFloor2.inPlay) { walk(mothFloor2, 96, null, elapsed); }",
			".filter(way => (still || way.x !== back.x || way.y !== back.y) && !wallAt({ x: from.x + way.x, y: from.y + way.y }));",
			"\tif (walls.some(wall => wall !== thing && crosses(from, to, wall))) { return false; }",
			"\tif (theKey.inPlay && !theKey.seen && lit(theKey)) { theKey.seen = true; }",
			"\tif (theKey.inPlay && theKey.seen) { pixels(keyPicture,",
			"\tconst wallColor = room === \"floor2\" ? \"rgb(0, 0, 139)\" :",
			"\t\tif (lit(wall)) { box(wall.position.x, wall.position.y, wall.size.x, wall.size.y, wallColor); }",
			"\tconst playerLookColors = player.look === \"scared\" ? (player.age < 0.1 ? playerRedColors :" } },
		{ "hivebreaker", {
			"\tif (wasp.inPlay) { seek(guard, wasp, 120, elapsed); }",
			"\tturn -= Math.round(turn / (2 * Math.PI)) * 2 * Math.PI; // the short way round",
			"look: row % 2 === 1 ? \"b\" : \"a\" });",
			"\t\tfor (const comb of cells) { comb.velocity = { x: -comb.velocity.x, y: -comb.velocity.y }; }",
			"\t\t\twalls.push({ position, velocity: { x: 0, y: sway }, size: { ...size } });",
			"\t\tif (fury.untilAfter <= 0) { continue; } // gone off already",
			"\tstinger.position.y = wasp.position.y + 4;",
			"\t\tconst comb = cells.find((each) => touching(blast, each));",
			"\t\t\tcells = startCells();",
			"\tfor (const comb of cells) { box(comb.position.x, comb.position.y, comb.size.x, comb.size.y," } },
		{ "cubehop", {
			"function nearestHop(thing, target, wide, high) {",
			"\t\t\thop(hornet, nearestHop(hornet, pip, across, down), bounce);",
			"\t\tpip.altitude = 4 * height * flown * (1 - flown);",
			"\tif (pip.inPlay && pip.airTime <= 0 && (pip.position.x !== pip.metAt.x || pip.position.y !== pip.metAt.y)) {",
			"\t\t\tif (!touchingSolid(block, blocksBarePicture, \"*\", inset(pip, 4, 12, 4, 0))) { continue; }",
			"\t\t\t\tballoon.look = \"used\";",
			"pixels(mirroredIf(pip.mirrored, pipLook), pip.position.x, pip.position.y - pip.altitude," } },
		{ "swarmdive", {
			"\tconst start = paths[path].start;",
			"\t\tif (hornet.path === \"dive\") { diveLeg(hornet); }",
			"\t\thornet.legLeft.x = (dragonfly.position.x - hornet.position.x) / 2;",
			"\t\tconst near = swarm.filter(other => other !== hornet && !other.path && (other.row === \"guards\"));",
			"\t\tfor (const hornet of swarm) { hornet.home.x += sway.way; if (!hornet.path) { hornet.position.x += sway.way; } }",
			"\treturn structuredClone({ entry, dragonfly, sway, swarm, untilSendSwarm, shots, stings, booms, wrecks, player1Time, player2Time, screens, player });",
			"\ttable.splice(place, 0, { first: entry.first, second: entry.second, third: entry.third, score: entry.score });",
			"function letterOf(number) { return String.fromCharCode(65 + (number % 26 + 26) % 26); }" } },
		{ "cannonhill", {
			"function filled(corners, size) {",
			"\t\tif (touchingGround(ground, shell)) {",
			"\t\t\tcutHole(ground, shell, crater, 0.5);",
			"\t\theading() { return this.level - this.side * this.elevation; },",
			"\t\tacceleration: { x: table.wind * windpush, y: gravity },",
			"\tblasts = blasts.filter((blast) => blast.untilGone > 0);",
			"\telse if (table.look === \"landed\" && blasts.some((blast) => distance(cannon2, blast) < reach)) {",
			"\t\tgiveTurn((turn + 1) % 2);",
			"\truns(ground.picture, ground.position, \"rgb(34, 139, 34)\");" } },
		{ "dockside", {
			"\t{ position: { x: 500, y: surface + 350 }, velocity: { x: 120, y: 0 }, size: { x: 40, y: 20 }, kind: \"grouper\", look: \"right\", by: 0, worth: 6 },",
			"let fish = fishStarts.map(start => structuredClone(start));",
			"\tfish[at] = structuredClone(fishStarts[at]);",
			"\t\t\tif (hook1.line === 0 && hook1.carried !== one) {",
			"\t\tif (one.by === 2 && touching(theSurface, one)) {",
			"\t\tif (hook2.position.y < fish[5].position.y) { holds.down = true; }",
			"\tthickLine({ x: rod1.position.x + rod1.size.x / 2, y: rod1.position.y + rod1.size.y / 2 }, { x: hook1.position.x + hook1.size.x / 2, y: hook1.position.y + hook1.size.y / 2 }, 2, \"black\");",
			"\tif (shark.look === \"turning\") { box(shark.position.x, shark.position.y, shark.size.x, shark.size.y, \"rgb(64, 64, 64)\"); }",
			"\tfor (const one of fish) { pixels(one.look === \"right\" ? fishRightPicture : fishLeftPicture, one.position.x, one.position.y, one.size.x, one.size.y, fishColors[one.kind]); }" } },
		{ "crumbs", {
			"\tsmoke: { speed: pathspeed, legs: [ { x: 0, y: -out } ] },",
			"\tif (cat.look === \"scared\") { return choices[Math.floor(Math.random() * choices.length)]; }",
			"\t\t\tconst other = cats.find(each => each.name === \"ginger\");",
			"\tif (schedule.length > 0 && modeTime >= schedule[0]) { switchMode(); }",
			"\tfor (let at = crumbs.length - 1; at >= 0; --at) {",
			"\t\tletOut(cats[2]);",
			"\t\tturned(look, mouse.position.x + mouse.size.x / 2, mouse.position.y + mouse.size.y / 2, mouse.size.x, mouse.size.y, heading, mouseStillColors);",
			"\t\tif (cat.look === \"normal\") { pixels(catsNormalPicture, cat.position.x, cat.position.y, cat.size.x, cat.size.y, catColors[cat.name]); }" } },
		{ "voiddrift", {
			"\t\tcase 1: mediumshards.push({ position: { x: at.x - 18, y: at.y - 18 }, velocity: { x: between(-96, 96), y: between(-96, -36) }, size: { x: 36, y: 36 }, drawing: mediumBDrawing }); break;",
			"\t\tconst shot = shots.find((each) => meet(outline, outlineOf(each)));",
			"\t\t\tspawnSmallshards(middleOf(mediumshard), 2);",
			"\t\t\tmediumshards.splice(mediumshards.indexOf(mediumshard), 1);",
			"\telse if (shards.length === 0 && mediumshards.length === 0 && smallshards.length === 0) { shards = startShards(); }",
			"function flameShows(thing) { return thing.thrusting && thing.age % 0.1 < 0.05; }",
			"\tship.thrusting = wHeld || upHeld;",
			"\t\tfor (const [at, stroke] of placed(flameShows(ship) ? shipflameDrawing : shipcoastingDrawing, middleOf(ship), ship.heading).entries()) { thickLine(stroke.from, stroke.to, stroke.thickness, inks[at]); }" } },
		{ "pinball", {
			"const rightflipperHinge = { x: 299, y: 539 }; // where it is hinged",
			"\tswing(leftflipper, aHeld || leftHeld, 30, -60, 0.1, elapsed);",
			"\t\tconst behind = elapsed - step * at; // how long before the frame's end this step is",
			"\t\tif (bounceOffRound(ball, bumper1, 1.25)) {",
			"\t\tif (bounceOffBox(ball, plunger, 0)) { plunger.look = \"loaded\"; }",
			"\t\tif (lane1.look === \"dark\" && touching(ball, lane1)) {",
			"\t\tbounceOffLines(ball, placed(leftflipperLines, leftflipperHinge, leftflipper.heading - leftflipper.turning * behind), 0.3, leftflipperHinge, leftflipper.turning);",
			"\t\tif (code === \"KeyA\" || code === \"ArrowLeft\") { play(\"flip\"); }",
			"\tbumper: { hertz: 1318.51, seconds: 0.4, wave: \"triangle\", volume: 0.35, decay: 0.4 },",
			"\tbox(lane1.position.x, lane1.position.y, lane1.size.x, lane1.size.y, lane1.look === \"lit\" ? \"yellow\" : lane1.look === \"flash\" ? \"white\" : \"rgb(64, 64, 64)\");" } },
		{ "scaffold", {
			"\t\tplanks.push({ position: { x: first.x + column * size.x, y: first.y + column * slope }, velocity: { x: 0, y: 0 }, size: { ...size } });",
			"\tladders.push({ position: { x: first.x, y: first.y }, velocity: { x: 0, y: 0 }, size: { x: size.x, y: size.y * rows } });",
			"function descend(tyre) {",
			"\t\t\tconst at = ladders.find((ladder) => atLadder(ember, ladder));",
			"\t\t\tif (touching(tyre, each) && (!plank || each.position.y > plank.position.y)) { plank = each; }",
			"\t\tif (touchingAny(inset(tyre, 2, 2, 2, 2), laddertops)) { if (tyre.look === \"rolling\" && tyre.luck < 0.3) { descend(tyre); } }",
			"\t\tif (ladder) { if (ember.look === \"burning\" && sideways(inset(ember, 3, 3, 3, 3), ladder) && ember.luck < 0.5) { rise(ember); } }",
			"\t\t\tbuilder.wrenchFor = 9;",
			"\tif (screen() !== \"playing\" || !clatterOn) {",
			"\t\t\tif (builder.climb !== 0 && (to <= at.position.y || to >= at.position.y + at.size.y) && floorAt(builder, planks, to)) { builder.climbing = false; }",
			"\t\tfor (let down = 0; down < ladder.size.y; down += 8) { pixels(laddersPicture, ladder.position.x, ladder.position.y + down, 20, 8, laddersColors); }" } },
		{ "cellarpests", {
			"function restsOn(thing, base) {",
			"function letOut(pest) {",
			"\t\tpest.colors = \"angry\";",
			"\tif (tam.inPlay && tam.blink > 0) { tam.blink = Math.max(0, tam.blink - elapsed); }",
			"\tclock.inPlay = phaseAt === 2;",
			"\tpixels(pipesPicture, 0, top - 16, 24, 16, pipesColors);" } },
		{ "fivedice", {
			"function makesAlike(faces, sizes) {",
			"\treturn makesAlike(facesOf(dice), [3, 2]) ? 1 : 0;",
			"\tcase 9: return housePattern() * 25;",
			"\tif (die.kept === 0) { die.worth = Math.min(Math.floor(between(1, 7)), 6); }",
			"\t\tif (seated() && (code === \"Space\")) { cardRoll(); }",
			"\tif (!seated()) { computerPlays(); }",
			"\t\t\t\tif (card.idle >= 0.8 && two.some((box) => aim(box) === 1)) { cardWrite(); }" } },
	};
	const std::map<std::string, std::string> titles{ { "volley_min", "Volley" }, { "volley", "Volley" }, { "brickbat", "Brickbat" }, { "cometrun", "Comet Run" }, { "embers", "Embers" }, { "hedgehop", "Hedgehop" }, { "lilyrun", "Lily Run" }, { "prismfall", "Prism Fall" }, { "snake", "Snake" }, { "crates", "Crates" }, { "doubles", "Doubles" }, { "minefield", "Minefield" }, { "subhunt", "Sub Hunt" }, { "mossworm", "Mossworm" }, { "junkstorm", "Junk Storm" }, { "nightwings", "Night Wings" }, { "rockfall", "Rockfall" }, { "flaklanes", "Flak Lanes" }, { "coralkeep", "Coral Keep" }, { "skyshield", "Sky Shield" }, { "snowhouse", "Snow House" }, { "sparring", "Sparring" }, { "cueball", "Cue Ball" }, { "tankduel", "Tank Duel" }, { "speedway", "Speedway" }, { "puttpark", "Putt Park" }, { "baseline", "Baseline" }, { "touchdown", "Touchdown" }, { "threekeys", "Three Keys" }, { "vinerun", "Vine Run" }, { "robothalls", "Robot Halls" }, { "darkmanor", "Dark Manor" }, { "hivebreaker", "Hive Breaker" }, { "cubehop", "Cube Hop" }, { "swarmdive", "Swarm Dive" }, { "cannonhill", "Cannon Hill" }, { "dockside", "Dockside" }, { "crumbs", "Crumbs" }, { "voiddrift", "Void Drift" }, { "pinball", "Pinball" }, { "scaffold", "Scaffold" }, { "cellarpests", "Cellar Pests" }, { "fivedice", "Five Dice" } };
	for (const auto& [game, wanted] : lines)
	{
		INFO(game);
		TempFolder folder("xge_test_generate_web_js_" + game);
		const fs::path out = folder.path / "out";
		const GeneratedProgram program = generateGame(requestFor(fs::current_path() / ("descriptions/" + game + ".xml"), out, "web-js"));

		const std::set<fs::path> files(program.files.begin(), program.files.end());
		CHECK(files == std::set<fs::path>{ game + ".html", "README.md", "LICENSE" });
		CHECK_FALSE(fs::exists(out / "source"));

		const std::string page = readFile(out / (game + ".html"));
		CHECK(page.rfind("<!DOCTYPE html>\n<!-- " + game + ".html -->\n<!-- " + titles.at(game) + " -->\n<!-- author: beefviper -->\n<!-- date: ", 0) == 0);
		for (const std::string& line : wanted)
		{
			INFO(line);
			CHECK(page.find(line) != std::string::npos);
		}
		for (const std::string& file : { game + ".html", std::string("README.md") })
		{
			INFO(file);
			const std::string text = readFile(out / file);
			CHECK(text.find("xge") == std::string::npos);
			CHECK(text.find("XML Game Engine") == std::string::npos);
		}
	}
}

TEST_CASE("web-js lists every part of a game it has no words for yet, then stops", "[generate]")
{
	TempFolder folder("xge_test_generate_web_js_stops");
	try
	{
		generateGame(requestFor(fs::current_path() / "descriptions/prismfall2.xml", folder.path / "out", "web-js"));
		FAIL("prismfall2.xml was written");
	}
	catch (const GenerateError& error)
	{
		const std::string what = error.what();
		INFO(what);
		CHECK(what.find("web-js cannot write these parts of prismfall2.xml yet; use web-asm for this game:\n") != std::string::npos);
		CHECK(what.find("\n  <svg> in <sprite> (object 'beam')") != std::string::npos);
		CHECK(what.find("\n  <svg> in <sprite> (group 'shards')") != std::string::npos);
		CHECK(count(what, "\n  a <remaining> other than of a grid") == 1);
	}
	CHECK_FALSE(fs::exists(folder.path / "out"));
}

TEST_CASE("the games windows-cpp and web-js cover: the rest stop with their list", "[.long][generate]")
{
	// A line here for each game they learn to write.
	const std::set<std::string> covered{ "volley_min", "volley", "brickbat", "cometrun", "embers", "hedgehop", "lilyrun", "prismfall", "snake", "crates", "doubles", "minefield", "subhunt", "mossworm", "junkstorm", "nightwings", "rockfall", "flaklanes", "coralkeep", "skyshield", "snowhouse", "sparring", "cueball", "tankduel", "speedway", "puttpark", "baseline", "touchdown", "threekeys", "vinerun", "robothalls", "darkmanor", "hivebreaker", "cubehop", "swarmdive", "cannonhill", "dockside", "crumbs", "voiddrift", "pinball", "scaffold", "cellarpests", "fivedice" };

	for (const std::string target : { "windows-cpp", "web-js" })
	{
		INFO(target);
		const std::string instead = target == "web-js" ? "web-asm" : "engine-cpp";
		TempFolder folder("xge_test_generate_" + target + "_covers");
		std::set<std::string> written;
		for (const auto& entry : fs::directory_iterator(fs::current_path() / "descriptions"))
		{
			if (entry.path().extension() != ".xml") { continue; }
			const std::string game = entry.path().stem().string();
			if (game.find("_scratch") != std::string::npos) { continue; }
			try
			{
				generateGame(requestFor(entry.path(), folder.path / game, target));
				written.insert(game);
			}
			catch (const GenerateError& error)
			{
				INFO(game << ": " << error.what());
				CHECK(std::string(error.what()).find("use " + instead + " for this game:\n  ") != std::string::npos);
			}
		}
		CHECK(written == covered);
	}
}

namespace
{
	// volley.xml as it was written before versions began: no version= on <game>.
	std::string volleyWithoutVersion()
	{
		std::string text = readFile("descriptions/volley.xml");
		const std::string version = " version=\"1\"";
		const std::size_t at = text.find(version);
		REQUIRE(at != std::string::npos);
		return text.erase(at, version.size());
	}

	// A scratch copy of a game in descriptions/, removed afterwards.
	struct ScratchGame
	{
		explicit ScratchGame(const std::string& text) :
			path(fs::current_path() / scratchName("descriptions/upgrade_scratch.xml"))
		{
			std::ofstream(path, std::ios::binary) << text;
		}

		~ScratchGame()
		{
			std::error_code ignored;
			fs::remove(path, ignored);
		}

		ScratchGame(const ScratchGame&) = delete;
		ScratchGame& operator=(const ScratchGame&) = delete;

		fs::path path;
	};
}

TEST_CASE("a game says the version of the language it was written for, and one left out is read as version 1", "[upgrade]")
{
	CHECK(readFile("descriptions/volley.xml").find("version=\"1\">") != std::string::npos);
	CHECK_NOTHROW(Game{ readGame("descriptions/volley.xml") });

	const ScratchGame without(volleyWithoutVersion());
	CHECK_NOTHROW(Game{ readGame(without.path.string()) });

	std::string newer = readFile("descriptions/volley.xml");
	newer.replace(newer.find("version=\"1\""), 11, "version=\"2\"");
	const ScratchGame later(newer);
	CHECK_THROWS_WITH(readGame(later.path.string()), Catch::Matchers::ContainsSubstring("a newer file needs a newer engine"));
}

TEST_CASE("upgrading brings a file up to the language: version=\"1\" added, the rest kept, and it loads", "[upgrade]")
{
	const fs::path upgrades = fs::current_path() / "upgrades";

	const ScratchGame old(volleyWithoutVersion());
	CHECK(upgradeGame(old.path, upgrades) == 0);
	const std::string upgraded = readFile(old.path);
	CHECK(upgraded.find("xsi:noNamespaceSchemaLocation=\"../xgedef.xsd\" version=\"1\">") != std::string::npos);
	CHECK(upgraded.rfind("<!-- volley.xml -->", 0) == 0);
	CHECK(upgraded.find("<?xml") == std::string::npos);
	CHECK_NOTHROW(Game{ readGame(old.path.string()) });

	// up to date already: left as it is
	CHECK(upgradeGame(old.path, upgrades) == languageVersion);
	CHECK(readFile(old.path) == upgraded);

	// a file written with CR LF keeps them
	std::string crlf;
	for (const char each : volleyWithoutVersion())
	{
		if (each == '\r') { continue; }
		if (each == '\n') { crlf += '\r'; }
		crlf += each;
	}
	const ScratchGame windows(crlf);
	upgradeGame(windows.path, upgrades);
	const std::string kept = readFile(windows.path);
	CHECK(count(kept, "\r\n") == count(kept, "\n"));
	CHECK(count(kept, "\n") > 100);

	// a file newer than the engine is refused and left alone
	std::string newer = readFile("descriptions/volley.xml");
	newer.replace(newer.find("version=\"1\""), 11, "version=\"7\"");
	const ScratchGame later(newer);
	CHECK_THROWS_AS(upgradeGame(later.path, upgrades), GenerateError);
	CHECK(readFile(later.path) == newer);
}
