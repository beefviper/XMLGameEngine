// generate.h
// XML Game Engine
// author: beefviper
// date: Oct 5, 2026

#pragma once

#include "game/computer.h"
#include "play/physics.h"
#include "play/chasing.h"
#include "play/light.h"
#include "play/particles.h"
#include "game/asking.h"
#include "game/object.h"
#include "play/round.h"
#include "play/search.h"
#include "play/seeing.h"
#include "play/solver.h"
#include "window/painter.h"
#include "play/sums.h"
#include "play/ticks.h"

#include <filesystem>
#include <optional>
#include <stdexcept>
#include <string>
#include <vector>

namespace xge
{
	// A game that could not be generated: no generator for the target, a game
	// the engine will not load, or a file that could not be written or
	// copied. what() says which, with the stylesheet's own message when it
	// stopped.
	class GenerateError : public std::runtime_error
	{
	public:
		using std::runtime_error::runtime_error;
	};

	struct GenerateRequest
	{
		std::filesystem::path gameFile;      // the game (games/descriptions/volley.xml)
		std::string target;                  // the generator's folder name in games/generators/
		std::filesystem::path generators;    // the folder holding a folder of stylesheets per target (games/generators/)
		std::filesystem::path dataFolder;    // where the game's assets/ are looked for (games/)
		std::filesystem::path engineFolder;  // where the engine's lib/ is looked for (xge/ in the repository)
		std::filesystem::path output;      // the folder the program is written to
		// In place of what the game's file says: how things move, how what
		// is near is found, how hard sums are done, and how every hunter
		// searches.
		std::optional<Physics> physics{};
		std::optional<NearWay> nearWay{};
		std::optional<BodyMethod> bodies{};
		GivenSums sums{};
		GivenTime time{};
		std::optional<WaySearch> search{};
		std::optional<Lookahead> lookahead{};
		std::optional<ChaseWay> chase{};
		std::optional<AvoidWay> avoid{};
		std::optional<SightWay> sight{};
		std::optional<DrawWay> screen{};
		std::optional<DarkWay> darkness{};
		std::optional<ParticleWay> particles{};
		std::optional<EntryWay> entry{};
		std::optional<MenuWay> menu{};
		bool answers{ false };             // not the program: what the game's tests ask of it (tests/answers.cpp)
	};

	// What was written to the output folder, as paths relative to it: the
	// program's files (those the stylesheet wrote, and the engine's files
	// copied beside them), and the game's assets.
	struct GeneratedProgram
	{
		std::vector<std::filesystem::path> files;
		std::vector<std::filesystem::path> assets;
	};

	// The targets a game can be written out for, each a folder of
	// stylesheets in games/generators/: a platform and a language.
	std::vector<std::string> generateTargets();

	// Whether this program was built with libxslt, which --generate needs.
	bool canGenerate() noexcept;

	// The name of the C++ function a generated program's data is: the game
	// file's name in camel case and "Game" (volley_min.xml is volleyMinGame).
	std::string gameFunctionName(const std::filesystem::path& gameFile);

	// Turns a game into a program with the target's stylesheet
	// (games/generators/<target>/generate.xsl), run by libxslt, once the engine has
	// read the game and would play it (a game it will not load is refused).
	// The stylesheet writes the program's files with exsl:document, relative
	// to the output folder, which is made if it is not there (and removed
	// again if it was made and the game cannot be generated). Its own result
	// lists them, the engine's own files to copy unchanged (from lib/ in the
	// engine folder) and the asset files to copy (from the data folder):
	// <generated><file path /><engine path from /><asset path /></generated>.
	// Throws GenerateError.
	GeneratedProgram generateGame(const GenerateRequest& request);
}
