// talks.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#include "game/talks.h"

#include "game/game.h"
#include "game/warning.h"
#include "play/executor.h"

#include <algorithm>
#include <optional>
#include <utility>
#include <variant>

namespace xge
{
	template <typename Visit> void Talks::eachRow(Visit&& visit)
	{
		if (now.answers.empty()) { return; }
		for (Object& object : game.getCurrentObjects())
		{
			if (object.groupName == now.answers) { visit(object); }
		}
	}

	bool Talks::begin(Name talk, CommandExecutor& executor)
	{
		// The state played has the first say, then one under it.
		const State* in = nullptr;
		const TalksHeld::Talk* meant = nullptr;
		for (const State& state : game.getStates())
		{
			const auto found = std::find_if(state.talks.all.begin(), state.talks.all.end(), [&](const TalksHeld::Talk& each) { return each.name == talk; });
			if (found == state.talks.all.end() || !game.isUnderway(state.name)) { continue; }
			const bool played = game.getCurrentState().name == state.name;
			if (in && !played) { continue; }
			in = &state;
			meant = &*found;
			if (played) { break; }
		}
		if (!in)
		{
			warn("<talk name=\"", talk, "\" />: the state it is in is not on, so nobody talks");
			return false;
		}

		end();
		++now.begun;
		now.state = in->name;
		now.box = in->talks.box;
		now.answers = in->talks.answers;
		now.within.push_back({ meant->body, false, 0 });
		if (Object* const box = game.find(now.box))
		{
			if (Object::Reading* const reading = game.parts().readings.find(box->id)) { reading->talking = 1.0f; }
		}
		if (game.isHeard()) { game.tell({ Topic::Action, Did::Ran, in->name, Name::of(tagOfTalk(talk.str())), meant->line }); }
		goOn(executor);
		return true;
	}

	void Talks::end()
	{
		if (now.state.empty()) { return; }
		if (Object* const box = game.find(now.box))
		{
			if (Object::Reading* const reading = game.parts().readings.find(box->id); reading)
			{
				reading->talking = 0.0f;
				if (reading->written)
				{
					box->drawn.picture = *reading->written;
					box->drawn.visualDirty = true;
				}
			}
		}
		putAnswersAway();
		nameSpeaker({});
		now.state = {};
		now.within.clear();
		now.waiting = Now::Waiting::Nothing;
	}

	void Talks::startAgain()
	{
		end();
		now.given.clear();
	}

	bool Talks::isBox(const Object& object) const
	{
		return !now.state.empty() && object.name == now.box;
	}

	// --- What is said.

	bool Talks::say(const CmdSay& said)
	{
		Object* const box = now.state.empty() ? nullptr : game.find(now.box);
		if (!box) { return false; }
		game.sayOn(*box, said, true);
		nameSpeaker(said.target);
		now.waiting = Now::Waiting::Reading;
		return true;
	}

	void Talks::nameSpeaker(Name who)
	{
		const Object* const speaks = who.empty() ? nullptr : game.find(who);
		const std::string name = speaks ? speaks->kind->listed : std::string{};
		if (now.speaker == name) { return; }
		now.speaker = name;
		game.relabelSpeaker();
	}

	bool Talks::isReadOnNow() const
	{
		return now.waiting == Now::Waiting::Reading && game.hasState() && game.getCurrentState().name == now.state;
	}

	bool Talks::isRead() const
	{
		const Object* const box = game.find(now.box);
		const Object::Reading* const reading = box ? game.parts().readings.find(box->id) : nullptr;
		if (!reading) { return true; }
		// Just said, or a page just turned: how much there is to read is not known yet.
		const bool isKnown = reading->look && reading->at + 1 == static_cast<std::size_t>(reading->page);
		return isKnown && !(reading->unread > 0.0f) && !(reading->page < reading->pages);
	}

	void Talks::readOn(CommandExecutor& executor)
	{
		if (Object* const box = game.find(now.box); box && game.readOn(*box)) { return; }
		goOn(executor);
	}

	// --- What is answered.

	// Answers come right after what was said, or are gone back to.
	bool Talks::answersFollow() const
	{
		if (now.within.empty()) { return false; }
		const Now::Within& last = now.within.back();
		const std::vector<Command>& commands = last.commands();
		if (last.at >= commands.size()) { return false; }
		if (std::holds_alternative<CmdAgain>(commands[last.at])) { return true; }
		const auto* when = std::get_if<CmdWhen>(&commands[last.at]);
		return when && when->body && when->body->talk == TalkPart::Answers;
	}

