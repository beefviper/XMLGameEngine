// demos.cpp
// XML Game Engine
// author: beefviper
// date: Dec 18, 2026

#include "demos.h"
#include "engine/engine.h"
#include "engine/keys.h"
#include "game/game.h"
#include "play/frame.h"
#include "window/window.h"

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdlib>
#include <exception>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <random>
#include <set>
#include <sstream>
#include <stdexcept>
#include <string>
#include <tuple>
#include <variant>
#include <vector>

namespace xge
{
	namespace
	{
		constexpr double kSeconds = 30.0;   // a demo's length
		constexpr double kSecond = 1.0;     // what is built at a time
		constexpr double kLook = 3.0;       // how far on a try is judged
		constexpr int kWait = 10;           // seconds on the title before it plays
		constexpr int kHalfSecond = 30;     // frames between looks at the game
		constexpr std::size_t kFewKeys = 10;   // key changes in a demo that hardly moves

		// How far a game got: half seconds in play before it ended, its
		// lives, its score. More of each is better, in that order.
		struct Seen
		{
			int play{ 0 };
			float lives{ 0.0f };
			float score{ 0.0f };
			auto operator<=>(const Seen&) const = default;
		};

		// Keys held over a stretch of time, and those still down at its end.
		struct Stretch
		{
			std::vector<DemoKey> keys;
			std::set<std::string> held;
		};

		// The keys a player presses in play: seat 1's and everyone's in
		// every state after the title, but those that pause, start, end or
		// leave a state, fill the screen, or are a pad's or the mouse's.
		std::vector<std::string> playKeys(const Game& game)
		{
			static const std::set<std::string> meta{ "f11", "pause", "escape", "num1", "num2", "numpad1", "numpad2" };
			std::vector<std::string> keys;
			const std::vector<State>& states = game.getStates();
			for (std::size_t i = 1; i < states.size(); ++i)
			{
				const State& state = states[i];
				for (const auto* map : state.keyMaps())
				{
					for (const auto& [key, commands] : *map)
					{
						const std::string name = keyCodeToString(key);
						if (meta.count(name) || name.starts_with("pad") || name.starts_with("mouse")) { continue; }
						if (const auto seats = state.seats.find(key); seats != state.seats.end() && std::find(seats->second.begin(), seats->second.end(), 1) == seats->second.end()) { continue; }
						const bool leaves = std::any_of(commands.begin(), commands.end(), [](const Command& command)
						{
							const Command& shape = shapeOf(command);
							return std::holds_alternative<CmdPushState>(shape) || std::holds_alternative<CmdPopState>(shape) || std::holds_alternative<CmdPeople>(shape)
								|| std::holds_alternative<CmdReset>(shape) || std::holds_alternative<CmdFullscreen>(shape);
						});
						if (!leaves && std::find(keys.begin(), keys.end(), name) == keys.end()) { keys.push_back(name); }
					}
				}
			}
			return keys;
		}

		// The same numbers on every compiler: the game's name hashed (FNV-1a).
		std::uint32_t seedOf(const std::string& name)
		{
			std::uint32_t hash = 2166136261u;
			for (const char c : name) { hash = (hash ^ static_cast<std::uint8_t>(c)) * 16777619u; }
			return hash;
		}

		class Maker
		{
		public:
			Maker(const GameData& written, const std::string& name) : data(written), random(seedOf(name))
			{
				const Game game{ written };
				title = game.getStates().front().name;
				keys = playKeys(game);
			}

			// The demo of the computer playing the first seat, looking ahead
			// (Engine), and how far its game got played back.
			std::pair<WrittenDemo, Seen> byComputer()
			{
				const auto seed = static_cast<unsigned int>(random() % 100000000u);
				demoSeed = seed;
				Game game{ data };
				game.copyFrom([this] { return std::make_unique<Game>(GameData(data)); });
				game.letComputerPlay(true);
				Engine engine(game, WindowFactory::create(game.getWindowDesc(), WindowBackend::None), nullptr);
				engine.recordComputer(true);
				engine.record(seed);
				const int frames = static_cast<int>(std::lround(kSeconds * 60.0));
				const KeyCode start = keyCodeFromString("num1");
				for (int frame = 0; frame < frames; ++frame)
				{
					if (frame == kHalfSecond) { engine.handleKeyPressed(start); }
					if (frame == kHalfSecond + 4) { engine.handleKeyReleased(start); }
					engine.input();
					engine.update(kSixtieth);
				}
				WrittenDemo demo = engine.recorded();
				demo.seconds = kSeconds;
				std::set<std::string> down;
				for (const DemoKey& key : demo.keys)
				{
					if (key.pressed) { down.insert(key.button); }
					else { down.erase(key.button); }
				}
				for (const std::string& key : down) { demo.keys.push_back({ key, false, kSeconds }); }
				return { demo, playOut(demo.keys, kSeconds) };
			}

