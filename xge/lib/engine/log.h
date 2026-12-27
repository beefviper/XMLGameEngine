// log.h
// XML Game Engine
// author: beefviper
// date: Dec 27, 2026

#pragma once

#include "game/event.h"
#include "game/game.h"
#include "game/warning.h"

#include <map>
#include <ostream>
#include <set>
#include <string>
#include <tuple>
#include <vector>

namespace xge
{
	// Which of what happens a Log writes. State changes, warnings and its own
	// lines are always written.
	struct LogWants
	{
		std::set<Topic> topics;         // empty: every one
		std::vector<std::string> names; // objects, groups, keys, sounds; empty: any
	};

	// What happens in a game as it plays, a line each: the steps played, the
	// seconds, the topic, what happened, and the line of the game file that did
	// it, with tabs between. Something that happens again every step is
	// written once, and once more when it stops. Every warning given on this
	// thread while it lives is in it too.
	class Log : public Listener
	{
	public:
		explicit Log(std::ostream& out, const std::string& gameFile, LogWants wants = {});
		~Log() override;
		Log(const Log&) = delete;
		Log& operator=(const Log&) = delete;

		// Hears this game until the log ends or it is let go of; one
		// followed after another goes on counting.
		void follow(Game& game);
		void letGo();
		bool isFollowing() const noexcept { return game != nullptr; }

		// A picture of the game every so many steps, into files called `stem`
		// and the step's number, each with how everything in play was.
		void takePictures(int everySteps, std::string stem);

		void note(const std::string& text);
		// What a test expected and did not find.
		void noteFailure(const std::string& text);
		// How everything in play is now, a line each.
		void values();

		void stepBegan(float seconds) override;
		void hear(const Event& event) override;

	private:
		// What makes two events the same one happening again.
		using Same = std::tuple<Topic, Did, const std::string*, const std::string*, int>;
		struct Again
		{
			unsigned long last{ 0 };
			unsigned long more{ 0 };
			float now{ 0.0f };
		};

		void write(const char* topic, const std::string& what, int sourceLine = 0);
		void endRepeats(bool all);
		void pictureIfDue();
		bool isWanted(const Event& event) const;

		std::ostream& out;
		std::vector<std::string> source;
		LogWants wanted;
		Game* game{ nullptr };
		unsigned long steps{ 0 };
		double seconds{ 0.0 };
		std::map<Same, Again> going;
		int pictureEvery{ 0 };
		std::string pictureStem;
		WarningsTaken warnings;
	};

	// The end of a log as a message shows it: its events up to the first
	// failure, long ones cut, each line begun with `before`. Without how
	// everything was.
	std::string endOfLog(const std::string& logFile, const std::string& before);

	// The lines of a file, those of a game's XML for a file that is a package.
	std::vector<std::string> linesOf(const std::string& gameFile);
	// One of them as a message shows it: "line 12: <collision class=...", cut when long.
	std::string shownLine(const std::vector<std::string>& lines, int line);
}
