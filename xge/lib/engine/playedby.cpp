// playedby.cpp
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026

#include "engine/played.h"

#include "engine/talk.h"
#include "game/game.h"
#include "load/xml.h"

#include <charconv>
#include <sstream>
#include <stdexcept>

namespace xge
{
	namespace
	{
		// Every digit of it, to be read back as the same number.
		std::string wholeNumber(float number)
		{
			std::ostringstream text;
			text.precision(9);
			text << number;
			return text.str();
		}

		float numberFrom(const std::string& text)
		{
			float number{};
			const auto [end, wrong] = std::from_chars(text.data(), text.data() + text.size(), number);
			if (wrong != std::errc{} || end != text.data() + text.size()) { throw std::runtime_error("the program answers '" + text + "', which is no number"); }
			return number;
		}

		// Told and asked in lines, each its words with a tab between; every one
		// is answered in a line: "yes" to what is done, "?" to what it cannot say.
		class PlayedBy : public Played
		{
		public:
			PlayedBy(const std::string& program, std::string file, XmlBackend library) : talk(program), gameFile(std::move(file)), backend(library) {}

			void begin(const MapRows& rows, unsigned int seed) override
			{
				if (!plan || !rows.empty() || rowsBefore) { plan = std::make_unique<Game>(readGame(gameFile, backend, rows)); }
				rowsBefore = !rows.empty();
				for (const auto& [map, lines] : rows)
				{
					std::string all;
					for (const std::string& row : lines) { all += (all.empty() ? "" : "\t") + row; }
					tell("rows", map, all);
				}
				tell("begin", std::to_string(seed));
			}

			void restart() override { tell("restart"); }
			Game& game() override { return *plan; }

			void press(const std::string& button) override { tell("press", button); }
			void release(const std::string& button) override { tell("release", button); }
			void point(float x, float y) override { tell("point", wholeNumber(x), wholeNumber(y)); }
			void frame(float seconds) override { tell("frame", wholeNumber(seconds)); }

			bool setNumber(const Object& object, const std::string& variable, float value) override { return answer("set", nameOf(object), variable, wholeNumber(value)) == "yes"; }
			bool setWord(const Object& object, const std::string& word) override { return answer("word", nameOf(object), word) == "yes"; }
			bool lay(const Object& item, const Object& holder, const std::string& look) override { return isSo("lay", nameOf(item), nameOf(holder), look); }
			void takeOut(const Object& object) override { tell("die", nameOf(object)); }

			bool run(const WrittenCommand& verb, const ValueEvaluator&) override
			{
				if (verb.verb == "become") { return isSo("become", verb.object, verb.sprite); }
				if (verb.verb == "push") { return isSo("push", verb.state); }
				if (verb.verb == "trigger") { return isSo("trigger", verb.object, verb.action); }
				if (verb.verb == "enter") { return isSo("enter", verb.scene); }
				throw std::runtime_error("another program is not told to <" + verb.verb + ">");
			}

			std::string state() override { return said("state"); }
			std::string scene(const std::string& state) override { return said("scene", state); }

			std::set<std::string> sounds() override
			{
				std::set<std::string> all;
				std::istringstream names(said("sounds"));
				for (std::string name; std::getline(names, name, '\t');) { all.insert(name); }
				return all;
			}

			void quiet() override { tell("quiet"); }

			bool exists(const Object&) override { return true; }
			bool isShown(const Object& object) override { return isSo("shown", nameOf(object)); }

			std::optional<float> number(const Object& object, const std::string& variable) override
			{
				const std::string number = answer("number", nameOf(object), variable);
				if (number == "?") { return std::nullopt; }
				return numberFrom(number);
			}

			float variable(const std::string& name) override { return plan->getVariable(Name::of(name)); }
			std::string look(const Object& object) override { return said("look", nameOf(object)); }

			std::optional<std::string> words(const Object& object) override
			{
				std::string words = answer("reads", nameOf(object));
				if (words == "?") { return std::nullopt; }
				return words;
			}

			std::string holder(const Object& object) override { return said("holder", nameOf(object)); }
			bool isMirrored(const Object& object) override { return isSo("mirrored", nameOf(object)); }
			bool hasColor(const Object& object, const std::string& color) override { return isSo("color", nameOf(object), color); }

			std::pair<int, int> cell(const Object& object) override
			{
				std::istringstream cell(said("cell", nameOf(object)));
				std::pair<int, int> at;
				cell >> at.first >> at.second;
				return at;
			}

			std::vector<std::string> drawn() override
			{
				std::vector<std::string> all;
				std::istringstream names(said("drawn"));
				for (std::string name; std::getline(names, name, '\t');) { all.push_back(name); }
				return all;
			}

		private:
			static std::string nameOf(const Object& object) { return object.name.str(); }

			template <typename... Words>
			static std::string lineOf(const std::string& first, const Words&... others)
			{
				std::string line = first;
				((line += "\t" + others), ...);
				return line;
			}

			template <typename... Words>
			std::string answer(const Words&... words) { return talk.ask(lineOf(words...)); }

			// As `answer`, of what it has to know.
			template <typename... Words>
			std::string said(const Words&... words)
			{
				std::string answered = answer(words...);
				if (answered == "?") { throw std::runtime_error("the program has no answer to: " + lineOf(words...)); }
				return answered;
			}

			template <typename... Words>
			bool isSo(const Words&... words) { return said(words...) == "yes"; }

			template <typename... Words>
			void tell(const Words&... words) { said(words...); }

			Talk talk;
			std::string gameFile;
			XmlBackend backend;
			std::unique_ptr<Game> plan;
			bool rowsBefore{ false };
		};
	}

	std::unique_ptr<Played> playedBy(const std::string& program, const std::string& gameFile, XmlBackend backend)
	{
		return std::make_unique<PlayedBy>(program, gameFile, backend);
	}
}
