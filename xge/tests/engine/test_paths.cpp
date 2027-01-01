// test_paths.cpp
// XML Game Engine
// author: beefviper
// date: Oct 5, 2026
//
// <paths>, <follow> and <shift>: a path flown step by step at its speed, home, a
// start, a stagger, the commands of a step, what ends a path, and the mistakes
// a game file can make with them.

#include "scratch.h"
#include "game/game.h"
#include "load/xml.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <cmath>
#include <filesystem>
#include <fstream>
#include <string>
#include <vector>

using namespace xge;
using Catch::Approx;
using Catch::Matchers::ContainsSubstring;

namespace
{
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

TEST_CASE("a path goes so many seconds one way, stands, and starts over from where it is", "[paths]")
{
	const std::string round = "<paths><path name=\"round\"><speed>20</speed><step direction=\"right\"><seconds>1</seconds></step>"
		"<step><seconds>0.5</seconds></step><step direction=\"down\"><seconds>0.5</seconds></step><again /></path></paths>";
	Loaded loaded(round, box("a", 50, 50) + box("b", 0, 0));
	Object& a = loaded.game.object("a");
	loaded.game.follow(a, "round");

	loaded.frames(12);
	CHECK(a.position.x == Approx(70.0f));
	CHECK(a.position.y == Approx(50.0f));
	CHECK(a.velocity.x == 0.0f);

	loaded.frames(8);
	CHECK(a.position.y == Approx(60.0f).margin(0.01));

	// and round again, never done
	loaded.frames(10);
	CHECK(a.position.x == Approx(90.0f).margin(0.1));
	loaded.frames(50);
	CHECK(loaded.game.isFollowing(a));
	CHECK(a.position.y == Approx(90.0f).margin(0.1));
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
	const auto steps = [](const std::string& written) { return "<paths><path name=\"p\"><speed>10</speed>" + written + "</path></paths>"; };
	fails(steps("<step direction=\"up\"><x>1</x><y>1</y></step>"), both, "", "say the way themselves");
	fails(steps("<step><x>1</x></step>"), both, "", "expected <y>");
	fails(steps("<step><tiles>2</tiles></step>"), both, "", "needs direction= with its <tiles>");
	fails(steps("<step><seconds>1</seconds></step><again /><home />"), both, "", "unexpected element <home>");
	fails(steps("<step direction=\"up\"><tiles>2</tiles></step>"), box("a", 0, 0, "<actions><action name=\"go\"><follow path=\"p\" /></action></actions>") + box("b", 0, 0), "",
		"walks no map");
	fails(steps("<again />"), both, "", "again");
	fails("<paths><path name=\"p\"><speed>10</speed><wait /></path></paths>", both, "", "path[1]: unexpected element <wait>, expected one of <step>, <home>");
	fails(kSquare, both, "<timers><timer><after>1</after><shift object=\"a\" /></timer></timers>", "<shift>");
	fails(kSquare, both, "<timers><timer><after>1</after><shift object=\"c\"><x>1</x></shift></timer></timers>", "'c'");
	fails(kSquare, box("a", 0, 0, "<timers><timer><after>1</after><follow path=\"square\"><nearest>1</nearest></follow></timer></timers>") + box("b", 0, 0), "",
		"<nearest>");
	fails(kSquare, both, "<timers><timer><after>1</after><follow path=\"square\" object=\"b\"><nearest>0</nearest></follow></timer></timers>", "<nearest>");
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
