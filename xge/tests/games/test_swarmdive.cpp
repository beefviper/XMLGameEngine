// test_swarmdive.cpp
// XML Game Engine
// author: beefviper
// date: Oct 5, 2026
//
// Catch2 tests for <paths> and <follow> (Game::follow, Game::applyPaths) and
// for games/descriptions/swarmdive.xml, the game they were made for: a path flown step by
// step at its speed, home, a start, a stagger, the commands of a step, what
// ends a path, the mistakes a game file can make with them, and Swarm Dive
// played frame by frame through a real xge::Engine with no window: the swarm
// flying in to its places (none drawn there first), a dive that weaves down,
// wraps and comes home, a shot hornet scoring, a new swarm when the last one
// is down (the swarm is the playing state's one scene, put back with
// <reset scene>), the pause
// drawing the game still, and the table of the best five: initials asked
// for, ranked, and kept in a file, two players taking turns, and the demo
// the title plays when left alone.

#include "scratch.h"
#include "engine/engine.h"
#include "game/game.h"
#include "load/xml.h"
#include "play/executor.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <cmath>
#include <filesystem>
#include <fstream>
#include <memory>
#include <set>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using Catch::Approx;
using Catch::Matchers::ContainsSubstring;

namespace
{
	// Keys pressed at the window (as a player's would be) go in `typed`.
	class FakeWindow : public Window
	{
	public:
		explicit FakeWindow(std::vector<std::pair<KeyCode, bool>>& keys) : typed(keys) {}
		bool isOpen() const override { return true; }
		void close() override {}
		void init(std::vector<Object>&) override {}
		std::vector<std::pair<KeyCode, bool>> pollEvents() override { return std::exchange(typed, {}); }
		void clear(const std::string&) override {}
		void draw(Object&) override {}
		void display() override {}

	private:
		std::vector<std::pair<KeyCode, bool>>& typed;
	};

	struct Play
	{
		std::vector<std::pair<KeyCode, bool>> typed;
		Game game;
		Engine engine;

		explicit Play(const char* file) : Play(readGame(file)) {}

		explicit Play(GameData data)
			: game(std::move(data)), engine(game, std::make_unique<FakeWindow>(typed))
		{
			for (auto& object : game.getCurrentObjects())
			{
				object.size = measureShapeSize(object.drawn.picture);
			}
		}

		void tap(KeyCode key)
		{
			engine.handleKeyPressed(key);
			engine.handleKeyReleased(key);
		}

		void frames(int count)
		{
			for (int i = 0; i < count; ++i) { engine.input(); engine.update(xge::kSixtieth); }
		}

		std::string state() { return game.getCurrentState().name; }
		Object& object(const char* name) { return game.object(name); }

		template <class Test> int count(Test test)
		{
			int n = 0;
			for (auto& object : game.getCurrentObjects())
			{
				if (object.objClass == "hornet" && test(object)) { ++n; }
			}
			return n;
		}
	};

	bool isHome(const Game& game, const Object& object)
	{
		const Vector2f home = game.startOf(object).position;
		return std::abs(object.position.x - home.x - object.shifted.x) < 0.01f
			&& std::abs(object.position.y - home.y - object.shifted.y) < 0.01f;
	}

	// A file in the temporary folder, removed afterwards.
	struct ScratchFile
	{
		std::filesystem::path path;
		~ScratchFile() { std::error_code ignored; std::filesystem::remove(path, ignored); }
	};

	// A game of boxes on one screen, with the paths given, loaded the way
	// Engine starts one: first state shown, every shape measured.
	struct Loaded
	{
		ScratchFile file;
		Game game;

		Loaded(const std::string& paths, const std::string& objects, const std::string& stateExtra = "") :
			file{ write(paths, objects, stateExtra) },
			game(file.path.string())
		{
			game.setCurrentState(0);
			for (auto& object : game.getCurrentObjects())
			{
				object.size = measureShapeSize(object.drawn.picture);
			}
		}

		static std::filesystem::path write(const std::string& paths, const std::string& objects, const std::string& stateExtra)
		{
			const std::filesystem::path path = std::filesystem::temp_directory_path() / scratchName("xge_paths_scratch.xml");
			std::ofstream out(path);
			out << "<game><window name=\"paths\"><width>200</width><height>100</height><background>black</background>"
				"<framerate>10</framerate></window><variables><variable name=\"unused\">0</variable></variables>"
				<< paths << "<states><objects>" << objects << "</objects><state name=\"playing\"><shows><show object=\"a\" /><show object=\"b\" /></shows>"
				"<inputs></inputs>" << stateExtra << "</state></states></game>";
			return path;
		}

		// Frames of the window's ten a second: a timer of 0.1 goes off each
		// one, and a path's speed of 20 a second goes 2 pixels.
		void frames(int count)
		{
			for (int i = 0; i < count; ++i) { game.updateObjects(0.1f); }
		}
	};

	std::string box(const std::string& name, int x, int y, const std::string& extra = "")
	{
		return "<object name=\"" + name + "\"><sprite><rectangle><width>4</width><height>4</height><color>white</color></rectangle></sprite>"
			"<position><x>" + std::to_string(x) + "</x><y>" + std::to_string(y) + "</y></position><velocity><x>0</x><y>0</y></velocity>"
			"<collisions><off /></collisions>" + extra + "</object>";
	}

	const std::string kSquare = "<paths><path name=\"square\"><speed>20</speed>"
		"<step><x>10</x><y>0</y></step><step><x>0</x><y>10</y></step><home /></path></paths>";
}

// ---------------------------------------------------------------- the verb

