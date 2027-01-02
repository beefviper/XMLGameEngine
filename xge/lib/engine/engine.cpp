// engine.cpp
// XML Game Engine
// author: beefviper
// date: Sept 28, 2026

#include "engine/engine.h"

#include "engine/folder.h"
#include "engine/work.h"
#include "game/random.h"
#include "game/warning.h"
#include "play/sums.h"
#include "play/ticks.h"
#include "window/view.h"

#include <algorithm>
#include <chrono>
#include <cmath>
#include <exception>
#include <filesystem>
#include <fstream>
#include <optional>
#include <random>
#include <sstream>
#include <stdexcept>
#include <thread>
#include <utility>

#if defined(_WIN32)
#ifndef NOMINMAX
#define NOMINMAX
#endif
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#include <timeapi.h>
#if defined(_MSC_VER)
#pragma comment(lib, "winmm.lib")
#endif
#endif

namespace xge
{
	namespace
	{
		thread_local EngineWatcher* watching = nullptr;

		// Windows wakes a sleep on its own tick, 15.6 ms, unless a program
		// asks for 1 ms while it runs: a frame of a 60 a second game would
		// often wait two ticks.
		struct FineSleep
		{
#if defined(_WIN32)
			FineSleep() { timeBeginPeriod(1); }
			~FineSleep() { timeEndPeriod(1); }
			FineSleep(const FineSleep&) = delete;
			FineSleep& operator=(const FineSleep&) = delete;
#endif
		};

		double millisecondsOf(std::chrono::steady_clock::duration time) { return std::chrono::duration<double, std::milli>(time).count(); }

		// Sleeping wakes late by a few milliseconds on some systems (Windows
		// wakes on its own tick), so the last of the wait is spent yielding.
		void waitFor(std::chrono::steady_clock::duration time)
		{
			const auto until = std::chrono::steady_clock::now() + time;
			const auto margin = std::chrono::milliseconds(2);
			if (time > margin) { std::this_thread::sleep_for(time - margin); }
			while (std::chrono::steady_clock::now() < until) { std::this_thread::yield(); }
		}
	}

	Engine::Engine(Game& gameToRun, std::unique_ptr<Window> newWindow, std::unique_ptr<Audio> newAudio) :
		game(gameToRun),
		commandExecutor(gameToRun),
		window(std::move(newWindow)),
		audio(newAudio ? std::move(newAudio) : std::make_unique<NullAudio>())
	{
		StepClock clock(game.loadSteps());
		this->audio->load(game.getSounds(), game.resources());
		clock.done("load its sounds");

		// The window makes every object's picture, at its own scale; the
		// pictures are drawn again at its size once a resize settles (render).
		this->window->usePictures(game.resources());
		this->window->init(game.getCurrentObjects());
		settledFit = SettledFit(this->window->pictureScale());
		clock.done("give the window its pictures");

		game.setCurrentState(0);
		syncedStateChanges = game.stateChangeCount();

		// A player's game put away mid-move stops moving; the keys stay down,
		// and the next state picks up the ones it binds (syncHeldKeysToState).
		game.onTurnPutAway([this] { stopHeldCommands(); });

		watcher = watching;
		if (watcher) { watcher->began(game); }
	}

	EngineWatcher* Engine::watchedBy(EngineWatcher* told) noexcept
	{
		return std::exchange(watching, told);
	}

	void Engine::replaceWindow(const std::function<std::unique_ptr<Window>()>& create)
	{
		window.reset();
		window = create();

		window->usePictures(game.resources());
		window->init(game.getCurrentObjects());
		finished.drawn.visualDirty = true;
		settledFit = SettledFit(window->pictureScale());
	}

	void Engine::replaceAudio(const std::function<std::unique_ptr<Audio>()>& create)
	{
		audio.reset();
		playingLoops.clear();

		try
		{
			audio = create();
		}
		catch (...)
		{
			audio = std::make_unique<NullAudio>();
			throw;
		}

		if (!audio)
		{
			audio = std::make_unique<NullAudio>();
		}

		audio->load(game.getSounds(), game.resources());
	}

	void Engine::silence(void)
	{
		audio->stopAll();

		// Started again by the next update() if the game still wants them.
		playingLoops.clear();
	}

	void Engine::tellSound(Did did, const std::string& name) const
	{
		if (game.isHeard()) { game.tell({ Topic::Sound, did, Name::of(name) }); }
	}

	void Engine::tellKey(Did did, KeyCode key) const
	{
		if (!game.isHeard()) { return; }
		game.tell({ Topic::Key, did, Name::of(keyCodeToString(key)), Name::of(computerPressing ? "the computer" : demoPlaying || replaying ? "a recording" : "a player") });
	}

