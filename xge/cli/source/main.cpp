// main.cpp
// XML Game Engine
// author: beefviper
// date: Sept 28, 2026

#include "cli.h"
#include "demos.h"
#include "engine/folder.h"
#include "generate.h"
#include "report.h"
#include "game/game.h"
#include "game/menus.h"
#include "game/random.h"
#include "load/xml.h"
#include "engine/engine.h"

#include <cstdlib>
#include <exception>
#include <filesystem>
#include <iostream>
#include <optional>
#include <string>
#include <vector>

namespace
{
	// Games name their assets from the games folder, so it is made the
	// working directory; one not found leaves it as it is.
	void workIn(const std::filesystem::path& dataFolder)
	{
		if (!dataFolder.empty()) { std::filesystem::current_path(dataFolder); }
	}
}

int main(int argc, char* argv[])
{
	std::string filename;
	std::filesystem::path dataFolder;
	xge::CliOptions options;

	try
	{
		const std::vector<std::string> args(argv + 1, argv + argc);
		options = xge::parseCommandLine(args);

		if (options.showHelp)
		{
			std::cout << xge::usageText();
			return EXIT_SUCCESS;
		}

		xge::givePhysics(options.physics);
		xge::giveNearWay(options.nearWay);
		xge::giveBodies(options.bodies);
		xge::giveSums(options.sums);
		xge::giveTime(options.time);
		xge::giveSearch(options.search);
		xge::giveLookahead(options.lookahead);
		xge::giveChase(options.chase);
		xge::giveAvoid(options.avoid);
		xge::giveSight(options.sight);
		xge::giveDrawWay(options.screen);
		xge::giveDarkWay(options.darkness);
		xge::giveParticleWay(options.particles);
		xge::giveEntryWay(options.entry);
		xge::giveMenuWay(options.menu);
		xge::giveView(options.view);

		// The games folder (descriptions/ and assets/) is looked for in the
		// working directory, next to the program, and one folder above it (see
		// engine/folder.h), the same as xgegui does. A game given as a relative
		// path is relative to where the program was started, so it is found
		// before the working directory is changed to the games folder.
		dataFolder = xge::findDataFolder(std::filesystem::current_path(), xge::programDirectory());

		const std::filesystem::path gamesDirectory = dataFolder.empty() ? std::filesystem::path("games/descriptions") : dataFolder / "descriptions";

		// --check: each game loaded, a line each, nothing played.
		if (options.check)
		{
			std::vector<std::string> files;
			int missing = 0;
			if (options.games.empty()) { files = xge::gameFilesIn(gamesDirectory); }
			for (const std::string& game : options.games)
			{
				try
				{
					files.push_back(std::filesystem::absolute(xge::findGameFile(game, gamesDirectory)).string());
				}
				catch (const xge::CliError& error)
				{
					std::cout << game << ": " << error.what() << '\n';
					++missing;
				}
			}
			if (files.empty() && missing == 0) { throw xge::CliError("no games to check in " + gamesDirectory.string()); }
			workIn(dataFolder);
			const int failed = xge::checkGames(files, options.xml, std::cout) + missing;
			return failed == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
		}

		// --test: the tests of each game played, nothing shown.
		if (options.test)
		{
			std::vector<std::string> files;
			for (const std::string& game : options.games) { files.push_back(std::filesystem::absolute(xge::findGameFile(game, gamesDirectory)).string()); }
			if (files.empty())
			{
				for (const std::string& tests : xge::gameFilesIn(gamesDirectory.parent_path() / "tests"))
				{
					files.push_back(std::filesystem::absolute(gamesDirectory / std::filesystem::path(tests).filename()).string());
				}
				if (files.empty()) { throw xge::CliError("no games have tests in " + (gamesDirectory.parent_path() / "tests").string()); }
			}
			workIn(dataFolder);
			return xge::testGames(files, options, std::cout) == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
		}

		if (!options.log.empty())
		{
			options.log = std::filesystem::absolute(options.log).string();
		}

		// --playtest: each game played by the computer and by random keys.
		if (options.playtest > 0)
		{
			std::vector<std::string> files;
			for (const std::string& game : options.games) { files.push_back(std::filesystem::absolute(xge::findGameFile(game, gamesDirectory)).string()); }
			if (files.empty())
			{
				for (const std::string& game : xge::gameFilesIn(gamesDirectory)) { files.push_back(std::filesystem::absolute(game).string()); }
			}
			workIn(dataFolder);
			return xge::playtestGames(files, options, std::cout) == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
		}

		// --pack: each game into a package, where the program was started or in
		// the folder given.
		if (options.pack)
		{
			std::vector<std::string> files;
			for (const std::string& game : options.games) { files.push_back(std::filesystem::absolute(xge::findGameFile(game, gamesDirectory)).string()); }
			const std::filesystem::path folder = options.output.empty() ? std::filesystem::current_path() : std::filesystem::absolute(options.output);
			workIn(dataFolder);
			return xge::packGames(files, folder, options.xml, std::cout) == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
		}

		// --make-demo: each game played until it has a demo, nothing shown.
		if (options.makeDemo)
		{
			std::vector<std::string> files;
			for (const std::string& game : options.games) { files.push_back(std::filesystem::absolute(xge::findGameFile(game, gamesDirectory)).string()); }
			if (files.empty())
			{
				for (const std::string& file : xge::gameFilesIn(gamesDirectory))
				{
					if (xge::readGame(file, options.xml).demo.recorded) { files.push_back(file); }
				}
			}
			workIn(dataFolder);
			return xge::makeDemos(files, options.xml, std::cout);
		}

		filename = std::filesystem::absolute(xge::findGameFile(options.game, gamesDirectory)).string();

		// Relative to where the program was started, as the game is.
		if (!options.keys.empty())
		{
			options.keys = std::filesystem::absolute(options.keys).string();
		}
		if (!options.dump.empty())
		{
			options.dump = std::filesystem::absolute(options.dump).string();
		}
		if (!options.picture.empty())
		{
			options.picture = std::filesystem::absolute(options.picture).string();
		}
	}
	catch (const xge::CliError& error)
	{
		std::cerr << "Error: " << error.what() << "\n\n" << xge::usageText();
		return EXIT_FAILURE;
	}
	catch (const std::exception& error)
	{
		std::cerr << "Error: " << error.what() << '\n';
		return EXIT_FAILURE;
	}

	// --generate writes the game out as a program instead of playing it: into
	// the folder given, or <game>-<target> where the program was started.
	if (!options.generate.empty())
	{
		// The generators are in the games folder; the engine's own files are in
		// xge/ in the repository the program was built from.
		const std::filesystem::path base = dataFolder.empty() ? std::filesystem::current_path() / "games" : dataFolder;

		xge::GenerateRequest request;
		request.gameFile = filename;
		request.target = options.generate;
		request.answers = options.answers;
		request.physics = options.physics;
		request.nearWay = options.nearWay;
		request.bodies = options.bodies;
		request.sums = options.sums;
		request.time = options.time;
		request.search = options.search;
		request.lookahead = options.lookahead;
		request.chase = options.chase;
		request.avoid = options.avoid;
		request.sight = options.sight;
		request.screen = options.screen;
		request.darkness = options.darkness;
		request.particles = options.particles;
		request.entry = options.entry;
		request.menu = options.menu;
		request.generators = base / "generators";
		request.dataFolder = base;
		request.engineFolder = XGE_ENGINE_FOLDER;
		request.output = std::filesystem::absolute(options.output.empty()
			? std::filesystem::path(std::filesystem::path(filename).stem().string() + "-" + options.generate)
			: std::filesystem::path(options.output));

		try
		{
			const xge::GeneratedProgram program = xge::generateGame(request);

			std::cout << "generated " << filename << " for " << options.generate << " in " << request.output.string() << ":\n";
			for (const auto& file : program.files)
			{
				std::cout << "  " << file.generic_string() << '\n';
			}
			for (const auto& asset : program.assets)
			{
				std::cout << "  " << asset.generic_string() << " (copied)\n";
			}
		}
		catch (const std::exception& error)
		{
			std::cerr << "Error: " << error.what() << '\n';
			return EXIT_FAILURE;
		}

		return EXIT_SUCCESS;
	}

	// A game file that is wrong - an unknown tag, a missing <radius>, a value
	// that will not evaluate - is reported by the exception loading it throws,
	// with where in the file it was found.
	try
	{
		workIn(dataFolder);

		// --frames: played to the end with no window, nothing printed but how
		// far it got.
		if (options.frames > 0)
		{
			return xge::playFrames(filename, options, std::cout);
		}
		if (options.seed)
		{
			xge::fixRandomSeed(options.seed);
		}

		xge::reportLibraries(std::cout, filename, options);

		// Game is fully evaluated the moment its constructor returns: every
		// object's position, size, velocity, action and variable is real, with
		// no window (the engine draws text and reads image files itself).
		std::optional<xge::Game> loaded;
		xge::LogFile log(options, filename);
		loaded.emplace(xge::readGame(filename, options.xml));
		xge::Game& game = *loaded;
		game.copyFrom(xge::copiesOf(filename, options.xml));
		game.letComputerPlay(options.computer);

		xge::Engine engine(game, options.window, options.audio);
		log.follow(game);
		engine.keepIn(xge::keptFileFor(filename).string());
		if (options.record)
		{
			engine.recordComputer(options.computer);
			engine.record();
		}
		if (!options.keys.empty())
		{
			engine.replay(xge::readDemo(options.keys, options.xml));
		}

		if (options.framerate > 0) { engine.setFramerate(options.framerate); }
		xge::reportLoading(std::cout, game);
		const xge::PlayStart start(game);
		xge::Measured measured(options, engine);
		engine.run();
		xge::reportPlay(std::cout, game, engine, start);
		measured.write(std::cout);

		if (options.record)
		{
			const xge::WrittenDemo demo = engine.recorded();
			xge::replaceFile(filename, xge::withDemo(xge::fileText(filename), demo));
			std::cout << "recorded " << demo.seconds << " seconds and " << demo.keys.size() << " key changes into " << std::filesystem::absolute(filename).string() << " as its <demo>\n";
		}
	}
	catch (const std::exception& error)
	{
		std::cerr << "Error: " << error.what() << '\n';
		return EXIT_FAILURE;
	}

	return EXIT_SUCCESS;
}