TEST_CASE("a path is flown a step at a time at its speed, and home takes the object back to its place", "[paths]")
{
	Loaded loaded(kSquare, box("a", 50, 50) + box("b", 0, 0));
	Object& a = loaded.game.object("a");
	loaded.game.follow(a, "square");
	CHECK(loaded.game.isFollowing(a));

	loaded.frames(5);
	CHECK(a.position.x == Approx(60.0f));
	CHECK(a.position.y == Approx(50.0f));

	loaded.frames(5);
	CHECK(a.position.x == Approx(60.0f));
	CHECK(a.position.y == Approx(60.0f));

	// Home is the diagonal back, at the same speed: about 7.07 frames.
	loaded.frames(7);
	CHECK(loaded.game.isFollowing(a));
	loaded.frames(2);
	CHECK_FALSE(loaded.game.isFollowing(a));
	CHECK(isHome(loaded.game, a));
	CHECK(a.velocity.x == 0.0f);
	CHECK(a.velocity.y == 0.0f);
}

TEST_CASE("a path with a start puts the object there first, and a stagger sends a group one behind another", "[paths]")
{
	const std::string paths = "<paths><path name=\"in\"><speed>50</speed><start><x>-20</x><y>10</y></start>"
		"<step><x>20</x><y>0</y></step><home /></path></paths>";
	const std::string group = "<group name=\"b\"><sprite><rectangle><width>4</width><height>4</height><color>white</color></rectangle></sprite>"
		"<position><y>40</y></position><velocity><x>0</x><y>0</y></velocity><collisions><off /></collisions>"
		"<member><position><x>100</x></position></member><member><position><x>120</x></position></member><member><position><x>140</x></position></member></group>";
	Loaded loaded(paths, box("a", 0, 0) + group);

	// Half a second apart is 5 frames of a tenth of a second.
	loaded.game.follow("b", "in", 0.5f);
	Object& first = loaded.game.object("b.1");
	Object& second = loaded.game.object("b.2");
	Object& third = loaded.game.object("b.3");
	CHECK(first.position.x == Approx(-20.0f));
	CHECK(third.position.x == Approx(-20.0f));
	CHECK(loaded.game.parts().onPaths.get(second.id).wait == 0.5f);
	CHECK(loaded.game.parts().onPaths.get(third.id).wait == 1.0f);

	loaded.frames(4);
	CHECK(first.position.x == Approx(0.0f));
	CHECK(second.position.x == Approx(-20.0f));

	loaded.frames(100);
	CHECK(isHome(loaded.game, first));
	CHECK(isHome(loaded.game, second));
	CHECK(isHome(loaded.game, third));
	CHECK_FALSE(loaded.game.isFollowing(third));
}

TEST_CASE("a step runs its commands as it sets off, and an object on a path finishes it before another", "[paths]")
{
	const std::string paths = "<paths><path name=\"count\"><speed>10</speed>"
		"<step><x>3</x><y>0</y><inc variable=\"a.n\" /></step><step><x>-3</x><y>0</y><inc variable=\"a.n\">10</inc></step></path></paths>";
	Loaded loaded(paths, box("a", 50, 50, "<variables><variable name=\"n\">0</variable></variables>") + box("b", 0, 0));
	Object& a = loaded.game.object("a");

	loaded.game.follow(a, "count");
	loaded.frames(1);
	CHECK(a.variable.at("n") == 1.0f);

	// A second <follow> while it is on its way does nothing.
	loaded.game.follow(a, "count");
	loaded.frames(3);
	CHECK(a.variable.at("n") == 11.0f);
	loaded.frames(3);
	CHECK(a.variable.at("n") == 11.0f);
	CHECK_FALSE(loaded.game.isFollowing(a));
	CHECK(isHome(loaded.game, a));
}

TEST_CASE("a reset ends a path, and an object out of play is not moved along it", "[paths]")
{
	Loaded loaded(kSquare, box("a", 50, 50) + box("b", 0, 0));
	Object& a = loaded.game.object("a");

	loaded.game.follow(a, "square");
	loaded.frames(3);
	loaded.game.resetObject("a");
	CHECK_FALSE(loaded.game.isFollowing(a));
	CHECK(isHome(loaded.game, a));

	loaded.game.follow(a, "square");
	loaded.frames(3);
	a.isVisible = false;
	loaded.frames(3);
	CHECK(loaded.game.isFollowing(a));
	CHECK(a.position.x == Approx(56.0f));
}

TEST_CASE("a <follow> in a timer sends its own object, and in a state needs object=", "[paths]")
{
	Loaded loaded(kSquare, box("a", 50, 50, "<timers><timer><after>0.1</after><follow path=\"square\" /></timer></timers>") + box("b", 0, 0));
	loaded.frames(1);
	CHECK(loaded.game.isFollowing(loaded.game.object("a")));
	CHECK_FALSE(loaded.game.isFollowing(loaded.game.object("b")));

	Loaded fromState(kSquare, box("a", 50, 50) + box("b", 0, 0),
		"<timers><timer><after>0.1</after><follow path=\"square\" object=\"b\" /></timer></timers>");
	fromState.frames(1);
	CHECK(fromState.game.isFollowing(fromState.game.object("b")));
	CHECK_FALSE(fromState.game.isFollowing(fromState.game.object("a")));
}

TEST_CASE("<nearest> in a <follow> sends only that many, the nearest to the one doing it", "[paths]")
{
	const std::string group = "<group name=\"b\"><sprite><rectangle><width>4</width><height>4</height><color>white</color></rectangle></sprite>"
		"<position><y>40</y></position><velocity><x>0</x><y>0</y></velocity><collisions><off /></collisions>"
		"<member><position><x>100</x></position></member><member><position><x>120</x></position></member><member><position><x>140</x></position></member></group>";
	Loaded loaded(kSquare, box("a", 135, 0,
		"<timers><timer><after>0.1</after><follow path=\"square\" object=\"b\"><nearest>2</nearest></follow></timer></timers>") + group);
	loaded.frames(1);
	CHECK_FALSE(loaded.game.isFollowing(loaded.game.object("b.1")));
	CHECK(loaded.game.isFollowing(loaded.game.object("b.2")));
	CHECK(loaded.game.isFollowing(loaded.game.object("b.3")));
	CHECK_FALSE(loaded.game.isFollowing(loaded.game.object("a")));
}