	void Engine::playRequestedSounds(void)
	{
		for (const std::string& name : game.sounds().takeSilenced())
		{
			audio->stop(name);
			playingLoops.erase(name);
			tellSound(Did::Stopped, name);
		}

		std::erase_if(playingLoops, [&](const std::string& name)
			{
				if (game.sounds().playing(name)) { return false; }
				audio->stop(name);
				tellSound(Did::Stopped, name);
				return true;
			});
		const auto start = [&](const std::string& name) { if (playingLoops.insert(name).second) { audio->loop(name); tellSound(Did::Looped, name); } };
		for (const std::string& name : game.sounds().looping()) { start(name); }
		if (const std::string* const music = game.sounds().music()) { start(*music); }

		for (const auto& [name, where] : game.soundPans())
		{
			audio->pan(name, where);
		}
		for (const std::string& name : game.sounds().takeRequests())
		{
			audio->play(name);
			tellSound(Did::Played, name);
		}

		audio->update();
	}

	void Engine::requireWindow(void) const
	{
		// Only after a replaceWindow() whose `create` threw.
		if (!window)
		{
			throw std::logic_error("the engine has no window: the last one asked for could not be made");
		}
	}

	bool Engine::isWindowOpen(void) const
	{
		return window && window->isOpen();
	}

	void Engine::run(void)
	{
		using Clock = std::chrono::steady_clock;
		[[maybe_unused]] const FineSleep fineSleep;

		// A computer thinks beside the game, which goes on being drawn.
		game.thinkInBackground(true);

		// <framerate> is the most frames a second: a frame waits until its
		// time has passed.
		const Clock::duration shortest = std::chrono::duration_cast<Clock::duration>(
			std::chrono::duration<double>(1.0 / std::max(1, mostFrames > 0 ? mostFrames : game.getWindowDesc().framerate)));

		Clock::time_point last = Clock::now();
		while (isWindowOpen())
		{
			const Clock::time_point now = Clock::now();
			if (now - last < shortest)
			{
				waitFor(shortest - (now - last));
				continue;
			}

			const float seconds = std::min(std::chrono::duration<float>(now - last).count(), kLongestStep);
			last = now;
			const double windowBefore = windowTime;
			input();
			update(seconds);
			if (!isWindowOpen()) { break; }

			const Clock::time_point stepped = Clock::now();
			const std::size_t texturesBefore = window->texturesMade();
			render();
			const double windowTook = windowTime - windowBefore;
			noteTiming(seconds, { millisecondsOf(stepped - now) - windowTook, windowTook, millisecondsOf(Clock::now() - stepped), window->texturesMade() - texturesBefore });
		}
	}

	void Engine::noteTiming(float seconds, const SlowFrame& frame)
	{
		++timed.frames;
		timed.seconds += static_cast<double>(seconds);
		timed.stepping += frame.playing;
		timed.longestStep = std::max(timed.longestStep, frame.playing);
		timed.windowing += frame.window;
		timed.longestWindow = std::max(timed.longestWindow, frame.window);
		timed.drawing += frame.drawing;

		// Twice as long as a frame may take: one a player sees.
		const double most = 2000.0 / std::max(1, mostFrames > 0 ? mostFrames : game.getWindowDesc().framerate);
		if (game.isHeard() && frame.playing + frame.window + frame.drawing > most)
		{
			Event slow{ Topic::Speed, Did::Slow };
			slow.slow = &frame;
			game.tell(slow);
		}
	}

	template <typename Ask>
	auto Engine::onWindow(Ask&& ask)
	{
		const auto asked = std::chrono::steady_clock::now();
		auto answer = ask();
		windowTime += millisecondsOf(std::chrono::steady_clock::now() - asked);
		return answer;
	}

	void Engine::input(void)
	{
		requireWindow();
		const Measuring measuring(measured, Stage::Keys);

		auto events = std::move(pumpedKeys);
		pumpedKeys.clear();

		for (const auto& event : onWindow([&] { return window->pollEvents(); }))
		{
			events.push_back(event);
		}

		// A key pressed while the demo plays ends it, and is not played.
		if (demoPlaying && std::any_of(events.begin(), events.end(), [](const auto& event) { return event.pressed; }))
		{
			stopDemo();
			events.clear();
		}

		// A recording's keys are pressed by update(), each at its own time.
		if (!demoPlaying)
		{
			typedBeside = true;
			for (const KeyChange& event : events)
			{
				if (event.typed != '\0') { handleTyped(event.typed); }
				else if (event.pressed) { handleKeyPressed(event.key); }
				else { handleKeyReleased(event.key); }
			}
			typedBeside = false;
		}
		handleControls(onWindow([&] { return window->controls(); }));
	}

	void Engine::update(float seconds)
	{
		{
			const Measuring measuring(measured, Stage::Rest);
			playFor(seconds);
		}
		if (measured) { measured->endFrame(); }
	}

