// test_engine_input.cpp
// XML Game Engine
// author: beefviper
// date: Sept 29, 2026
//
// Catch2 tests for Engine's key handling (Engine::handleKeyPressed and
// handleKeyReleased) against real xge::Games built from games/descriptions/brickbat.xml
// and games/descriptions/prismfall.xml, driven through a fake Window so no real
// window is opened.
//
// The current state decides what a held key means. Brickbat's "paused"
// state shows the player but binds only Space, so while it is up the
// player must not respond to a held Left, and must pick Left back up on
// return to "playing" if it is still down - and the other way round for a
// key first pressed during the pause. Regressions covered: a key's release
// used to be looked up in whichever state was active when it was let go,
// and a held key kept driving the player through a state that did not bind
// it.

#include "copies.h"
#include "scratch.h"
#include "engine/engine.h"
#include "file_text.h"
#include "game/game.h"
#include "window/null.h"

#include <catch2/catch_test_macros.hpp>

#include <filesystem>
#include <fstream>
#include <iterator>
#include <memory>
#include <string>
#include <utility>
#include <vector>

using namespace xge;

namespace
{
	// A Window that reports the key changes it is given, once, and can be
	// closed: what Engine::pump() and isWindowOpen() are tested with.
	class ScriptedWindow : public NullWindow
	{
	public:
		bool isOpen() const override { return open; }
		std::vector<std::pair<KeyCode, bool>> pollEvents() override { return std::exchange(queued, {}); }

		void toggleFullscreen() override { ++fullscreenToggles; }

		bool open{ true };
		std::vector<std::pair<KeyCode, bool>> queued;
		int fullscreenToggles{ 0 };
	};

	// brickbat.xml's <variable name="step">480</variable>.
	constexpr float kStep = 480.0f;

	void tap(Engine& engine, KeyCode key)
	{
		engine.handleKeyPressed(key);
		engine.handleKeyReleased(key);
	}
}

TEST_CASE("a held key stops driving the player while a state without it is up, and resumes on return", "[engine_input]")
{
	Game game{ "descriptions/brickbat.xml" };
	Engine engine(game, std::make_unique<NullWindow>());
	Object& player = game.object("player");

	tap(engine, KeyCode::Num1); // title -> playing

	engine.handleKeyPressed(KeyCode::Left);
	REQUIRE(player.velocity.x == -kStep);

	tap(engine, KeyCode::Pause); // pause: "paused" binds only Pause and the pad's Start
	CHECK(game.getCurrentState().name == "paused");
	CHECK(player.velocity.x == 0.0f);

	tap(engine, KeyCode::Pause); // unpause, Left still down
	CHECK(game.getCurrentState().name == "playing");
	CHECK(player.velocity.x == -kStep);

	engine.handleKeyReleased(KeyCode::Left);
	CHECK(player.velocity.x == 0.0f);
}

TEST_CASE("a key pressed in a state that does not bind it starts driving the player once a state that does is entered", "[engine_input]")
{
	Game game{ "descriptions/brickbat.xml" };
	Engine engine(game, std::make_unique<NullWindow>());
	Object& player = game.object("player");

	tap(engine, KeyCode::Num1); // title -> playing
	tap(engine, KeyCode::Pause); // pause

	engine.handleKeyPressed(KeyCode::Left); // no Left binding in "paused"
	CHECK(player.velocity.x == 0.0f);

	tap(engine, KeyCode::Pause); // unpause
	CHECK(player.velocity.x == -kStep);

	engine.handleKeyReleased(KeyCode::Left);
	CHECK(player.velocity.x == 0.0f);
}

TEST_CASE("releasing a key while paused leaves the player stopped after unpausing", "[engine_input]")
{
	Game game{ "descriptions/brickbat.xml" };
	Engine engine(game, std::make_unique<NullWindow>());
	Object& player = game.object("player");

	tap(engine, KeyCode::Num1); // title -> playing

	engine.handleKeyPressed(KeyCode::Left);
	tap(engine, KeyCode::Pause); // pause
	engine.handleKeyReleased(KeyCode::Left);
	tap(engine, KeyCode::Pause); // unpause

	CHECK(player.velocity.x == 0.0f);
}

