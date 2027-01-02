// playedby.cpp
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026

#include "engine/played.h"

#include "engine/log.h"
#include "engine/partnames.h"
#include "engine/talk.h"
#include "game/game.h"
#include "load/xml.h"
#include "picture/color.h"

#include <algorithm>
#include <charconv>
#include <map>
#include <optional>
#include <sstream>
#include <stdexcept>
#include <unordered_map>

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
				if (!plan || !rows.empty() || rowsBefore) { plan = std::make_unique<Game>(readGame(gameFile, backend, rows)); names.reset(); }
				rowsBefore = !rows.empty();
				for (const auto& [map, lines] : rows)
				{
					std::string all;
					for (const std::string& row : lines) { all += (all.empty() ? "" : "\t") + row; }
					tell("rows", map, all);
				}
				tell("begin", std::to_string(seed));
				if (!names)
				{
					const std::vector<std::string> parts = wordsOf(said("names"));
					std::set<std::string> lists;
					for (const std::string& line : wordsOf(said("copies"))) { lists.insert(line.substr(0, line.find(' '))); }
					names.emplace(*plan, std::set<std::string>(parts.begin(), parts.end()), std::move(lists));
				}
				knowsCopies = false;
			}

			void restart() override { told("restart"); }

			Game& game() override
			{
				if (!knowsCopies) { copyWhatIsThere(); }
				return *plan;
			}

			void press(const std::string& button) override { told("press", button); }
			void release(const std::string& button) override { told("release", button); }
			void point(float x, float y) override { told("point", wholeNumber(x), wholeNumber(y)); }
			void stick(const std::string& pad, float x, float y) override { told("stick", pad, wholeNumber(x), wholeNumber(y)); }
			void frame(float seconds) override
			{
				if (log) { log->stepBegan(seconds); }
				told("frame", wholeNumber(seconds));
			}

			bool setNumber(const Object& object, const std::string& variable, float value) override { return answer("set", nameOf(object), variable, wholeNumber(value)) == "yes"; }
			bool setWord(const Object& object, const std::string& word) override { return answer("word", nameOf(object), word) == "yes"; }
			bool lay(const Object& item, const Object& holder, const std::string& look) override { return isSo("lay", nameOf(item), nameOf(holder), look); }
			void takeOut(const Object& object) override { told("die", nameOf(object)); }

			bool run(const WrittenCommand& verb, const ValueEvaluator& worth) override
			{
				const bool did = tellOf(verb, worth);
				knowsCopies = false;
				return did;
			}

			bool tellOf(const WrittenCommand& verb, const ValueEvaluator& worth)
			{
				if (verb.verb == "become") { return each(verb.object, [&](const std::string& part) { return isSo("become", part, verb.sprite); }); }
				if (verb.verb == "push") { return isSo("push", verb.state); }
				if (verb.verb == "trigger") { return each(verb.object, [&](const std::string& part) { return isSo("trigger", part, verb.action); }); }
				if (verb.verb == "pass") { return isSo("pass", names->of(verb.object)); }
				if (verb.verb == "enter") { return isSo("enter", verb.scene); }
				if (const auto* spawn = std::get_if<WrittenSpawn>(&verb.own)) { return isSo(spawnLine(verb, *spawn, worth)); }
				if (const auto* reveal = std::get_if<WrittenReveal>(&verb.own)) { return isSo(revealLine(verb.object, reveal->count ? worth(*reveal->count) : 1.0f)); }
				if (const auto* send = std::get_if<WrittenSend>(&verb.own); send && verb.object.empty() && !send->selected && !send->fits)
				{
					// All of a pack, wherever each lies.
					if (send->all && !plan->isHolder(plan->object(Name::of(verb.from))))
					{
						for (const Object& item : plan->getCurrentObjects()) { if (item.named(Name::of(verb.from)) && !lay(item, plan->object(Name::of(verb.into)), verb.sprite)) { return false; } }
						return true;
					}
					return isSo("send", names->of(verb.from), names->of(verb.into), send->all ? std::string("all") : wholeNumber(send->count ? worth(*send->count) : 1.0f), verb.sprite);
				}
				throw std::runtime_error("another program is not told to <" + verb.verb + ">");
			}

			std::string state() override { return said("state"); }
			std::string scene(const std::string& state) override { return said("scene", state); }

			std::set<std::string> sounds() override
			{
				const std::vector<std::string> all = wordsOf(said("sounds"));
				return { all.begin(), all.end() };
			}

			void quiet() override { tell("quiet"); }
			float particles(const std::string& kind) override { return numberFrom(said("particles", kind)); }

			bool isKnown(const Object& object) override { return answer("shown", nameOf(object)) != "?"; }

			bool exists(const Object& object) override
			{
				const std::string& part = nameOf(object);
				const auto known = there.find(names->listOf(part));
				return known == there.end() ? object.exists : known->second.contains(part);
			}

			bool isShown(const Object& object) override { return isSo("shown", nameOf(object)) && (isInScene(object) || !names->isShared(object)); }

			std::optional<float> number(const Object& object, const std::string& variable) override
			{
				if (variable == "x" || variable == "y" || variable == "width" || variable == "height") { learnPlaces(); }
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

			std::string holder(const Object& object) override
			{
				const std::string its = said("holder", nameOf(object));
				const std::vector<Object>& all = plan->getCurrentObjects();
				const auto found = std::find_if(all.begin(), all.end(), [&](const Object& each) { return !its.empty() && nameOf(each) == its; });
				return found == all.end() ? its : found->name.str();
			}
			bool isMirrored(const Object& object) override { return isSo("mirrored", nameOf(object)); }
			bool hasColor(const Object& object, const std::string& color) override 
			{
				const Color wanted = colorFromName(color);
				const std::vector<std::string> all = wordsOf(said("colors", nameOf(object)));
				return std::any_of(all.begin(), all.end(), [&](const std::string& each)
				{
					std::istringstream numbers(each);
					int red{}, green{}, blue{};
					numbers >> red >> green >> blue;
					return red == wanted.r && green == wanted.g && blue == wanted.b;
				});
			}

			std::pair<int, int> cell(const Object& object) override
			{
				std::istringstream cell(said("cell", nameOf(object)));
				std::pair<int, int> at;
				cell >> at.first >> at.second;
				return at;
			}

			std::vector<std::string> drawn() override
			{
				std::map<std::string, std::string> inGame;
				for (const Object& object : game().getCurrentObjects()) { if (isInScene(object)) { inGame.emplace(nameOf(object), object.name.str()); } }
				std::vector<std::string> all;
				for (const std::string& part : wordsOf(said("drawn"))) { if (const auto its = inGame.find(part); its != inGame.end()) { all.push_back(its->second); } }
				return all;
			}

			bool logTo(Log* to) override
			{
				log = to;
				lastAnswers.clear();
				return true;
			}

		private:
			// Those of the game that come and go: which are there now, each
			// put in the plan too, so that it can be spoken of.
			void copyWhatIsThere()
			{
				knowsCopies = true;
				there.clear();
				scenes.clear();
				std::set<std::string> here;
				for (const std::string& line : wordsOf(said("copies")))
				{
					std::istringstream words(line);
					std::string list;
					words >> list;
					std::set<std::string>& all = there[list];
					for (std::string number; words >> number;)
					{
						all.insert(list + "." + number);
						copy(*here.insert(names->inGame(list, sceneNow(list.substr(0, list.find('.')))) + "." + number).first);
					}
				}
				for (Object& object : plan->getCurrentObjects())
				{
					if (object.isCopy() && !here.contains(object.name.str())) { plan->despawn(object); }
				}
				plan->settleSpawns();
				putOnMaps();
			}

			// What is on another map than its own, as the program has it.
			void putOnMaps()
			{
				std::map<std::string, std::string> others;
				const std::string all = answer("maps");
				for (const std::string& each : all == "?" ? std::vector<std::string>{} : wordsOf(all)) { others[each.substr(0, each.find(' '))] = each.substr(each.find(' ') + 1); }
				for (Object& object : plan->getCurrentObjects())
				{
					if (!object.onCells || (others.empty() && !plan->awayFromHome(object))) { continue; }
					const auto other = others.find(nameOf(object));
					const std::string home = plan->mapOf(object).home.str();
					const std::size_t own = home.rfind('.');
					const std::string wanted = other == others.end() ? home : (own == std::string::npos ? std::string{} : home.substr(0, own + 1)) + other->second;
					if (plan->mapOf(object).name.str() != wanted) { plan->cellMaps().moveToMap(object, Name::of(wanted)); }
				}
			}

			void copy(const std::string& name)
			{
				const Object* const known = plan->find(Name::of(name));
				if (known && known->name.str() == name) { return; }
				const Name its = Name::of(name.substr(0, name.rfind('.')));
				const Object* original = plan->find(its);
				if (!original)
				{
					// A group that has some from the start: any of those will do.
					const std::vector<Object>& all = plan->getCurrentObjects();
					const auto first = std::find_if(all.begin(), all.end(), [&](const Object& each) { return each.named(its) || each.name.str().starts_with(its.str() + "."); });
					if (first != all.end()) { original = &*first; }
				}
				if (!original) { throw std::runtime_error("the program has a '" + name + "', which the game has not"); }
				plan->spawnCopy(*original, Name::of(name));
				plan->settleSpawns();
			}

			// What is said of it, a word and its number: x 100, or middle.x 100
			// for where its middle goes.
			std::string spawnLine(const WrittenCommand& verb, const WrittenSpawn& own, const ValueEvaluator& worth)
			{
				if (own.random || own.free) { throw std::runtime_error("another program is not told to <spawn> at random"); }
				std::string line = lineOf("spawn", names->of(verb.object));
				if (!verb.into.empty()) { line += "\tinto\t" + verb.into.substr(verb.into.rfind('.') + 1); }
				const auto say = [&](const std::string& word, const std::optional<WrittenValue>& value)
				{
					if (!value) { return; }
					const bool isMiddle = value->kind == WrittenValue::Kind::Centered;
					line += "\t" + ((isMiddle ? "middle." : "") + word) + "\t" + wholeNumber(worth(isMiddle ? WrittenValue::expression(value->text) : *value));
				};
				say("count", own.count);
				say("member", own.member);
				say("x", own.positionX);
				say("y", own.positionY);
				say("velocity.x", own.velocityX);
				say("velocity.y", own.velocityY);
				say("column", own.column);
				say("row", own.row);
				return line;
			}

			std::string revealLine(const std::string& name, float count)
			{
				std::string line = lineOf("reveal", wholeNumber(count));
				for (const Object& object : plan->getCurrentObjects()) { if (object.named(Name::of(name))) { line += "\t" + nameOf(object); } }
				return line;
			}

			// "" when the state has no scenes.
			const std::string& sceneNow(const std::string& state)
			{
				const auto [its, isNew] = scenes.try_emplace(state);
				if (isNew && !plan->currentScene(Name::of(state)).empty()) { its->second = said("scene", state); }
				return its->second;
			}

			// Of a group, every one that is there; "" is no name, and stays one.
			template <typename Does>
			bool each(const std::string& name, Does does)
			{
				const Name wanted = Name::of(name);
				std::vector<std::string> all;
				for (const Object& object : plan->getCurrentObjects()) { if (object.named(wanted) && exists(object)) { all.push_back(nameOf(object)); } }
				if (all.empty()) { return does(names->of(name)); }
				return std::count_if(all.begin(), all.end(), does) == static_cast<std::ptrdiff_t>(all.size());
			}

			// By its place in the file: what is carried may be elsewhere by now.
			bool isInScene(const Object& object)
			{
				const std::string& scene = object.ownerScene.str();
				return scene.empty() || scene == sceneNow(scene.substr(0, scene.find('.')));
			}

			static std::vector<std::string> wordsOf(const std::string& line)
			{
				std::vector<std::string> all;
				std::istringstream words(line);
				for (std::string word; std::getline(words, word, '\t');) { all.push_back(word); }
				return all;
			}

			template <typename... Words>
			void told(const Words&... words)
			{
				tell(words...);
				knowsCopies = false;
			}

			// What the program calls it.
			const std::string& nameOf(const Object& object) { return names->of(object); }

			template <typename... Words>
			static std::string lineOf(const std::string& first, const Words&... others)
			{
				std::string line = first;
				((line += "\t" + others), ...);
				return line;
			}

			template <typename... Words>
			std::string answer(const Words&... words) { return answerTo(lineOf(words...)); }

			// Nothing has another answer until the program is told something.
			std::string answerTo(const std::string& line)
			{
				static const std::set<std::string> asks{ "cell", "colors", "copies", "drawn", "holder", "look", "maps", "mirrored", "names", "number", "places", "reads", "scene", "shown", "sounds", "state" };
				if (!asks.contains(line.substr(0, line.find('\t'))))
				{
					answered.clear();
					knowsPlaces = false;
					return ask(line);
				}
				const auto [its, isNew] = answered.try_emplace(line);
				if (isNew) { its->second = ask(line); }
				return its->second;
			}

			// The log has a line for each answer that is not the one it had
			// before; its steps are the frames played, which need none.
			std::string ask(const std::string& line)
			{
				std::string its = talk.ask(line);
				if (!log || line.starts_with("frame")) { return its; }
				const auto [last, isNew] = lastAnswers.try_emplace(line, its);
				const bool isDone = its == "yes" && !line.starts_with("shown") && !line.starts_with("mirrored");
				if (!isNew && !isDone && last->second == its) { return its; }
				last->second = its;
				std::string shown = line + ": " + its;
				std::replace(shown.begin(), shown.end(), '\t', ' ');
				log->note(shown);
				return its;
			}

			// Where everything is, in one answer: a test may want it of each of hundreds
			// of things, every frame. A program need not have this one.
			void learnPlaces()
			{
				if (knowsPlaces) { return; }
				knowsPlaces = true;
				const std::string all = answer("places");
				if (all == "?") { return; }
				for (const std::string& each : wordsOf(all))
				{
					std::istringstream words(each);
					std::string name;
					words >> name;
					for (const char* const number : { "x", "y", "width", "height" }) { words >> answered[lineOf("number", name, std::string(number))]; }
					words >> answered[lineOf("shown", name)];
				}
			}

			// As `answer`, of what it has to know.
			template <typename... Words>
			std::string said(const Words&... words)
			{
				std::string its = answer(words...);
				if (its == "?") { throw std::runtime_error("the program has no answer to: " + lineOf(words...)); }
				return its;
			}

			template <typename... Words>
			bool isSo(const Words&... words) { return said(words...) == "yes"; }

			template <typename... Words>
			void tell(const Words&... words) { said(words...); }

			Talk talk;
			Log* log{ nullptr };
			std::unordered_map<std::string, std::string> lastAnswers; // since the log began
			std::string gameFile;
			XmlBackend backend;
			std::unique_ptr<Game> plan;
			bool rowsBefore{ false };
			std::optional<PartNames> names;
			std::map<std::string, std::set<std::string>> there; // by the list each is in
			std::map<std::string, std::string> scenes; // by the state, that of now
			bool knowsCopies{ false };
			std::unordered_map<std::string, std::string> answered; // since it was last told something
			bool knowsPlaces{ false };
		};
	}

	std::unique_ptr<Played> playedBy(const std::string& program, const std::string& gameFile, XmlBackend backend)
	{
		return std::make_unique<PlayedBy>(program, gameFile, backend);
	}
}
