// talks.h
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#pragma once

#include "game/command.h"
#include "game/condition.h"
#include "game/states.h"

#include <cstddef>
#include <memory>
#include <string>
#include <vector>

namespace xge
{
	class CommandExecutor;
	class Game;

	// The <talk> that is on, one at a time: what was said last, which answers
	// can be given, and how far its commands have been run. It waits at each
	// <say> until that is read and at each <answers> until one is chosen,
	// while the game goes on; it is over at its end, or once its state is.
	class Talks
	{
	public:
		explicit Talks(Game& owner) noexcept : game(owner) {}

		// False when its state is not one that is on.
		bool begin(Name talk, CommandExecutor& executor);
		bool say(const CmdSay& said);

		// Something said waits to be read, in the state played.
		bool isReadOnNow() const;
		// The rest of its letters, then its next page, then what comes next.
		void readOn(CommandExecutor& executor);
		bool isOffering(const Object& choice) const;
		void answer(const Object& choice, CommandExecutor& executor);
		// Once a frame: answers come by themselves after what was said.
		void passed(CommandExecutor& executor);

		const std::string& speaker() const noexcept { return now.speaker; }
		// The text a talk is on in.
		bool isBox(const Object& object) const;

		// A new game: every answer can be given again.
		void startAgain();

		struct Now
		{
			enum class Waiting { Nothing, Reading, Answer };
			// A list of commands, and the next one of it to run.
			struct Within
			{
				std::shared_ptr<const WhenBody> body;
				bool otherwise{ false };
				std::size_t at{ 0 };
				const std::vector<Command>& commands() const noexcept { return otherwise ? body->otherwise : body->commands; }
			};
			Name state;      // none: no talk is on
			Name box;
			Name answers;
			std::vector<Within> within;
			Waiting waiting{ Waiting::Nothing };
			std::vector<std::shared_ptr<const WhenBody>> offered;
			std::vector<const WhenBody*> given;   // the <once /> ones
			std::string speaker;
			std::size_t begun{ 0 };   // how many talks so far
		};
		const Now& kept() const noexcept { return now; }
		void goBackTo(const Now& then) { now = then; }

	private:
		// Its commands, to the next <say> or <answers>, or to its end.
		void goOn(CommandExecutor& executor);
		void runNext(CommandExecutor& executor);
		void end();
		void offer(const WhenBody& answers, CommandExecutor& executor);
		void gather(const std::vector<Command>& among);
		void putAnswersAway();
		void backToAnswers();
		bool isRead() const;
		bool answersFollow() const;
		void nameSpeaker(Name who);
		template <typename Visit> void eachRow(Visit&& visit);

		Game& game;
		Now now;
		bool going{ false };
	};
}
