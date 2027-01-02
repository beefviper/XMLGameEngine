// tests.h
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

#pragma once

#include "game/command.h"
#include "game/condition.h"
#include "load/xml.h"
#include "xml/document.h"

#include <memory>
#include <optional>
#include <string>
#include <vector>

namespace xge
{
	// A number a test gives or compares with: one written out, a name's, an
	// operation on others, or a random one from the first of two to the second.
	struct TestNumber
	{
		enum class Kind { Number, Name, Add, Subtract, Multiply, Divide, Random };

		Kind kind{ Kind::Number };
		float number{};
		std::string name;
		std::vector<TestNumber> values;
	};

	// How many in a hundred of a test's <tries> an <expect> is to hold in.
	struct Often
	{
		Compare compare{};
		float percent{};
	};

	struct TestStep
	{
		enum class Kind
		{
			Tap, Press, Release, Type, Point, Wait, Set, Die, Lay, Verb, Remember, Restart, Repeat, Condition,
			State, Scene, Compared, Look, Held, Shown, Hidden, Reads, InFront, Mirrored, Colored, Sound, Silent, Map, Same, Particles
		};

		Kind kind{};
		int line{};
		std::string name;      // the button, the state, scene, look, holder, color, sound or test, the words it reads, or what <remember> keeps it under
		std::string object;    // what it is about; Set: a group, for each of its members
		bool byClass{ false }; // an <expect>: `object` is a class, not a name
		std::string variable;
		std::string into;      // Lay: the holder; `name` is the look it shows there
		std::string distance;  // Compared, in place of a variable: how far from the nearest of this
		Total total{};         // Compared: of all of them together
		int times{ 1 };        // Tap
		Compare compare{};     // Compared: how
		TestNumber value;      // Set, Compared; Remember with no object
		double seconds{};      // Wait, a Repeat with nothing to ask: how long; an <expect>: its <within> or <for>
		bool throughout{ false }; // an <expect>: all of those seconds, not at some moment in them
		std::vector<std::string> rows; // Map: what lies on the map called `name`
		std::string stick;     // Point: the pad whose stick is pushed; "" for the mouse
		TestNumber x;          // Point
		TestNumber y;
		bool mirrored{ true }; // Mirrored: or not
		std::string behind;    // InFront: the object or class it is drawn over
		bool behindByClass{ false };
		std::optional<Often> often;     // an <expect>: holds in so many of the tries
		std::shared_ptr<const WrittenCommand> verb; // Verb: one of the games' own
		std::vector<TestStep> asked;     // Condition: the one thing it asks; Repeat: the same, or nothing
		std::vector<TestStep> steps;     // Repeat: until it holds; Condition: when it does
		std::vector<TestStep> otherwise; // Condition: when it does not
	};

	struct GameTest
	{
		std::string name;
		std::string says;
		std::string from; // the test whose end it begins from; "" for the game's start
		int tries{ 1 };   // how many times it is played, each with other random numbers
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
	// one that is wrong: two tests of one name, a from= or same= that names
	// no test above it, an <expect> that says no one thing.
	GameTests readTests(const std::string& filename, XmlBackend backend = XmlDocumentFactory::defaultBackend());
}
