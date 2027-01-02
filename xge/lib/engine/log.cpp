// log.cpp
// XML Game Engine
// author: beefviper
// date: Dec 27, 2026

#include "engine/log.h"

#include "engine/package.h"
#include "window/picture.h"

#include <algorithm>
#include <cstdio>
#include <deque>
#include <filesystem>
#include <fstream>
#include <sstream>
#include <utility>

namespace xge
{
	namespace
	{
		// Steps apart at which a thing is still going on, not happening anew.
		constexpr unsigned long kSameSteps = 2;
		constexpr const char* kValue = "value";
		constexpr const char* kDidNotHold = "it did not hold: ";

		std::string sentence(const SlowFrame& frame)
		{
			std::ostringstream text;
			text << "a slow frame: " << frame.playing << " ms to play, " << frame.window << " ms on the window itself, " << frame.drawing << " ms to draw";
			if (frame.newPictures > 0) { text << ", " << frame.newPictures << (frame.newPictures == 1 ? " new picture" : " new pictures"); }
			return text.str();
		}

		std::string sentence(const Event& event)
		{
			const std::string who = event.who.str();
			const std::string other = event.other.str();
			const std::string did = wordFor(event.did);
			std::ostringstream text;
			switch (event.topic)
			{
			case Topic::State: text << who << " began"; break;
			case Topic::Key: text << who << ' ' << did << " by " << other; break;
			case Topic::Touch: text << who << " met " << other << ": its rule " << did; break;
			case Topic::Noise: text << who << " heard " << other << ": its rule " << did; break;
			case Topic::Condition: text << "it " << did << (who.empty() ? "" : " for " + who); break;
			case Topic::Timer: text << who << (other.empty() ? "" : "'s " + other) << ' ' << did; break;
			case Topic::Action: text << who << "'s " << Object::spokenAction(other) << ' ' << did; break;
			case Topic::Verb: text << '<' << other << "> " << did << (who.empty() ? "" : " on " + who); break;
			case Topic::Object: text << who << ' ' << did << (other.empty() ? "" : " " + other); break;
			case Topic::Number: text << who << '.' << other << ' ' << event.before << " -> " << event.now; break;
			case Topic::Sound: text << who << ' ' << did; break;
			case Topic::Speed: text << (event.slow ? sentence(*event.slow) : std::string()); break;
			case Topic::Warning: text << (event.text ? *event.text : std::string()); break;
			}
			return text.str();
		}

		bool isOnceEach(Topic topic) { return topic == Topic::State || topic == Topic::Key || topic == Topic::Warning || topic == Topic::Speed; }

		// Whether `name` is the one wanted, a member of it or a copy of it.
		bool isOf(const std::string& name, const std::string& wanted)
		{
			return name == wanted || (name.starts_with(wanted) && name[wanted.size()] == '.')
				|| (name.ends_with(wanted) && name[name.size() - wanted.size() - 1] == '.')
				|| name.find("." + wanted + ".") != std::string::npos;
		}
	}

	std::vector<std::string> linesOf(const std::string& gameFile)
	{
		std::vector<std::string> lines;
		std::istringstream text(wholeFile(gameFileIn(gameFile)).value_or(std::string()));
		for (std::string line; std::getline(text, line);)
		{
			while (!line.empty() && (line.back() == '\r' || line.back() == ' ')) { line.pop_back(); }
			line.erase(0, std::min(line.find_first_not_of(" \t"), line.size()));
			lines.push_back(std::move(line));
		}
		return lines;
	}

	std::string endOfLog(const std::string& logFile, const std::string& before)
	{
		constexpr std::size_t most = 12;
		constexpr std::size_t longest = 180;
		std::ifstream file(logFile, std::ios::binary);
		std::deque<std::string> last;
		for (std::string line; std::getline(file, line);)
		{
			if (line.starts_with('#') || line.find(std::string("\t") + kValue + "\t") != std::string::npos) { continue; }
			const bool isFailure = line.find(kDidNotHold) != std::string::npos;
			std::replace(line.begin(), line.end(), '\t', ' ');
			if (line.size() > longest) { line = line.substr(0, longest) + "..."; }
			last.push_back(std::move(line));
			if (last.size() > most) { last.pop_front(); }
			if (isFailure) { break; }
		}
		std::string end;
		for (const std::string& line : last) { end += before + line + '\n'; }
		return end;
	}

	std::string shownLine(const std::vector<std::string>& lines, int line)
	{
		if (line <= 0) { return {}; }
		constexpr std::size_t longest = 100;
		std::string text = static_cast<std::size_t>(line) <= lines.size() ? lines[static_cast<std::size_t>(line) - 1] : std::string();
		if (text.size() > longest) { text = text.substr(0, longest) + "..."; }
		return "line " + std::to_string(line) + ": " + text;
	}

