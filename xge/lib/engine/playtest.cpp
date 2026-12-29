// playtest.cpp
// XML Game Engine
// author: beefviper
// date: Dec 27, 2026

#include "engine/playtest.h"

#include "engine/keys.h"
#include "engine/unseen.h"
#include "engine/workers.h"
#include "game/warning.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <exception>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <memory>
#include <mutex>
#include <optional>
#include <random>
#include <set>
#include <stdexcept>
#include <thread>
#include <variant>

namespace xge
{
	namespace
	{
		constexpr double kStartsAt = 0.5;    // seconds on the title before the computer starts the game
		constexpr double kGoesOn = 3.0;      // seconds played on after a game ends, for what its end shows
		constexpr double kTitleAtMost = 15.0;

		const char* nameOf(Playtest::Player player) { return player == Playtest::Player::Computer ? "computer" : "random"; }

		template <typename Kind> bool has(const std::vector<Command>& commands)
		{
			return std::any_of(commands.begin(), commands.end(), [](const Command& command) { return std::holds_alternative<Kind>(shapeOf(command)); });
		}

		template <typename Kind> bool aKeyHas(const State& state)
		{
			for (const auto* const map : state.keyMaps())
			{
				if (std::any_of(map->begin(), map->end(), [](const auto& bound) { return has<Kind>(bound.second); })) { return true; }
			}
			return false;
		}

		bool seatsNoOne(const std::vector<Command>& commands)
		{
			return std::any_of(commands.begin(), commands.end(), [](const Command& command)
			{
				const auto* const people = std::get_if<CmdPeople>(&shapeOf(command));
				return people && people->count == 0;
			});
		}

		// The title's key that seats no one, so the game's own computers play
		// every seat; none for a game without one.
		std::optional<KeyCode> watchKeyOf(const State& title)
		{
			for (const auto& [key, commands] : title.input)
			{
				if (seatsNoOne(commands)) { return key; }
			}
			return std::nullopt;
		}

		// Keys pressed and let go by chance, those the current state answers.
		class RandomPlayer
		{
		public:
			explicit RandomPlayer(unsigned int seed) : draws(seed) {}

			void press(Unseen& play)
			{
				Engine& engine = play.engine();
				const State& state = play.game().getCurrentState();
				if (state.name != keysOf) { learn(state); }
				if (!state.axes.empty() && draws() % 30 == 0) { point(play); }
				if (keys.empty() || draws() % 6 != 0) { return; }
				if (down.size() >= 2 || (!down.empty() && draws() % 2 == 0))
				{
					const auto lifted = std::next(down.begin(), static_cast<std::ptrdiff_t>(draws() % down.size()));
					engine.handleKeyReleased(*lifted);
					down.erase(lifted);
					return;
				}
				const KeyCode key = keys[draws() % keys.size()];
				if (down.insert(key).second) { engine.personPresses(key); }
			}

		private:
			std::mt19937 draws;
			Name keysOf;
			std::vector<KeyCode> keys;
			std::set<KeyCode> down;

			// All but those that start over, fill the screen, play the demo or
			// leave the game to its own computers.
			void learn(const State& state)
			{
				keysOf = state.name;
				keys.clear();
				for (const auto* const map : state.keyMaps())
				{
					for (const auto& [key, commands] : *map)
					{
						if (has<CmdReset>(commands) || has<CmdFullscreen>(commands) || has<CmdDemo>(commands) || seatsNoOne(commands)) { continue; }
						if (std::find(keys.begin(), keys.end(), key) == keys.end()) { keys.push_back(key); }
					}
				}
			}

			float fraction() { return static_cast<float>(draws() % 1000u) / 999.0f; }

