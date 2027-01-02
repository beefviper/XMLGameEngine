// cli.h
// XML Game Engine
// author: beefviper
// date: Sept 28, 2026

#pragma once

#include "audio/audio.h"
#include "engine/log.h"
#include "game/computer.h"
#include "play/physics.h"
#include "play/sums.h"
#include "play/ticks.h"
#include "play/chasing.h"
#include "play/light.h"
#include "play/particles.h"
#include "game/asking.h"
#include "game/object.h"
#include "play/round.h"
#include "play/search.h"
#include "play/solver.h"
#include "play/seeing.h"
#include "window/painter.h"
#include "game/views.h"
#include "window/window.h"
#include "xml/document.h"

#include <filesystem>
#include <fstream>
#include <optional>
#include <ostream>
#include <stdexcept>
#include <string>
#include <vector>

namespace xge
{
	// A command line that cannot be used: an unknown option, an option with
	// no value, a backend that does not exist, a game file that is not
	// there. what() is the message to show; main() prints it and exits.
	class CliError : public std::runtime_error
	{
	public:
		using std::runtime_error::runtime_error;
	};

	// What the command line asked for.
	struct CliOptions
	{
		// The game as given (a name like "volley", or a file or path like
		// "volley.xml"), not yet looked for on disk - see findGameFile().
		std::string game = "volley";

		// What this program was built with, the first of them (SFML 3, Xerces and
		// SFML 3's sound unless they were left out; see options.cmake).
		WindowBackend window = WindowFactory::defaultBackend();
		XmlBackend xml = XmlDocumentFactory::defaultBackend();
		AudioBackend audio = AudioFactory::defaultBackend();

		// --generate: the target to write the game out for instead of playing
		// it (a folder in games/generators/), or empty to play it; and -o/--output, the folder
		// to write it to (empty: <game>-<target> in the working directory), or
		// for --pack the folder the packages go in.
		std::string generate;
		std::string output;

		// --record: play the game and write what was played into the game
		// file as its <demo> when the window closes.
		bool record = false;

		// --make-demo: make each game's <demo> by playing it with no window,
		// and give its title a timer that plays it (makeDemos, demos.h).
		bool makeDemo = false;

		// --computer: the computer plays the first seat (Game::letComputerPlay).
		bool computer = false;

		// --pack: pack each game (`games`) into <game>.xge, in `output` or the
		// working directory (packGames), and play nothing.
		bool pack = false;

		// --check: load each game (`games`; none given, every one in
		// games/descriptions/) as for play, print ok or what is wrong, and
		// play nothing (checkGames).
		bool check = false;

		// --test: play the tests of each game (`games`; none given, every one
		// that has some in games/tests/) with no window and no sound, in steps
		// of `step` and from `seed` (testGames).
		bool test = false;
		bool answers = false; // --answers, with --generate: what the tests ask of the program
		std::string testedBy; // --by: the program that plays them, in place of the engine
		std::string evidence; // --evidence: the folder failed tests leave theirs in, not a temporary one
		std::vector<std::string> games;

		// --frames N: play that many frames as fast as they go, with no window
		// and no sound, then stop (playFrames); 0 plays in a window as usual.
		// --seed S: the random numbers start from S, from the moment the game
		// loads, so the same command plays the same game every time.
		int frames = 0;
		std::optional<unsigned int> seed;

		// --step S: the length in seconds of each step --frames plays (a
		// sixtieth when not given). --framerate N: in a window, at most N
		// frames a second in place of the game's <framerate> (0: the game's).
		std::optional<float> step;
		int framerate = 0;

		// --physics NAME, --physics-rate N: how things are moved and their
		// touches found, in every game this run plays.
		std::optional<Physics> physics;
		// How the near pairs of every game are found, in place of what its
		// file says (--nearby).
		std::optional<NearWay> nearWay;
		std::optional<BodyMethod> bodies;
		// How the hard sums are done, whatever the game's <sums> says.
		GivenSums sums;
		// --time NAME, --time-rate N: when the game moves.
		GivenTime time;
		// --search NAME: how a hunter finds its way through a maze.
		std::optional<WaySearch> search;
		// --chase NAME: how a chaser heads for its quarry.
		std::optional<ChaseWay> chase;