TEST_CASE("<shift> moves objects and the places they go home to; one on a path only has its place moved", "[paths]")
{
	Loaded loaded(kSquare, box("a", 50, 50) + box("b", 0, 0,
		"<timers><timer><every>0.1</every><shift object=\"a\"><x>1</x></shift></timer></timers>"));
	Object& a = loaded.game.object("a");
	loaded.frames(3);
	CHECK(a.position.x == Approx(53.0f));
	CHECK(isHome(loaded.game, a));

	// Sent round the square, it is not pushed along by the shift, but
	// comes home to where the shift has taken its place meanwhile.
	loaded.game.follow(a, "square");
	loaded.frames(5);
	CHECK(a.position.x == Approx(63.0f));
	CHECK(a.shifted.x == Approx(8.0f));
	loaded.frames(40);
	CHECK_FALSE(loaded.game.isFollowing(a));
	CHECK(isHome(loaded.game, a));

	// A reset puts it back where the file says.
	loaded.game.resetObject("a");
	CHECK(a.position.x == Approx(50.0f));
	CHECK(a.shifted.x == Approx(0.0f));
}

TEST_CASE("a path step that names something live is worked out as it starts, with self the one following", "[paths]")
{
	const std::string paths = "<paths><path name=\"aim\"><speed>20</speed>"
		"<step><x><subtract><value>b.x</value><value><self>x</self></value></subtract></x><y>0</y></step><home /></path></paths>";
	Loaded loaded(paths, box("a", 50, 50) + box("b", 10, 0));
	Object& a = loaded.game.object("a");
	Object& b = loaded.game.object("b");
	b.position.x = 30.0f;
	loaded.game.follow(a, "aim");
	loaded.frames(1);

	// Moving b once the step has started changes nothing.
	b.position.x = 0.0f;
	loaded.frames(9);
	CHECK(a.position.x == Approx(30.0f));
	loaded.frames(20);
	CHECK(isHome(loaded.game, a));
}

TEST_CASE("a step's commands can name the one flying it as self, whoever sent it", "[paths]")
{
	const std::string paths = "<paths><path name=\"count\"><speed>10</speed>"
		"<step><x>3</x><y>0</y><inc who=\"self\" variable=\"n\"><self>x</self></inc></step></path></paths>";
	const std::string group = "<group name=\"b\"><sprite><rectangle><width>4</width><height>4</height><color>white</color></rectangle></sprite>"
		"<position><y>40</y></position><velocity><x>0</x><y>0</y></velocity><collisions><off /></collisions>"
		"<variables><variable name=\"n\">0</variable></variables>"
		"<member><position><x>100</x></position></member><member><position><x>120</x></position></member></group>";
	Loaded loaded(paths, box("a", 0, 0, "<timers><timer><after>0.1</after><follow path=\"count\" object=\"b\" /></timer></timers>") + group);
	loaded.frames(2);
	CHECK(loaded.game.object("b.1").variable.at("n") == 100.0f);
	CHECK(loaded.game.object("b.2").variable.at("n") == 120.0f);

	// One that cannot be sent along it says nothing of it; one that can and
	// has no such variable stops the load, naming it.
	CHECK_THROWS_WITH(Loaded(paths, box("a", 0, 0, "<timers><timer><after>0.1</after><follow path=\"count\" /></timer></timers>") + group),
		ContainsSubstring("flown by 'a'"));
}

TEST_CASE("mistakes with paths are turned away when the game loads, saying where", "[paths][errors]")
{
	const auto fails = [](const std::string& paths, const std::string& objects, const std::string& stateExtra, const std::string& expected)
	{
		INFO(paths << objects << stateExtra);
		CHECK_THROWS_WITH(Loaded(paths, objects, stateExtra), ContainsSubstring(expected));
	};

	const std::string both = box("a", 0, 0) + box("b", 0, 0);
	fails(kSquare, box("a", 0, 0, "<timers><timer><after>1</after><follow path=\"circle\" /></timer></timers>") + box("b", 0, 0), "",
		"<follow path=\"circle\" /> names no path");
	fails(kSquare, both, "<timers><timer><after>1</after><follow path=\"square\" /></timer></timers>", "needs object=\"...\" here");
	fails(kSquare, both, "<timers><timer><after>1</after><follow path=\"square\" object=\"c\" /></timer></timers>", "<follow> names 'c'");
	fails("<paths><path name=\"p\"><speed>0</speed><home /></path></paths>", both, "", "the <speed> is not above 0");
	fails("<paths><path name=\"p\"><speed>10</speed></path></paths>", both, "", "path[1]: expected one of <step>, <home> but the element ends");
	fails("<paths><path name=\"p\"><speed>10</speed><home /></path><path name=\"p\"><speed>10</speed><home /></path></paths>", both, "",
		"already a path of that name");
	fails("<paths><path name=\"p\"><speed>10</speed><wait /></path></paths>", both, "", "path[1]: unexpected element <wait>, expected one of <step>, <home>");
	fails(kSquare, both, "<timers><timer><after>1</after><shift object=\"a\" /></timer></timers>", "<shift>");
	fails(kSquare, both, "<timers><timer><after>1</after><shift object=\"c\"><x>1</x></shift></timer></timers>", "'c'");
	fails(kSquare, box("a", 0, 0, "<timers><timer><after>1</after><follow path=\"square\"><nearest>1</nearest></follow></timer></timers>") + box("b", 0, 0), "",
		"<nearest>");
	fails(kSquare, both, "<timers><timer><after>1</after><follow path=\"square\" object=\"b\"><nearest>0</nearest></follow></timer></timers>", "<nearest>");
}

