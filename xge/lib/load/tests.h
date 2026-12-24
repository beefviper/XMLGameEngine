// tests.h
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

#pragma once

#include "game/condition.h"
#include "load/xml.h"
#include "xml/document.h"

#include <optional>
#include <string>
#include <vector>

namespace xge
{
	// A number a test gives or compares with: one written out, a name's, or
	// an operation on others.
	struct TestNumber
	{
		enum class Kind { Number, Name, Add, Subtract, Multiply, Divide };

		Kind kind{ Kind::Number };
		float number{};
		std::string name;
		std::vector<TestNumber> values;
	};

	struct TestStep
	{
		enum class Kind { Tap, Press, Release, Wait, Set, Die, Remember, State, Compared, Look, Shown, Hidden, Map };

		Kind kind{};
		int line{};
		std::string name;      // the button, the state, the look, or what <remember> keeps it under
		std::string object;    // what it is about; Set: a group, for each of its members
		bool byClass{ false }; // an <expect>: `object` is a class, not a name
		std::string variable;
		Total total{};         // Compared: of all of them together
		int times{ 1 };        // Tap
		Compare compare{};     // Compared: how
		TestNumber value;      // Set, Compared
		double seconds{};      // Wait: how long; an <expect>: its <within> or <for>
		bool throughout{ false }; // an <expect>: all of those seconds, not at some moment in them
		std::vector<std::string> rows; // Map: what lies on the map called `name`
	};

	struct GameTest
	{
		std::string name;
		std::string says;
		std::string from; // the test whose end it begins from; "" for the game's start
		MapRows begin;    // the maps it begins with other rows on
		std::vector<TestStep> steps;
	};

	// A games/tests/ file (games/xgetests.xsd is its schema).
	struct GameTests
	{
		std::string game;
		std::vector<GameTest> tests;
		std::vector<std::string> lines; // the file's text, to show a step that did not hold
	};

	// Reads the file, checked against its schema. Throws, saying where, for
	// one that is wrong: two tests of one name, a from= that names no test
	// above it, an <expect> that says no one thing.
	GameTests readTests(const std::string& filename, XmlBackend backend = XmlDocumentFactory::defaultBackend());
}