		// --avoid NAME: how a chaser finds its way round what is between.
		std::optional<AvoidWay> avoid;
		// --sight NAME: how a sight or a light looks past what is in the way.
		std::optional<SightWay> sight;
		// --screen NAME: how each frame is drawn.
		std::optional<DrawWay> screen;
		// --entry NAME: how every word is entered.
		std::optional<EntryWay> entry;

		// --menu NAME: how every menu is chosen from.
		std::optional<MenuWay> menu;
		// --particles NAME: how sparks, smoke and rain are worked out.
		std::optional<ParticleWay> particles;

		// --darkness NAME: how the dark is laid over what is drawn.
		std::optional<DarkWay> darkness;
		// --view NAME: how every map is shown.
		std::optional<ViewWay> view;
		// --lookahead NAME: how a computer looks ahead at a board.
		std::optional<Lookahead> lookahead;

		// --measure: what each frame takes and does (Work, engine/work.h) is
		// shown once the play is over; --measure-to file, written there too as
		// it plays, a line a frame, with commas between.
		bool measure = false;
		std::string measureTo;

		// --keys file: play back the <demo> in that file (readDemo) from its
		// own seed, its keys pressed in the frames they were recorded in.
		std::string keys;

		// --dump file: with --frames, the game as it is (Game::describe)
		// written into that file at the end; --dump-every K, every K frames
		// as well. games/xgedump.xsd is the file's schema.
		std::string dump;
		int dumpEvery = 0;

		// --picture file.png: with --frames, the last frame drawn by the
		// engine (window/picture.h) and written there as a PNG.
		std::string picture;

		// --log file: what happens as the game plays, in a window or not, a
		// line each (Log, engine/log.h); --log-only a topic or an object's
		// name, only those; --picture-every K, a picture beside the log every K
		// frames, with how all in play was in the log.
		std::string log;
		LogWants logOnly;
		int pictureEvery = 0;

		// --playtest N: play each game (`games`; none given, every one in
		// games/descriptions/) from N seeds, `seed` the first, by the computer
		// and by random keys, each play at most --seconds long (0: the usual),
		// and report (playtestGames).
		int playtest = 0;
		int seconds = 0;

		bool showHelp = false;
	};

	// Reads the arguments (without the program name):
	//
	//   volley                 a single bare argument is the game, as it
	//                          always was ("volley", "volley.xml", "a/b/volley.xml")
	//   -g volley  -gvolley    the game, same as the bare argument
	//   --game volley
	//   -w sfml3 -wsfml3       the window library: sfml3 (default), raylib, sdl2, opengl,
	//                          vulkan, direct3d9, direct3d10, direct3d11, direct3d12 (Windows)
	//   --window sfml3
	//   -x xerces -xxerces     the XML library: xerces (default), tinyxml2,
	//   --xml xerces           pugixml, rapidxml
	//   -a sfml3 -asfml3       the sound library: sfml3 (default), raylib, sdl2,
	//   --audio sfml3          none (silent)
	//   Only the libraries this program was built with can be named; another is an
	//   error that says which there are (a default build has SFML 3 and Xerces).
	//   --generate <target>    write the game out as a program for that target
	//                          instead of playing it (no short form: -g is the game;
	//                          no target yet)
	//   --pack                 pack the games named into a .xge each (packGames)
	//   -o out -oout           the folder --generate or --pack writes to
	//   --output out
	//   --record               play and write what was played into the game
	//                          file as its <demo>, for its attract mode
	//   --make-demo            make the games' <demo>s by playing them, no window
	//   --computer             the computer plays the first seat
	//   --test                 play the games' tests, no window
	//   --by program           played by that one in place of the engine
	//   --frames 600           play that many frames with no window and no
	//                          sound, then stop
	//   --seed 1               the random numbers start from this seed
	//   --keys play.xml        play back the <demo> in that file
	//   --dump state.xml       with --frames, write the game's state there at
	//                          the end
	//   --dump-every 60        and every 60 frames on the way
	//   --picture end.png      with --frames, draw the last frame into that PNG
	//   --log play.txt         write what happens into that file as it plays
	//   --log-only touch       only of that topic, or that object (ball)
	//   --picture-every 60     with --log, a picture beside it every 60 frames
	//   --playtest 4           play from four seeds and report
	//   --seconds 60           each play of --playtest at most that long
	//   -h  --help             show the usage and exit
	//
	// A short option takes its value attached or after a space; a long option
	// needs the space ("--game=volley" is an error, not accepted). Backend names
	// are not case sensitive. Each option may be given once, and so may the
	// game, whether bare or with -g/--game. With no game at all it is "volley".
	//
	// Throws CliError for anything it cannot use. Does not look at the disk.
	CliOptions parseCommandLine(const std::vector<std::string>& args);