// ---------------------------------------------------------------- Swarm Dive

TEST_CASE("swarmdive.xml loads 46 hornets in six rows, a dragonfly and six paths", "[swarmdive]")
{
	Play play("descriptions/swarmdive.xml");

	CHECK(play.state() == "title");
	CHECK(play.count([](const Object& object) { return object.isVisible; }) == 46);
	CHECK(play.game.getPaths().size() == 6);
	CHECK(play.object("dragonfly").variable.at("lives") == 3.0f);

	// The dive swings out 48 to the left, then turns toward the dragonfly in two
	// steps worked out as they start; down it adds up to the window's height
	// and a hornet's, which is what wrapping at the bottom takes off again.
	float across = 0.0f;
	float down = 0.0f;
	int aimed = 0;
	for (const auto& step : play.game.getPaths().at("dive").steps)
	{
		if (step.liveX) { ++aimed; }
		else { across += step.by.x; }
		down += step.by.y;
	}
	CHECK(across == Approx(-48.0f));
	CHECK(aimed == 2);
	CHECK(down == Approx(640.0f + play.object("drones1.1.1").size.y));
}

TEST_CASE("swarmdive.xml loads with every XML library, so both schema checkers take <paths>", "[swarmdive]")
{
	for (const XmlBackend backend : XmlDocumentFactory::availableBackends())
	{
		INFO(XmlDocumentFactory::name(backend));
		Game game(readGame("descriptions/swarmdive.xml", backend));
		CHECK(game.getPaths().size() == 6);
		CHECK(game.getPaths().at("dive").steps.back().home);
	}
}

TEST_CASE("the swarm flies in on its paths, one behind another, and settles into formation", "[swarmdive]")
{
	Play play("descriptions/swarmdive.xml");
	play.tap(KeyCode::Num1);
	CHECK(play.state() == "playing");

	// The first frame sends all six rows off from where their paths start;
	// the last row of drones waits there behind the first, a line of twenty.
	play.frames(1);
	CHECK(play.count([&](const Object& object) { return play.game.isFollowing(object); }) == 46);
	CHECK(play.object("drones2.10.1").position.x == Approx(567.0f));
	CHECK(play.object("drones1.10.1").position.x == Approx(-40.0f));
	CHECK(play.object("drones3.1.1").position.x == Approx(-40.0f));
	CHECK(play.game.parts().onPaths.get(play.object("drones1.10.1").id).wait > play.game.parts().onPaths.get(play.object("drones1.2.1").id).wait);
	CHECK(play.game.parts().onPaths.get(play.object("drones3.1.1").id).wait > play.game.parts().onPaths.get(play.object("drones1.10.1").id).wait);

	play.frames(400);
	CHECK(play.count([&](const Object& object) { return play.game.isFollowing(object); }) == 0);
	CHECK(play.count([&](const Object& object) { return isHome(play.game, object); }) == 46);
}

TEST_CASE("a diver weaves down, drops stings, goes off the bottom and comes back to its place from the top", "[swarmdive]")
{
	Play play("descriptions/swarmdive.xml");
	play.tap(KeyCode::Num1);
	play.frames(400);

	// The dragonfly, far to the right, is out of play so nothing hits it; the
	// dive still steers at it.
	Object& dragonfly = play.object("dragonfly");
	dragonfly.position.x = 700.0f;
	dragonfly.isVisible = false;

	Object& diver = play.object("guards.1.1");
	REQUIRE(isHome(play.game, diver));
	play.game.follow(diver, "dive");

	float closest = 1000.0f;
	float lowest = diver.position.y;
	float leftmost = diver.position.x;
	float rightmost = diver.position.x;
	bool cameFromTop = false;
	int stings = 0;
	int frames = 0;
	while (play.game.isFollowing(diver) && frames < 1000)
	{
		play.frames(1);
		++frames;
		lowest = std::max(lowest, diver.position.y);
		if (diver.position.y > 400.0f && diver.position.y < dragonfly.position.y) { closest = std::min(closest, std::abs(diver.position.x - dragonfly.position.x)); }
		leftmost = std::min(leftmost, diver.position.x);
		rightmost = std::max(rightmost, diver.position.x);
		if (diver.position.y < 0.0f) { cameFromTop = true; }
		for (auto& object : play.game.getCurrentObjects())
		{
			if (object.objClass == "sting" && object.isVisible) { ++stings; break; }
		}
	}

	CHECK_FALSE(play.game.isFollowing(diver));
	CHECK(diver.isVisible);
	CHECK(isHome(play.game, diver));
	CHECK(lowest > 600.0f);
	CHECK(cameFromTop);
	CHECK(rightmost - leftmost > 60.0f);
	CHECK(closest < 1.0f);
	CHECK(stings > 0);
}

TEST_CASE("the formation sways from side to side, and a diver comes home to where its place has gone", "[swarmdive]")
{
	Play play("descriptions/swarmdive.xml");
	play.tap(KeyCode::Num1);
	play.frames(400);

	Object& hornet = play.object("drones1.1.1");
	const float before = hornet.position.x;
	float leftmost = before;
	float rightmost = before;
	for (int frame = 0; frame < 300; ++frame)
	{
		play.frames(1);
		leftmost = std::min(leftmost, hornet.position.x);
		rightmost = std::max(rightmost, hornet.position.x);
	}
	CHECK(rightmost - leftmost > 20.0f);
	CHECK(rightmost - leftmost < 60.0f);
	CHECK(play.count([&](const Object& object) { return play.game.isFollowing(object) || isHome(play.game, object); }) == play.count([](const Object& object) { return object.isVisible; }));
}

