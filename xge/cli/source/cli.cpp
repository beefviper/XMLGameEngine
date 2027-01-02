// cli.cpp
// XML Game Engine
// author: beefviper
// date: Sept 28, 2026

#include "cli.h"
#include "allocations.h"
#include "generate.h"
#include "report.h"
#include "engine/engine.h"
#include "engine/tests.h"
#include "engine/folder.h"
#include "engine/package.h"
#include "engine/playtest.h"
#include "engine/unseen.h"
#include "load/pack.h"
#include "game/game.h"
#include "game/random.h"
#include "load/xml.h"
#include "window/picture.h"

#include <algorithm>
#include <cctype>
#include <cstdlib>
#include <exception>
#include <filesystem>
#include <fstream>
#include <memory>
#include <optional>
#include <string_view>

namespace xge
{
	namespace
	{
		struct WindowName
		{
			std::string_view name;
			WindowBackend backend;
		};

		struct XmlName
		{
			std::string_view name;
			XmlBackend backend;
		};

		struct AudioName
		{
			std::string_view name;
			AudioBackend backend;
		};

		// The names accepted on the command line, lower case. The first one
		// in each table is the default.
		constexpr WindowName windowNames[] = {
			{ "sfml3",  WindowBackend::SFML3 },
			{ "raylib", WindowBackend::Raylib },
			{ "sdl2",   WindowBackend::SDL2 },
			{ "opengl", WindowBackend::OpenGL },
			{ "vulkan", WindowBackend::Vulkan },
			{ "direct3d9", WindowBackend::Direct3D9 },
			{ "direct3d10", WindowBackend::Direct3D10 },
			{ "direct3d11", WindowBackend::Direct3D11 },
			{ "direct3d12", WindowBackend::Direct3D12 },
			{ "none",   WindowBackend::None },
		};

		constexpr XmlName xmlNames[] = {
			{ "xerces",   XmlBackend::Xerces },
			{ "tinyxml2", XmlBackend::TinyXml2 },
			{ "pugixml",  XmlBackend::PugiXml },
			{ "rapidxml", XmlBackend::RapidXml },
		};

		constexpr AudioName audioNames[] = {
			{ "sfml3",  AudioBackend::SFML3 },
			{ "raylib", AudioBackend::Raylib },
			{ "sdl2",   AudioBackend::SDL2 },
			{ "none",   AudioBackend::None },
		};

		// A whole number from the command line: digits only, and at least
		// `least`.
		unsigned long wholeNumber(const std::string& value, const std::string& option, unsigned long least)
		{
			const bool digits = !value.empty() && value.size() <= 9 && value.find_first_not_of("0123456789") == std::string::npos;
			if (!digits || std::stoul(value) < least)
			{
				throw CliError(option + " takes a whole number" + (least > 0 ? " of at least " + std::to_string(least) : std::string()) + ", not '" + value + "'");
			}
			return std::stoul(value);
		}

		// A length of time in seconds from the command line: a number above
		// 0, at most kLongestStep.
		float stepLength(const std::string& value, const std::string& option)
		{
			std::size_t used = 0;
			float seconds = 0.0f;
			try { seconds = std::stof(value, &used); }
			catch (const std::exception&) { used = 0; }
			if (used == 0 || used != value.size() || !(seconds > 0.0f) || seconds > kLongestStep)
			{
				throw CliError(option + " takes a number of seconds above 0 and at most " + std::to_string(kLongestStep).substr(0, 4) + ", not '" + value + "'");
			}
			return seconds;
		}

		std::string topicList()
		{
			std::string text;
			for (std::size_t i = 0; i < topicNames.size(); ++i) { text += (i == 0 ? "" : i % 8 == 0 ? ",\n                       " : ", ") + std::string(topicNames[i]); }
			return text;
		}

		std::string lowerCase(std::string text)
		{
			std::transform(text.begin(), text.end(), text.begin(),
				[](unsigned char c) { return static_cast<char>(std::tolower(c)); });
			return text;
		}

		// Whether this program was built with the library (the factories know).
		bool isBuilt(WindowBackend backend) { return WindowFactory::available(backend); }
		bool isBuilt(XmlBackend backend) { return XmlDocumentFactory::available(backend); }
		bool isBuilt(AudioBackend backend) { return AudioFactory::available(backend); }

		// The names of the libraries this program was built with, in the table's order.
		template <typename Table>
		std::string namesOf(const Table& table)
		{
			std::string names;
			for (const auto& entry : table)
			{
				if (!isBuilt(entry.backend))
				{
					continue;
				}
				if (!names.empty())
				{
					names += ", ";
				}
				names += entry.name;
			}
			return names;
		}

		template <typename Table>
		auto lookUp(const Table& table, const std::string& what, const std::string& value)
		{
			const std::string wanted = lowerCase(value);
			for (const auto& entry : table)
			{
				if (entry.name == wanted)
				{
					if (!isBuilt(entry.backend))
					{
						throw CliError("the " + std::string(entry.name) + " " + what + " is not built into this program (built with: " + namesOf(table) + ")");
					}
					return entry.backend;
				}
			}

			throw CliError("unknown " + what + " '" + value + "' (choose one of: " + namesOf(table) + ")");
		}

		// One of the methods a game file can name too.
		template <typename Table>
		auto methodNamed(const Table& table, const std::string& what, const std::string& value)
		{
			const std::string wanted = lowerCase(value);
			std::string known;
			for (const auto& [name, method] : table)
			{
				if (name == wanted) { return method; }
				known += (known.empty() ? "" : ", ") + std::string(name);
			}
			throw CliError("unknown " + what + " '" + value + "' (choose one of: " + known + ")");
		}

		// Which option an argument is, and the value stuck to it if any.
		struct OptionMatch
		{
			char key = 0; // the short option's letter, or longOptionKey's
			std::optional<std::string> attachedValue;
		};