			void point(Unseen& play)
			{
				Controls& at = play.controls();
				at.pointerInside = true;
				at.pointerX = fraction() * play.game().getWindowDesc().width;
				at.pointerY = fraction() * play.game().getWindowDesc().height;
				for (Pad& pad : at.pads)
				{
					pad.connected = true;
					pad.x = fraction() * 2.0f - 1.0f;
					pad.y = fraction() * 2.0f - 1.0f;
					pad.x2 = fraction() * 2.0f - 1.0f;
					pad.y2 = fraction() * 2.0f - 1.0f;
				}
			}
		};

		void checkFinite(const Game& game)
		{
			for (const Object& object : game.getCurrentObjects())
			{
				if (std::isfinite(object.position.x) && std::isfinite(object.position.y) && std::isfinite(object.velocity.x) && std::isfinite(object.velocity.y)) { continue; }
				throw std::runtime_error(object.name + " is at no place, or going at no speed, that is a number");
			}
		}

		// One play of the game, as Play says it went.
		class OnePlay
		{
		public:
			OnePlay(Unseen& unseen, Playtest::Play& result, Work& took, const PlaytestWants& how) :
				play(unseen), game(unseen.game()), went(result), work(took), wants(how), chance(result.seed)
			{
			}

			void run()
			{
				Engine& engine = play.engine();
				const bool computer = went.player == Playtest::Player::Computer;
				const std::optional<KeyCode> watch = watchKeyOf(game.getStates().front());
				game.letComputerPlay(computer && !watch);
				engine.lookAheadThreads(0);
				engine.record(went.seed);

				const std::vector<Name> ends = endStatesOf(game);
				const Name title = game.getStates().front().name;
				const unsigned long resets = game.resetCount();
				const KeyCode start = watch.value_or(KeyCode::Num1);
				std::optional<double> leftTitle;
				double endedAt = 0.0;
				went.hasScore = !game.goals().score.empty();
				const auto after = [&](double at) { return play.seconds() >= at && play.seconds() - static_cast<double>(wants.step) < at; };

				while (true)
				{
					if (computer && after(kStartsAt)) { engine.handleKeyPressed(start); }
					if (computer && after(kStartsAt + 0.1)) { engine.handleKeyReleased(start); }
					if (!computer && !went.ended) { chance.press(play); }
					play.step(wants.step);
					checkFinite(game);

					const Name state = game.getCurrentState().name;
					if (went.ended)
					{
						if (state.str() != went.state) { return; }
						noteLooks();
						if (play.seconds() - endedAt >= kGoesOn) { return; }
						continue;
					}
					const bool startedOver = leftTitle && game.resetCount() != resets;
					if (!startedOver && went.hasScore) { went.score = game.scoreNow(); }
					if (!leftTitle && state != title)
					{
						leftTitle = play.seconds();
						if (wants.measure) { engine.measure(&work); }
					}
					went.seconds = leftTitle ? play.seconds() - *leftTitle : 0.0;
					went.state = state;
					if (startedOver || std::find(ends.begin(), ends.end(), state) != ends.end())
					{
						went.ended = true;
						endedAt = play.seconds();
					}
					else if (leftTitle ? went.seconds >= static_cast<double>(wants.seconds) : play.seconds() >= kTitleAtMost) { return; }
				}
			}

		private:
			Unseen& play;
			Game& game;
			Playtest::Play& went;
			Work& work;
			const PlaytestWants& wants;
			RandomPlayer chance;

			// Who won, as a rule: the look the end's own things show.
			void noteLooks()
			{
				for (const Object& object : game.getCurrentObjects())
				{
					if (object.ownerState.str() == went.state && object.looks.all().size() > 1 && game.isShown(object)) { went.looks[object.name] = object.lookName(); }
				}
			}
		};

