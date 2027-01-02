// engine.h
// XML Game Engine
// author: beefviper
// date: Sept 28, 2026

#pragma once

#include "audio/audio.h"
#include "game/command.h"
#include "game/event.h"
#include "play/executor.h"
#include "game/game.h"
#include "engine/keys.h"
#include "game/object.h"
#include "play/ticks.h"
#include "window/picture.h"
#include "window/window.h"
#include "engine/workers.h"

#include <array>
#include <chrono>
#include <cstdint>
#include <functional>
#include <memory>
#include <set>
#include <string>
#include <unordered_map>
#include <utility>
#include <vector>

namespace xge
{
	class Work;

	// Told of the engines made on a thread (Engine::watchedBy).
	class EngineWatcher
	{
	public:
		virtual ~EngineWatcher() = default;
		virtual void began(Game& game) = 0;
		virtual void ends(Game& game) = 0;
	};

	class Engine
	{
	public:
		// Every engine made on this thread from now on is said to `told`,
		// and again as it ends: how a test program hears the games of tests
		// that make their own. Null: to no one. Gives back who was told before.
		// The copies a computer tries its moves on are not told of.
		static EngineWatcher* watchedBy(EngineWatcher* told) noexcept;

		// A window that cannot be made throws; sound that cannot start is
		// warned of, and the game plays silent.
		explicit Engine(Game& game, WindowBackend backend = WindowFactory::defaultBackend(), AudioBackend audioBackend = AudioFactory::defaultBackend());

		// Same, but with an already-built Window (and Audio) - what lets a test
		// drive Engine's key handling with a fake window instead of opening a
		// real one. No audio (nullptr) is NullAudio: silent.
		Engine(Game& game, std::unique_ptr<Window> window, std::unique_ptr<Audio> audio = nullptr);

		// Writes what the game keeps (see keepIn) one last time.
		~Engine();

		Engine(const Engine&) = delete;
		Engine& operator=(const Engine&) = delete;

		// Plays the game until the window closes: each frame input(), then
		// update() by the time that passed (at most kLongestStep), then
		// render() (the window waits for the screen's refresh). At most
		// <framerate> frames a second, or what setFramerate gave.
		void run(void);

		// What run() has played so far, its times in milliseconds: the steps
		// (the keys, then the game), the window's own work (its events, during which
		// it may stand still while moved or resized), and the drawing, which on a window
		// that waits for the screen's refresh holds the wait too. The frame
		// the window closed in is left out.
		struct Timing
		{
			unsigned long frames{ 0 };
			double seconds{ 0 };
			double stepping{ 0 };
			double longestStep{ 0 };
			double windowing{ 0 };
			double longestWindow{ 0 };
			double drawing{ 0 };
		};
		const Timing& timing(void) const noexcept { return timed; }

		// What each frame from now on takes and does goes into `work`, which
		// lives as long as the engine plays (none: nothing is measured).
		void measure(Work* work) noexcept { measured = work; }

		// The most frames a second run() plays, in place of the game's
		// <framerate> (xgecli --framerate).
		void setFramerate(int framesASecond) noexcept { mostFrames = framesASecond; }

		// Records the game being played, for its attract mode: a new game
		// starts now, with random numbers drawn from a seed picked here (or
		// given), and every key pressed and let go from now on is noted with
		// the frame it happened in. recorded() is what was played so far, as
		// a <demo> (xgecli --record writes it into the game file when it closes).
		void record(void);
		void record(unsigned int seed);
		WrittenDemo recorded(void) const;
		// The computer's presses are recorded too (xgecli --make-demo,
		// which records a computer playing).
		void recordComputer(bool also) noexcept { recordsComputer = also; }
		// How many threads a computer looking ahead tries its moves on
		// (Workers::forThisMachine() unless set); 0 tries them on the game
		// itself, on this thread. The same moves come out either way.
		void lookAheadThreads(std::size_t count);

		// Plays a recording's keys back (xgecli --keys): a new game starts
		// now from the recording's seed, as record() started the one it was
		// made from, and every frame from here presses and lets go each of
		// its keys in the frame it was recorded in, beside any the window
		// reports. Frames the game's own demo plays in are not counted, as
		// they were not while recording.
		void replay(const WrittenDemo& demo);

		// Whether the game's <demo> is playing (a <demo /> asked for it):
		// a new game started from the demo's seed, played by its recorded
		// keys, until a key is pressed or the recording ends. Then a new game
		// starts, with what the game keeps as it was before the demo.
		bool isPlayingDemo(void) const noexcept { return demoPlaying; }