		// "--game" and friends: the whole word, value in the next argument.
		std::optional<char> longOptionKey(const std::string& arg)
		{
			if (arg == "--game")   return 'g';
			if (arg == "--window") return 'w';
			if (arg == "--xml")    return 'x';
			if (arg == "--audio")  return 'a';
			if (arg == "--generate") return 'G';
			if (arg == "--output") return 'o';
			if (arg == "--record") return 'r';
			if (arg == "--make-demo") return 'm';
			if (arg == "--computer") return 'C';
			if (arg == "--check")  return 'c';
			if (arg == "--test")   return 't';
			if (arg == "--by")     return 'b';
			if (arg == "--evidence") return 'V';
			if (arg == "--answers") return 'A';
			if (arg == "--pack")   return 'P';
			if (arg == "--frames") return 'f';
			if (arg == "--framerate") return 'F';
			if (arg == "--step")   return 'S';
			if (arg == "--seed")   return 's';
			if (arg == "--physics") return 'Y';
			if (arg == "--physics-rate") return 'R';
			if (arg == "--physics-fraction") return 'Z';
			if (arg == "--search") return 'H';
			if (arg == "--lookahead") return 'B';
			if (arg == "--chase") return 'J';
			if (arg == "--avoid") return 'q';
			if (arg == "--sight") return 'K';
			if (arg == "--screen") return 'U';
			if (arg == "--darkness") return 'n';
			if (arg == "--particles") return 'i';
			if (arg == "--entry") return 'l';
			if (arg == "--menu") return '#';
			if (arg == "--view") return 'v';
			if (arg == "--nearby") return 'N';
			if (arg == "--bodies") return 'Q';
			if (arg == "--directions") return 'D';
			if (arg == "--distances") return 'I';
			if (arg == "--pulls") return 'u';
			if (arg == "--speeds") return 'z';
			if (arg == "--time") return 'y';
			if (arg == "--time-rate") return 'j';
			if (arg == "--measure") return 'W';
			if (arg == "--measure-to") return 'X';
			if (arg == "--keys")   return 'k';
			if (arg == "--dump")   return 'd';
			if (arg == "--dump-every") return 'e';
			if (arg == "--picture") return 'p';
			if (arg == "--picture-every") return 'E';
			if (arg == "--log")    return 'L';
			if (arg == "--log-only") return 'O';
			if (arg == "--playtest") return 'T';
			if (arg == "--seconds") return 'M';
			if (arg == "--help")   return 'h';
			return std::nullopt;
		}

		bool takesValue(char key)
		{
			return key != 'h' && key != 'r' && key != 'P' && key != 'c' && key != 't' && key != 'm' && key != 'C' && key != 'W';
		}

		std::string optionName(char key)
		{
			switch (key)
			{
			case 'g': return "game";
			case 'w': return "window";
			case 'x': return "xml";
			case 'a': return "audio";
			case 'G': return "target";
			case 'o': return "folder";
			case 'f': return "number of frames";
			case 'F': return "frames a second";
			case 'S': return "seconds";
			case 'b': return "program";
			case 'V': return "folder";
			case 's': return "seed";
			case 'Y': return "physics";
			case 'R': return "steps a second";
			case 'Z': return "bits";
			case 'D': return "number of directions";
			case 'I': return "distances";
			case 'u': return "pulls";
			case 'Q': return "bodies";
			case 'z': return "speeds";
			case 'y': return "time";
			case 'j': return "ticks a second";
			case 'H': return "search";
			case 'B': return "lookahead";
			case 'J': return "chase";
			case 'q': return "avoid";
			case 'K': return "sight";
			case 'U': return "screen";
			case 'n': return "darkness";
			case 'i': return "particles";
			case 'l': return "entry";
			case '#': return "menu";
			case 'v': return "view";
			case 'k': return "file";
			case 'd': return "file";
			case 'e': return "number of frames";
			case 'p': return "file";
			case 'E': return "number of frames";
			case 'L': return "file";
			case 'O': return "topic or object";
			case 'T': return "number of plays";
			case 'M': return "number of seconds";
			}
			return "help";
		}
	}

