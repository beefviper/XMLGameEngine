// ahead.cpp
// XML Game Engine
// author: beefviper
// date: Dec 18, 2026

#include "engine/engine.h"
#include "game/random.h"
#include "window/null.h"

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <exception>
#include <limits>
#include <map>
#include <memory>
#include <random>
#include <sstream>
#include <string>
#include <variant>

namespace xge
{
	namespace
	{
		constexpr float kPace = 0.2f;
		constexpr float kSeconds = 2.0f;
		constexpr float kLivesWeight = 100.0f;
		constexpr float kScoreWeight = 1.0f;
		constexpr float kRoamWeight = 0.5f;
		constexpr float kGround = 16.0f;   // the window is so many pieces of ground each way

		bool losing(const Goals& goals, Name state)
		{
			return std::find(goals.losing.begin(), goals.losing.end(), state.str()) != goals.losing.end();
		}

		// A number from 0 to 1 drawn the same on every compiler.
		float fraction(std::mt19937& draws) { return static_cast<float>(draws() >> 8) / 16777216.0f; }

		bool leavesPlay(const Command& command)
		{
			const Command& shape = shapeOf(command);
			return std::holds_alternative<CmdPushState>(shape) || std::holds_alternative<CmdPopState>(shape) || std::holds_alternative<CmdPeople>(shape)
				|| std::holds_alternative<CmdReset>(shape) || std::holds_alternative<CmdFullscreen>(shape) || std::holds_alternative<CmdDemo>(shape)
				|| std::holds_alternative<CmdUndo>(shape);
		}
	}

	void Engine::findChoices(void)
	{
		ahead.keysOf = game.stateChangeCount();
		ahead.movers.clear();
		ahead.been.clear();
		const State& state = game.getCurrentState();
		// Its seat's keys, and everyone's: the seat a <computer> names for
		// it, else the first.
		const int seat = !state.computerPlays.empty() && state.computerSeat != 0 ? state.computerSeat : 1;

		// What each key does here, written out: keys that do the same are one.
		std::map<KeyCode, std::string> does;
		std::set<KeyCode> refused;
		for (const auto* map : state.keyMaps())
		{
			for (const auto& [key, commands] : *map)
			{
				const std::string name = keyCodeToString(key);
				const auto seats = state.seats.find(key);
				if (name.starts_with("pad") || name.starts_with("mouse")
					|| (seats != state.seats.end() && std::find(seats->second.begin(), seats->second.end(), seat) == seats->second.end())
					|| std::any_of(commands.begin(), commands.end(), leavesPlay))
				{
					refused.insert(key);
					continue;
				}
				std::ostringstream written;
				for (const Command& command : commands)
				{
					written << command << ';';
					const auto* trigger = std::get_if<CmdTriggerAction>(&shapeOf(command));
					if (trigger && std::find(ahead.movers.begin(), ahead.movers.end(), trigger->object) == ahead.movers.end()) { ahead.movers.push_back(trigger->object); }
				}
				does[key] += written.str() + '|';
			}
		}
		std::map<std::string, KeyCode> byWhat;
		for (const auto& [key, what] : does)
		{
			if (!refused.count(key)) { byWhat.try_emplace(what, key); }
		}
		std::vector<KeyCode> keys;
		for (const auto& [what, key] : byWhat) { keys.push_back(key); }
		std::sort(keys.begin(), keys.end());

		ahead.choices.assign(1, {});
		for (const KeyCode key : keys) { ahead.choices.push_back({ key }); }
		constexpr std::size_t kPaired = 6;
		if (keys.size() <= kPaired)
		{
			for (std::size_t a = 0; a < keys.size(); ++a)
			{
				for (std::size_t b = a + 1; b < keys.size(); ++b) { ahead.choices.push_back({ keys[a], keys[b] }); }
			}
		}
		ahead.chosen = 0;
		ahead.plan.clear();
		ahead.planTime = 0.0f;
		ahead.round.clear();
		ahead.tried = 0;
		ahead.sinceChoice = 0.0f;
	}

	void Engine::groundOf(std::set<std::pair<int, int>>& into)
	{
		const WindowDesc& field = game.getWindowDesc();
		for (const Name& name : ahead.movers)
		{
			const Object* mover = game.find(name);
			if (!mover || !game.isShown(*mover)) { continue; }
			const Vector2f middle = mover->position + mover->size * 0.5f;
			into.emplace(static_cast<int>(std::floor(middle.x * kGround / field.width)), static_cast<int>(std::floor(middle.y * kGround / field.height)));
		}
	}

