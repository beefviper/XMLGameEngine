// playtest.h
// XML Game Engine
// author: beefviper
// date: Dec 27, 2026

#pragma once

#include "engine/coverage.h"
#include "engine/log.h"
#include "engine/work.h"
#include "play/frame.h"
#include "xml/document.h"

#include <cstddef>
#include <map>
#include <ostream>
#include <string>
#include <vector>

namespace xge
{
	// How a game is playtested: from each of so many seeds, played once by
	// the computer and once by keys pressed at random. The computer is the
	// game's own in every seat, where its title lets people watch, else the one
	// that plays any game by looking ahead.
	struct PlaytestWants
	{
		int seeds{ 4 };
		unsigned int firstSeed{ 1 };
		float seconds{ 120.0f };   // a play still going then is stopped
		float step{ kSixtieth };
		XmlBackend xml{ XmlDocumentFactory::defaultBackend() };
		// A log of each play, when not empty: "play.txt" is
		// play-computer-1.txt, play-random-1.txt..., its pictures beside it.
		std::string log;
		LogWants logs;
		int pictureEvery{ 0 };
		// What the frames after the title took and did is measured too, the
		// times memory was asked for counted by `asked`.
		bool measure{ false };
		Work::Asked asked{ nullptr };
	};

	struct Playtest
	{
		enum class Player { Computer, Random };

		struct Play
		{
			Player player{ Player::Computer };
			unsigned int seed{ 0 };
			bool ended{ false };                 // else it was still going when it was stopped
			double seconds{ 0.0 };               // from leaving the title until it ended
			std::string state;                   // it ended in, or was stopped in
			std::map<std::string, std::string> looks; // of what that state shows in one of several looks, once ended
			bool hasScore{ false };
			float score{ 0.0f };
			std::map<std::string, std::size_t> warnings;
			std::string error;                   // what stopped it, or empty
		};

		std::string game;
		std::vector<Play> plays;
		std::vector<NeverSeen> never;            // in any of them
		std::vector<std::string> source;         // the game file's lines
		PlaytestWants wants;
		Work work;                               // of all of them together, when wanted
	};

	// Several at a time, each on a thread; the same wants give the same plays.
	Playtest playtest(const std::string& gameFile, const PlaytestWants& wants);

	// As a page of text for a person.
	void writePlaytest(std::ostream& out, const Playtest& played);

	// The states a game ends in: those a key starts a new game from, that go
	// nowhere back and are not the title's own.
	std::vector<Name> endStatesOf(const Game& game);
}