	CliOptions parseCommandLine(const std::vector<std::string>& args)
	{
		CliOptions options;

		bool haveGame = false;
		bool haveWindow = false;
		bool haveXml = false;
		bool haveAudio = false;
		bool haveGenerate = false;
		bool haveOutput = false;
		bool haveFrames = false;
		Physics physics;
		bool havePhysics = false;
		bool haveSearch = false;
		bool haveRate = false;
		bool haveFraction = false;

		// Several only for --check and its like, which may come after them: worked out at the end.
		auto setGame = [&](const std::string& game)
		{
			if (!haveGame) { options.game = game; }
			options.games.push_back(game);
			haveGame = true;
		};

		auto setOption = [&](char key, const std::string& value)
		{
			switch (key)
			{
			case 'g':
				setGame(value);
				break;
			case 'w':
				if (haveWindow)
				{
					throw CliError("the window library was given more than once");
				}
				options.window = lookUp(windowNames, "window library", value);
				haveWindow = true;
				break;
			case 'x':
				if (haveXml)
				{
					throw CliError("the XML library was given more than once");
				}
				options.xml = lookUp(xmlNames, "XML library", value);
				haveXml = true;
				break;
			case 'a':
				if (haveAudio)
				{
					throw CliError("the sound library was given more than once");
				}
				options.audio = lookUp(audioNames, "sound library", value);
				haveAudio = true;
				break;
			case 'G':
			{
				if (haveGenerate)
				{
					throw CliError("--generate was given more than once");
				}
				const std::string target = lowerCase(value);
				const std::vector<std::string> targets = generateTargets();
				if (std::find(targets.begin(), targets.end(), target) == targets.end())
				{
					std::string names;
					for (const auto& name : targets)
					{
						names += (names.empty() ? "" : ", ") + std::string(name);
					}
					throw CliError(targets.empty()
						? "there is no generator yet to write '" + value + "' with"
						: "unknown target '" + value + "' to generate (choose one of: " + names + ")");
				}
				options.generate = target;
				haveGenerate = true;
				break;
			}
			case 'o':
				if (haveOutput)
				{
					throw CliError("the output folder was given more than once");
				}
				options.output = value;
				haveOutput = true;
				break;
			case 'f':
				if (haveFrames)
				{
					throw CliError("--frames was given more than once");
				}
				options.frames = static_cast<int>(wholeNumber(value, "--frames", 1));
				haveFrames = true;
				break;
			case 'F':
				if (options.framerate > 0)
				{
					throw CliError("--framerate was given more than once");
				}
				options.framerate = static_cast<int>(wholeNumber(value, "--framerate", 1));
				break;
			case 'X':
				if (!options.measureTo.empty())
				{
					throw CliError("--measure-to was given more than once");
				}
				options.measureTo = value;
				options.measure = true;
				break;
			case 'b':
				if (!options.testedBy.empty())
				{
					throw CliError("--by was given more than once");
				}
				options.testedBy = value;
				break;
			case 'V':
				if (!options.evidence.empty())
				{
					throw CliError("--evidence was given more than once");
				}
				options.evidence = value;
				break;
			case 'S':
				if (options.step)
				{
					throw CliError("--step was given more than once");
				}
				options.step = stepLength(value, "--step");
				break;
			case 's':
				if (options.seed)
				{
					throw CliError("--seed was given more than once");
				}
				options.seed = static_cast<unsigned int>(wholeNumber(value, "--seed", 0));
				break;
			case 'Y':
				if (havePhysics)
				{
					throw CliError("--physics was given more than once");
				}
				physics.method = methodNamed(kPhysicsNames, "physics", value);
				havePhysics = true;
				break;
			case 'R':
				if (haveRate)
				{
					throw CliError("--physics-rate was given more than once");
				}
				physics.rate = static_cast<float>(wholeNumber(value, "--physics-rate", 1));
				haveRate = true;
				break;
			case 'Z':
				if (haveFraction)
				{
					throw CliError("--physics-fraction was given more than once");
				}
				physics.fraction = static_cast<int>(wholeNumber(value, "--physics-fraction", 0));
				if (physics.fraction > Physics::kMostFraction)
				{
					throw CliError("--physics-fraction is at most 16 bits");
				}
				haveFraction = true;
				break;
			case 'D':
				if (options.sums.directions)
				{
					throw CliError("--directions was given more than once");
				}
				options.sums.directions = static_cast<int>(wholeNumber(value, "--directions", 4));
				if (!canFace(*options.sums.directions))
				{
					throw CliError("--directions goes by fours, from 4 to 256");
				}
				break;
			case 'I':
				if (options.sums.distances)
				{
					throw CliError("--distances was given more than once");
				}
				options.sums.distances = methodNamed(kDistanceNames, "distances", value);
				break;
			case 'u':
				if (options.sums.pulls)
				{
					throw CliError("--pulls was given more than once");
				}
				options.sums.pulls = methodNamed(kPullNames, "pulls", value);
				break;
			case 'z':
				if (options.sums.wholeSpeeds)
				{
					throw CliError("--speeds was given more than once");
				}
				options.sums.wholeSpeeds = methodNamed(kSpeedNames, "speeds", value);
				break;
			case 'y':
				if (options.time.method)
				{
					throw CliError("--time was given more than once");
				}
				options.time.method = methodNamed(kTimeNames, "time", value);
				break;
			case 'j':
				if (options.time.rate)
				{
					throw CliError("--time-rate was given more than once");
				}
				options.time.rate = static_cast<int>(wholeNumber(value, "--time-rate", TimeWay::kFewestTicks));
				if (*options.time.rate > TimeWay::kMostTicks)
				{
					throw CliError("--time-rate is at most " + std::to_string(TimeWay::kMostTicks) + " ticks a second");
				}
				break;
			case 'N':
				if (options.nearWay)
				{
					throw CliError("--nearby was given more than once");
				}
				options.nearWay = NearWay{ methodNamed(kNearNames, "nearby", value) };
				break;
			case 'Q':
				if (options.bodies)
				{
					throw CliError("--bodies was given more than once");
				}
				options.bodies = methodNamed(xge::bodyMethods(), "bodies", value);
				break;
			case 'H':
				if (haveSearch)
				{
					throw CliError("--search was given more than once");
				}
				options.search = methodNamed(kSearchNames, "search", value);
				haveSearch = true;
				break;
			case 'B':
				if (options.lookahead)
				{
					throw CliError("--lookahead was given more than once");
				}
				options.lookahead = methodNamed(kLookaheadNames, "lookahead", value);
				break;
			case 'J':
				if (options.chase)
				{
					throw CliError("--chase was given more than once");
				}
				options.chase = methodNamed(kChaseNames, "chase", value);
				break;
			case 'q':
				if (options.avoid)
				{
					throw CliError("--avoid was given more than once");
				}
				options.avoid = methodNamed(kAvoidNames, "avoid", value);
				break;
			case 'K':
				if (options.sight)
				{
					throw CliError("--sight was given more than once");
				}
				options.sight = methodNamed(kSightNames, "sight", value);
				break;
			case 'U':
				if (options.screen)
				{
					throw CliError("--screen was given more than once");
				}
				options.screen = methodNamed(kDrawNames, "screen", value);
				break;
			case 'n':
				if (options.darkness)
				{
					throw CliError("--darkness was given more than once");
				}
				options.darkness = methodNamed(kDarkNames, "darkness", value);
				break;
			case 'l':
				if (options.entry)
				{
					throw CliError("--entry was given more than once");
				}
				options.entry = methodNamed(kEntryChoices, "entry", value);
				break;
			case '#':
				if (options.menu)
				{
					throw CliError("--menu was given more than once");
				}
				options.menu = methodNamed(kMenuNames, "menu", value);
				break;
			case 'i':
				if (options.particles)
				{
					throw CliError("--particles was given more than once");
				}
				options.particles = methodNamed(kParticleChoices, "particles", value);
				break;
			case 'v':
				if (options.view)
				{
					throw CliError("--view was given more than once");
				}
				options.view = methodNamed(kViewNames, "view", value);
				break;
			case 'k':
				if (!options.keys.empty())
				{
					throw CliError("--keys was given more than once");
				}
				options.keys = value;
				break;
			case 'd':
				if (!options.dump.empty())
				{
					throw CliError("--dump was given more than once");
				}
				options.dump = value;
				break;
			case 'e':
				if (options.dumpEvery > 0)
				{
					throw CliError("--dump-every was given more than once");
				}
				options.dumpEvery = static_cast<int>(wholeNumber(value, "--dump-every", 1));
				break;
			case 'p':
				if (!options.picture.empty())
				{
					throw CliError("--picture was given more than once");
				}
				options.picture = value;
				break;
			case 'E':
				if (options.pictureEvery > 0)
				{
					throw CliError("--picture-every was given more than once");
				}
				options.pictureEvery = static_cast<int>(wholeNumber(value, "--picture-every", 1));
				break;
			case 'L':
				if (!options.log.empty())
				{
					throw CliError("--log was given more than once");
				}
				options.log = value;
				break;
			case 'O':
				if (const std::optional<Topic> topic = topicNamed(value)) { options.logOnly.topics.insert(*topic); }
				else { options.logOnly.names.push_back(value); }
				break;
			case 'T':
				if (options.playtest > 0)
				{
					throw CliError("--playtest was given more than once");
				}
				options.playtest = static_cast<int>(wholeNumber(value, "--playtest", 1));
				break;
			case 'M':
				if (options.seconds > 0)
				{
					throw CliError("--seconds was given more than once");
				}
				options.seconds = static_cast<int>(wholeNumber(value, "--seconds", 1));
				break;
			}
		};

		for (std::size_t i = 0; i < args.size(); ++i)
		{
			const std::string& arg = args[i];

			if (arg.size() < 2 || arg[0] != '-')
			{
				// Not an option: the game. (A lone "-" lands here too and is
				// simply a file that will not be found.)
				setGame(arg);
				continue;
			}

			OptionMatch match;
			std::string shownAs = arg;

			if (arg[1] == '-')
			{
				const std::optional<char> key = longOptionKey(arg);
				if (!key)
				{
					std::string message = "unknown option '" + arg + "'";
					if (arg.find('=') != std::string::npos)
					{
						message += " (a long option takes its value after a space, like --game volley)";
					}
					throw CliError(message);
				}
				match.key = *key;
			}
			else
			{
				match.key = arg[1];
				if (match.key != 'g' && match.key != 'w' && match.key != 'x' && match.key != 'a' && match.key != 'o' && match.key != 'h')
				{
					throw CliError("unknown option '" + arg + "'");
				}

				if (arg.size() > 2)
				{
					if (!takesValue(match.key))
					{
						throw CliError("unknown option '" + arg + "'");
					}
					match.attachedValue = arg.substr(2);
					shownAs = arg.substr(0, 2);
				}
			}

			if (match.key == 'c')
			{
				if (options.check)
				{
					throw CliError("--check was given more than once");
				}
				options.check = true;
				continue;
			}
			if (match.key == 'A')
			{
				options.answers = true;
				continue;
			}
			if (match.key == 't')
			{
				if (options.test)
				{
					throw CliError("--test was given more than once");
				}
				options.test = true;
				continue;
			}
			if (match.key == 'P')
			{
				if (options.pack)
				{
					throw CliError("--pack was given more than once");
				}
				options.pack = true;
				continue;
			}
			if (match.key == 'W')
			{
				options.measure = true;
				continue;
			}
			if (match.key == 'C')
			{
				if (options.computer)
				{
					throw CliError("--computer was given more than once");
				}
				options.computer = true;
				continue;
			}
			if (match.key == 'm')
			{
				if (options.makeDemo)
				{
					throw CliError("--make-demo was given more than once");
				}
				options.makeDemo = true;
				continue;
			}
			if (match.key == 'r')
			{
				if (options.record)
				{
					throw CliError("--record was given more than once");
				}
				options.record = true;
				continue;
			}
			if (!takesValue(match.key))
			{
				options.showHelp = true;
				continue;
			}

			// The value: stuck to a short option, or the next argument. A
			// next argument that is itself an option is not taken as one.
			std::string value;
			if (match.attachedValue)
			{
				value = *match.attachedValue;
			}
			else if (i + 1 < args.size() && !(args[i + 1].size() > 1 && args[i + 1][0] == '-'))
			{
				value = args[++i];
			}

			if (value.empty())
			{
				throw CliError("option '" + shownAs + "' needs a " + optionName(match.key) + " name");
			}

			setOption(match.key, value);
		}

		if (options.games.size() > 1 && !options.check && !options.test && !options.makeDemo && !options.pack && options.playtest == 0)
		{
			throw CliError("more than one game given ('" + options.games[0] + "' and '" + options.games[1] + "'); only --check, --test, --playtest, --make-demo and --pack take several");
		}
		if (options.pack)
		{
			if (options.games.empty()) { throw CliError("--pack needs the game to pack: xgecli volley --pack"); }
			if (options.check || options.record || options.makeDemo || options.computer || haveGenerate || haveFrames || haveWindow || haveAudio || options.seed || !options.keys.empty())
			{
				throw CliError("--pack writes the games into packages and plays nothing: it goes with no other option but -o and -x");
			}
		}
		if (options.test && (options.check || options.record || options.makeDemo || options.pack || options.computer || haveGenerate || haveFrames || haveWindow || haveAudio || !options.keys.empty()))
		{
			throw CliError("--test plays the games' tests itself, with no window and no sound: it goes with no other option but -x, --seed and --step");
		}
		const bool playsNothing = options.check || options.makeDemo || options.pack || haveGenerate;
		if (options.playtest > 0 && (playsNothing || options.test || options.record || options.computer || haveFrames || haveWindow || haveAudio || !options.keys.empty()))
		{
			throw CliError("--playtest plays the games itself, with no window and no sound: it goes with no other option but -x, --seed, --seconds, --step and those of --log");
		}
		if (options.playtest > 0 && !options.log.empty() && options.games.size() != 1)
		{
			throw CliError("--log with --playtest is of one game's plays; give that game alone");
		}
		if (options.seconds > 0 && options.playtest == 0)
		{
			throw CliError("--seconds is how long each play of --playtest may last; give --playtest too");
		}
		if (!options.log.empty() && (playsNothing || options.test))
		{
			throw CliError(options.test ? "--test leaves a log of each test that does not hold by itself; leave out --log" : "--log writes down a game as it plays, and nothing is played here");
		}
		if (options.log.empty() && (options.pictureEvery > 0 || !options.logOnly.topics.empty() || !options.logOnly.names.empty()))
		{
			throw CliError("--picture-every and --log-only are about what --log writes; give --log too");
		}
		for (const std::string& game : options.games)
		{
			if (isPackage(game) && (options.test || options.record || options.makeDemo || haveGenerate || options.pack))
			{
				throw CliError(game + " is a package, which is only played or checked; unzip it to test it, change it, write it out or pack it again");
			}
		}
		if (options.computer && (options.check || haveGenerate || options.makeDemo))
		{
			throw CliError("--computer plays the game; it does not go with --check, --generate or --make-demo");
		}
		if (options.makeDemo && (options.check || options.record || haveGenerate || haveFrames || haveWindow || haveAudio || options.seed || !options.keys.empty()))
		{
			throw CliError("--make-demo plays the games itself, with no window and no sound, and writes their demos: it goes with no other option but -x");
		}
		if (options.check && (options.record || haveGenerate || haveWindow || haveAudio))
		{
			throw CliError("--check only loads the games: it opens no window, plays no sound, and does not --record or --generate");
		}
		if (haveOutput && !haveGenerate && !options.pack)
		{
			throw CliError("an output folder is only for --generate and --pack");
		}
		if (options.record && haveGenerate)
		{
			throw CliError("--record plays the game, and --generate writes it out instead; give one of them");
		}
		if (options.seed && (options.check || haveGenerate))
		{
			throw CliError("--seed is for playing: --check and --generate draw no numbers");
		}
		if (options.particles == ParticleWay::Off && haveGenerate)
		{
			throw CliError("--particles off is for playing; --generate writes the free way or the table");
		}
		if (!options.keys.empty())
		{
			if (options.check || haveGenerate || options.record)
			{
				throw CliError("--keys plays a recording back; it does not go with --check, --generate or --record");
			}
			if (options.seed)
			{
				throw CliError("--keys plays from the recording's own seed; leave out --seed");
			}
		}
		if (!options.dump.empty() && !haveFrames)
		{
			throw CliError("--dump writes what --frames played; give --frames too");
		}
		if (options.dumpEvery > 0 && options.dump.empty())
		{
			throw CliError("--dump-every says how often --dump writes; give --dump too");
		}
		if (options.answers && !haveGenerate)
		{
			throw CliError("--answers is of a program --generate writes; name the target too");
		}
		if (!options.testedBy.empty() && (!options.test || options.games.size() != 1))
		{
			throw CliError("--by names the program one game's --test is played by; give the game and --test too");
		}
		if (!options.evidence.empty() && !options.test)
		{
			throw CliError("--evidence is the folder failed tests leave a log and a picture in; give --test too");
		}
		if (options.step && !haveFrames && !options.test && options.playtest == 0)
		{
			throw CliError("--step is the length of each step --frames, --test or --playtest plays; give one of them too");
		}
		if (haveRate && physics.method == Physics::Method::Swept)
		{
			throw CliError("--physics-rate is how many steps a second --physics stepped or whole takes; give one of them too");
		}
		if (haveFraction && physics.method != Physics::Method::Whole)
		{
			throw CliError("--physics-fraction is how many bits of a place --physics whole keeps for its part of a pixel; give that too");
		}
		if (havePhysics) { options.physics = physics; }
		if (options.measure && (options.check || options.test || options.makeDemo || options.pack || haveGenerate))
		{
			throw CliError("--measure times a game as it plays: in a window, with --frames or with --playtest");
		}
		if (!options.measureTo.empty() && options.playtest > 0)
		{
			throw CliError("--measure-to writes one play, a line a frame; with --playtest give --measure");
		}
		if (options.framerate > 0 && haveFrames)
		{
			throw CliError("--framerate is for a window; --frames plays steps of --step instead");
		}
		if (!options.picture.empty() && !haveFrames)
		{
			throw CliError("--picture draws the last frame --frames played; give --frames too");
		}
		if (haveFrames)
		{
			if (options.check || haveGenerate || options.record)
			{
				throw CliError("--frames plays the game; it does not go with --check, --generate or --record");
			}
			if (haveWindow && options.window != WindowBackend::None)
			{
				throw CliError("--frames plays with no window; leave out -w, or give -w none");
			}
			if (haveAudio && options.audio != AudioBackend::None)
			{
				throw CliError("--frames plays with no sound; leave out -a, or give -a none");
			}
			options.window = WindowBackend::None;
			options.audio = AudioBackend::None;
		}

		return options;
	}

