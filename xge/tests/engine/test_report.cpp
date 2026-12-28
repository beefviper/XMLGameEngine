// test_report.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// What xgecli says of a game it plays (cli's report.h), files replaced whole
// or not at all (engine/folder.h), and a game going along that asks for next
// to no memory.

#include "allocations.h"
#include "played.h"
#include "report.h"
#include "scratch.h"
#include "load/xml.h"
#include "engine/folder.h"
#include "engine/log.h"
#include "game/random.h"
#include "window/null.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <chrono>
#include <filesystem>
#include <iterator>
#include <memory>
#include <optional>
#include <sstream>
#include <string>
#include <thread>
#include <utility>
#include <vector>

using namespace xge;
using Catch::Matchers::ContainsSubstring;

namespace
{
	// A window closed after so many frames, so Engine::run ends.
	class ShortWindow : public NullWindow
	{
	public:
		ShortWindow(const WindowDesc& desc, int frames) : NullWindow(desc), left(frames) {}
		bool isOpen() const override { return left > 0; }
		void display() override { --left; }

	private:
		int left;
	};

	// Shows three pictures of the game: the second after standing still, as
	// while it is resized, and the third with new pictures. It then closes,
	// slowly, when next asked for its events.
	class StallingWindow : public NullWindow
	{
	public:
		using NullWindow::NullWindow;

		std::vector<std::pair<KeyCode, bool>> pollEvents() override
		{
			++asked;
			if (asked == 2) { std::this_thread::sleep_for(kStall); }
			if (asked == 4)
			{
				std::this_thread::sleep_for(kStall);
				close();
			}
			return {};
		}

		void display() override
		{
			if (asked != 3) { return; }
			std::this_thread::sleep_for(kStall);
			madeTexture();
			madeTexture();
		}

		static constexpr std::chrono::milliseconds kStall{ 150 };

	private:
		int asked{};
	};
}

TEST_CASE("xgecli says which build and libraries play the game", "[report][cli]")
{
	CliOptions options;
	std::ostringstream out;
	reportLibraries(out, "volley.xml", options);
	const std::string said = out.str();
	CHECK_THAT(said, ContainsSubstring("file:     volley.xml\n"));
	CHECK_THAT(said, ContainsSubstring("window:   " + windowBackendName(options.window)));
	CHECK_THAT(said, ContainsSubstring("xml:      " + xmlBackendName(options.xml) + " ("));
	CHECK_THAT(said, ContainsSubstring("lunasvg "));
}

TEST_CASE("xgecli says how long each step of loading took, and how the play went", "[report][cli]")
{
	for (const XmlBackend xml : XmlDocumentFactory::availableBackends())
	{
		INFO(XmlDocumentFactory::name(xml));
		Game game{ readGame("descriptions/volley.xml", xml) };
		Engine engine(game, std::make_unique<ShortWindow>(game.getWindowDesc(), 5));

		std::ostringstream loading;
		reportLoading(loading, game);
		for (const char* step : { "parse the XML", "check it against the schema", "read the game from it", "make its objects and draw their pictures", "give the window its pictures", "total" })
		{
			CHECK_THAT(loading.str(), ContainsSubstring(step));
		}
		CHECK_THAT(loading.str(), ContainsSubstring("objects:  " + std::to_string(game.getCurrentObjects().size()) + " of "));

		const PlayStart start(game);
		engine.run();
		CHECK(engine.timing().frames == 5);
		std::ostringstream play;
		reportPlay(play, game, engine, start);
		CHECK_THAT(play.str(), ContainsSubstring(", 5 frames\n"));
		CHECK_THAT(play.str(), ContainsSubstring(" times a frame\n"));
	}
}

TEST_CASE("a slow frame says whether the game, the window or the drawing took the time, and closing is none", "[report][log]")
{
	Game game{ "descriptions/volley.xml" };
	Engine engine(game, std::make_unique<StallingWindow>(game.getWindowDesc()));
	std::ostringstream written;
	{
		Log log(written, "descriptions/volley.xml", { { Topic::Speed }, {} });
		log.follow(game);
		engine.run();
	}

	const double stall = static_cast<double>(StallingWindow::kStall.count());
	const Engine::Timing& played = engine.timing();
	CHECK(played.frames == 3);
	CHECK(played.longestWindow >= stall);
	CHECK(played.windowing < 2 * stall);   // not the closing
	CHECK(played.longestStep < stall);
	CHECK(played.drawing >= stall);

	std::vector<std::string> slow;
	std::istringstream lines(written.str());
	for (std::string line; std::getline(lines, line);)
	{
		if (line.find("a slow frame: ") != std::string::npos) { slow.push_back(line); }
	}
	INFO(written.str());
	REQUIRE(slow.size() == 2);
	CHECK_THAT(slow[0], !ContainsSubstring("new picture"));
	CHECK_THAT(slow[1], ContainsSubstring(" ms to draw, 2 new pictures"));
}

// Volley is a plain game; the dice of Five Dice, the cards of Homefold and
// the maze of Crumbs each once made the same things over again every frame.
TEST_CASE("a game going along hardly asks for memory", "[report][allocations]")
{
	fixRandomSeed(3u);
	for (const char* name : { "volley", "fivedice", "homefold", "crumbs", "scaffold" })
	{
		INFO(name);
		played::Played play{ std::string("descriptions/") + name + ".xml" };
		const std::string title = play.state();
		play.tap(KeyCode::Num1);
		REQUIRE(play.state() != title);
		constexpr int frames = 300;
		const auto going = [&] { for (int frame = 0; frame < frames; ++frame) { play.engine.input(); play.engine.update(kSixtieth); } };
		going();
		allocationsBySize();
		const unsigned long long before = allocationsMade();
		going();
		const unsigned long long aFrame = (allocationsMade() - before) / frames;
		INFO("in " << frames << " frames: " << allocationsBySize());
		// A few here, more in Visual C++, whose empty sets and maps ask too;
		// making things over again each frame is hundreds.
		CHECK(aFrame < 25);
	}
	fixRandomSeed(std::nullopt);
}

TEST_CASE("a file is replaced whole, and one that cannot be is left as it was", "[report][files]")
{
	const std::filesystem::path folder = std::filesystem::temp_directory_path() / scratchName("xge_replace");
	std::filesystem::create_directories(folder);
	const std::filesystem::path file = folder / "game.xml";
	replaceFile(file, "one\r\n");
	CHECK(fileText(file) == "one\r\n");
	replaceFile(file, "");
	CHECK(fileText(file).empty());
	CHECK(std::distance(std::filesystem::directory_iterator(folder), {}) == 1);

	CHECK_THROWS_WITH(fileText(folder / "none.xml"), ContainsSubstring("could not read"));
	CHECK_THROWS_WITH(replaceFile(folder / "none" / "game.xml", "two"), ContainsSubstring("could not write"));
	// A folder of that name cannot be replaced by a file.
	std::filesystem::create_directories(folder / "taken" / "inside");
	CHECK_THROWS_WITH(replaceFile(folder / "taken", "two"), ContainsSubstring("could not write"));
	CHECK(std::filesystem::is_directory(folder / "taken" / "inside"));
	std::filesystem::remove_all(folder);
}