		// What the game <keeps> lasts in that file from one run of the program
		// to the next: it is read now, if it is there, and written whenever a
		// new game starts (a full reset) and when the engine is done, its
		// folder made if need be. A game that keeps nothing reads and writes
		// nothing. Without a call, nothing is read or written (the tests).
		// xgecli and xgegui use keptFileFor (engine/folder.h).
		void keepIn(const std::string& file);

		// False once the window has been closed (the user closed it, or
		// close() was called), and while a replaceWindow() has left the engine
		// without one.
		bool isWindowOpen(void) const;

		// Null while there is no window.
		Window* currentWindow(void) noexcept { return window.get(); }

		// Never null: NullAudio when there is no sound.
		Audio* currentAudio(void) noexcept { return audio.get(); }

		// The old one goes first. If `create` throws or gives null, the game
		// plays silent and the exception is passed on.
		void replaceAudio(const std::function<std::unique_ptr<Audio>()>& create);

		// Stops every sound that is playing: for a front end pausing the game.
		void silence(void);

		// The old one goes first (some libraries allow one window at a time);
		// the game and the keys held are untouched. If `create` throws, there
		// is no window, and input(), update() and render() throw
		// std::logic_error until another is given.
		void replaceWindow(const std::function<std::unique_ptr<Window>()>& create);

		// What run() does each frame, for a front end that owns the event
		// loop (the Qt application, xgegui) and runs the engine from its own
		// timer, and for the tests. input() takes what came from outside: the
		// window's keys, the mouse and pads, a demo's or a replay's keys.
		// update() is the game's step of `seconds`: the computer's presses and
		// held keys, everything moved and checked, the sounds it asked for,
		// what it keeps. render() draws the current picture without moving
		// anything, so a paused game can be redrawn after its values are edited.
		void input(void);
		void update(float seconds);
		void render(void);

		// Lets the window deal with its own events (move, resize, close)
		// without playing a frame: for a front end that has paused the game
		// but keeps its window alive. A key pressed meanwhile is dropped, so
		// it never reaches the game; one let go is held back for the next
		// input(), so a key held when the game paused is not left down.
		void pump(void);

		// A key going down or up, as the window reports it; public so the
		// tests can press keys the same way.
		void handleKeyPressed(KeyCode key);
		void handleKeyReleased(KeyCode key);

		// A key a person presses: while the demo plays it ends it, and is not played.
		void personPresses(KeyCode key);

		// The mouse and the pads as the window sees them now (input() asks it
		// every frame): a button that went down or up is pressed or released
		// as a key is (KeyCode::MouseLeft, Pad1A...; a pad's direction is its
		// d-pad or its stick past halfway), and a control that moved runs the
		// current state's <input axis="..."> for it. The first call only
		// notes where everything is, so a mouse resting on the window does
		// not move anything when the game starts.
		void handleControls(const Controls& controls);

	private:
		Game& game;
		CommandExecutor commandExecutor;
		EngineWatcher* watcher{ nullptr }; // told as it was made, and will be as it ends
		std::unique_ptr<Window> window;
		std::unique_ptr<Audio> audio;

		// The engine's own drawing (<screen>): the picture it draws, and the
		// one thing its window then shows.
		void renderOwn();
		std::unique_ptr<PictureWindow> drawing;
		Object finished;

		// When the window's pictures are drawn again at its size (render).
		SettledFit settledFit;

		// Keys let go while pumped that input() has not handled yet.
		std::vector<KeyChange> pumpedKeys;

		// Which keys are down; a repeated press of a held key is not a new one.
		HeldKeys heldKeys;
		// Of those, the ones the computer pressed: a person letting go of the
		// same key does not lift it for the computer, nor the other way round.
		std::set<KeyCode> pressedByComputer;
		// The keys a person has down, also one the computer has pressed since.
		HeldKeys personHolds;

		// What handleControls last saw: whether it has seen anything yet,
		// each mouse and pad button, and each control's place (0 to 1;
		// negative when it was not there).
		bool controlsSeen = false;
		Controls lastControls;
		std::array<std::array<bool, padButtonCount>, padCount> lastPadDown{};
		std::array<float, axisCount> lastAxes{};
		// The mouse buttons the game has been told are down: a button
		// pressed off the playfield (a title bar, a menu, the bars beside a
		// stretched picture) is not, nor is its release.
		std::array<bool, 3> mouseDown{};