TEST_CASE("a queen dives with the two guards nearest it, and a diver shot pays more", "[swarmdive]")
{
	Play play("descriptions/swarmdive.xml");
	play.tap(KeyCode::Num1);
	play.frames(400);

	Object& queen = play.object("queens.1.1");
	play.game.follow("playing.hive.guards", "dive", 0.0f, 2, &queen);
	int following = 0;
	for (auto& object : play.game.getCurrentObjects())
	{
		if (play.game.isFollowing(object) && object.name.str().rfind("playing.hive.guards.", 0) == 0) { ++following; }
	}
	CHECK(following == 2);
	CHECK(play.game.isFollowing(play.object("guards.1.1")));
	CHECK_FALSE(play.game.isFollowing(play.object("guards.6.1")));

	// In the formation a guard pays 50; diving, even taken along, 100,
	// from the dive's first step until it wraps.
	Object& guard = play.object("guards.1.1");
	CHECK(play.object("guards.6.1").variable.at("pays") == 50.0f);
	play.frames(1);
	CHECK(guard.variable.at("pays") == 100.0f);
	// A shot, spawned as the gun does, joins at the end of the frame.
	Object* fired = play.game.spawn(play.object("shot").name);
	REQUIRE(fired);
	Object& shot = *fired;
	// Put on it (the wasps are just below, in the way of one fired).
	shot.position = { guard.position.x + guard.size.x / 2.0f, guard.position.y + guard.size.y / 2.0f };
	shot.velocity = {};
	const float before = play.object("dragonfly").variable.at("score");
	play.frames(2);
	CHECK(play.object("dragonfly").variable.at("score") - before == 100.0f);
}

TEST_CASE("a shot hornet scores, and when the swarm is down the next one flies in", "[swarmdive]")
{
	Play play("descriptions/swarmdive.xml");
	play.tap(KeyCode::Num1);
	play.frames(400);

	Object& hornet = play.object("drones3.5.1");
	Object& dragonfly = play.object("dragonfly");
	dragonfly.position.x = hornet.position.x + hornet.size.x / 2.0f - dragonfly.size.x / 2.0f;
	play.tap(KeyCode::Space);
	play.frames(60);
	CHECK_FALSE(hornet.isVisible);
	CHECK(dragonfly.variable.at("score") == 30.0f);

	for (auto& object : play.game.getCurrentObjects())
	{
		if (object.objClass == "hornet") { object.isVisible = false; play.game.parts().onPaths.remove(object.id); }
	}
	play.frames(1);
	CHECK(play.count([](const Object& object) { return object.isVisible; }) == 46);
	CHECK(play.count([&](const Object& object) { return play.game.isFollowing(object); }) == 46);
	CHECK(play.object("queens.1.1").position.y < 0.0f);
	// the dragonfly and its score are the state's, not the swarm's: kept
	CHECK(dragonfly.variable.at("score") == 30.0f);
	CHECK(dragonfly.variable.at("lives") == 3.0f);
}

TEST_CASE("a hit dragonfly bursts, out of play, and only then is it lost", "[swarmdive]")
{
	Play play("descriptions/swarmdive.xml");
	play.tap(KeyCode::Num1);
	play.frames(130);
	REQUIRE(play.state() == "playing");
	Object& dragonfly = play.object("dragonfly");
	dragonfly.position.x = 100.0f;

	CommandExecutor(play.game).triggerObjectAction(dragonfly.name, "lose", true, true);
	play.game.settleSpawns();
	CHECK_FALSE(dragonfly.isVisible);
	CHECK(dragonfly.variable.at("lives") == 3.0f);
	bool burst = false;
	for (const Object& object : play.game.getCurrentObjects())
	{
		if (object.copyOf == "playing.wreck" && object.isVisible) { burst = true; }
	}
	CHECK(burst);

	// Its burst over, a dragonfly is lost and a fresh one is back in the middle.
	play.frames(80);
	CHECK(dragonfly.isVisible);
	CHECK(dragonfly.variable.at("lives") == 2.0f);
	CHECK(dragonfly.position.x != Approx(100.0f));
}

TEST_CASE("the swarm is the playing state's scene, and the dragonfly and its shot are the state's own", "[swarmdive]")
{
	Play play("descriptions/swarmdive.xml");
	CHECK(play.game.currentScene("playing") == "playing.hive");
	CHECK(play.object("drones2.5.1").name == "playing.hive.drones2.5.1");
	CHECK(play.object("dragonfly").name == "playing.dragonfly");
	CHECK(play.object("shot").name == "playing.shot");
	CHECK(play.object("title").name == "title.title");
	CHECK_FALSE(play.game.isShown(play.object("dragonfly")));
	play.tap(KeyCode::Num1);
	CHECK(play.game.isShown(play.object("dragonfly")));
	CHECK(play.game.isShown(play.object("queens.1.1")));
}

TEST_CASE("paused, the swarm is drawn still underneath and stops where it is", "[swarmdive]")
{
	Play play("descriptions/swarmdive.xml");
	play.tap(KeyCode::Num1);
	play.frames(30);

	Object& hornet = play.object("drones1.1.1");
	REQUIRE(play.game.isFollowing(hornet));
	const Vector2f where = hornet.position;
	play.tap(KeyCode::Pause);
	REQUIRE(play.state() == "paused");
	play.frames(60);
	CHECK(hornet.position.x == Approx(where.x));
	CHECK(hornet.position.y == Approx(where.y));
	CHECK(play.game.isStill(hornet));
	CHECK(play.game.isStill(play.object("dragonfly")));

	play.tap(KeyCode::Pause);
	play.frames(1);
	CHECK(play.state() == "playing");
	CHECK((hornet.position.x != Approx(where.x) || hornet.position.y != Approx(where.y)));
}

