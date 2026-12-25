// talk.h
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026

#pragma once

#include <memory>
#include <string>

namespace xge
{
	// Another program, started here and talked with a line at a time: what
	// it reads is what is asked, and what it prints is the answer.
	class Talk
	{
	public:
		// The command as a shell would be given it. Throws when it does not start.
		explicit Talk(const std::string& command);
		~Talk(); // closes what it reads, and waits for it to end
		Talk(const Talk&) = delete;
		Talk& operator=(const Talk&) = delete;

		// Throws when it has ended instead of answering.
		std::string ask(const std::string& line);

	private:
		struct Ends;
		std::unique_ptr<Ends> ends;
		std::string command;
		std::string read; // of its answers, past the last line taken
	};
}