		// The commands each held key is currently driving: what its press ran,
		// or, after a state change, what the new state's binding for it
		// resumed. Releasing a key sends the release to exactly these, so it
		// always reaches whatever it started, even across a state change.
		std::array<std::vector<Command>, static_cast<std::size_t>(KeyCode::Count)> heldCommands{};

		// Game::stateChangeCount() when each key last went down. A key's
		// on="hold" and on="release" bindings answer only a press made in
		// the state that is current now: Space held through the title does
		// not charge the game's shot, nor shoot it when let go.
		std::array<unsigned long, static_cast<std::size_t>(KeyCode::Count)> pressedInState{};

		Timing timed;
		// How long the window has taken when asked for its events, the mouse
		// and pads, or the full screen, in milliseconds; and asking it.
		double windowTime{ 0 };
		template <typename Ask>
		auto onWindow(Ask&& ask);
		void noteTiming(float seconds, const SlowFrame& frame);

		// Runs the current state's on="hold" bindings of the keys down.
		void playHeldKeys(void);
		std::vector<Command> holdRunning;   // the key's it is running

		// Runs commands as one press each, as a key's press runs its own,
		// stopping at a refused one or a turn's end.
		void runAsPress(const std::vector<Command>& commands);
		// runAsPress's commands, between the presses' beginning and end (CellMaps, Undoing).
		void runPress(const std::vector<Command>& commands);

		// The keys still down drive these objects again: a <reset> put them
		// back and let go of what was held.
		void holdAgain(const std::vector<ObjectId>& objects);

		// Sends the release to everything the held keys are driving, and
		// forgets it; the keys stay down.
		void stopHeldCommands(void);

		// Game::stateChangeCount() as of the last syncHeldKeysToState().
		unsigned long syncedStateChanges = 0;

		// After a state change: what held keys drove in the old state is let
		// go, and the new state's continuous bindings (moves) for keys still
		// down resume, so a paddle moves again on return with no new press.
		// One-shot commands only ever run on a real press, or Space held
		// through a menu would pause the game as it began.
		void syncHeldKeysToState();

		// Throws std::logic_error when there is no window (see replaceWindow).
		void requireWindow(void) const;

		// Told to whoever listens to the game (Game::tellTo).
		void tellSound(Did did, const std::string& name) const;
		void tellKey(Did did, KeyCode key) const;

		// Plays what the game asked for this frame (Sounds::request), stops
		// what it silenced, and keeps its looping sounds playing.
		void playRequestedSounds(void);

		// setFramerate's, or 0 for the game's own.
		int mostFrames = 0;

		// The buttons the state's <computer> is holding down, which it presses
		// and lets go as a player would, and is not recorded doing.
		std::set<KeyCode> computerHeld;
		// playComputer's own: what it wants held this frame, and tapped.
		std::set<KeyCode> computerWants;
		std::set<KeyCode> computerTaps;
		bool computerPressing = false;
		void playComputer(float seconds);

		// A computer that plays the game by looking ahead (engine/ahead.cpp):
		// each `pace` it holds the keys of its best choice, found by trying
		// every choice on the game a few seconds on, a few tries a frame,
		// and putting the game back after each.
		struct Ahead
		{
			const Computer* computer{ nullptr };
			unsigned long keysOf{ ~0ul };            // the state change its choices were found in
			std::vector<std::set<KeyCode>> choices;  // the first holds no keys
			std::size_t chosen{ 0 };                 // the choice it holds now
			// A try: choices, each held until its seconds (the last on and
			// on). The best of a round's tries is the plan it plays next.
			// Each try plays the plan up to the round's end, then its own.
			struct Hold
			{
				std::size_t choice{ 0 };
				float until{ 0.0f };
				bool operator==(const Hold&) const = default;
			};
			using Try = std::vector<Hold>;
			std::vector<Try> round;
			std::vector<float> worth;                // each try's of the round
			std::size_t tried{ 0 };
			Try plan;
			float planTime{ 0.0f };                  // seconds into the plan
			std::vector<Name> movers;                // what its keys move
			std::set<std::pair<int, int>> been;      // the ground they have covered, by sixteenths of the window
			float sinceChoice{ 0.0f };
			std::size_t tries{ 0 };                  // every try made, for its random numbers
		};
		Ahead ahead;
		bool trying = false;
		std::set<KeyCode> tryKeys;
		bool recordsComputer = false;
		void lookAhead(float seconds);
		void findChoices(void);
		void planRound(float pace, float far);
		void tryRound(float first, float far);
		static std::size_t choiceAt(const Ahead::Try& keys, float time);
		float tryOut(const Ahead::Try& keys, float first, float seconds, std::size_t seed);