	std::string findGameFile(const std::string& game, const std::filesystem::path& gamesDirectory)
	{
		// The search itself is shared with xgegui (engine/folder.h), so the two
		// programs look in the same places.
		if (const auto found = locateGameFile(game, gamesDirectory))
		{
			return found->string();
		}

		throw CliError("file not found: " + gameFileGiven(game).string());
	}

	std::string windowBackendName(WindowBackend backend)
	{
		for (const auto& entry : windowNames)
		{
			if (entry.backend == backend)
			{
				return std::string(entry.name);
			}
		}
		return "unknown";
	}

	std::string xmlBackendName(XmlBackend backend)
	{
		for (const auto& entry : xmlNames)
		{
			if (entry.backend == backend)
			{
				return std::string(entry.name);
			}
		}
		return "unknown";
	}

	std::string audioBackendName(AudioBackend backend)
	{
		for (const auto& entry : audioNames)
		{
			if (entry.backend == backend)
			{
				return std::string(entry.name);
			}
		}
		return "unknown";
	}

	std::string usageText()
	{
		return
			"usage: xgecli [game] [options]\n"
			"\n"
			"  game                 a game name (volley) or file (volley.xml, path/to/volley.xml,\n"
			"                       or a packed volley.xge);\n"
			"                       looked for as given, then in the working directory,\n"
			"                       then in games/descriptions/ (in the working directory,\n"
			"                       next to the program, or one folder above it).\n"
			"                       Default: volley\n"
			"\n"
			"options:\n"
			"  -g, --game <game>    the game, same as giving it bare\n"
			"  -w, --window <name>  window library: " + namesOf(windowNames) + " (default " + WindowFactory::name(WindowFactory::defaultBackend()) + ")\n"
			"  -x, --xml <name>     XML library: " + namesOf(xmlNames) + " (default " + XmlDocumentFactory::name(XmlDocumentFactory::defaultBackend()) + ")\n"
			"  -a, --audio <name>   sound library: " + namesOf(audioNames) + " (default " + AudioFactory::name(AudioFactory::defaultBackend()) + ")\n"
			"  --generate <target>  write the game out as a program instead of playing it,\n"
			"                       with a generator in games/generators/ (windows-cpp, web-js)\n"
			"  --pack               pack the games given into a .xge file each, holding the\n"
			"                       game and every picture, sound and font it uses\n"
			"  --answers            with --generate: not the program, but what the game's\n"
			"                       tests ask of it (tests/answers.cpp), for --by\n"
			"  -o, --output <dir>   where --generate writes it (default <game>-<target>), or\n"
			"                       the folder --pack writes in (default the working one)\n"
			"  --record             play, and write what was played into the game file as\n"
			"                       its <demo> when the window closes (the attract mode)\n"
			"  --make-demo          make the games' <demo>s (several, or none for every game\n"
			"                       with one) by playing them with no window, and give each\n"
			"                       title a timer that plays its demo after ten seconds\n"
			"  --computer           the computer plays the first seat, looking ahead (a\n"
			"                       state's <computer> says how, if it names one)\n"
			"  --check              load the games given (several, or none for every game in\n"
			"                       games/descriptions/) and print ok or what is wrong with\n"
			"                       each; exits 1 if any is wrong\n"
			"  --test               play the tests of the games given (several, or none for\n"
			"                       every game with a file in games/tests/) with no window,\n"
			"                       and print what did not hold; exits 1 if any did not\n"
			"  --by <program>       with --test and one game: played by that program, written\n"
			"                       from the same game, in place of the engine\n"
			"  --evidence <folder>  with --test: where a test that does not hold leaves its log\n"
			"                       and picture, in place of the system's temporary files\n"
			"  --frames <n>         play n steps as fast as they go, with no window and no\n"
			"                       sound, then stop\n"
			"  --step <seconds>     with --frames or --test, how long each step is (default 1/60)\n"
			"  --physics <name>     how things move and touch, in place of the game's <physics>:\n"
			"                       swept (each touch found at its moment, the usual one),\n"
			"                       stepped (many small steps) or\n"
			"                       whole (those in whole numbers)\n"
			"  --physics-rate <n>   with --physics stepped or whole, at least n steps a second\n"
			"                       (default 200)\n"
			"  --physics-fraction <n>  with --physics whole, n bits of a place for its part of\n"
			"                       a pixel, 0 to 16 (default 16)\n"
			"  --nearby <name>      how the pairs near enough to touch are found, in place of the\n"
			"                       game's <nearby>: pairs (each looked at), grid,\n"
			"                       sorted (a list from left to right, the usual one), tiles\n"
			"                       (what stands under each that moves) or rows (strips\n"
			"                       across the screen)\n"
			"  --bodies <name>      what plays the bodies that stack, topple and hang: steps\n"
			"                       (our own, the usual one), or, where it is built in, box2d\n"
			"                       or chipmunk, to measure ours by\n"
			"  --directions <n>     things face only n ways, their sines looked up in a table, in\n"
			"                       place of the game's <angles>\n"
			"  --distances <name>   how far apart things are, in place of the game's <distances>:\n"
			"                       exact (the usual one) or rough (with no square root)\n"
			"  --pulls <name>       how every pull is added up, in place of the game's <pulls>:\n"
			"                       verlet (by the mean of what it was and becomes, the usual\n"
			"                       one), exact (by the mean speed), euler (moved, then pulled)\n"
			"                       or symplectic (pulled, then moved)\n"
			"  --speeds <name>      how far a step goes, in place of the game's <speeds>: exact\n"
			"                       (the usual one) or pixels (whole ones, in ticks)\n"
			"  --time <name>        when the game moves, in place of its <time>: passed (each\n"
			"                       frame plays the time that passed, the usual one), ticks (all\n"
			"                       of one length) or frames (a tick a frame at most, so a slow\n"
			"                       machine slows the game)\n"
			"  --time-rate <n>      n ticks a second, 4 to 1000, in place of the game's <rate>\n"
			"  --search <name>      how every hunter that searches finds its way through a maze,\n"
			"                       in place of what its <search> says:\n"
			"                       breadth (out from its target, the usual one), dijkstra (slow\n"
			"                       ground counts as further), astar (toward the hunter first)\n"
			"                       or shared (one map for all who hunt the same)\n"
			"  --lookahead <name>   how every computer looks ahead at a board, in place of what\n"
			"                       its <lookahead> says: alphabeta (what cannot matter left\n"
			"                       out, the usual one), minimax (every move there is) or\n"
			"                       playouts (each move played out by chance)\n"
			"  --chase <name>       how every chaser heads for its quarry, in place of what its\n"
			"                       <chase> says: straight (at it, the usual one), meet (where\n"
			"                       they will meet), eight (across and down at once) or four\n"
			"                       (along the longer of the two)\n"
			"  --avoid <name>       how every chaser finds its way round what is between, in\n"
			"                       place of what its <avoid> says: field (over tiles, the\n"
			"                       usual one), corners (from corner to corner) or mesh\n"
			"                       (through the open ground cut into boxes)\n"
			"  --sight <name>       how every <sight> and <light> looks past what is in the\n"
			"                       way, in place of what it says: line (a straight line, the\n"
			"                       usual one), tiles (a line over tiles), shadows (cast tile\n"
			"                       by tile) or steps (in jumps along the line)\n"
			"  --screen <name>      how each frame is drawn, in place of the game's <screen>:\n"
			"                       hardware (by the window's library, the usual one, with\n"
			"                       nothing left out of a line), whole (by the engine), changed\n"
			"                       (only what changed) or lines (a line at a time)\n"
			"  --darkness <name>    how every <darkness> is laid, in place of what it says:\n"
			"                       smooth (the usual one), bands (in a few steps), dither (in\n"
			"                       dots) or tiles (one brightness to a tile)\n"
			"  --particles <name>   how sparks, smoke and rain are worked out, in place of what\n"
			"                       the game's <particles> says: free (each for itself, the\n"
			"                       usual one), table (sixteen ways to fly, a few bytes a\n"
			"                       burst) or off (none)\n"
			"  --entry <name>       how every word is entered, in place of what its <entry>\n"
			"                       says: typed (with a pad, on the engine's own keyboard),\n"
			"                       panel (on that keyboard always) or turned (each letter up\n"
			"                       and down)\n"
			"  --menu <name>        how every menu is chosen from, in place of what its <menu>\n"
			"                       says: marked (a mark moved among the choices), numbered\n"
			"                       (a key to each) or turned (one shown at a time)\n"
			"  --view <name>        how every map is shown: above (as it is, the usual one),\n"
			"                       fronts, leaning, isometric or slanted\n"
			"  --framerate <n>      in a window, at most n frames a second, in place of the\n"
			"                       game's <framerate>; each plays the time that passed\n"
			"  --seed <n>           the random numbers start from n, so a game plays the\n"
			"                       same every time\n"
			"  --keys <file>        play back the <demo> in the file (one --record wrote, or a\n"
			"                       file that is only a <demo>) from its own seed\n"
			"  --dump <file>        with --frames, write the game's state into the file as\n"
			"                       XML at the end (games/xgedump.xsd is its schema)\n"
			"  --dump-every <n>     and every n frames on the way\n"
			"  --picture <file>     with --frames, draw the last frame into the file as a PNG\n"
			"                       (the game's size times its <scale>)\n"
			"  --log <file>         write what happens in the game into the file as it plays, a\n"
			"                       line each, with the line of the game file that did it\n"
			"  --log-only <what>    only of that topic or that object (as often as wanted);\n"
			"                       topics: " + topicList() + "\n"
			"  --picture-every <n>  with --log, a picture every n frames beside the log\n"
			"                       (<log>-000060.png), and in it how all in play then was\n"
			"  --measure            as it plays, time each part of a frame and count what it does,\n"
			"                       and print a table of it at the end (in a window, with\n"
			"                       --frames or with --playtest)\n"
			"  --measure-to <file>  and write it into the file, a line a frame, for a spreadsheet\n"
			"                       (.csv)\n"
			"  --playtest <n>       play the games given from n seeds each, by the computer and\n"
			"                       by random keys, and report how the plays ended and what\n"
			"                       in the game never came up\n"
			"  --seconds <n>        with --playtest, how long a play may last (default 120)\n"
			"  -h, --help           show this text\n"
			"\n"
			"A short option can have its value attached (-gvolley -wsdl2 -xtinyxml2 -anone); a\n"
			"long option needs a space (--game volley).\n";
	}