TEST_CASE("the best score follows the score up, and a new game keeps it", "[swarmdive][keeps]")
{
	Play play("descriptions/swarmdive.xml");
	Object& best = play.object("best");
	CHECK(best.kept);
	CHECK(play.game.isShown(best)); // on the title
	play.tap(KeyCode::Num1);
	CHECK(play.game.isShown(best));

	Object& dragonfly = play.object("dragonfly");
	dragonfly.variable.at("score") = 240.0f;
	play.frames(1);
	CHECK(best.variable.at("score") == 240.0f);
	CHECK(best.drawn.picture->text == "240");

	// Game over, then Space: the score starts again, the best does not.
	dragonfly.variable.at("lives") = 0.0f;
	play.frames(1);
	REQUIRE(play.state() == "over");
	CHECK(play.game.isStill(best));
	play.tap(KeyCode::Space);
	REQUIRE(play.state() == "title");
	CHECK(dragonfly.variable.at("score") == 0.0f);
	CHECK(best.variable.at("score") == 240.0f);
	CHECK(best.drawn.picture->text == "240");

	// A lower score leaves it alone; a higher one moves it on.
	play.tap(KeyCode::Num1);
	dragonfly.variable.at("score") = 100.0f;
	play.frames(1);
	CHECK(best.variable.at("score") == 240.0f);
	dragonfly.variable.at("score") = 300.0f;
	play.frames(1);
	CHECK(best.variable.at("score") == 300.0f);
}

TEST_CASE("a game above the fifth best asks for initials and takes its place in the table", "[swarmdive][scores]")
{
	Play play("descriptions/swarmdive.xml");
	Object& first = play.object("table.1");
	CHECK(first.kept);
	CHECK(play.game.isShown(first)); // on the title
	CHECK(first.drawn.picture->text == "AAA 0");

	const auto playTo = [&](float score)
	{
		play.tap(KeyCode::Num1);
		REQUIRE(play.state() == "playing");
		play.object("dragonfly").variable.at("score") = score;
		play.object("dragonfly").variable.at("lives") = 0.0f;
		play.frames(2); // game over, then above the fifth
	};

	playTo(240.0f);
	REQUIRE(play.state() == "initial1");
	CHECK(play.object("entry").variable.at("score") == 240.0f);
	CHECK(play.object("entryscore").drawn.picture->text == "240");

	// Up and down go round the letters; Space goes on to the next.
	play.tap(KeyCode::Up);
	play.tap(KeyCode::Up);
	CHECK(play.object("letter1").drawn.picture->text == "C");
	play.tap(KeyCode::S);
	play.tap(KeyCode::S);
	play.tap(KeyCode::S);
	CHECK(play.object("letter1").drawn.picture->text == "Z");
	play.tap(KeyCode::Space);
	REQUIRE(play.state() == "initial2");
	play.tap(KeyCode::W);
	play.tap(KeyCode::Space);
	REQUIRE(play.state() == "initial3");
	play.tap(KeyCode::Space);

	// Ranked, and a new game: the title shows it at the top.
	REQUIRE(play.state() == "title");
	CHECK(first.drawn.picture->text == "ZBA 240");
	CHECK(play.object("table.2").drawn.picture->text == "AAA 0");
	CHECK(play.object("letter1").drawn.picture->text == "A"); // the entry starts again

	// A lower one goes below it; a higher one above both, the rest moving down.
	playTo(100.0f);
	play.tap(KeyCode::Space);
	play.tap(KeyCode::Space);
	play.tap(KeyCode::Space);
	playTo(300.0f);
	play.tap(KeyCode::Down);
	play.tap(KeyCode::Space);
	play.tap(KeyCode::Space);
	play.tap(KeyCode::Space);
	REQUIRE(play.state() == "title");
	CHECK(first.drawn.picture->text == "ZAA 300");
	CHECK(play.object("table.2").drawn.picture->text == "ZBA 240");
	CHECK(play.object("table.3").drawn.picture->text == "AAA 100");

	// Not above the fifth: no initials.
	for (int i = 4; i <= 5; ++i)
	{
		play.object(("table." + std::to_string(i)).c_str()).variable.at("score") = 50.0f;
	}
	playTo(50.0f);
	CHECK(play.state() == "over");
}

TEST_CASE("what Swarm Dive keeps lasts in a file from one run to the next", "[swarmdive][scores][keeps]")
{
	const std::filesystem::path file = scratchName("saves/swarmdive_test.xml");
	std::filesystem::remove(file);
	{
		Play play("descriptions/swarmdive.xml");
		play.engine.keepIn(file.string());
		CHECK_FALSE(std::filesystem::exists(file)); // nothing to read yet
		play.object("table.1").variable.at("score") = 500.0f;
		play.object("table.1").variable.at("first") = 6.0f;
		play.object("best").variable.at("score") = 500.0f;
		play.game.resetAll();
		play.frames(1); // a new game writes it
		REQUIRE(std::filesystem::exists(file));
	}
	{
		Play play("descriptions/swarmdive.xml");
		CHECK(play.object("table.1").variable.at("score") == 0.0f);
		play.engine.keepIn(file.string());
		CHECK(play.object("table.1").variable.at("score") == 500.0f);
		CHECK(play.object("table.1").drawn.picture->text == "GAA 500");
		CHECK(play.object("best").drawn.picture->text == "500");
		CHECK(play.object("table.2").variable.at("score") == 0.0f);
	}
	std::filesystem::remove(file);
	std::error_code notEmpty; // other games' saves stay
	std::filesystem::remove(file.parent_path(), notEmpty);
}

