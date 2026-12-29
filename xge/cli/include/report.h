// report.h
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

#pragma once

#include "cli.h"

#include "engine/work.h"

#include <fstream>
#include <ostream>
#include <string>

namespace xge
{
	class Engine;
	class Game;

	// What xgecli says of a game it plays: what plays it before it loads,
	// what loading took once it has, and how the play went once it is over.

	// The build, the game file, and the libraries reading, showing and
	// sounding it, with their versions.
	void reportLibraries(std::ostream& out, const std::string& file, const CliOptions& options);

	// Each step of loading with its time, what was made, and the memory held.
	void reportLoading(std::ostream& out, Game& game);

	// What there was as the play began, to tell what the play itself made.
	struct PlayStart
	{
		explicit PlayStart(const Game& game);

		std::size_t pictures;
		std::size_t memory;
		unsigned long long allocations;
	};

	// What --measure and --measure-to ask for, as the engine plays.
	class Measured
	{
	public:
		Measured(const CliOptions& options, Engine& engine);
		~Measured();
		Measured(const Measured&) = delete;
		Measured& operator=(const Measured&) = delete;

		// The table, when it was asked for.
		void write(std::ostream& out) const;

	private:
		Engine& engine;
		bool wanted;
		Work work;
		std::ofstream file;
		unsigned long frame{ 0 };
	};

	// How long a frame took, and whether things live as long as they should:
	// copies made and gone, pictures made, how often a frame asked for memory.
	void reportPlay(std::ostream& out, const Game& game, const Engine& engine, const PlayStart& start);
}
