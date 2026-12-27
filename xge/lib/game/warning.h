// warning.h
// XML Game Engine
// author: beefviper
// date: Dec 27, 2026

#pragma once

#include <functional>
#include <sstream>
#include <string>

namespace xge
{
	// Something wrong that the game plays on after: written to the error
	// output as "warning: " and the text, and given to whoever collects them.
	void warnOf(const std::string& text);
	template <typename... Parts> void warn(const Parts&... parts)
	{
		std::ostringstream text;
		(text << ... << parts);
		warnOf(text.str());
	}

	// While it lives, every warning on this thread is given to `take`, and,
	// when `quietly`, not written to the error output.
	class WarningsTaken
	{
	public:
		explicit WarningsTaken(std::function<void(const std::string&)> take, bool quietly = false);
		~WarningsTaken();
		WarningsTaken(const WarningsTaken&) = delete;
		WarningsTaken& operator=(const WarningsTaken&) = delete;

	private:
		friend void warnOf(const std::string& text);
		std::function<void(const std::string&)> taker;
		bool quiet;
		WarningsTaken* before;
	};
}
