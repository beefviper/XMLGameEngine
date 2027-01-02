// test_web_js.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What the web-js target (games/generators/web-js/) writes, and what it refuses.
// How a page plays is checked by running it (xge/tests/written/, tests.cmake).

#include "scratch.h"
#include "generate.h"

#include <catch2/catch_test_macros.hpp>

#include <cstddef>
#include <filesystem>
#include <fstream>
#include <sstream>
#include <string>
#include <vector>

using namespace xge;

namespace
{
	namespace fs = std::filesystem;

	// Where one test's page goes, removed afterwards.
	class PageFolder
	{
	public:
		explicit PageFolder(const std::string& name) : path(fs::temp_directory_path() / scratchName(name)) { fs::remove_all(path); }
		~PageFolder()
		{
			std::error_code ignored;
			fs::remove_all(path, ignored);
		}
		PageFolder(const PageFolder&) = delete;
		PageFolder& operator=(const PageFolder&) = delete;

		fs::path path;
	};

	GeneratedProgram writePage(const fs::path& game, const fs::path& output)
	{
		GenerateRequest request;
		request.gameFile = game;
		request.target = "web-js";
		request.generators = fs::current_path() / "generators";
		request.dataFolder = fs::current_path();
		request.engineFolder = XGE_ENGINE_FOLDER;
		request.output = output;
		return generateGame(request);
	}

	GeneratedProgram writePage(const std::string& game, const fs::path& output)
	{
		return writePage(fs::current_path() / "descriptions" / (game + ".xml"), output);
	}
}

namespace
{
	struct Page
	{
		std::string game;
		std::string title;
		std::string line;
	};