	std::vector<std::string> gameFilesIn(const std::filesystem::path& gamesDirectory)
	{
		std::vector<std::string> files;
		std::error_code error;
		for (const auto& entry : std::filesystem::directory_iterator(gamesDirectory, error))
		{
			if (entry.is_regular_file() && entry.path().extension() == ".xml") { files.push_back(entry.path().string()); }
		}
		std::sort(files.begin(), files.end());
		return files;
	}

	namespace
	{
		// The game loaded as for play: what stopped it, or empty.
		std::string problemLoading(const std::string& file, XmlBackend xml)
		{
			std::string problem = "it does not load";
			try
			{
				Game game{ readGame(file, xml) };
				Engine engine(game, WindowBackend::None, AudioBackend::None);
				return {};
			}
			catch (const std::exception& error)
			{
				if (*error.what() != '\0') { problem = error.what(); }
			}
			catch (...)
			{
			}
			return problem;
		}
	}

	int packGames(const std::vector<std::string>& files, const std::filesystem::path& folder, XmlBackend xml, std::ostream& out)
	{
		int failed = 0;
		for (const std::string& file : files)
		{
			const std::filesystem::path game(file);
			const std::filesystem::path package = folder / game.filename().replace_extension(".xge");
			std::string problem = problemLoading(file, xml);
			if (problem.empty())
			{
				try
				{
					const PackReport report = packGame(file, package);
					out << "packed " << package.string() << " (" << (report.bytes + 1023) / 1024 << " KB):\n";
					for (const std::string& name : report.files) { out << "  " << name << '\n'; }
					for (const auto& [written, packed] : report.moved) { out << "  (the packed game names " << packed << " for " << written << ")\n"; }
				}
				catch (const std::exception& error)
				{
					problem = error.what();
				}
			}
			if (!problem.empty())
			{
				out << game.filename().string() << " was not packed: " << problem << '\n';
				++failed;
			}
		}
		return failed;
	}

