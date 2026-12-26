// playedhere.cpp
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026

#include "engine/played.h"

#include "audio/audio.h"
#include "engine/engine.h"
#include "engine/keys.h"
#include "game/game.h"
#include "load/xml.h"
#include "picture/color.h"
#include "play/executor.h"
#include "play/verbs.h"
#include "window/null.h"

#include <cmath>
#include <sstream>

namespace xge
{
	namespace
	{
		// A window nobody sees, over which a test's <point> moves the mouse and the sticks.
		class PointedWindow : public NullWindow
		{
		public:
			PointedWindow(const WindowDesc& desc, const Controls& pointed) : NullWindow(desc), at(pointed) {}
			Controls controls() override { return at; }

		private:
			const Controls& at;
		};

		// Sound nobody hears, noting the name of each sound begun.
		class HeardAudio : public NullAudio
		{
		public:
			explicit HeardAudio(std::set<std::string>& names) : heard(names) {}
			void play(const std::string& name) override { heard.insert(name); }
			void loop(const std::string& name) override { heard.insert(name); }

		private:
			std::set<std::string>& heard;
		};

		class PlayedHere : public Played
		{
		public:
			PlayedHere(std::string file, XmlBackend library) : gameFile(std::move(file)), backend(library) {}

			void begin(const MapRows& withRows, unsigned int) override
			{
				rows = withRows;
				heard.clear();
				open();
			}

			void restart() override
			{
				std::stringstream kept;
				game().saveKept(kept);
				open();
				game().loadKept(kept);
			}

			Game& game() override { return machine->game; }

			void press(const std::string& button) override { machine->engine.personPresses(keyCodeFromString(button)); }
			void release(const std::string& button) override { machine->engine.handleKeyReleased(keyCodeFromString(button)); }

			void point(float x, float y) override
			{
				pointed.pointerInside = true;
				pointed.pointerX = x;
				pointed.pointerY = y;
				machine->engine.handleControls(pointed);
			}

			void stick(const std::string& pad, float x, float y) override
			{
				Pad& its = pointed.pads[pad == "pad2" ? 1 : 0];
				its.x = x;
				its.y = y;
				machine->engine.handleControls(pointed);
			}

			void frame(float seconds) override
			{
				machine->engine.input();
				machine->engine.update(seconds);
			}

			bool setNumber(const Object& object, const std::string& variable, float value) override
			{
				return numberOf(game().parts(), object, variable) && game().setNumber(VariableName{ object.name, variable }, value);
			}

			bool setWord(const Object& object, const std::string& word) override { return game().giveWord(own(object), word); }
			bool lay(const Object& item, const Object& holder, const std::string& look) override { return game().holders().layItem(own(item), own(holder), Name::of(look)); }
			void takeOut(const Object& object) override { die(own(object), game().parts()); }

			bool run(const WrittenCommand& verb, const ValueEvaluator& worth) override
			{
				if (!machine->executor.run(makeCommand(verb, worth), Doer{})) { return false; }
				game().settleSpawns(); // what it made is there for the next step
				return true;
			}

			std::string state() override { return game().getCurrentState().name; }
			std::string scene(const std::string& state) override { return game().currentScene(Name::of(state)).str(); }

			std::set<std::string> sounds() override
			{
				std::set<std::string> all = heard;
				for (const SoundDesc& sound : game().getSounds())
				{
					if (game().sounds().playing(sound.name)) { all.insert(sound.name); }
				}
				return all;
			}

			void quiet() override { heard.clear(); }

			bool isKnown(const Object&) override { return true; }
			bool exists(const Object& object) override { return object.exists; }
			// Something the dark hides is not on the screen.
			bool isShown(const Object& object) override { return (game().isShown(object) || game().isStill(object)) && !object.dark.hidden; }

			std::optional<float> number(const Object& object, const std::string& variable) override
			{
				if (const std::optional<float> found = numberOf(game().parts(), object, variable)) { return found; }
				if (variable == "width") { return object.size.x; }
				if (variable == "height") { return object.size.y; }
				return std::nullopt;
			}

			float variable(const std::string& name) override { return game().getVariable(Name::of(name)); }
			std::string look(const Object& object) override { return object.lookName().str(); }

			std::optional<std::string> words(const Object& object) override
			{
				if (object.drawn.picture->kind != ShapeKind::Text) { return std::nullopt; }
				return object.drawn.picture->text;
			}

			std::string holder(const Object& object) override { return game().holders().whereIs(object).str(); }
			bool isMirrored(const Object& object) override { return object.mirror.flipped; }

			bool hasColor(const Object& object, const std::string& name) override
			{
				const Color color = colorFromName(name);
				if (!object.drawn.bitmap)
				{
					const Color its = colorFromName(object.drawn.picture->color.str());
					return its.r == color.r && its.g == color.g && its.b == color.b;
				}
				const Bitmap& picture = *object.drawn.bitmap;
				for (std::size_t at = 0; at + 3 < picture.rgba.size(); at += 4)
				{
					if (picture.rgba[at + 3] != 0 && picture.rgba[at] == color.r && picture.rgba[at + 1] == color.g && picture.rgba[at + 2] == color.b) { return true; }
				}
				return false;
			}

			std::pair<int, int> cell(const Object& object) override
			{
				return { static_cast<int>(std::lround(game().place(object).column)), static_cast<int>(std::lround(game().place(object).row)) };
			}

			std::vector<std::string> drawn() override
			{
				std::vector<std::string> names;
				for (const Object* object : drawingOrder(game().getCurrentObjects(), [&](const Object& of) { return of.exists && isShown(of); })) { names.push_back(object->name.str()); }
				return names;
			}

		private:
			// The game as it runs, all of it new for each play and each restart.
			struct Machine
			{
				explicit Machine(PlayedHere& play) :
					game(readGame(play.gameFile, play.backend, play.rows)),
					engine(game, std::make_unique<PointedWindow>(game.getWindowDesc(), play.pointed), std::make_unique<HeardAudio>(play.heard)),
					executor(game)
				{
					game.copyFrom(copiesOf(play.gameFile, play.backend, play.rows));
					// The engine only notes where the controls are the first time.
					engine.handleControls(Controls{});
				}

				Game game;
				Engine engine;
				CommandExecutor executor;
			};

			// Two pads are there from the start, their sticks at rest.
			void open()
			{
				pointed = Controls{};
				for (Pad& pad : pointed.pads) { pad.connected = true; }
				machine = std::make_unique<Machine>(*this);
				machine->engine.handleControls(pointed);
			}

			// The same one, to be changed.
			Object& own(const Object& object) { return *game().find(object.id); }

			std::string gameFile;
			XmlBackend backend;
			MapRows rows;
			Controls pointed;
			std::set<std::string> heard;
			std::unique_ptr<Machine> machine;
		};
	}

	std::unique_ptr<Played> playedHere(const std::string& gameFile, XmlBackend backend)
	{
		return std::make_unique<PlayedHere>(gameFile, backend);
	}
}