	// How near what its keys move is to what a <toward> names,
	// in pieces of ground (the nearest of each); far off when nothing is.
	float Engine::nearest(const Hint& hint)
	{
		const WindowDesc& field = game.getWindowDesc();
		const Name object = Name::of(hint.object);
		const Name objClass = Name::of(hint.objClass);
		float best = kGround * 2.0f;
		for (const Name& name : ahead.movers)
		{
			const Object* mover = game.find(name);
			if (!mover || !game.isShown(*mover)) { continue; }
			const Vector2f from = mover->position + mover->size * 0.5f;
			for (const Object& other : game.getCurrentObjects())
			{
				if (&other == mover || !game.isShown(other)) { continue; }
				if (hint.object.empty() ? other.objClass != objClass : !other.named(object)) { continue; }
				const Vector2f to = other.position + other.size * 0.5f;
				best = std::min(best, std::hypot((to.x - from.x) * kGround / field.width, (to.y - from.y) * kGround / field.height));
			}
		}
		return best;
	}

	// Each hint's measure now: a distance, or the number it names.
	std::vector<float> Engine::hintsNow()
	{
		std::vector<float> now;
		for (const Hint& hint : ahead.computer->hints)
		{
			now.push_back(hint.variable.empty() ? nearest(hint) : game.numberNow(hint.variable).value_or(0.0f));
		}
		return now;
	}

	std::size_t Engine::choiceAt(const Ahead::Try& keys, float time)
	{
		for (const Ahead::Hold& hold : keys)
		{
			if (time + kTimeSlack < hold.until) { return hold.choice; }
		}
		return keys.empty() ? 0 : keys.back().choice;
	}

	void Engine::planRound(float pace, float far)
	{
		// The plan as it goes on after this round; holding nothing; each
		// choice held for a while, then nothing, or on and on; and the plan
		// changed from a time drawn on: a choice held a while there.
		constexpr float kForever = 1e9f;
		static constexpr float whiles[] = { 0.05f, 0.15f, 0.3f, 0.6f, 1.0f };
		constexpr int kChanged = 24;
		constexpr float kTap = 0.15f;
		constexpr float kLongest = 1.5f;
		ahead.round.clear();
		Ahead::Try on;
		if (!ahead.plan.empty())
		{
			const float from = ahead.planTime + pace;
			for (const Ahead::Hold& hold : ahead.plan)
			{
				if (hold.until > from + kTimeSlack) { on.push_back({ hold.choice, hold.until - from }); }
			}
			if (on.empty()) { on.push_back({ ahead.plan.back().choice, kForever }); }
			ahead.round.push_back(on);
		}
		else { on.push_back({ 0, kForever }); }
		ahead.round.push_back({ { 0, kForever } });
		for (std::size_t choice = 1; choice < ahead.choices.size() && ahead.choices[choice].size() == 1; ++choice)
		{
			for (const float hold : whiles) { ahead.round.push_back({ { choice, hold }, { 0, kForever } }); }
			ahead.round.push_back({ { choice, kForever } });
			// Tapped a few times: a key that does one thing a press (a hop).
			for (const int taps : { 2, 4 })
			{
				Ahead::Try tapped;
				for (int tap = 0; tap < taps; ++tap)
				{
					tapped.push_back({ choice, kTap * static_cast<float>(2 * tap + 1) });
					tapped.push_back({ 0, kTap * static_cast<float>(2 * tap + 2) });
				}
				tapped.back().until = kForever;
				ahead.round.push_back(tapped);
			}
		}
		std::mt19937 draws(static_cast<std::uint32_t>(ahead.tries * 2246822519u + 7u));
		for (int each = 0; each < kChanged && ahead.choices.size() > 1; ++each)
		{
			const float from = each % 2 == 0 ? 0.0f : fraction(draws) * far * 0.6f;
			Ahead::Try changed;
			for (const Ahead::Hold& hold : on)
			{
				changed.push_back({ hold.choice, std::min(hold.until, from) });
				if (hold.until >= from) { break; }
			}
			const std::size_t choice = 1 + draws() % (ahead.choices.size() - 1);
			changed.push_back({ choice, from + kSixtieth + fraction(draws) * (kLongest - kSixtieth) });
			changed.push_back({ 0, kForever });
			ahead.round.push_back(changed);
		}
		// A plan drawn twice (or the same as one held) is tried once.
		std::vector<Ahead::Try> once;
		for (Ahead::Try& each : ahead.round)
		{
			if (std::find(once.begin(), once.end(), each) == once.end()) { once.push_back(std::move(each)); }
		}
		ahead.round = std::move(once);
		ahead.worth.assign(ahead.round.size(), 0.0f);
		ahead.tried = 0;
	}