	const std::vector<Page> kPages
	{
		{ "volley_min", "Volley", "deflect(ball, other, side, 45);" },
		{ "volley", "Volley", "deflect(ball, other, side, 45);" },
		{ "snake", "Snake", "go(head, 'up', status.speed);" },
		{ "brickbat", "Brickbat", "const wall = [...magentaWall, ...goldWall, ...cyanWall, ...peachWall];" },
		{ "burrow", "Burrow", "hunt(bug, mole, status.pace, { search: true });" },
		{ "backgammon", "Backgammon", "function mostPlayed(board, side, dice) {" },
		{ "baseline", "Baseline", "for (const each of players) each.points = 3;" },
		{ "beaddrop", "Bead Drop", "function linesIn(map, count) {" },
		{ "belfry", "Belfry", "function shuffle(list) {" },
		{ "blackjack", "Blackjack", "function worthOf({ has, most = Infinity }) {" },
		{ "cannonhill", "Cannon Hill", "    velocityX: barrel.power * speed * sine(barrel.heading)," },
		{ "capsules", "Capsules", "function showJoins() {" },
		{ "cellarpests", "Cellar Pests", "function knockThrough(thing, other, side, bounciness = 1) {" },
		{ "checkers", "Checkers", "function runsFrom(board, cell, way, stops) {" },
		{ "cometrun", "Comet Run", "wrap(comet, side);" },
		{ "cornerhop", "Cornerhop", "function hasArrived(board, side) {" },
		{ "crates", "Crates", "if (shove(other, side)) playSound('push');" },
		{ "crazyeights", "Crazy Eights", "wild: card => card.rank === 8," },
		{ "crosswise", "Crosswise", "function isJoined(board, side) {" },
		{ "crownfall", "Crownfall", "function goesFrom(board, cell) {" },
		{ "crumbs", "Crumbs", "followPath(smoke, paths.smokeout);" },
		{ "cubehop", "Cube Hop", "if (leap(pip, across, down, flight, height)) {" },
		{ "cueball", "Cue Ball", "knock(ball, other, side);" },
		{ "darkmanor", "Dark Manor", "lightAll();" },
		{ "dockside", "Dockside", "if (carry(hook, other)) {" },
		{ "dotsandboxes", "Dots and Boxes", "function closedBy(board, cell) {" },
		{ "doubles", "Doubles", "if (slide(tiles, 'up')) statusNext(status);" },
		{ "embers", "Embers", "fire(makeEmber(), imp);" },
		{ "coralkeep", "Coral Keep", "if (fire(makeHarpoon(leftharpoons), leftpost)) playSound('fire');" },
		{ "fenceline", "Fenceline", "loose: () => [wisp]," },
		{ "fivedice", "Five Dice", "9: made(cup, patterns.house) * 25," },
		{ "flaklanes", "Flak Lanes", "gun.heading = 315;" },
		{ "fourinarow", "Four in a Row", "  lastMove = [cell];" },
		{ "foxfold", "Foxfold", "function mobilityOf(board, side) {" },
		{ "gin", "Gin Rummy", "  run: { alike: ['suit'], run: 'rank', least: 3 }," },
		{ "hailword", "Hailword", "if (!type(stones, letter)) return false;" },
		{ "hearts", "Hearts", "opens: card => card.suit === 3 && card.rank === 2," },
		{ "hedgehop", "Hedgehop", "if (hop(hedgehog, 0, -cell)) playSound('hop');" },
		{ "hivebreaker", "Hive Breaker", "seek(guard, nearest(guard, [wasp]), 120 * seconds);" },
		{ "holdem", "Texas Hold'em", "  { inRow: true, ofSuit: true }, // straightflush" },
		{ "homefold", "Homefold", "for (const other of lambs) {" },
		{ "junkstorm", "Junk Storm", "get level() { return secondsLeft(this.timers[0]); }," },
		{ "klondike", "Klondike", "function sendFitting(from, onto) {" },
		{ "lilyrun", "Lily Run", "if (other === water && !isMostlyOn(duckling, river, 0.33)) {" },
		{ "millward", "Millward", "function takeable(board, side) {" },
		{ "minefield", "Minefield", "for (const square of squares.filter(square => sameCell(square, cursor))) squareOpen(square);" },
		{ "mossworm", "Mossworm", "function split(thing) {" },
		{ "mowline", "Mowline", "function fill(thing, makeWall, walls, line = []) {" },
		{ "nightwings", "Night Wings", "if (spawn(makeMothling(), moth)) {" },
		{ "pinball", "Pinball", "swing(leftflipper, down.flip, 30, -60, 0.1, seconds);" },
		{ "prismfall", "Prism Fall", "if (turnBack(shards, side)) for (const each of shards) each.y += 12;" },
		{ "prismfall2", "Prism Fall 2", "// A part of a drawing painted once, as big as it is shown: from then on it is drawn whole." },
		{ "puttpark", "Putt Park", "bounceOff(ball, other, side, 0.8);" },
		{ "pyramid", "Pyramid", "function pick(hand, most = 1) {" },
		{ "quadfall", "Quadfall", "function takeStep(thing, direction) {" },
		{ "ravine", "Ravine", "sway: { from: 0, degrees: 35, seconds: 2.4 }" },
		{ "reversi", "Reversi", "function turnedBy(board, side, cell) {" },
		{ "robothalls", "Robot Halls", "if (canSee(robot, nearest(robot, [player]), [...posts, ...acrosses, ...downs, ...doors])) {" },
		{ "rockfall", "Rockfall", "const column = boulders.indexOf(boulder);" },
		{ "sapper", "Sapper", "hunt(guard, sapper, status.pace);" },
		{ "scaffold", "Scaffold", "tyre.climbs = 90;" },
		{ "shortorder", "Short Order", "land(slice, other, side);" },
		{ "skyshield", "Sky Shield", "chase(meteor, nearest(meteor, hamlets), wave.speed, seconds);" },
		{ "snowhouse", "Snow House", "if (leap(pim, 0, -rowgap, hoptime)) playSound('jump');" },
		{ "spades", "Spades", "function reckon({ has }) {" },
		{ "sparring", "Sparring", "look === 'jab'" },
		{ "speedway", "Speedway", "{ every: () => 0.1, run(cpu1) { followPath(cpu1, paths.outer); } }," },
		{ "starleap", "Starleap", "function isCell(map, column, row) {" },
		{ "subhunt", "Sub Hunt", "music: 'sonar'," },
		{ "sunwell", "Sunwell", "pull(ship, star, thePull);" },
		{ "swarmdive", "Swarm Dive", "takeTurns([states.player1, states.player2]);" },
		{ "tankduel", "Tank Duel", "if (down.forward) thrust(tank, drive);" },
		{ "threekeys", "Three Keys", "putAway(room.things);" },
		{ "tictactoe", "Tic-Tac-Toe", "function linesOf(board, side) {" },
		{ "tinrow", "Tin Row", "sheet: sheets.tins, cell: [1, 1]" },
		{ "touchdown", "Touchdown", "function burn(thing, fuel, seconds) {" },
		{ "tumblers", "Tumblers", "status.right = matches(dials, setting, 'hue');" },
		{ "vinerun", "Vine Run", "function climb(thing, speed, seconds)" },
		{ "voiddrift", "Void Drift", "return [makeMediumA, makeMediumB, makeMediumC][mediumshardsMade++ % 3]();" },
		{ "wicket", "Wicket", "hunt(vixen, rabbit, status.pace, { ahead: 1 });" }
	};

