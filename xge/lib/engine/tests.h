// tests.h
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

#pragma once

#include "load/tests.h"
#include "play/frame.h"
#include "xml/document.h"

#include <string>
#include <vector>

namespace xge
{
	// How a game's tests are played: the length of each step, and the seed
	// every play starts its random numbers from. By the engine, or by another
	// program written from the same game (engine/played.h).
	struct TestPace
	{
		float step{ kSixtieth };
		unsigned int seed{ 1 };
		std::string program{};
		// Where a test that does not hold leaves a folder of its own, with a
		// log of the play that failed and a picture of the moment: emptied
		// before the tests play; empty text leaves nothing. One another
		// program does not hold is played by the engine too, for its log and
		// picture beside what the program was told and answered.
		std::string evidence{};
	};

	struct TestResult
	{
		std::string name;
		std::string says;
		std::string problem; // what did not hold, and where; "" when all of it did
		std::string evidence{}; // the folder of what it left, or empty
		std::string end{};      // the end of each log there, to be shown
		bool heldByEngine{ false }; // another program does not hold it, and the engine does
	};

	// Where the evidence of a game's failed tests goes unless a program says
	// otherwise: a folder of the system's temporary files.
	std::string evidenceFolderOf(const std::string& gameFile);

	// A test's name as a folder's: its letters and digits, a dash for the rest.
	std::string asFolderName(std::string name);

	// Plays each test in a new game from that file, up to the first step that does not hold. A test from= one that
	// does not hold is not played.
	std::vector<TestResult> playTests(const GameTests& tests, const std::string& gameFile,
		XmlBackend backend = XmlDocumentFactory::defaultBackend(), const TestPace& pace = {});
}