	void Engine::lookAhead(float seconds)
	{
		const Computer* computer = game.computerPlaying();
		if (computer != ahead.computer)
		{
			const std::size_t tries = ahead.tries;
			ahead = Ahead{};
			ahead.computer = computer;
			ahead.tries = tries;
		}
		if (!computer) { return; }

		const float pace = computer->pace.value_or(kPace);
		const float far = computer->seconds.value_or(kSeconds);
		if (game.stateChangeCount() != ahead.keysOf) { findChoices(); }
		if (ahead.round.empty()) { planRound(pace, far); }

		// The round's tries, all at once as it begins.
		if (ahead.tried < ahead.round.size())
		{
			tryRound(pace - ahead.sinceChoice, far);
			ahead.tried = ahead.round.size();
		}

		groundOf(ahead.been);

		// This frame plays the plan.
		ahead.chosen = choiceAt(ahead.plan, ahead.planTime);
		ahead.planTime += seconds;
		ahead.sinceChoice += seconds;

		// Its pace is up and every try made: the best becomes the plan, the
		// plan kept on when as good, else the first of the best.
		if (ahead.sinceChoice + kTimeSlack < pace || ahead.tried < ahead.round.size()) { return; }
		constexpr float kAsGood = 0.01f;
		std::size_t best = 0;
		for (std::size_t i = 1; i < ahead.worth.size(); ++i)
		{
			if (ahead.worth[i] > ahead.worth[best] + kAsGood) { best = i; }
		}
		if (computer->slip > 0.0f && ahead.worth.size() > 1)
		{
			std::mt19937 draw(static_cast<std::uint32_t>(ahead.tries));
			if (fraction(draw) < computer->slip)
			{
				// A step worse: the best try that starts another way.
				std::size_t next = best;
				for (std::size_t i = 0; i < ahead.worth.size(); ++i)
				{
					if (ahead.round[i].front().choice == ahead.round[best].front().choice) { continue; }
					if (next == best || ahead.worth[i] > ahead.worth[next]) { next = i; }
				}
				best = next;
			}
		}
		ahead.plan = ahead.round[best];
		ahead.planTime = 0.0f;
		ahead.sinceChoice = 0.0f;
		planRound(pace, far);
	}

	Engine::KeysDown Engine::keysDown() const
	{
		return { heldKeys, heldCommands, pressedInState, computerHeld, pressedByComputer, syncedStateChanges };
	}

	void Engine::keysDown(const KeysDown& keys)
	{
		heldKeys = keys.held;
		heldCommands = keys.commands;
		pressedInState = keys.pressedIn;
		computerHeld = keys.computer;
		pressedByComputer = keys.byComputer;
		syncedStateChanges = keys.synced;
	}

	void Engine::lookAheadThreads(std::size_t count)
	{
		workers.reset();
		copies.clear();
		copiesMade = false;
		workerCount = count;
	}

	bool Engine::makeWorkers(void)
	{
		if (copiesMade) { return workers != nullptr; }
		copiesMade = true;
		if (workerCount == 0) { return false; }
		// Each copy made here, one after another, before any thread runs;
		// a game seeds the random numbers as it loads, so the game's own
		// are put back after.
		const RandomNumbers numbers = randomState();
		EngineWatcher* const watching = watchedBy(nullptr);
		for (std::size_t each = 0; each < workerCount; ++each)
		{
			std::unique_ptr<Game> made;
			try { made = game.makeCopy(); }
			catch (const std::exception&) { made = nullptr; }   // the file gone (an edit's): tried here instead
			if (!made)
			{
				copies.clear();
				setRandomState(numbers);
				watchedBy(watching);
				return false;
			}
			Copy copy;
			copy.game = std::move(made);
			copy.engine = std::make_unique<Engine>(*copy.game, std::make_unique<NullWindow>(copy.game->getWindowDesc()), nullptr);
			copy.engine->workerCount = 0;
			copies.push_back(std::move(copy));
		}
		setRandomState(numbers);
		watchedBy(watching);
		workers = std::make_unique<Workers>(copies.size());
		return true;
	}