			// The demo made by trying keys at random, and how far its game got.
			std::pair<WrittenDemo, Seen> make(int tries, int budget)
			{
				WrittenDemo demo;
				demo.recorded = true;
				demo.seed = static_cast<unsigned int>(random() % 100000000u);
				demo.seconds = kSeconds;
				demoSeed = demo.seed;
				std::vector<Stretch> kept;
				std::vector<int> failed;
				std::vector<Stretch> best;
				int runs = 0;
				while (static_cast<double>(kept.size()) < kSeconds - 1.0 && runs < budget)
				{
					const double at = 1.0 + static_cast<double>(kept.size()) * kSecond;
					const std::set<std::string> held = kept.empty() ? std::set<std::string>{} : kept.back().held;
					const float lives = playOut(keysOf(kept, {}, held, at), at).lives;
					const Stretch* found = nullptr;
					Stretch chosen;
					Seen foundSeen;
					for (int attempt = 0; attempt < tries; ++attempt)
					{
						++runs;
						Stretch first = stretch(at, held);
						const Stretch second = stretch(at + kSecond, first.held);
						const Stretch third = stretch(at + 2 * kSecond, second.held);
						const double end = std::min(kSeconds, at + kSecond + kLook);
						std::vector<Stretch> on = kept;
						on.push_back(first);
						on.push_back(second);
						const Seen seen = playOut(keysOf(on, third.keys, third.held, at + 3 * kSecond), end);
						if (seen.play >= static_cast<int>((end - 1.0) * 2.0) - 1 && seen.lives >= lives)
						{
							if (!found || seen > foundSeen)
							{
								chosen = first;
								found = &chosen;
								foundSeen = seen;
							}
							if (attempt >= 1) { break; }
						}
					}
					if (failed.size() <= kept.size()) { failed.resize(kept.size() + 1, 0); }
					if (found) { kept.push_back(chosen); }
					else if (!kept.empty() && ++failed[kept.size()] <= 3) { kept.pop_back(); }
					else { kept.push_back(stretch(at, held)); }
					if (kept.size() > best.size()) { best = kept; }
				}
				if (kept.size() < best.size()) { kept = best; }
				const double end = 1.0 + static_cast<double>(kept.size()) * kSecond;
				demo.keys = keysOf(kept, {}, kept.empty() ? std::set<std::string>{} : kept.back().held, end);
				return { demo, playOut(demo.keys, kSeconds) };
			}

		private:
			const GameData& data;
			std::mt19937 random;
			std::string title;
			std::vector<std::string> keys;
			unsigned int demoSeed{ 0 };

			std::size_t pick(std::size_t count) { return random() % count; }

			// A second of keys from `at`: none, one or two down at a time,
			// for a tenth to half a second each.
			Stretch stretch(double at, const std::set<std::string>& held)
			{
				static constexpr double lengths[] = { 0.1, 0.2, 0.25, 0.5 };
				static constexpr int counts[] = { 0, 1, 1, 2 };
				Stretch out{ {}, held };
				double time = at;
				while (time < at + kSecond - 1e-6)
				{
					std::set<std::string> want;
					const std::size_t many = std::min(keys.size(), static_cast<std::size_t>(counts[pick(std::size(counts))]));
					std::vector<std::string> left = keys;
					for (std::size_t i = 0; i < many; ++i)
					{
						const std::size_t which = pick(left.size());
						want.insert(left[which]);
						left.erase(left.begin() + static_cast<std::ptrdiff_t>(which));
					}
					const double now = std::round(time * 1000.0) / 1000.0;
					for (const std::string& key : out.held) { if (!want.count(key)) { out.keys.push_back({ key, false, now }); } }
					for (const std::string& key : want) { if (!out.held.count(key)) { out.keys.push_back({ key, true, now }); } }
					out.held = want;
					time += lengths[pick(std::size(lengths))];
				}
				return out;
			}

			// The keys of a demo: 1 pressed on the title, the stretches, then
			// `more`, then every key still down let go at `end`.
			std::vector<DemoKey> keysOf(const std::vector<Stretch>& stretches, const std::vector<DemoKey>& more, const std::set<std::string>& held, double end)
			{
				std::vector<DemoKey> out{ { "num1", true, 0.5 }, { "num1", false, 0.567 } };
				for (const Stretch& each : stretches) { out.insert(out.end(), each.keys.begin(), each.keys.end()); }
				out.insert(out.end(), more.begin(), more.end());
				const double at = std::round(end * 1000.0) / 1000.0;
				for (const std::string& key : held) { out.push_back({ key, false, at }); }
				return out;
			}

