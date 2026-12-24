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
	// every play starts its random numbers from.
	struct TestPace
	{
		float step{ kSixtieth };
		unsigned int seed{ 1 };
	};

	struct TestResult
	{
		std::string name;
		std::string says;
		std::string problem; // what did not hold, and where; "" when all of it did
	};

	// Plays each test in a new game from that file, with no window and no
	// sound, up to the first step that does not hold. A test from= one that
	// does not hold is not played.
	std::vector<TestResult> playTests(const GameTests& tests, const std::string& gameFile,
		XmlBackend backend = XmlDocumentFactory::defaultBackend(), const TestPace& pace = {});
}