TEST_CASE("two players take turns, each with a game of their own", "[swarmdive][turns]")
{
	Play play("descriptions/swarmdive.xml");
	play.tap(KeyCode::Num2);
	REQUIRE(play.state() == "player1");
	CHECK(play.game.playerCount() == 2);
	CHECK(play.game.currentPlayer() == 1);
	CHECK(play.game.isStill(play.object("dragonfly"))); // their game, under the screen

	// Two seconds, and player 1 plays.
	play.frames(121);
	REQUIRE(play.state() == "playing");
	Object& dragonfly = play.object("dragonfly");
	dragonfly.variable.at("score") = 120.0f;
	dragonfly.position.x = 40.0f;

	// A dragonfly lost: player 2's turn, with a game of their own from the start.
	play.game.addTo({ "dragonfly", "lives" }, -1.0f);
	play.game.addTo({ "dragonfly", "lost" });
	play.frames(1);
	REQUIRE(play.state() == "player2");
	CHECK(play.game.currentPlayer() == 2);
	CHECK(dragonfly.variable.at("score") == 0.0f);
	CHECK(dragonfly.variable.at("lives") == 3.0f);
	CHECK(play.object("score").drawn.picture->text == "0");
	play.tap(KeyCode::Space);
	REQUIRE(play.state() == "playing");
	dragonfly.variable.at("score") = 30.0f;

	// Player 2 loses one: player 1's game comes back as they left it.
	play.game.addTo({ "dragonfly", "lives" }, -1.0f);
	play.game.addTo({ "dragonfly", "lost" });
	play.frames(1);
	REQUIRE(play.state() == "player1");
	CHECK(dragonfly.variable.at("score") == 120.0f);
	CHECK(dragonfly.variable.at("lives") == 2.0f);
	CHECK(dragonfly.variable.at("lost") == 0.0f);
	CHECK(dragonfly.position.x == Approx(40.0f));
	CHECK(play.object("score").drawn.picture->text == "120");

	// Player 1 runs out (not above the table's fifth, so no initials): Space
	// goes on to player 2, who plays on alone.
	for (int i = 1; i <= 5; ++i)
	{
		play.object(("table." + std::to_string(i)).c_str()).variable.at("score") = 1000.0f;
	}
	play.tap(KeyCode::Space);
	dragonfly.variable.at("lives") = 0.0f;
	play.frames(1);
	REQUIRE(play.state() == "over");
	play.tap(KeyCode::Space);
	REQUIRE(play.state() == "player2");
	CHECK(dragonfly.variable.at("score") == 30.0f);
	play.tap(KeyCode::Space);
	play.game.addTo({ "dragonfly", "lost" });
	play.frames(1);
	CHECK(play.state() == "playing"); // no one to pass to
	CHECK(play.game.currentPlayer() == 2);

	// Player 2 out too: a new game.
	dragonfly.variable.at("lives") = 0.0f;
	play.frames(1);
	REQUIRE(play.state() == "over");
	play.tap(KeyCode::Space);
	CHECK(play.state() == "title");
	CHECK(play.game.playerCount() == 0);
}

TEST_CASE("one player: <pass /> does nothing and <out /> lets what follows run", "[swarmdive][turns]")
{
	Play play("descriptions/swarmdive.xml");
	play.tap(KeyCode::Num1);
	Object& dragonfly = play.object("dragonfly");
	dragonfly.variable.at("score") = 10.0f;
	play.game.addTo({ "dragonfly", "lost" });
	play.frames(1);
	CHECK(play.state() == "playing");
	CHECK(dragonfly.variable.at("score") == 10.0f);
	CHECK(dragonfly.variable.at("lost") == 0.0f);
	for (int i = 1; i <= 5; ++i)
	{
		play.object(("table." + std::to_string(i)).c_str()).variable.at("score") = 1000.0f;
	}
	dragonfly.variable.at("lives") = 0.0f;
	play.frames(1);
	REQUIRE(play.state() == "over");
	play.tap(KeyCode::Space);
	CHECK(play.state() == "title");
}

TEST_CASE("a demo given to Swarm Dive plays to its end, or until a key is pressed, and the title comes back", "[swarmdive][demo]")
{
	// The game dragonflies with none (the author: new ones are recorded later);
	// one given to it, 1 then Left held.
	WrittenDemo demo;
	demo.recorded = true;
	demo.seed = 20261016;
	demo.seconds = 5;
	demo.keys = { { "num1", true, 0.5 }, { "num1", false, 0.567 }, { "left", true, 3.333 }, { "left", false, 4.333 } };
	const auto given = [&]
	{
		GameData data = readGame("descriptions/swarmdive.xml");
		data.demo = demo;
		return data;
	};

	Play play(given());
	play.object("best").variable.at("score") = 70.0f;
	play.game.requestDemo();
	play.frames(1);
	REQUIRE(play.engine.isPlayingDemo());
	CHECK(play.state() == "title"); // a new game, from the start
	CHECK(play.object("best").variable.at("score") == 70.0f); // kept

	// The recording presses 1, and then plays.
	play.frames(40);
	CHECK(play.state() == "playing");
	const float startX = play.object("dragonfly").position.x;
	play.frames(230);
	CHECK(play.object("dragonfly").position.x != Approx(startX)); // it moved the dragonfly

	// To its end, and the title comes back.
	play.frames(300 - 271);
	CHECK(play.engine.isPlayingDemo());
	play.frames(1);
	CHECK_FALSE(play.engine.isPlayingDemo());
	CHECK(play.state() == "title");
	CHECK(play.object("dragonfly").variable.at("score") == 0.0f);

	// A key pressed: the demo ends, without the key doing anything, and
	// the game is as it was before it.
	Play stopped(given());
	stopped.object("best").variable.at("score") = 70.0f;
	stopped.game.requestDemo();
	stopped.frames(100);
	REQUIRE(stopped.engine.isPlayingDemo());
	stopped.object("best").variable.at("score") = 900.0f; // as if the demo had scored
	stopped.typed = { { KeyCode::Num2, true }, { KeyCode::Num2, false } };
	stopped.frames(1);
	CHECK_FALSE(stopped.engine.isPlayingDemo());
	CHECK(stopped.state() == "title");
	CHECK(stopped.game.playerCount() == 0); // the 2 did not start a game
	CHECK(stopped.object("best").variable.at("score") == 70.0f);
	CHECK(stopped.object("best").drawn.picture->text == "70");
}