	void checkPage(const Page& expected)
	{
		const auto& [game, title, line] = expected;
		INFO(game);
		const PageFolder folder("xge_test_web_js_page");
		const GeneratedProgram program = writePage(game, folder.path);
		// a font under a licence of its own brings that along
		const bool pressStart = game == "burrow" || game == "cellarpests" || game == "crumbs" || game == "cubehop" || game == "hailword" || game == "ravine" || game == "sapper" || game == "scaffold" || game == "shortorder" || game == "swarmdive" || game == "wicket";
		REQUIRE(program.files.size() == (pressStart ? 3 : 2));
		CHECK(program.files[0] == fs::path(game + ".html"));
		CHECK(program.files[1] == fs::path("LICENSE"));
		CHECK(fs::exists(folder.path / "pressstart2p-ofl.txt") == pressStart);

		std::ifstream in(folder.path / (game + ".html"), std::ios::binary);
		std::stringstream text;
		text << in.rdbuf();
		std::string page = text.str();
		// the font is in the page as text, where any letters may stand together
		const std::size_t font = page.find("base64,");
		CHECK((font != std::string::npos) == (game != "volley_min"));
		if (font != std::string::npos)
		{
			const std::size_t end = page.find(')', font);
			CHECK(end - font > 100000);
			page.erase(font, end - font);
		}
		// so are its recordings and its pictures
		for (std::size_t file = 0; (file = page.find("base64,", file)) != std::string::npos; ++file) { page.erase(file, page.find('"', file) - file); }
		CHECK(page.find("<title>" + title + "</title>") != std::string::npos);
		CHECK(page.find(line) != std::string::npos);
		for (const std::string word : { "xge", "XGE", "XML", "xml", "engine", "Engine", "NaN" })
		{
			// a tank and a ship have a sound of that name, and the help of two games tells of one
			if ((game == "tankduel" || game == "sunwell" || game == "touchdown" || game == "voiddrift") && word == "engine") { continue; }
			// an SVG drawing says that it is one
			if (game == "prismfall2" && word == "xml") { continue; }
			INFO(word);
			CHECK(page.find(word) == std::string::npos);
		}
	}

	void checkPages(std::size_t part)
	{
		for (std::size_t i = part - 1; i < kPages.size(); i += 4) { checkPage(kPages[i]); }
	}
}

// In four, so ctest runs them side by side.
TEST_CASE("web-js writes one page that names nothing of the engine: part 1", "[generate][web-js]") { checkPages(1); }
TEST_CASE("web-js writes one page that names nothing of the engine: part 2", "[generate][web-js]") { checkPages(2); }
TEST_CASE("web-js writes one page that names nothing of the engine: part 3", "[generate][web-js]") { checkPages(3); }
TEST_CASE("web-js writes one page that names nothing of the engine: part 4", "[generate][web-js]") { checkPages(4); }

TEST_CASE("web-js lists every word it cannot write yet and writes nothing", "[generate][web-js]")
{
	// Two crabs drawn the other way round as they go left, each met by more of one
	// side than of the other: those would have to change sides too.
	const auto crab = [](const std::string& name)
	{
		return "<object name=\"" + name + "\"><sprite><rectangle><width>20</width><height>10</height></rectangle></sprite>"
			"<position><x>50</x><y>50</y></position><velocity><x>30</x></velocity><mirror>left</mirror>"
			"<collisions><hitbox><left>6</left></hitbox><collision edge=\"horizontal\"><bounce /></collision></collisions></object>";
	};
	const PageFolder made("xge_test_web_js_gaps_game");
	fs::create_directories(made.path);
	std::ofstream(made.path / "crabs.xml") << "<game><window name=\"Crabs\"><width>200</width><height>100</height></window>"
			"<variables><variable name=\"reef\">1</variable></variables>"
		"<states><state name=\"beach\"><objects>" << crab("red") << crab("blue") << "</objects><inputs><input><button>f11</button><fullscreen /></input></inputs></state></states></game>";

	const PageFolder folder("xge_test_web_js_gaps");
	std::string message;
	try { writePage(made.path / "crabs.xml", folder.path); }
	catch (const GenerateError& error) { message = error.what(); }
	INFO(message);
	CHECK(message.find("web-js cannot write these parts of crabs.xml yet:") != std::string::npos);
	CHECK(message.find("<mirror> in <object>: of what is met by one side more than by the other (2 times)") != std::string::npos);
	CHECK(message.find("<bounce>") == std::string::npos);
	CHECK_FALSE(fs::exists(folder.path));
}