	Log::Log(std::ostream& to, const std::string& gameFile, LogWants wants) :
		out(to), source(linesOf(gameFile)), wanted(std::move(wants)),
		warnings([this](const std::string& text) { write(nameOf(Topic::Warning), text); })
	{
		out << "# " << std::filesystem::path(gameFile).filename().string() << " as it played: the step, the seconds, the topic, what happened, the line that did it\n";
	}

	Log::~Log()
	{
		letGo();
		out.flush();
	}

	void Log::follow(Game& of)
	{
		letGo();
		game = &of;
		game->tellTo(*this);
	}

	void Log::letGo()
	{
		if (!game) { return; }
		endRepeats(true);
		pictureIfDue();
		game->stopTelling(*this);
		game = nullptr;
	}

	void Log::takePictures(int everySteps, std::string stem)
	{
		pictureEvery = everySteps;
		pictureStem = std::move(stem);
	}

	void Log::write(const char* topic, const std::string& what, int sourceLine)
	{
		char time[64];
		std::snprintf(time, sizeof time, "%lu\t%.3f\t", steps, seconds);
		out << time << topic << '\t' << what;
		if (sourceLine > 0) { out << '\t' << shownLine(source, sourceLine); }
		out << '\n';
	}

	void Log::note(const std::string& text) { write("note", text); }
	void Log::noteFailure(const std::string& text) { note(kDidNotHold + text); }

	void Log::values()
	{
		if (!game) { return; }
		const std::string state = game->hasState() ? game->getCurrentState().name.str() : std::string();
		const std::string scene = game->currentScene(Name::of(state)).str();
		write(kValue, "state=" + (scene.empty() ? state : scene));
		for (const Object& object : game->getCurrentObjects())
		{
			if (!game->isShown(object)) { continue; }
			std::ostringstream text;
			text << object.name;
			if (!object.lookName().empty()) { text << " look=" << object.lookName(); }
			text << " x=" << object.position.x << " y=" << object.position.y << " width=" << object.size.x << " height=" << object.size.y
				<< " velocity.x=" << object.velocity.x << " velocity.y=" << object.velocity.y;
			for (const auto& [name, value] : object.variable) { text << ' ' << name << '=' << value; }
			write(kValue, text.str());
		}
	}

	void Log::pictureIfDue()
	{
		if (pictureEvery <= 0 || steps % static_cast<unsigned long>(pictureEvery) != 0) { return; }
		char number[32];
		std::snprintf(number, sizeof number, "-%06lu.png", steps);
		const std::string file = pictureStem + number;
		const bool written = writePng(pictureNow(*game), file);
		write("picture", (written ? "" : "could not be written: ") + std::filesystem::path(file).filename().string());
		values();
	}

	void Log::stepBegan(float length)
	{
		pictureIfDue();
		++steps;
		seconds += static_cast<double>(length);
		endRepeats(false);
	}

	bool Log::isWanted(const Event& event) const
	{
		if (event.topic == Topic::State || event.topic == Topic::Warning) { return true; }
		if (!wanted.topics.empty() && !wanted.topics.contains(event.topic)) { return false; }
		return wanted.names.empty() || std::any_of(wanted.names.begin(), wanted.names.end(),
			[&](const std::string& name) { return isOf(event.who.str(), name) || isOf(event.other.str(), name); });
	}

	void Log::hear(const Event& event)
	{
		if (!isWanted(event)) { return; }
		if (!isOnceEach(event.topic))
		{
			const auto [at, isNew] = going.try_emplace(Same{ event.topic, event.did, &event.who.str(), &event.other.str(), event.line });
			at->second.last = steps;
			at->second.now = event.now;
			if (!isNew)
			{
				++at->second.more;
				return;
			}
		}
		write(nameOf(event.topic), sentence(event), event.line);
	}

	void Log::endRepeats(bool all)
	{
		std::erase_if(going, [&](const auto& each)
		{
			const auto& [same, again] = each;
			if (!all && steps - again.last <= kSameSteps) { return false; }
			if (again.more > 0)
			{
				const auto& [topic, did, who, other, line] = same;
				Event event{ topic, did, Name::of(*who), Name::of(*other), line };
				std::string what = topic == Topic::Number ? *who + "." + *other : sentence(event);
				what += (again.more == 1 ? std::string(" once more") : " " + std::to_string(again.more) + " more times") + ", until step " + std::to_string(again.last);
				if (topic == Topic::Number)
				{
					std::ostringstream now;
					now << ", now " << again.now;
					what += now.str();
				}
				write(nameOf(topic), what, line);
			}
			return true;
		});
	}
}