	void Engine::playFor(float seconds)
	{
		requireWindow();
		if (game.timeBy().method == TimeWay::Method::Passed)
		{
			playStep(seconds);
			return;
		}
		const bool between = game.timeBy().between;
		ticksLeft.pass(static_cast<double>(seconds));
		double tick = 1.0 / game.ticksASecond();
		while (ticksLeft.take(tick, between))
		{
			if (between) { rememberPlaces(); }
			playStep(static_cast<float>(tick));
			tick = 1.0 / game.ticksASecond();
			if (game.timeBy().method == TimeWay::Method::Frames)
			{
				ticksLeft.forgive(tick);
				break;
			}
		}
	}

	void Engine::playStep(float seconds)
	{
		const UsingSums bySums(game.sumsBy());
		game.tellStep(seconds);
		game.asking().passed(seconds, [&](KeyCode key) { return heldKeys.isDown(key); });
		game.menus().passed(seconds, [&](KeyCode key) { return heldKeys.isDown(key); });
		game.talks().passed(commandExecutor);
		if (demoPlaying) { playRecording(demoPlayback, seconds); }
		else if (replaying) { playRecording(replayPlayback, seconds); }
		else { step(seconds); }

		if (recording && !demoPlaying)
		{
			recordedSoFar.seconds += static_cast<double>(seconds);
		}
		if (demoPlaying && demoPlayback.seconds >= game.getDemo().seconds)
		{
			stopDemo();
		}
		if (game.takeFullscreenRequest()) { onWindow([&] { window->toggleFullscreen(); return true; }); }
		if (game.takeDemoRequest() && !demoPlaying && game.getDemo().recorded)
		{
			startDemo();
		}
	}

	void Engine::playRecording(Playback& playback, float seconds)
	{
		constexpr double halfMillisecond = 0.0005;
		const std::vector<DemoKey>& keys = playback.demo->keys;
		const double end = playback.seconds + static_cast<double>(seconds);
		while (playback.next < keys.size() && keys[playback.next].seconds < end - halfMillisecond)
		{
			const DemoKey& key = keys[playback.next];
			// A tick is never cut: its keys are pressed as it begins.
			if (key.seconds - playback.seconds > halfMillisecond && game.timeBy().method == TimeWay::Method::Passed)
			{
				step(static_cast<float>(key.seconds - playback.seconds));
				playback.seconds = key.seconds;
			}
			const KeyCode code = keyCodeFromString(key.button);
			if (key.pressed) { handleKeyPressed(code); }
			else { handleKeyReleased(code); }
			++playback.next;
		}
		if (end - playback.seconds > 0) { step(static_cast<float>(end - playback.seconds)); }
		playback.seconds = end;
	}

	void Engine::step(float seconds)
	{
		game.beginStep(seconds);

		// The computer presses as a player would, by the time that passed;
		// keys held go on adding by it too. One that looks ahead first
		// tries its choices (not while it is itself a try).
		{
			const Timed thinking(Stage::Computer);
			if (!trying) { lookAhead(seconds); }
			playComputer(seconds);
		}
		playHeldKeys();

		game.updateObjects(seconds);

		// A <condition> can change the state during updateObjects.
		syncHeldKeysToState();

		// Keys, collisions and conditions have all had their say. A try is
		// not heard, and keeps nothing.
		if (trying) { return; }
		playRequestedSounds();

		// A new game: what the last one left to keep is written down (not
		// what a demo did).
		if (!keptFile.empty() && !demoPlaying && game.resetCount() != keptResets)
		{
			keptResets = game.resetCount();
			writeKept();
		}
	}

	void Engine::record(void)
	{
		record(std::random_device{}());
	}

	void Engine::record(unsigned int seed)
	{
		recordedSoFar = WrittenDemo{};
		recordedSoFar.recorded = true;
		recordedSoFar.seed = seed;
		game.startRandom(recordedSoFar.seed);
		game.resetAll();
		recording = true;
	}

	void Engine::replay(const WrittenDemo& demo)
	{
		replayed = demo;
		replaying = true;
		replayPlayback = Playback{ &replayed };
		game.startRandom(demo.seed);
		game.resetAll();
	}

	WrittenDemo Engine::recorded(void) const
	{
		return recordedSoFar;
	}

	void Engine::releaseHeldKeys(void)
	{
		for (std::size_t key = 0; key < static_cast<std::size_t>(KeyCode::Count); ++key)
		{
			if (heldKeys.isDown(static_cast<KeyCode>(key)))
			{
				letGo(static_cast<KeyCode>(key));
			}
		}
		computerHeld.clear();
		personHolds = {};
	}

	void Engine::startDemo(void)
	{
		releaseHeldKeys();
		std::ostringstream kept;
		game.saveKept(kept);
		keptBeforeDemo = kept.str();

		demoPlaying = true;
		demoPlayback = Playback{ &game.getDemo() };
		game.startRandom(game.getDemo().seed);
		game.resetAll();
	}