	int checkGames(const std::vector<std::string>& files, XmlBackend xml, std::ostream& out)
	{
		int failed = 0;
		for (const std::string& file : files)
		{
			const std::string problem = problemLoading(file, xml);
			out << std::filesystem::path(file).filename().string() << ": " << (problem.empty() ? "ok" : problem) << '\n';
			if (!problem.empty()) { ++failed; }
		}
		return failed;
	}

	std::filesystem::path testsFileOf(const std::filesystem::path& game)
	{
		return game.parent_path().parent_path() / "tests" / game.filename();
	}

	int testGames(const std::vector<std::string>& files, const CliOptions& options, std::ostream& out)
	{
		TestPace pace;
		pace.program = options.testedBy;
		if (options.step) { pace.step = *options.step; }
		if (options.seed) { pace.seed = *options.seed; }

		int failed = 0;
		for (const std::string& file : files)
		{
			const std::filesystem::path game(file);
			const std::string tests = testsFileOf(game).string();
			try
			{
				if (!std::filesystem::exists(tests)) { throw std::runtime_error("it has no tests: there is no " + tests); }
				const GameTests read = readTests(tests, options.xml);
				if (read.game != game.stem().string()) { throw std::runtime_error(tests + " says it tests '" + read.game + "'"); }
				pace.evidence = options.evidence.empty() ? evidenceFolderOf(file) : (std::filesystem::path(options.evidence) / game.stem()).string();
				std::size_t held = 0;
				const std::vector<TestResult> results = playTests(read, file, options.xml, pace);
				for (const TestResult& result : results)
				{
					out << (result.problem.empty() ? "ok    " : "FAIL  ") << result.name << ": " << result.says << '\n';
					if (result.problem.empty()) { ++held; continue; }
					const auto show = [&](const std::string& text)
					{
						std::istringstream lines(text);
						for (std::string line; std::getline(lines, line);) { out << "      " << line << '\n'; }
					};
					show(result.problem);
					if (result.evidence.empty()) { continue; }
					if (!options.testedBy.empty()) { out << "      the engine " << (result.heldByEngine ? "holds it" : "does not hold it either") << '\n'; }
					show(result.end);
					out << "      a log of it and a picture are in " << result.evidence << '\n';
				}
				out << game.filename().string() << ": " << held << " of " << results.size() << " tests hold\n";
				if (held < results.size()) { ++failed; }
			}
			catch (const std::exception& error)
			{
				out << game.filename().string() << ": " << error.what() << '\n';
				++failed;
			}
		}
		return failed;
	}

