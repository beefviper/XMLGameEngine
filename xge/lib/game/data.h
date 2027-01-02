// data.h
// XML Game Engine
// author: beefviper
// date: Oct 11, 2026

#pragma once

#include "game/command.h"
#include "game/computer.h"
#include "game/object.h"
#include "game/states.h"
#include "load/steps.h"
#include "picture/image.h"
#include "play/particles.h"
#include "play/physics.h"
#include "window/painter.h"
#include "game/random.h"
#include "play/solver.h"
#include "play/sums.h"
#include "play/ticks.h"

#include <string>
#include <utility>
#include <vector>

namespace xge
{
	// A key of a recorded game: pressed or let go, at a time in seconds
	// from the start of the recording.
	struct DemoKey
	{
		std::string button;
		bool pressed{ true };
		double seconds{ 0 };
		bool operator==(const DemoKey&) const = default;
	};

	// A <demo>: a game recorded with xgecli --record, which <demo /> plays
	// back (Engine). It starts from a new game, with the random numbers
	// drawn from `seed`, and lasts `seconds`. None when `recorded` is false.
	struct WrittenDemo
	{
		bool recorded{ false };
		unsigned int seed{ 0 };
		double seconds{ 0 };
		std::vector<DemoKey> keys;
	};

	// A game as written, before any of it is worked out: what load/xml reads
	// from a game file (readGame). Game works it out (load/expr) and runs it.
	struct GameData
	{
		std::string file; // it was read from; empty when from none
		WindowDesc window;
		TimeWay time;
		WrittenScreen screen;
		Physics physics;
		NearWay nearWay;
		BodyWay bodyWay;
		Sums sums;
		std::vector<RandomWay> randoms;
		std::vector<std::pair<std::string, WrittenValue>> variables;
		std::vector<WrittenState> states;
		std::vector<WrittenObject> objects;
		std::vector<WrittenWave> waves; // the sounds' own
		std::vector<WrittenSound> sounds;
		std::vector<WrittenParticle> particles;
		ParticleWay particleWay{ ParticleWay::Free };
		std::vector<WrittenPath> paths;

		// <styles>: what a <text> or a <bitmap> can take by style="..." (see applyStyles).
		std::vector<WrittenStyle> styles;

		// <sheets>: the picture files sprites, animations and packs cut their
		// pictures from (see Sheet).
		std::vector<Sheet> sheets;

		// <lists>: words to draw from and look in.
		std::vector<WordList> lists;
		// <deeds>: what an <obey> looks for in a line.
		Deeds deeds;

		// <patterns>: what holders with a <score> are scored by (see WrittenPatterns).
		std::vector<WrittenPatterns> patterns;

		// <computers>: how computer players play (see Computer).
		std::vector<Computer> computers;

		// <keeps>: the objects (or groups) a full <reset /> passes over, as
		// named in the file.
		std::vector<std::string> keeps;

		// <demo>: a recorded game the attract mode plays (see WrittenDemo).
		WrittenDemo demo;

		// How long each step of reading it took, which Game adds its own to.
		std::vector<LoadStep> loading;
	};
}