	void Engine::stopDemo(void)
	{
		releaseHeldKeys();
		demoPlaying = false;
		game.startRandom(newRandomSeed());
		game.resetAll();
		std::istringstream kept(keptBeforeDemo);
		game.loadKept(kept);
		keptResets = game.resetCount();
	}

	Engine::~Engine()
	{
		if (watcher) { watcher->ends(game); }
		game.onTurnPutAway({});

		// Closed while the demo plays: what was kept before it is what lasts.
		if (demoPlaying)
		{
			std::istringstream kept(keptBeforeDemo);
			game.loadKept(kept);
		}
		writeKept();
	}

	void Engine::keepIn(const std::string& file)
	{
		if (!game.keepsAnything())
		{
			return;
		}
		keptFile = file;
		keptResets = game.resetCount();
		std::ifstream in(file);
		if (in)
		{
			game.loadKept(in);
		}
	}

	void Engine::writeKept(void) const
	{
		if (keptFile.empty())
		{
			return;
		}

		try
		{
			const std::filesystem::path path{ keptFile };
			if (path.has_parent_path()) { std::filesystem::create_directories(path.parent_path()); }
			std::ostringstream kept;
			game.saveKept(kept);
			replaceFile(path, kept.str());
		}
		catch (const std::exception& error)
		{
			warn("what the game keeps was not saved: ", error.what());
		}
	}

	void Engine::pump(void)
	{
		requireWindow();

		// A key let go meanwhile is let go; one pressed is not pressed.
		for (const auto& event : window->pollEvents())
		{
			if (!event.pressed && event.typed == '\0') { pumpedKeys.push_back(event); }
		}
	}

	void Engine::render(void)
	{
		requireWindow();

		// Text and shapes drawn again, sharp, at the window's size once it
		// has held still after a resize.
		const double now = std::chrono::duration<double>(std::chrono::steady_clock::now().time_since_epoch()).count();
		if (const std::optional<float> scale = settledFit.update(window->fit(), now)) { window->setPictureScale(*scale); }

		const BetweenTicks between(*this);
		if (game.drawnBy() != DrawWay::Hardware)
		{
			renderOwn();
			return;
		}
		if (drawing)
		{
			drawing.reset();
			for (Object& object : game.getCurrentObjects()) { object.drawn.visualDirty = true; }
		}
		drawGame(*window, game);
	}

	static float speedOf(const Object& object) noexcept
	{
		const Vector2f goes = object.velocity + object.riding;
		return std::hypot(goes.x, goes.y);
	}

	void Engine::rememberPlaces()
	{
		placesBefore.clear();
		for (const Object& object : game.getCurrentObjects()) { placesBefore[object.id.index] = { object.id, object.position, speedOf(object) }; }
	}

	Engine::BetweenTicks::BetweenTicks(Engine& engine)
	{
		if (!engine.game.timeBy().between || engine.placesBefore.empty()) { return; }
		const double tick = 1.0 / engine.game.ticksASecond();
		const float still = 1.0f - engine.ticksLeft.shareOf(tick);
		for (Object& object : engine.game.getCurrentObjects())
		{
			const auto was = engine.placesBefore.find(object.id.index);
			if (was == engine.placesBefore.end() || was->second.id != object.id || was->second.place == object.position) { continue; }
			// Put somewhere, not gone there: a hop, a side of the window to the other.
			const Vector2f went = object.position - was->second.place;
			const float furthest = std::max(was->second.speed, speedOf(object)) * static_cast<float>(tick) * 1.5f + 1.0f;
			if (std::hypot(went.x, went.y) > furthest) { continue; }
			moved.emplace_back(&object, object.position);
			object.position = object.position - went * still;
		}
	}

	Engine::BetweenTicks::~BetweenTicks()
	{
		for (const auto& [object, place] : moved) { object->position = place; }
	}

	// The frame drawn into a picture of the game's own size, which the window
	// shows, stretched over all of it.
	void Engine::renderOwn()
	{
		{
			const Measuring measuring(measured, Stage::Drawing);
			if (!drawing)
			{
				WindowDesc desc = game.getWindowDesc();
				desc.scale = 1;
				drawing = std::make_unique<PictureWindow>(desc);
				drawing->usePictures(game.resources());
				finished.name = Name::of("the screen");
				finished.drawn.picture.edit().kind = ShapeKind::Line;
			}
			drawing->painter().drawBy(game.drawnBy());
			limit(*drawing, game);
			drawGame(*drawing, game);
			countWork(Deed::Drawn, drawing->painter().pixelsDrawn());
		}
		if (!finished.drawn.bitmap || drawing->painter().pixelsDrawn() > 0)
		{
			game.resources().redraw(finished.drawn.bitmap, [&](Bitmap& bitmap) { bitmap = drawing->painter().picture(); });
			finished.drawn.visualDirty = true;
		}
		window->clear("black");
		window->draw(finished);
		window->display();
	}