	LogFile::LogFile(const CliOptions& options, const std::string& gameFile)
	{
		if (options.log.empty()) { return; }
		file.open(options.log, std::ios::binary | std::ios::trunc);
		if (!file) { throw std::runtime_error("cannot write the log to " + options.log); }
		log.emplace(file, gameFile, options.logOnly);
		const std::filesystem::path path(options.log);
		log->takePictures(options.pictureEvery, (path.parent_path() / path.stem()).string());
	}

	void LogFile::follow(Game& game)
	{
		if (log) { log->follow(game); }
	}

	int playtestGames(const std::vector<std::string>& files, const CliOptions& options, std::ostream& out)
	{
		PlaytestWants wants;
		wants.seeds = options.playtest;
		wants.firstSeed = options.seed.value_or(wants.firstSeed);
		if (options.seconds > 0) { wants.seconds = static_cast<float>(options.seconds); }
		wants.step = options.step.value_or(wants.step);
		wants.xml = options.xml;
		wants.log = options.log;
		wants.logs = options.logOnly;
		wants.pictureEvery = options.pictureEvery;
		wants.measure = options.measure;
		wants.asked = allocationsMade;

		int failed = 0;
		for (const std::string& file : files)
		{
			bool stopped = false;
			try
			{
				const Playtest played = playtest(file, wants);
				writePlaytest(out, played);
				stopped = std::any_of(played.plays.begin(), played.plays.end(), [](const Playtest::Play& play) { return !play.error.empty(); });
			}
			catch (const std::exception& error)
			{
				out << std::filesystem::path(file).filename().string() << ": " << error.what() << '\n';
				stopped = true;
			}
			if (stopped) { ++failed; }
			out << (files.size() > 1 ? "\n\n" : "") << std::flush;
		}
		return failed;
	}