		// The keys an engine has down and what they drive, which a try
		// starts from.
		struct KeysDown
		{
			HeldKeys held;
			std::array<std::vector<Command>, static_cast<std::size_t>(KeyCode::Count)> commands{};
			std::array<unsigned long, static_cast<std::size_t>(KeyCode::Count)> pressedIn{};
			std::set<KeyCode> computer;
			std::set<KeyCode> byComputer;
			unsigned long synced{ 0 };
		};
		KeysDown keysDown() const;
		void keysDown(const KeysDown& keys);

		// The tries of a round, each worker on its own copy of the game and
		// an engine of no window round it (made when first wanted); with no
		// workers, or a game that cannot be copied, the tries are made on
		// the game itself. Declared after the copies: the threads stop first.
		struct Copy
		{
			std::unique_ptr<Game> game;
			std::unique_ptr<Engine> engine;
		};
		std::vector<Copy> copies;
		std::size_t workerCount{ Workers::forThisMachine() };
		bool copiesMade{ false };
		std::unique_ptr<Workers> workers;
		bool makeWorkers(void);
		void groundOf(std::set<std::pair<int, int>>& into);
		float nearest(const Hint& hint);
		std::vector<float> hintsNow();

		// Recording (record()): its seed, the time played since, and the keys.
		bool recording = false;
		WrittenDemo recordedSoFar;

		// A recording played: the time of it reached and the next key of it
		// to press or let go.
		struct Playback
		{
			const WrittenDemo* demo{ nullptr };
			double seconds{ 0 };
			std::size_t next{ 0 };
		};

		// Plays `seconds` of the game, split at each key of the recording
		// that falls inside them, so a key lands at its own time whatever
		// steps the window makes. A key within half a millisecond of a step's
		// start is pressed before it, so on the steps it was recorded on it
		// plays out as recorded.
		void playRecording(Playback& playback, float seconds);

		// The game's own demo (startDemo), and what the game kept before it.
		bool demoPlaying = false;
		Playback demoPlayback;
		std::string keptBeforeDemo;

		// A recording played back by replay().
		bool replaying = false;
		WrittenDemo replayed;
		Playback replayPlayback;

		void startDemo(void);
		void stopDemo(void);
		void releaseHeldKeys(void);
		void letGo(KeyCode key);
		// What the key drives stops, its on="release" not run; true when it was down.
		bool stopKey(KeyCode key);
		// A key a person holds is up again before the computer presses it.
		void takeFromPerson(KeyCode key);

		// One step of the game, with no recording played: the computer's and
		// the held keys, everything moved and checked, sounds played.
		void step(float seconds);
		void playFor(float seconds);   // update, not measured
		// One step of the game, of the time that passed or a tick.
		void playStep(float seconds);

		// <ask>: the keys of a word being typed. While a window's are read,
		// what they type comes beside them (typedBeside); typingFor says the
		// last one pressed was for the word. unrecorded: kept out of the
		// recording, where the character typed is instead.
		bool askedKey(KeyCode key);
		bool menuKey(KeyCode key);   // of a <menu>
		bool talkKey(KeyCode key);   // of a <talk>
		void handleTyped(char character);
		static constexpr unsigned long kNoState = static_cast<unsigned long>(-1);
		bool typedBeside{ false };
		bool typingFor{ false };
		std::array<bool, static_cast<std::size_t>(KeyCode::Count)> unrecorded{};

		TickClock ticksLeft;
		// Where everything was before the last tick, and how fast it went,
		// for a game drawn between its ticks.
		struct Was
		{
			ObjectId id;
			Vector2f place;
			float speed{};
		};
		std::unordered_map<std::uint32_t, Was> placesBefore;   // by its id's index
		void rememberPlaces();
		// While it lives, everything is where it is to be drawn.
		class BetweenTicks
		{
		public:
			explicit BetweenTicks(Engine& engine);
			~BetweenTicks();
			BetweenTicks(const BetweenTicks&) = delete;
			BetweenTicks& operator=(const BetweenTicks&) = delete;

		private:
			std::vector<std::pair<Object*, Vector2f>> moved;
		};
		Work* measured{ nullptr };

		// Where what the game keeps is written (empty: nowhere), and
		// Game::resetCount() when it last was.
		std::string keptFile;
		unsigned long keptResets = 0;
		void writeKept(void) const;

		// The game's looping sounds the Audio was last told to play.
		std::set<std::string> playingLoops;
	};
}