	void Engine::playComputer(float seconds)
	{
		std::set<KeyCode>& wanted = computerWants;
		std::set<KeyCode>& taps = computerTaps;
		game.computerButtons(wanted, taps, seconds);
		if (trying) { wanted.insert(tryKeys.begin(), tryKeys.end()); }
		else if (ahead.computer && !ahead.choices.empty()) { wanted.insert(ahead.choices[ahead.chosen].begin(), ahead.choices[ahead.chosen].end()); }
		computerPressing = true;
		game.players().pressingForComputer(true);
		for (const KeyCode key : computerHeld)
		{
			if (!wanted.count(key)) { handleKeyReleased(key); }
		}
		for (const KeyCode key : wanted)
		{
			if (!computerHeld.count(key)) { handleKeyPressed(key); }
		}
		for (const KeyCode key : taps)
		{
			if (wanted.count(key) || computerHeld.count(key)) { continue; }
			handleKeyPressed(key);
			handleKeyReleased(key);
		}
		computerPressing = false;
		game.players().pressingForComputer(false);
		computerHeld.swap(wanted);
	}

	void Engine::personPresses(KeyCode key)
	{
		if (demoPlaying) { stopDemo(); }
		else { handleKeyPressed(key); }
	}

	void Engine::handleKeyPressed(KeyCode key)
	{
		const UsingSums bySums(game.sumsBy());
		const auto index = static_cast<std::size_t>(key);

		const bool asks = !computerPressing && game.asking().asked() != nullptr;
		const bool heldBack = asks && typedBeside && characterOf(key, false) != '\0' && !game.asking().turning();
		if (recording && !demoPlaying && !trying && !heldBack && (!computerPressing || recordsComputer))
		{
			recordedSoFar.keys.push_back({ keyCodeToString(key), true, recordedSoFar.seconds });
		}
		unrecorded[index] = heldBack;
		typingFor = asks;

		// A seat's key is its player's alone: a person's, or the computer's.
		if (!asks && !game.seatAnswers(key, computerPressing))
		{
			return;
		}

		// Held keys repeat as press events on some backends; only the first
		// one counts.
		if (!computerPressing && !personHolds.press(key)) { return; }
		if (computerPressing) { takeFromPerson(key); }
		if (!heldKeys.press(key))
		{
			return;
		}
		tellKey(Did::Pressed, key);
		if (computerPressing) { pressedByComputer.insert(key); }
		if (asks && askedKey(key)) { return; }
		if (!asks && !computerPressing && (talkKey(key) || menuKey(key))) { return; }
		if (!computerPressing) { game.asking().playedBy(key); }
		pressedInState[index] = game.stateChangeCount();
		game.typedLetter = key >= KeyCode::A && key <= KeyCode::Z ? static_cast<char>('A' + (static_cast<int>(key) - static_cast<int>(KeyCode::A))) : '\0';

		// The commands are copied out before any runs: a command run below
		// (<push state="paused" />, <pop />) pushes or pops the state stack.
		const State& state = game.getCurrentState();
		const auto binding = state.input.find(key);
		if (binding == state.input.end())
		{
			return;
		}

		heldCommands[index] = binding->second;
		runAsPress(heldCommands[index]);

		syncHeldKeysToState();
	}

	// A key pressed while a word is being typed: the word's, or still the
	// game's (F1, Escape).
	bool Engine::askedKey(KeyCode key)
	{
		Object* const object = game.asking().asked();
		const bool shifted = heldKeys.isDown(KeyCode::LShift) || heldKeys.isDown(KeyCode::RShift);
		const Asking::Took took = game.asking().press(key, !typedBeside, shifted);
		if (took == Asking::Took::Nothing) { return false; }
		// Nothing of the game's starts with it, now or when it is let go.
		const auto index = static_cast<std::size_t>(key);
		pressedInState[index] = kNoState;
		heldCommands[index].clear();
		if (took == Asking::Took::Done && object->kind->action.count(Object::entryDone) != 0)
		{
			const std::vector<Command> done = object->kind->action[Object::entryDone];
			runAsPress(done);
			syncHeldKeysToState();
		}
		return true;
	}

	// A key that reads on in the talk that is on now.
	bool Engine::talkKey(KeyCode key)
	{
		if (!Menus::isYes(key) && key != KeyCode::MouseLeft) { return false; }
		if (!game.talks().isReadOnNow()) { return false; }
		game.asking().playedBy(key);
		const auto index = static_cast<std::size_t>(key);
		pressedInState[index] = kNoState;
		heldCommands[index].clear();
		game.undoing().pressBegins();
		game.talks().readOn(commandExecutor);
		game.undoing().pressEnds();
		syncHeldKeysToState();
		return true;
	}