TEST_CASE("a key pressed and released while paused never moves the player", "[engine_input]")
{
	Game game{ "descriptions/brickbat.xml" };
	Engine engine(game, std::make_unique<NullWindow>());
	Object& player = game.object("player");

	tap(engine, KeyCode::Num1); // title -> playing
	tap(engine, KeyCode::Pause); // pause

	tap(engine, KeyCode::Left);
	tap(engine, KeyCode::Pause); // unpause

	CHECK(player.velocity.x == 0.0f);
}

TEST_CASE("holding a state-changing key through the change does not trigger it again", "[engine_input]")
{
	Game game{ "descriptions/brickbat.xml" };
	Engine engine(game, std::make_unique<NullWindow>());

	// Space is bound to a state change in title and in the end screen. Held
	// down, it must take title to playing once, and do nothing more.
	engine.handleKeyPressed(KeyCode::Num1);
	CHECK(game.getCurrentState().name == "playing");

	engine.handleKeyReleased(KeyCode::Num1);
	CHECK(game.getCurrentState().name == "playing");
}

TEST_CASE("an ordinary press and release in one state is unchanged", "[engine_input]")
{
	Game game{ "descriptions/brickbat.xml" };
	Engine engine(game, std::make_unique<NullWindow>());
	Object& player = game.object("player");

	tap(engine, KeyCode::Num1); // title -> playing

	engine.handleKeyPressed(KeyCode::Right);
	CHECK(player.velocity.x == kStep);
	engine.handleKeyReleased(KeyCode::Right);
	CHECK(player.velocity.x == 0.0f);
}

TEST_CASE("a held shine key does not shine again when its state returns", "[engine_input]")
{
	Game game{ "descriptions/prismfall.xml" };
	Engine engine(game, std::make_unique<NullWindow>());
	tap(engine, KeyCode::Num1); // title -> playing

	engine.handleKeyPressed(KeyCode::Space); // shine
	game.settleSpawns();
	REQUIRE(copies::count(game, "beam") == 1);

	// Used up: the beam is gone and the key is still down.
	game.resetObject("beam");
	game.settleSpawns();
	tap(engine, KeyCode::Pause); // pause
	tap(engine, KeyCode::Pause); // unpause
	game.settleSpawns();

	CHECK(copies::count(game, "beam") == 0);
}

TEST_CASE("the key that starts Prism Fall does not also shine a beam", "[engine_input]")
{
	Game game{ "descriptions/prismfall.xml" };
	Engine engine(game, std::make_unique<NullWindow>());
	// 1 starts the game from the menu. Held down through
	// the change, it must only start the game.
	engine.handleKeyPressed(KeyCode::Num1);
	CHECK(game.getCurrentState().name == "playing");
	game.settleSpawns();
	CHECK(copies::count(game, "beam") == 0);

	engine.handleKeyReleased(KeyCode::Num1);
	game.settleSpawns();
	CHECK(copies::count(game, "beam") == 0);
}

TEST_CASE("a key pressed while pumped is dropped, and one let go is let go", "[engine_input]")
{
	Game game{ "descriptions/brickbat.xml" };
	auto scripted = std::make_unique<ScriptedWindow>();
	ScriptedWindow& window = *scripted;
	Engine engine(game, std::move(scripted));

	// 1 starts the game from the menu. Pressed while the game is paused,
	// it must not start it when the game runs again.
	window.queued = { { KeyCode::Num1, true }, { KeyCode::Num1, false } };
	engine.pump();
	engine.input(); engine.update(xge::kSixtieth);
	CHECK(game.getCurrentState().name != "playing");

	// Held when the game paused and let go meanwhile: not still held after.
	window.queued = { { KeyCode::Num1, true } };
	engine.input();
	window.queued = { { KeyCode::Num1, false } };
	engine.pump();
	engine.input();
	window.queued = { { KeyCode::Num1, true } };
	engine.input(); engine.update(xge::kSixtieth);
	CHECK(game.getCurrentState().name == "playing");
}

