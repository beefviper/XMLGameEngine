// played.h
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026

#pragma once

#include "game/command.h"
#include "game/object.h"
#include "load/xml.h"
#include "xml/document.h"

#include <memory>
#include <optional>
#include <set>
#include <string>
#include <utility>
#include <vector>

namespace xge
{
	class Game;
	class Log;

	// A game as its tests play it, from outside: what is done to it, and what
	// can be seen in it. Played by the engine (playedHere), or by another
	// program written from the same file (playedBy), told and asked the same.
	class Played
	{
	public:
		Played() = default;
		virtual ~Played() = default;
		Played(const Played&) = delete;
		Played& operator=(const Played&) = delete;

		// A new game, with other rows on some maps, its random numbers from the seed.
		virtual void begin(const MapRows& rows, unsigned int seed) = 0;
		// The program closed and started again: only what the game keeps is left.
		virtual void restart() = 0;

		// The game whose names, looks, groups and classes the tests speak of.
		// An Object below is one of its, and says which is meant.
		virtual Game& game() = 0;

		virtual void press(const std::string& button) = 0;
		virtual void release(const std::string& button) = 0;
		virtual void point(float x, float y) = 0;
		// "pad1" or "pad2", pushed so far, -1 to 1 each way.
		virtual void stick(const std::string& pad, float x, float y) = 0;
		virtual void frame(float seconds) = 0;

		// These give back whether it was done.
		virtual bool setNumber(const Object& object, const std::string& variable, float value) = 0;
		virtual bool setWord(const Object& object, const std::string& word) = 0;
		virtual bool lay(const Object& item, const Object& holder, const std::string& look) = 0;
		virtual bool run(const WrittenCommand& verb, const ValueEvaluator& worth) = 0;
		virtual void takeOut(const Object& object) = 0;

		virtual std::string state() = 0;
		virtual std::string scene(const std::string& state) = 0;
		// What sounded since the last `quiet`, or goes on sounding.
		virtual std::set<std::string> sounds() = 0;
		virtual void quiet() = 0;

		// How many particles of a kind there are.
		virtual float particles(const std::string& kind) = 0;

		// Whether anything can be asked about it: another program may keep a thing
		// that is never seen as no more than its numbers.
		virtual bool isKnown(const Object& object) = 0;
		virtual bool exists(const Object& object) = 0;
		virtual bool isShown(const Object& object) = 0;
		virtual std::optional<float> number(const Object& object, const std::string& variable) = 0;
		virtual float variable(const std::string& name) = 0;
		virtual std::string look(const Object& object) = 0;
		virtual std::optional<std::string> words(const Object& object) = 0; // none: it is no text
		virtual std::string holder(const Object& object) = 0;
		virtual bool isMirrored(const Object& object) = 0;
		virtual bool hasColor(const Object& object, const std::string& color) = 0;
		// The cell of its map it is in, counted from 1.
		virtual std::pair<int, int> cell(const Object& object) = 0;
		// The names of all that is drawn, the ones behind first.
		virtual std::vector<std::string> drawn() = 0;

		// Writes what happens in the game into `log` from its next beginning
		// on, and of another program what it is told and answers; null, no
		// longer. False when neither can be.
		virtual bool logTo(Log* log) { return log == nullptr; }
	};

	// By the engine itself, with no window and no sound.
	std::unique_ptr<Played> playedHere(const std::string& gameFile, XmlBackend backend);

	// By a program that is told and asked a line at a time (docs/reference/tests.md).
	std::unique_ptr<Played> playedBy(const std::string& program, const std::string& gameFile, XmlBackend backend);
}