			// The game played on these keys from the demo's seed to `until`.
			Seen playOut(const std::vector<DemoKey>& played, double until)
			{
				WrittenDemo demo;
				demo.recorded = true;
				demo.seed = demoSeed;
				demo.seconds = kSeconds;
				demo.keys = played;
				Game game{ data };
				Engine engine(game, WindowFactory::create(game.getWindowDesc(), WindowBackend::None), nullptr);
				engine.replay(demo);
				Seen seen;
				bool ended = false;
				const int frames = static_cast<int>(std::lround(until * 60.0));
				for (int frame = 1; frame <= frames; ++frame)
				{
					engine.input(); engine.update(kSixtieth);
					if (frame % kHalfSecond != 0 && frame != frames) { continue; }
					const std::string state = game.getCurrentState().name;
					if (!ended)
					{
						if (state == title && seen.play == 0) { continue; }
						if (state == title || state.find("over") != std::string::npos || state.starts_with("end")) { ended = true; }
						else { ++seen.play; }
					}
				}
				// Lives and score as the game says (game/goals.h), else by
				// their usual names.
				const Goals& goals = game.goals();
				for (const Object& object : game.getCurrentObjects())
				{
					if (!game.isShown(object)) { continue; }
					for (const auto& [name, value] : object.variable)
					{
						if (goals.lives.empty() && (name == "lives" || name == "left" || name == "balls" || name == "ships" || name == "men")) { seen.lives += value; }
						if (goals.score.empty() && (name == "score" || name == "points")) { seen.score += value; }
					}
				}
				if (!goals.lives.empty()) { seen.lives = game.livesNow(); }
				if (!goals.score.empty()) { seen.score = game.scoreNow(); }
				return seen;
			}
		};

		// The title (the first <state>) given a timer that plays the demo,
		// unless it has one.
		std::string withDemoTimer(std::string text)
		{
			const std::size_t states = text.find("<states>");
			const std::size_t at = text.find("<state name=", states == std::string::npos ? 0 : states);
			if (at == std::string::npos) { return text; }
			const std::size_t lineStart = text.rfind('\n', at) + 1;
			const std::string indent = text.substr(lineStart, at - lineStart);
			const std::size_t close = text.find("\n" + indent + "</state>", at);
			if (close == std::string::npos) { return text; }
			const std::string body = text.substr(at, close - at);
			if (body.find("<demo />") != std::string::npos) { return text; }
			const std::string timer = indent + "    <timer><after>" + std::to_string(kWait) + "</after><demo /></timer>";
			const std::string timers = "\n" + indent + "  </timers>";
			const std::size_t last = body.rfind(timers);
			const std::string made = last != std::string::npos && body.find("\n" + indent + "  <timers>") != std::string::npos
				? body.substr(0, last) + "\n" + timer + body.substr(last)
				: body + "\n" + indent + "  <timers>\n" + timer + timers;
			return text.substr(0, at) + made + text.substr(close);
		}

		std::string replaced(std::string text, const std::string& from, const std::string& to)
		{
			for (std::size_t at = text.find(from); at != std::string::npos; at = text.find(from, at + to.size())) { text.replace(at, from.size(), to); }
			return text;
		}
	}

	int makeDemos(const std::vector<std::string>& files, XmlBackend xml, std::ostream& out)
	{
		int failed = 0;
		for (const std::string& file : files)
		{
			const std::string name = std::filesystem::path(file).stem().string();
			try
			{
				const GameData data = readGame(file, xml);
				// The computer plays it; one whose game ends early, or that
				// scores nothing or hardly moves, is made again by keys tried
				// at random, the further of the two kept (the busier, for one
				// that stood still).
				Maker maker(data, name);
				auto [demo, seen] = maker.byComputer();
				const int nearEnd = 2 * (static_cast<int>(kSeconds) - 5);
				const bool quiet = seen.score <= 0.0f || demo.keys.size() < kFewKeys;
				for (const auto& [tries, budget] : { std::pair{ 6, 600 }, std::pair{ 20, 2500 } })
				{
					if (seen.play >= nearEnd && !quiet) { break; }
					Maker tried(data, name);
					auto again = tried.make(tries, budget);
					if (again.second > seen || (quiet && again.second >= seen)) { std::tie(demo, seen) = again; }
					if (seen.play >= nearEnd) { break; }
				}

				std::string text;
				{
					std::ifstream in(file, std::ios::binary);
					std::ostringstream read;
					read << in.rdbuf();
					text = read.str();
				}
				const bool crlf = text.find("\r\n") != std::string::npos;
				text = withDemoTimer(replaced(withDemo(text, demo), "\r\n", "\n"));
				std::ofstream write(file, std::ios::binary | std::ios::trunc);
				write << (crlf ? replaced(text, "\n", "\r\n") : text);
				if (!write) { throw std::runtime_error("could not write the demo into " + file); }
				out << name << ": " << seen.play / 2.0 << " seconds in play, lives " << seen.lives << ", score " << seen.score << ", " << demo.keys.size() << " key changes\n";
			}
			catch (const std::exception& error)
			{
				out << name << ": " << error.what() << '\n';
				++failed;
			}
		}
		return failed == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
	}
}