TEST_CASE("the engine knows when its window has been closed", "[engine_input]")
{
	Game game{ "descriptions/brickbat.xml" };
	auto scripted = std::make_unique<ScriptedWindow>();
	ScriptedWindow& window = *scripted;
	Engine engine(game, std::move(scripted));

	CHECK(engine.isWindowOpen());

	window.open = false;
	CHECK_FALSE(engine.isWindowOpen());
}

TEST_CASE("every shipped game follows the shared key conventions", "[engine_input]")
{
	// 1 starts, Space plays again (never Enter), the Pause key (or the pad's
	// Start) pauses and plays on, and player one is on W, A, S and D (never Z;
	// Q turns or cycles back beside E). A game of one screen (volley_min) has
	// nothing for 1 or Space to do.
	int checked = 0;
	for (const auto& entry : std::filesystem::directory_iterator("descriptions"))
	{
		if (entry.path().extension() != ".xml") { continue; }
		// Other tests write scratch games here while this one runs, side by
		// side under ctest, and one half written can look like anything.
		if (entry.path().stem().string().find("_scratch") != std::string::npos) { continue; }

		std::ifstream in(entry.path());
		std::string text = fileText(in);
		// A <demo>'s keys are what a player pressed, typing included, not the game's.
		if (const std::size_t demo = text.find("<demo>"); demo != std::string::npos) { text.erase(demo, text.find("</demo>", demo) - demo); }

		INFO(entry.path().string());
		// A key is button="name", or <button>name</button> among several.
		const auto names = [&](const std::string& key)
		{
			return text.find("button=\"" + key + "\"") != std::string::npos || text.find("<button>" + key + "</button>") != std::string::npos;
		};
		CHECK_FALSE(names("enter"));
		CHECK_FALSE(names("z"));
		const bool oneScreen = text.find("<state ") == text.rfind("<state ");
		CHECK((oneScreen || names("space")));
		CHECK((oneScreen || names("num1")));
		// P and Escape pause nothing: the one pause key is Pause.
		CHECK_FALSE(names("p"));
		CHECK_FALSE(names("escape"));
		// The keys and what they do, however they are laid out.
		std::string packed = text;
		std::erase_if(packed, [](char c) { return c == ' ' || c == '\t' || c == '\r' || c == '\n'; });
		// F11 fills the screen, or goes back to a window, in every state.
		CHECK(packed.find("<inputs><input><button>f11</button><fullscreen/></input></inputs><statename=") != std::string::npos);
		// A board game whose computer thinks for seat 2 has 0 on the title: it plays every side, to watch.
		if (text.find("<computer seat=\"2\">") != std::string::npos && text.find("<think object=\"cursor\"") != std::string::npos)
		{
			CHECK(packed.find("<input><button>num0</button><button>numpad0</button><people>0</people>") != std::string::npos);
		}
		const std::string pauseKeys = "<input><button>pause</button><button>pad1.start</button>";
		if (text.find("<state name=\"paused\">") != std::string::npos)
		{
			CHECK(packed.find(pauseKeys + "<pop/>") != std::string::npos);
			CHECK(packed.find(pauseKeys + "<pushstate=\"paused\"/>") != std::string::npos);
		}
		++checked;
	}
	CHECK(checked >= 10);
}