	// Finds the game file for a name or path from the command line. A name
	// with no extension gets ".xml" added ("volley" is "volley.xml"); anything
	// else is used as given. It is looked for, in this order:
	//
	//   1. exactly as given (a path, or a name in the current directory)
	//   2. its file name alone in the working directory (the same place as 1
	//      for a bare name; only differs when a directory was given)
	//   3. its file name alone in the games directory (default
	//      "games/descriptions", beneath the working directory; xgecli passes
	//      the descriptions/ of the games folder findDataFolder() found - see
	//      engine/folder.h)
	//
	// Throws CliError, saying which file was not found, if none of them has it.
	std::string findGameFile(const std::string& game,
		const std::filesystem::path& gamesDirectory = "games/descriptions");

	// The command line name of a backend, as -w, -x and -a take it ("sfml3",
	// "tinyxml2"), for the start message.
	std::string windowBackendName(WindowBackend backend);
	std::string xmlBackendName(XmlBackend backend);
	std::string audioBackendName(AudioBackend backend);

	// The usage text, for --help and after an error.
	std::string usageText();

	// Every .xml file in the folder, sorted: what --check with no game checks.
	std::vector<std::string> gameFilesIn(const std::filesystem::path& gamesDirectory);

	// Loads each game file as for play (the reader, then the engine with a
	// null window and no sound, so sizes and the positions made from them are
	// worked out too), and writes a line each to `out`: "volley.xml: ok", or
	// "volley.xml: " and what stopped it. Warnings go to std::cerr. Gives back how many failed.
	int checkGames(const std::vector<std::string>& files, XmlBackend xml, std::ostream& out);

	// The tests of a game: the file of the same name in tests/ beside the
	// game's folder (games/tests/volley.xml for games/descriptions/volley.xml).
	std::filesystem::path testsFileOf(const std::filesystem::path& game);

	// Plays the tests of each game (playTests, engine/tests.h) and writes a
	// line each to `out`, with what did not hold, then how many held. A game
	// with no tests has failed. Gives back how many games failed.
	int testGames(const std::vector<std::string>& files, const CliOptions& options, std::ostream& out);

	// --log's file and the log in it; nothing when it was not given.
	class LogFile
	{
	public:
		// Throws std::runtime_error when the file cannot be written.
		LogFile(const CliOptions& options, const std::string& gameFile);
		// The game must outlive this.
		void follow(Game& game);

	private:
		std::ofstream file;
		std::optional<Log> log;
	};

	// Playtests each game (playtest, engine/playtest.h) and writes its
	// report to `out`. Gives back how many could not be played, or had a play
	// an error stopped.
	int playtestGames(const std::vector<std::string>& files, const CliOptions& options, std::ostream& out);

	// Checks each game as checkGames does and, when it loads, packs it into
	// <game>.xge in `folder` (packGame, load/pack.h), writing to `out` what
	// went in and each path that was changed, or what stopped it. Gives back
	// how many failed.
	int packGames(const std::vector<std::string>& files, const std::filesystem::path& folder, XmlBackend xml, std::ostream& out);

	// --frames: loads the game file (with the library options.xml names, from options.seed if
	// there is one, playing back options.keys if given), plays options.frames frames with a null window and no
	// sound, writes options.dump and options.picture if asked, and writes one line to `out` saying how far it got. A game that
	// will not load, or throws while it plays, is "Error: " and what it said.
	// Gives back the program's exit code: EXIT_SUCCESS or EXIT_FAILURE.
	int playFrames(const std::string& file, const CliOptions& options, std::ostream& out);
}