	// A key of the menu that listens now: the mark moved, a number stepped or
	// a choice made.
	bool Engine::menuKey(KeyCode key)
	{
		const Menus::Took took = game.menus().press(key);
		if (!took.key) { return false; }
		game.asking().playedBy(key);
		const auto index = static_cast<std::size_t>(key);
		pressedInState[index] = kNoState;
		heldCommands[index].clear();
		if (took.chosen && took.chosen->kind->action.count(Object::choiceChosen) != 0)
		{
			const std::vector<Command> chosen = took.chosen->kind->action[Object::choiceChosen];
			const Things::Choosing about(game.things(), *took.chosen);
			runAsPress(chosen);
			syncHeldKeysToState();
		}
		if (took.chosen && game.talks().isOffering(*took.chosen))
		{
			game.undoing().pressBegins();
			game.talks().answer(*took.chosen, commandExecutor);
			game.undoing().pressEnds();
			syncHeldKeysToState();
		}
		return true;
	}

	// A character a window typed, after the key it came by: for the word,
	// unless that key was the game's (the N that asked for a name).
	void Engine::handleTyped(char character)
	{
		if (!typingFor || !game.asking().asked() || !game.asking().isTyping()) { return; }
		if (const std::optional<KeyCode> key = keyTyping(character); key && recording && !trying)
		{
			const bool capital = character >= 'A' && character <= 'Z';
			const auto record = [&](KeyCode each, bool pressed) { recordedSoFar.keys.push_back({ keyCodeToString(each), pressed, recordedSoFar.seconds }); };
			if (capital) { record(KeyCode::LShift, true); }
			record(*key, true);
			record(*key, false);
			if (capital) { record(KeyCode::LShift, false); }
		}
		game.asking().type(character);
	}

	void Engine::handleKeyReleased(KeyCode key)
	{
		const UsingSums bySums(game.sumsBy());
		if (!computerPressing) { personHolds.release(key); }
		// Only whoever pressed a key lets it go.
		if (heldKeys.isDown(key) && pressedByComputer.contains(key) != computerPressing) { return; }
		letGo(key);
	}

	void Engine::takeFromPerson(KeyCode key)
	{
		if (!heldKeys.isDown(key) || pressedByComputer.contains(key)) { return; }
		computerPressing = false;
		game.players().pressingForComputer(false);
		stopKey(key);
		computerPressing = true;
		game.players().pressingForComputer(true);
	}

	void Engine::letGo(KeyCode key)
	{
		const auto index = static_cast<std::size_t>(key);
		const bool wasDown = stopKey(key);

		// on="release": once, for a press made in this state. A copy, as a
		// command run may push or pop the state.
		if (wasDown && pressedInState[index] == game.stateChangeCount())
		{
			const auto& letGo = game.getCurrentState().letGo;
			if (const auto binding = letGo.find(key); binding != letGo.end())
			{
				const std::vector<Command> once = binding->second;
				runAsPress(once);
			}
		}

		syncHeldKeysToState();
	}

	bool Engine::stopKey(KeyCode key)
	{
		const auto index = static_cast<std::size_t>(key);

		const bool wasDown = heldKeys.isDown(key);
		if (recording && !demoPlaying && !trying && (!computerPressing || recordsComputer) && wasDown && !unrecorded[index])
		{
			recordedSoFar.keys.push_back({ keyCodeToString(key), false, recordedSoFar.seconds });
		}

		if (wasDown) { tellKey(Did::Released, key); }
		heldKeys.release(key);
		pressedByComputer.erase(key);

		// Release exactly what this key's press started, even if the state has
		// changed since (see heldCommands in engine/engine.h). A key that ran nothing
		// when pressed has nothing to release.
		const std::vector<Command> commands = std::move(heldCommands[index]);
		heldCommands[index].clear();

		for (const auto& command : commands)
		{
			commandExecutor.executeInput(command, false);
		}

		// An action is held for as long as any one of its keys is down:
		// letting go of A while Left is still held (both move left) must not
		// stop it.
		for (std::size_t other = 0; other < heldCommands.size(); ++other)
		{
			if (other == index || !heldKeys.isDown(static_cast<KeyCode>(other)))
			{
				continue;
			}

			for (const auto& command : heldCommands[other])
			{
				commandExecutor.executeHeldInput(command);
			}
		}

		return wasDown;
	}

	void Engine::runAsPress(const std::vector<Command>& commands)
	{
		game.cellMaps().pressBegins();
		game.undoing().pressBegins();
		runPress(commands);
		game.undoing().pressEnds();
	}