	int playFrames(const std::string& file, const CliOptions& options, std::ostream& out)
	{
		// The seed was fixed only for this game: what it was goes back after.
		const std::optional<unsigned int> seedBefore = fixedRandomSeed();
		if (options.seed) { fixRandomSeed(options.seed); }
		struct SeedBack
		{
			std::optional<unsigned int> seed;
			bool fixed;
			~SeedBack() { if (fixed) { fixRandomSeed(seed); } }
		} seedBack{ seedBefore, options.seed.has_value() };

		// The dump is opened first, so a file that cannot be written stops
		// the run before it plays, and is closed whole however the run ends.
		std::ofstream dump;
		if (!options.dump.empty())
		{
			dump.open(options.dump, std::ios::binary | std::ios::trunc);
			if (!dump)
			{
				out << "Error: cannot write the dump to " << options.dump << '\n';
				return EXIT_FAILURE;
			}
			const std::filesystem::path schema = std::filesystem::absolute("xgedump.xsd").lexically_normal();
			beginDump(dump, std::filesystem::path(file).filename().string() + " as xgecli played it, at each moment it was written.", schema.generic_string());
		}
		struct DumpEnd
		{
			std::ofstream& file;
			~DumpEnd() { if (file.is_open()) { endDump(file); } }
		} dumpEnd{ dump };

		int played = 0;
		std::optional<Unseen> play;
		try
		{
			LogFile log(options, file);
			play.emplace(file, options.xml);
			Measured measured(options, play->engine());
			Game& game = play->game();
			game.letComputerPlay(options.computer);
			log.follow(game);
			if (!options.keys.empty())
			{
				play->engine().replay(readDemo(options.keys, options.xml));
			}
			const float step = options.step.value_or(xge::kSixtieth);
			const auto describe = [&]
			{
				if (dump.is_open()) { game.describe(dump, static_cast<unsigned long>(played), static_cast<double>(played) * static_cast<double>(step), "  "); }
			};
			while (played < options.frames)
			{
				play->step(step);
				if (options.measure && game.drawnBy() != DrawWay::Hardware) { play->engine().render(); }
				++played;
				if (options.dumpEvery > 0 && played % options.dumpEvery == 0 && played < options.frames) { describe(); }
			}
			describe();
			if (dump.is_open() && !dump.flush())
			{
				out << "Error: cannot write the dump to " << options.dump << '\n';
				return EXIT_FAILURE;
			}
			if (!options.picture.empty() && !writePng(pictureNow(game), options.picture))
			{
				out << "Error: cannot write the picture to " << options.picture << '\n';
				return EXIT_FAILURE;
			}
			out << "played " << played << " frames of " << std::filesystem::path(file).filename().string()
				<< "; the state is " << game.getCurrentState().name << '\n';
			measured.write(out);
		}
		catch (const std::exception& error)
		{
			out << "Error: " << (played > 0 ? "in frame " + std::to_string(played + 1) + ": " : std::string()) << error.what() << '\n';
			return EXIT_FAILURE;
		}
		return EXIT_SUCCESS;
	}
}