TEST_CASE("a game recorded plays back the same as it was played", "[swarmdive][demo]")
{
	Play played("descriptions/swarmdive.xml");
	played.engine.record();
	played.tap(KeyCode::Num1);
	played.frames(150);
	played.engine.handleKeyPressed(KeyCode::Left);
	played.frames(40);
	played.engine.handleKeyReleased(KeyCode::Left);
	for (int i = 0; i < 6; ++i)
	{
		played.tap(KeyCode::Space);
		played.frames(30);
	}
	played.engine.handleKeyPressed(KeyCode::Right);
	played.frames(98);

	// Where everything is, a frame before the end (the last frame of a
	// demo ends it).
	struct Seen { std::string name; float x; float y; bool visible; };
	std::vector<Seen> seen;
	for (const auto& object : played.game.getCurrentObjects())
	{
		seen.push_back({ object.name, object.position.x, object.position.y, object.isVisible });
	}
	const std::string state = played.state();
	const float score = played.object("dragonfly").variable.at("score");
	played.frames(1);

	const WrittenDemo demo = played.engine.recorded();
	CHECK(demo.recorded);
	CHECK(demo.seconds == Approx(469.0 / 60));
	REQUIRE(demo.keys.size() == 17);
	CHECK(demo.keys[0].button == "num1");
	CHECK(demo.keys[0].pressed);
	CHECK(demo.keys[0].seconds == 0);
	CHECK(demo.keys[2].button == "left");
	CHECK(demo.keys[3].seconds == Approx(190.0 / 60));
	CHECK(demo.keys.back().button == "right");

	// Played back, frame for frame.
	GameData data = readGame("descriptions/swarmdive.xml");
	data.demo = demo;
	Play replay(std::move(data));
	replay.game.requestDemo();
	replay.frames(1);
	REQUIRE(replay.engine.isPlayingDemo());
	replay.frames(469 - 1);
	REQUIRE(replay.engine.isPlayingDemo());

	CHECK(replay.state() == state);
	CHECK(replay.object("dragonfly").variable.at("score") == score);
	int same = 0;
	for (const Seen& was : seen)
	{
		const Object& now = replay.object(was.name.c_str());
		if (std::abs(now.position.x - was.x) < 0.01f && std::abs(now.position.y - was.y) < 0.01f && now.isVisible == was.visible) { ++same; }
		else { UNSCOPED_INFO(was.name << " was at " << was.x << "," << was.y << " and is at " << now.position.x << "," << now.position.y); }
	}
	CHECK(same == static_cast<int>(seen.size()));
	CHECK(seen.size() > 36);
}

TEST_CASE("a key held when the turn passes does not keep moving that player's dragonfly when their turn comes back", "[swarmdive][turns]")
{
	Play play("descriptions/swarmdive.xml");
	play.tap(KeyCode::Num2);
	play.frames(121);
	REQUIRE(play.state() == "playing");
	Object& dragonfly = play.object("dragonfly");

	// Player 1 dies moving left, the key still held.
	play.engine.handleKeyPressed(KeyCode::Left);
	play.frames(5);
	REQUIRE(dragonfly.velocity.x != 0.0f);
	play.game.addTo({ "dragonfly", "lives" }, -1.0f);
	play.game.addTo({ "dragonfly", "lost" });
	play.frames(1);
	REQUIRE(play.state() == "player2");
	play.engine.handleKeyReleased(KeyCode::Left);
	play.tap(KeyCode::Space);
	REQUIRE(play.state() == "playing");
	CHECK(dragonfly.velocity.x == 0.0f);

	// Player 2 dies standing still: player 1's dragonfly comes back still.
	play.game.addTo({ "dragonfly", "lives" }, -1.0f);
	play.game.addTo({ "dragonfly", "lost" });
	play.frames(1);
	REQUIRE(play.state() == "player1");
	play.tap(KeyCode::Space);
	REQUIRE(play.state() == "playing");
	const float x = dragonfly.position.x;
	play.frames(10);
	CHECK(dragonfly.velocity.x == 0.0f);
	CHECK(dragonfly.position.x == Approx(x));
}

TEST_CASE("no hornet is drawn in its place before it has flown in, at the start or in a new swarm", "[swarmdive]")
{
	Play play("descriptions/swarmdive.xml");
	play.tap(KeyCode::Num1);
	for (int swarm = 0; swarm < 2; ++swarm)
	{
		std::set<std::string> flown;
		int early = 0;
		for (int frame = 0; frame < 400; ++frame)
		{
			play.frames(1);
			for (auto& object : play.game.getCurrentObjects())
			{
				if (object.objClass != "hornet" || !play.game.isShown(object)) { continue; }
				if (play.game.isFollowing(object)) { flown.insert(object.name); }
				else if (!flown.count(object.name)) { ++early; }
			}
		}
		CHECK(early == 0);
		CHECK(flown.size() == 46);

		// The swarm shot down: the condition puts the next one back.
		for (auto& object : play.game.getCurrentObjects())
		{
			if (object.objClass == "hornet") { object.isVisible = false; play.game.parts().onPaths.remove(object.id); }
		}
	}
}