	void Engine::runPress(const std::vector<Command>& commands)
	{
		game.takeTurnStop();
		// A <trigger from=> answers the look its object had when the key
		// was pressed: one trigger's action changing the look (red's turn
		// over, yellow's begun) does not let a later one of the same press
		// answer the new look as well.
		std::vector<bool> answers;
		answers.reserve(commands.size());
		for (const auto& command : commands)
		{
			const auto* trigger = std::get_if<CmdTriggerAction>(&shapeOf(command));
			bool answer = true;
			if (trigger && !trigger->from.empty())
			{
				const Object& object = game.object(trigger->object);
				if (object.name == trigger->object || !object.inGroup(trigger->object)) { answer = object.lookName() == trigger->from; }
			}
			answers.push_back(answer);
		}
		for (std::size_t i = 0; i < commands.size(); ++i)
		{
			const auto* trigger = std::get_if<CmdTriggerAction>(&shapeOf(commands[i]));
			const std::size_t otherwise = trigger ? static_cast<std::size_t>(trigger->otherwise) : 0;
			if (!answers[i]) { i += otherwise; continue; }
			if (!commandExecutor.executeInput(commands[i], true) || game.takeTurnStop()) { break; }
			// A trigger's <otherwise>: the commands after it, only when its action was refused.
			if (otherwise > 0 && !commandExecutor.triggerRefused()) { i += otherwise; }
		}
	}

	void Engine::playHeldKeys(void)
	{
		if (game.getCurrentState().holding.empty()) { return; }

		const unsigned long now = game.stateChangeCount();
		std::optional<KeyCode> last;
		while (game.stateChangeCount() == now)
		{
			const auto& holding = game.getCurrentState().holding;
			const auto next = last ? holding.upper_bound(*last) : holding.begin();
			if (next == holding.end()) { break; }
			last = next->first;
			if (!heldKeys.isDown(*last) || pressedInState[static_cast<std::size_t>(*last)] != now) { continue; }

			// Copied, as a command run may leave the state they are in.
			holdRunning = next->second;
			// Held for this step: what it adds goes by the time passed.
			commandExecutor.heldShare = game.stepTime();
			runAsPress(holdRunning);
			commandExecutor.heldShare = 1.0f;
		}
		syncHeldKeysToState();
	}