		void playOne(Unseen& unseen, Playtest::Play& play, Coverage& seen, Work& work, const std::string& gameFile, const PlaytestWants& wants)
		{
			const WarningsTaken warnings([&](const std::string& text) { ++play.warnings[text]; }, true);
			std::ofstream file;
			std::optional<Log> log;
			if (!wants.log.empty())
			{
				const std::filesystem::path given(wants.log);
				const std::string stem = (given.parent_path() / given.stem()).string() + "-" + nameOf(play.player) + "-" + std::to_string(play.seed);
				file.open(stem + given.extension().string(), std::ios::binary | std::ios::trunc);
				if (!file) { throw std::runtime_error("cannot write the log to " + stem + given.extension().string()); }
				log.emplace(file, gameFile, wants.logs);
				log->takePictures(wants.pictureEvery, stem);
				log->follow(unseen.game());
			}
			seen.follow(unseen.game());
			try
			{
				OnePlay(unseen, play, work, wants).run();
			}
			catch (const std::exception& error)
			{
				play.error = error.what();
				if (log) { log->note(std::string("it stopped: ") + error.what()); }
			}
			seen.letGo();
			if (log) { log->values(); }
		}

		std::string inSeconds(double seconds)
		{
			char text[32];
			std::snprintf(text, sizeof text, "%.0f", seconds);
			return text;
		}

		std::string number(double value)
		{
			char text[32];
			std::snprintf(text, sizeof text, "%.4g", value);
			return text;
		}

		// "3 to 10 seconds, 6.5 on average"
		template <typename Show> std::string spread(const std::vector<double>& values, Show show, const std::string& unit = {})
		{
			const auto [least, most] = std::minmax_element(values.begin(), values.end());
			if (show(*least) == show(*most)) { return show(*least) + unit; }
			double total = 0.0;
			for (const double value : values) { total += value; }
			return show(*least) + " to " + show(*most) + unit + ", " + show(total / static_cast<double>(values.size())) + " on average";
		}

		std::string counted(const std::map<std::string, std::size_t>& of)
		{
			std::string text;
			for (const auto& [what, count] : of) { text += (text.empty() ? "" : ", ") + what + " " + std::to_string(count); }
			return text;
		}

		void writePlayer(std::ostream& out, const Playtest& played, Playtest::Player player)
		{
			std::vector<double> lengths;
			std::vector<double> scores;
			std::map<std::string, std::size_t> ends;
			std::map<std::string, std::size_t> stopped;
			std::map<std::string, std::map<std::string, std::size_t>> looks;
			std::size_t plays = 0;
			std::size_t errors = 0;
			for (const Playtest::Play& play : played.plays)
			{
				if (play.player != player) { continue; }
				++plays;
				if (play.hasScore) { scores.push_back(static_cast<double>(play.score)); }
				if (!play.error.empty()) { ++errors; continue; }
				++(play.ended ? ends : stopped)[play.state];
				if (play.ended) { lengths.push_back(play.seconds); }
				for (const auto& [object, look] : play.looks) { ++looks[object][look]; }
			}
			out << (player == Playtest::Player::Computer ? "the computer" : "random keys ") << "  " << plays << (plays == 1 ? " play, " : " plays, ") << lengths.size() << " ended";
			if (!lengths.empty()) { out << ", after " << spread(lengths, inSeconds, " seconds"); }
			if (errors > 0) { out << "; " << errors << " stopped by an error"; }
			out << '\n';
			if (!ends.empty()) { out << "              ended in: " << counted(ends) << '\n'; }
			if (!stopped.empty()) { out << "              still going, in: " << counted(stopped) << '\n'; }
			if (!scores.empty()) { out << "              score " << spread(scores, number) << '\n'; }
			for (const auto& [object, shown] : looks) { out << "              " << object << " showed: " << counted(shown) << '\n'; }
		}
	}

	std::vector<Name> endStatesOf(const Game& game)
	{
		const std::vector<State>& states = game.getStates();
		std::set<Name> notOne{ states.front().name };
		for (const auto* const map : states.front().keyMaps())
		{
			for (const auto& [key, commands] : *map)
			{
				for (const Command& command : commands)
				{
					if (const auto* const push = std::get_if<CmdPushState>(&shapeOf(command))) { notOne.insert(push->name); }
				}
			}
		}
		std::vector<Name> ends;
		for (const State& state : states)
		{
			if (!notOne.contains(state.name) && aKeyHas<CmdReset>(state) && !aKeyHas<CmdPopState>(state)) { ends.push_back(state.name); }
		}
		return ends;
	}