TEST_CASE("F11 fills the screen, or goes back to a window, from every state", "[engine_input]")
{
	Game game{ "descriptions/brickbat.xml" };
	auto scripted = std::make_unique<ScriptedWindow>();
	ScriptedWindow& window = *scripted;
	Engine engine(game, std::move(scripted));
	const auto pressF11 = [&]
	{
		tap(engine, KeyCode::F11);
		engine.update(xge::kSixtieth);
	};

	pressF11();
	CHECK(window.fullscreenToggles == 1);
	tap(engine, KeyCode::Num1);
	REQUIRE(game.getCurrentState().name == "playing");
	pressF11();
	CHECK(window.fullscreenToggles == 2);
	tap(engine, KeyCode::Pause);
	REQUIRE(game.getCurrentState().name == "paused");
	pressF11();
	CHECK(window.fullscreenToggles == 3);
	// Not asked again by a frame without the key.
	engine.update(xge::kSixtieth);
	CHECK(window.fullscreenToggles == 3);
}

TEST_CASE("A state's own input wins over one beside the states for the same button", "[engine_input]")
{
	struct Scratch
	{
		std::filesystem::path path{ scratchName("descriptions/shared_inputs_scratch.xml") };
		~Scratch() { std::error_code ignored; std::filesystem::remove(path, ignored); }
	} scratch;
	const std::filesystem::path& path = scratch.path;
	{
		std::ofstream out(path);
		out << R"(<game>
  <window name="t"><width>200</width><height>100</height></window>
  <variables><variable name="unused">0</variable></variables>
  <states>
    <objects>
      <object name="status">
        <sprite><rectangle><width>1</width><height>1</height><color>black</color></rectangle></sprite>
        <position><x>0</x><y>0</y></position>
        <variables><variable name="presses">0</variable></variables>
      </object>
    </objects>
    <inputs>
      <input><button>f11</button><fullscreen /></input>
      <input><button>space</button><inc variable="status.presses">1</inc></input>
    </inputs>
    <state name="first">
      <shows><show object="status" /></shows>
      <inputs><input><button>num1</button><push state="second" /></input></inputs>
    </state>
    <state name="second">
      <shows><show object="status" /></shows>
      <inputs><input><button>space</button><inc variable="status.presses">10</inc></input></inputs>
    </state>
  </states>
</game>
)";
	}
	{
		Game game{ path.string() };
		auto scripted = std::make_unique<ScriptedWindow>();
		ScriptedWindow& window = *scripted;
		Engine engine(game, std::move(scripted));
		tap(engine, KeyCode::Space);
		engine.update(xge::kSixtieth);
		CHECK(game.object("status").variable.at("presses") == 1.0f);
		tap(engine, KeyCode::Num1);
		engine.update(xge::kSixtieth);
		REQUIRE(game.getCurrentState().name == "second");
		tap(engine, KeyCode::Space);
		engine.update(xge::kSixtieth);
		CHECK(game.object("status").variable.at("presses") == 11.0f);
		tap(engine, KeyCode::F11);
		engine.update(xge::kSixtieth);
		CHECK(window.fullscreenToggles == 1);
	}
}

TEST_CASE("The mouse of Crumbs sets off left as GET READY ends, or the way a key held through it asks", "[engine_input][crumbs]")
{
	const auto setOff = [](bool holdRight)
	{
		Game game{ "descriptions/crumbs.xml" };
		Engine engine(game, std::make_unique<NullWindow>());
		tap(engine, KeyCode::Num1); // title -> playing, under READY!
		if (holdRight) { engine.handleKeyPressed(KeyCode::D); }
		engine.input(); engine.update(xge::kSixtieth);
		CHECK(game.getCurrentState().name == "ready");
		const float start = game.object("playing.mouse").position.x;
		for (int frame = 0; frame < 300 && game.getCurrentState().name != "playing"; ++frame) { engine.input(); engine.update(xge::kSixtieth); }
		CHECK(game.getCurrentState().name == "playing");
		for (int frame = 0; frame < 10; ++frame) { engine.input(); engine.update(xge::kSixtieth); }
		return game.object("playing.mouse").position.x - start;
	};

	// About ten frames at his speed of 2, from where he stood (a held key
	// takes over a frame after READY! ends).
	CHECK(setOff(false) < -16.0f);
	CHECK(setOff(false) > -24.0f);
	CHECK(setOff(true) > 16.0f);
	CHECK(setOff(true) < 24.0f);
}