	void Engine::tryRound(float first, float far)
	{
		const std::size_t seeds = ahead.tries;
		ahead.tries += ahead.round.size();
		const KeysDown keys = keysDown();
		Game::Snapshot snapshot;
		if (!makeWorkers())
		{
			// On the game itself, put back after each.
			const Game::Untold untold(game);
			game.takeSnapshot(snapshot);
			for (std::size_t each = 0; each < ahead.round.size(); ++each)
			{
				ahead.worth[each] = tryOut(ahead.round[each], first, far, seeds + each + 1);
				game.backTo(snapshot);
				keysDown(keys);
			}
			return;
		}
		// On the copies, each worker its own; the game waits, as it is.
		game.takeSnapshot(snapshot, false);
		for (Copy& copy : copies)
		{
			copy.game->letComputerPlay(game.computerPlaysEverything());
			Ahead& theirs = copy.engine->ahead;
			theirs.computer = ahead.computer;
			theirs.choices = ahead.choices;
			theirs.plan = ahead.plan;
			theirs.planTime = ahead.planTime;
			theirs.movers = ahead.movers;
			theirs.been = ahead.been;
		}
		workers->run(ahead.round.size(), [&](std::size_t worker, std::size_t each)
		{
			Engine& engine = *copies[worker].engine;
			engine.game.backTo(snapshot);
			engine.game.beginTrying();
			engine.keysDown(keys);
			ahead.worth[each] = engine.tryOut(ahead.round[each], first, far, seeds + each + 1);
		});
	}

	float Engine::tryOut(const Ahead::Try& keys, float first, float seconds, std::size_t seed)
	{
		const Computer& computer = *ahead.computer;
		const float livesWeight = computer.weights[static_cast<std::size_t>(Measure::lives)].value_or(kLivesWeight);
		const float scoreWeight = computer.weights[static_cast<std::size_t>(Measure::score)].value_or(kScoreWeight);
		const float roamWeight = computer.weights[static_cast<std::size_t>(Measure::roam)].value_or(kRoamWeight);
		std::set<std::pair<int, int>> ground;
		const float livesBefore = game.livesNow();
		const float scoreBefore = game.scoreNow();
		const Name state = game.getCurrentState().name;
		const std::vector<Hint>& hints = computer.hints;
		// Each hint as the try leaves it, or as it was when a point was
		// scored, so the reset that often follows (back to the start)
		// does not undo the way there.
		const std::vector<float> hintsBefore = hintsNow();
		std::vector<float> reached = hintsBefore;
		bool scored = false;

		// Its own random numbers: what the game draws next is not known. Those
		// it names go on as they are, since what they are at shows.
		RandomNumbers guessed = randomState();
		guessed.startFrom(static_cast<std::uint32_t>(seed * 2654435761u));
		setRandomState(guessed);

		trying = true;
		float lostAt = -1.0f;
		float time = 0.0f;
		const int frames = static_cast<int>(std::lround((first + seconds) / kSixtieth));
		for (int frame = 0; frame < frames; ++frame)
		{
			const std::size_t choice = time + kTimeSlack < first ? choiceAt(ahead.plan, ahead.planTime + time) : choiceAt(keys, time - first);
			tryKeys = ahead.choices[choice];
			step(kSixtieth);
			time += kSixtieth;
			if (roamWeight != 0.0f) { groundOf(ground); }
			scored = scored || game.scoreNow() > scoreBefore;
			if (!hints.empty() && !scored) { reached = hintsNow(); }
			if (game.livesNow() < livesBefore) { lostAt = time; break; }
			if (game.getCurrentState().name == state) { continue; }
			// A state that takes a life (one shown dying) is one lost.
			if (losing(game.goals(), game.getCurrentState().name)) { lostAt = time; }
			break;
		}
		trying = false;
		tryKeys.clear();

		float worth = scoreWeight * (game.scoreNow() - scoreBefore);
		worth += roamWeight * static_cast<float>(std::count_if(ground.begin(), ground.end(), [&](const auto& piece) { return !ahead.been.count(piece); }));
		// A life lost counts the more, the sooner it goes.
		for (std::size_t i = 0; i < hints.size(); ++i)
		{
			worth += hints[i].weight * (hintsBefore[i] - reached[i]);
		}
		if (lostAt >= 0.0f) { worth -= livesWeight * std::max(1.0f, livesBefore - game.livesNow()) * (2.0f - lostAt / (first + seconds)); }
		return worth;
	}
}