	void Engine::handleControls(const Controls& controls)
	{
		const UsingSums bySums(game.sumsBy());
		// A pad's buttons as keys: its d-pad and its left stick pushed past
		// halfway are one set of directions, its right stick another.
		std::array<std::array<bool, padButtonCount>, padCount> padDown{};
		for (std::size_t pad = 0; pad < padCount; ++pad)
		{
			const Pad& now = controls.pads[pad];
			if (!now.connected) { continue; }
			padDown[pad] = now.buttons;
			constexpr float half = 0.5f;
			const auto push = [&](PadButton button, bool pushed)
			{
				bool& down = padDown[pad][static_cast<std::size_t>(button)];
				down = down || pushed;
			};
			push(PadButton::Up, now.y < -half);
			push(PadButton::Down, now.y > half);
			push(PadButton::Left, now.x < -half);
			push(PadButton::Right, now.x > half);
			push(PadButton::Up2, now.y2 < -half);
			push(PadButton::Down2, now.y2 > half);
			push(PadButton::Left2, now.x2 < -half);
			push(PadButton::Right2, now.x2 > half);
		}

		// Where each control is, 0 to 1 across the window; -1 when it is not
		// there. The mouse is there only over the playfield: the game's own
		// pixels, not a title bar, a menu or the bars beside the picture.
		const WindowDesc& desc = game.getWindowDesc();
		const bool onField = controls.pointerInside && controls.pointerX >= 0.0f && controls.pointerY >= 0.0f
			&& controls.pointerX < desc.width && controls.pointerY < desc.height;
		std::array<float, axisCount> axes{};
		axes.fill(-1.0f);
		if (onField)
		{
			// Under a map's <view>, the place on the flat map that is seen there.
			const Vector2f pointed{ controls.pointerX, controls.pointerY };
			const std::optional<SeenGround> ground = game.views().seen(game);
			const Vector2f place = ground ? ground->onGround(pointed) : pointed;
			game.pointerOnScreen = { pointed.x / desc.width, pointed.y / desc.height };
			axes[static_cast<std::size_t>(Axis::MouseX)] = std::clamp(place.x / desc.width, 0.0f, 1.0f);
			axes[static_cast<std::size_t>(Axis::MouseY)] = std::clamp(place.y / desc.height, 0.0f, 1.0f);
		}
		for (std::size_t pad = 0; pad < padCount; ++pad)
		{
			const Pad& now = controls.pads[pad];
			if (!now.connected) { continue; }
			axes[static_cast<std::size_t>(pad == 0 ? Axis::Pad1X : Axis::Pad2X)] = std::clamp((now.x + 1.0f) * 0.5f, 0.0f, 1.0f);
			axes[static_cast<std::size_t>(pad == 0 ? Axis::Pad1Y : Axis::Pad2Y)] = std::clamp((now.y + 1.0f) * 0.5f, 0.0f, 1.0f);
		}

		if (!controlsSeen)
		{
			controlsSeen = true;
			lastControls = controls;
			lastPadDown = padDown;
			lastAxes = axes;
			return;
		}

		// A button of the mouse or a pad ends the demo as a key does, and is
		// not played.
		if (demoPlaying)
		{
			bool pressed = false;
			for (std::size_t button = 0; button < controls.mouse.size(); ++button) { pressed = pressed || (onField && controls.mouse[button] && !lastControls.mouse[button]); }
			for (std::size_t pad = 0; pad < padCount; ++pad)
			{
				for (std::size_t button = 0; button < padButtonCount; ++button) { pressed = pressed || (padDown[pad][button] && !lastPadDown[pad][button]); }
			}
			if (pressed) { stopDemo(); }
			lastControls = controls;
			lastPadDown = padDown;
			lastAxes = axes;
			return;
		}

		// A mouse button is pressed for the game only when it goes down over
		// the playfield (held down and moved onto it is no press), and let go
		// only when it was pressed so: a click on the title bar, a menu or a
		// bar beside the picture does nothing.
		for (std::size_t button = 0; button < controls.mouse.size(); ++button)
		{
			const auto key = static_cast<KeyCode>(static_cast<std::size_t>(KeyCode::MouseLeft) + button);
			if (controls.mouse[button] && !lastControls.mouse[button] && onField && !mouseDown[button])
			{
				mouseDown[button] = true;
				handleKeyPressed(key);
			}
			else if (!controls.mouse[button] && mouseDown[button])
			{
				mouseDown[button] = false;
				handleKeyReleased(key);
			}
		}
		for (std::size_t pad = 0; pad < padCount; ++pad)
		{
			for (std::size_t button = 0; button < padButtonCount; ++button)
			{
				if (padDown[pad][button] == lastPadDown[pad][button]) { continue; }
				const KeyCode key = padKey(pad, static_cast<PadButton>(button));
				if (padDown[pad][button]) { handleKeyPressed(key); }
				else { handleKeyReleased(key); }
			}
		}
		lastControls = controls;
		lastPadDown = padDown;

		// A control runs its binding when it has moved (or come back), so a
		// mouse left resting lets the keys move the same object.
		const std::array<float, axisCount> before = lastAxes;
		lastAxes = axes;
		// A copy of the bindings (usually none), not a reference into the
		// state: a command may push or pop it.
		const auto bindings = game.getCurrentState().axes;
		for (const auto& [axis, commands] : bindings)
		{
			const auto index = static_cast<std::size_t>(axis);
			constexpr float still = 0.0005f;
			if (axes[index] < 0.0f || std::abs(axes[index] - before[index]) < still)
			{
				continue;
			}
			if (!game.seatAnswers(axis)) { continue; }
			for (const auto& command : commands)
			{
				commandExecutor.executeAxis(command, axis, axes[index]);
			}
		}
	}

	void Engine::syncHeldKeysToState()
	{
		const std::vector<ObjectId> letGoOf = game.takeLetGo();
		if (game.stateChangeCount() == syncedStateChanges)
		{
			if (!letGoOf.empty()) { holdAgain(letGoOf); }
			return;
		}

		syncedStateChanges = game.stateChangeCount();

		// Everything the old state had running stops first...
		stopHeldCommands();

		// ...then the new state's continuous bindings start for the keys that
		// are still down.
		const State state = game.getCurrentState();
		for (const auto& [key, commands] : state.input)
		{
			if (!heldKeys.isDown(key))
			{
				continue;
			}

			const auto index = static_cast<std::size_t>(key);
			for (const auto& command : commands)
			{
				if (commandExecutor.executeHeldInput(command))
				{
					heldCommands[index].push_back(command);
				}
			}
		}
	}

	void Engine::holdAgain(const std::vector<ObjectId>& objects)
	{
		for (std::size_t key = 0; key < heldCommands.size(); ++key)
		{
			if (!heldKeys.isDown(static_cast<KeyCode>(key))) { continue; }
			for (const auto& command : heldCommands[key])
			{
				const auto* trigger = std::get_if<CmdTriggerAction>(&shapeOf(command));
				if (!trigger || std::find(objects.begin(), objects.end(), game.object(trigger->object).id) == objects.end()) { continue; }
				commandExecutor.executeHeldInput(command);
			}
		}
	}

	void Engine::stopHeldCommands(void)
	{
		for (auto& held : heldCommands)
		{
			const std::vector<Command> commands = std::move(held);
			held.clear();

			for (const auto& command : commands)
			{
				commandExecutor.executeInput(command, false);
			}
		}
	}
}