	Playtest playtest(const std::string& gameFile, const PlaytestWants& wants)
	{
		Playtest played;
		played.game = std::filesystem::path(gameFile).filename().string();
		played.source = linesOf(gameFile);
		played.wants = wants;
		for (const Playtest::Player player : { Playtest::Player::Computer, Playtest::Player::Random })
		{
			for (int each = 0; each < wants.seeds; ++each)
			{
				Playtest::Play play;
				play.player = player;
				play.seed = wants.firstSeed + static_cast<unsigned int>(each);
				played.plays.push_back(std::move(play));
			}
		}

		const GameData written = readGame(gameFile, wants.xml);
		std::vector<Coverage> seen(played.plays.size());
		std::vector<Work> work(played.plays.size(), Work(wants.asked));
		std::mutex loading;
		Workers workers(std::clamp<std::size_t>(std::thread::hardware_concurrency(), 1, played.plays.size()));
		workers.run(played.plays.size(), [&](std::size_t, std::size_t each)
		{
			std::unique_ptr<Unseen> unseen;
			{
				const std::lock_guard<std::mutex> one(loading);
				unseen = std::make_unique<Unseen>(GameData(written));
			}
			playOne(*unseen, played.plays[each], seen[each], work[each], gameFile, wants);
		});

		Coverage all;
		for (const Coverage& each : seen) { all.add(each); }
		played.work = Work(wants.asked);
		for (const Work& each : work) { played.work.add(each); }
		played.never = all.neverSeen(Unseen(GameData(written)).game());
		return played;
	}

	void writePlaytest(std::ostream& out, const Playtest& played)
	{
		const PlaytestWants& wants = played.wants;
		out << played.game << ": " << (wants.seeds == 1 ? "seed " + std::to_string(wants.firstSeed) : "seeds " + std::to_string(wants.firstSeed) + " to " + std::to_string(wants.firstSeed + static_cast<unsigned int>(wants.seeds) - 1))
			<< ", up to " << number(static_cast<double>(wants.seconds)) << " seconds of play each\n\n";
		writePlayer(out, played, Playtest::Player::Computer);
		writePlayer(out, played, Playtest::Player::Random);

		std::map<std::string, std::size_t> warnings;
		for (const Playtest::Play& play : played.plays)
		{
			for (const auto& [text, count] : play.warnings) { warnings[text] += count; }
		}
		if (!warnings.empty()) { out << "\nwarnings\n"; }
		for (const auto& [text, count] : warnings) { out << "  " << count << (count == 1 ? " time: " : " times: ") << text << '\n'; }

		const bool anyErrors = std::any_of(played.plays.begin(), played.plays.end(), [](const Playtest::Play& play) { return !play.error.empty(); });
		if (anyErrors) { out << "\nstopped by an error (--playtest 1 --seed <its seed> --log <file> shows how)\n"; }
		for (const Playtest::Play& play : played.plays)
		{
			if (!play.error.empty()) { out << "  " << nameOf(play.player) << ", seed " << play.seed << ", after " << inSeconds(play.seconds) << " seconds in " << play.state << ": " << play.error << '\n'; }
		}

		out << (played.never.empty() ? "\neverything in it came up\n" : "\nnever came up in any of them\n");
		for (const NeverSeen& each : played.never)
		{
			char kind[16];
			std::snprintf(kind, sizeof kind, "  %-10s", each.kind.c_str());
			out << kind << each.how;
			if (each.line > 0) { out << "  (" << shownLine(played.source, each.line) << ')'; }
			out << '\n';
		}

		if (wants.measure)
		{
			out << '\n';
			played.work.write(out);
		}
	}
}