	void Talks::gather(const std::vector<Command>& among)
	{
		for (const Command& command : among)
		{
			const auto* when = std::get_if<CmdWhen>(&command);
			if (!when || !when->body) { continue; }
			if (when->body->talk == TalkPart::Answer)
			{
				const bool spent = when->body->once && std::find(now.given.begin(), now.given.end(), when->body.get()) != now.given.end();
				if (!spent) { now.offered.push_back(when->body); }
			}
			else if (when->body->test)
			{
				gather(game.testHolds(*when->body->test, nullptr, nullptr, nullptr) ? when->body->commands : when->body->otherwise);
			}
		}
	}

	void Talks::offer(const WhenBody& answers, CommandExecutor& executor)
	{
		now.offered.clear();
		gather(answers.commands);
		if (now.offered.empty()) { return; }

		std::size_t row = 0;
		eachRow([&](Object& object)
		{
			object.isVisible = row < now.offered.size();
			if (!object.isVisible) { return; }
			// What it says is the first of its commands.
			Command made;
			const auto* const said = std::get_if<CmdSay>(&executor.now(now.offered[row]->commands.front(), made, nullptr, nullptr));
			game.giveWord(object, said ? joinText(game.piecesNow(*said)) : std::string{});
			++row;
		});
		if (now.offered.size() > row) { now.offered.resize(row); }
		game.stageChanged();
		if (Object* const menu = game.find(now.answers))
		{
			if (Object::Menu* const own = game.parts().menus.find(menu->id)) { own->marked = 1.0f; }
			game.menus().ask(*menu);
		}
		now.waiting = Now::Waiting::Answer;
	}

	void Talks::putAnswersAway()
	{
		now.offered.clear();
		eachRow([&](Object& object) { object.isVisible = false; });
		game.stageChanged();
	}

	bool Talks::isOffering(const Object& choice) const
	{
		return now.waiting == Now::Waiting::Answer && choice.groupName == now.answers && !now.answers.empty();
	}

	void Talks::answer(const Object& choice, CommandExecutor& executor)
	{
		std::size_t row = 0;
		std::optional<std::size_t> chosen;
		eachRow([&](const Object& object)
		{
			if (object.id == choice.id) { chosen = row; }
			++row;
		});
		if (!chosen || *chosen >= now.offered.size()) { return; }
		const std::shared_ptr<const WhenBody> body = now.offered[*chosen];
		if (body->once) { now.given.push_back(body.get()); }
		if (game.isHeard()) { game.tell({ Topic::Action, Did::Ran, now.state, Name::of("<answer>"), body->written->line }); }
		putAnswersAway();
		now.within.push_back({ body, false, 1 });
		goOn(executor);
	}

	void Talks::backToAnswers()
	{
		while (now.within.size() > 1)
		{
			now.within.pop_back();
			Now::Within& outer = now.within.back();
			const auto* when = std::get_if<CmdWhen>(&outer.commands()[outer.at - 1]);
			if (when && when->body && when->body->talk == TalkPart::Answers) { --outer.at; return; }
		}
	}

	// --- How it goes on.

	void Talks::runNext(CommandExecutor& executor)
	{
		Now::Within& last = now.within.back();
		if (last.at >= last.commands().size()) { now.within.pop_back(); return; }
		// Copied: what it runs may begin another talk.
		const Command command = last.commands()[last.at++];
		if (std::holds_alternative<CmdAgain>(command)) { backToAnswers(); return; }
		const auto* when = std::get_if<CmdWhen>(&command);
		if (when && when->body && when->body->talk == TalkPart::Answers) { offer(*when->body, executor); return; }
		if (when && when->body && when->body->test && std::find(when->body->aboutFound.begin(), when->body->aboutFound.end(), true) == when->body->aboutFound.end() && !when->body->ofCommand)
		{
			const bool holds = game.testHolds(*when->body->test, nullptr, nullptr, nullptr);
			if (game.isHeard()) { game.tell({ Topic::Condition, holds ? Did::Held : Did::NotHeld, {}, {}, when->body->test->line }); }
			now.within.push_back({ when->body, !holds, 0 });
			return;
		}
		Doer doer;
		doer.byRule = false;
		executor.run(command, doer);
	}

	void Talks::goOn(CommandExecutor& executor)
	{
		// One begun by a command of another: that one goes on.
		if (going) { return; }
		going = true;
		now.waiting = Now::Waiting::Nothing;
		constexpr std::size_t kMostAtOnce = 1000;
		const std::size_t before = now.begun;
		while (now.waiting == Now::Waiting::Nothing && !now.state.empty())
		{
			if (now.within.empty() || !game.isUnderway(now.state)) { end(); break; }
			if (now.begun - before > kMostAtOnce)
			{
				warn("a <talk> begins itself again with nothing said, so it is over");
				end();
				break;
			}
			runNext(executor);
		}
		going = false;
	}

	void Talks::passed(CommandExecutor& executor)
	{
		if (now.state.empty()) { return; }
		if (!game.isUnderway(now.state)) { end(); return; }
		if (now.waiting == Now::Waiting::Reading && isRead() && answersFollow()) { goOn(executor); }
	}
}
