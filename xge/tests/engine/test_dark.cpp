// test_dark.cpp
// XML Game Engine
// author: beefviper
// date: Oct 17, 2026
//
// Catch2 tests for <light> and <dark>: what is dark is drawn only where a
// light reaches it, or, unseen, from the first time one does; then the dark
// manor of games/descriptions/darkmanor.xml.

#include "played.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <algorithm>
#include <string>
#include <vector>

using namespace xge;
using namespace played;
using Catch::Approx;
using Catch::Matchers::ContainsSubstring;

namespace
{
	// A window that notes what it drew.
	class SeeingWindow : public NullWindow
	{
	public:
		void draw(Object& object) override { drawn.push_back(object.name); }
		std::vector<std::string> drawn;
	};

	bool wasDrawn(const std::vector<std::string>& names, const std::string& name)
	{
		return std::find(names.begin(), names.end(), "playing." + name) != names.end();
	}
}

TEST_CASE("what is <dark> is drawn only while a <light> reaches some part of it, or from the first time, if unseen", "[dark]")
{
	const Scratch file(box("lamp", 100, 100, "<velocity><x>240</x><y>0</y></velocity><light>30</light>")
		+ box("near", 135, 100, "<dark>unlit</dark>") + box("far", 400, 100, "<dark>unlit</dark>")
		+ box("map", 200, 100, "<dark>unseen</dark>"), "<set variable=\"lamp.light\">0</set>");
	Game game(file.path);
	auto window = std::make_unique<SeeingWindow>();
	SeeingWindow& seen = *window;
	Engine engine(game, std::move(window));
	for (auto& object : game.getCurrentObjects()) { object.size = measureShapeSize(object.drawn.picture); }

	const auto frame = [&]
	{
		engine.input(); engine.update(xge::kSixtieth);
		seen.drawn.clear();
		engine.render();
		return seen.drawn;
	};

	// The lamp's middle is at 109 after a frame; near's left side 135 is
	// within 30 of it, the rest are not.
	std::vector<std::string> names = frame();
	CHECK(wasDrawn(names, "lamp"));
	CHECK(wasDrawn(names, "near"));
	CHECK_FALSE(wasDrawn(names, "far"));
	CHECK_FALSE(wasDrawn(names, "map"));

	// Moving on: past near (out of reach behind), lighting the map, which stays.
	for (int i = 0; i < 20; ++i) { names = frame(); }
	CHECK(wasDrawn(names, "map"));
	for (int i = 0; i < 20; ++i) { names = frame(); }
	CHECK_FALSE(wasDrawn(names, "near"));
	CHECK(wasDrawn(names, "map"));

	// A light put out lights nothing; a reset forgets what was seen.
	engine.handleKeyPressed(KeyCode::Space);
	engine.handleKeyReleased(KeyCode::Space);
	game.object("lamp").position.x = 125;
	game.object("lamp").velocity.x = 0;
	names = frame();
	CHECK_FALSE(wasDrawn(names, "near"));
	game.resetObject("map");
	names = frame();
	CHECK_FALSE(wasDrawn(names, "map"));
	CHECK(game.object("lamp").light == Approx(0));
	game.resetObject("lamp");
	CHECK(game.object("lamp").light == Approx(30));
}

TEST_CASE("a <dark> object still moves and touches while it is not drawn", "[dark]")
{
	const Scratch file(box("ghost", 100, 100, "<velocity><x>300</x><y>0</y></velocity><dark>unlit</dark><collisions>"
		"<collision object=\"wall\"><stop /></collision></collisions>") + box("wall", 150, 100, "<collisions></collisions>"), "<pop />");
	Played play(file.path);
	play.frames(20);
	CHECK(play.get("ghost").dark.hidden);
	CHECK(play.get("ghost").velocity.x == Approx(0));
	CHECK(play.get("ghost").position.x < 150);
}

TEST_CASE("a <dark> is unlit or unseen, and a <light> reaches 0 or more", "[dark]")
{
	const auto load = [](const std::string& objects)
	{
		const Scratch file(objects, "<pop />");
		Game game(file.path);
	};
	CHECK_THROWS(load(box("ghost", 0, 0, "<dark>gloomy</dark>")));
	CHECK_THROWS_WITH(load(box("lamp", 0, 0, "<light>-5</light>")), ContainsSubstring("<light> reaches -5"));
}

namespace
{
	// Dark Manor started, one frame played. Tiles are 40 pixels and the
	// floor's map starts a tile down the window.
	struct Manor : Played
	{
		Manor() : Played("descriptions/darkmanor.xml")
		{
			tap(KeyCode::Num1);
			frames(1);
		}

		Object& candle() { return get("player"); }
		float variable(const char* name) { return candle().variable.at(name); }
		std::string floor() { return game.currentScene("playing"); }

		// Puts the candle in the middle of a tile of the map, column and row.
		void place(int column, int row)
		{
			candle().position = { static_cast<float>(column) * 40.0f + 11.0f, static_cast<float>(row + 1) * 40.0f + 15.0f };
		}

		void walk(KeyCode key, int count)
		{
			engine.handleKeyPressed(key);
			frames(count);
			engine.handleKeyReleased(key);
		}

		// Walks up into the stairs at the top of a column, from the tile under them.
		void climb(int column) { place(column, 2); walk(KeyCode::W, 25); }

		int lit(const std::string& objClass)
		{
			int count = 0;
			for (const Object& object : game.getCurrentObjects())
			{
				if (object.objClass == objClass && game.isShown(object) && !object.dark.hidden) { ++count; }
			}
			return count;
		}

		// Holds every creature of the floor still, so a test is not about one
		// walking into what it checks.
		void stillCreatures()
		{
			for (Object& object : game.getCurrentObjects())
			{
				if (object.objClass == "creature") { object.velocity = { 0.0f, 0.0f }; if (auto* clocks = game.clocksOf(object)) { clocks->clear(); } object.position = { 0.0f, 0.0f }; }
			}
		}
	};
}

TEST_CASE("darkmanor.xml: the walls show near the candle, and a match shows more, burns down and is counted", "[dark][darkmanor]")
{
	Manor play;
	REQUIRE(play.state() == "playing");
	CHECK(play.floor() == "playing.floor1");
	CHECK(play.variable("lives") == Approx(9));

	// Beside the candle at the door the walls are lit; across the manor they are dark.
	const int bySelf = play.lit("wall");
	CHECK(bySelf > 0);
	CHECK(bySelf < 10);

	// A match lights much further, and burns down again.
	play.tap(KeyCode::Space);
	play.frames(1);
	CHECK(play.candle().light == Approx(260));
	CHECK(play.variable("matches") == Approx(1));
	CHECK(play.lit("wall") > bySelf * 2);
	play.frames(300);
	CHECK(play.candle().light == Approx(40));
	CHECK(play.lit("wall") == bySelf);

	// There are always more matches; each one counts.
	for (int i = 0; i < 12; ++i) { play.tap(KeyCode::Space); }
	CHECK(play.variable("matches") == Approx(13));
	CHECK(play.candle().light > 200);
}

TEST_CASE("darkmanor.xml: the stairs lead up and down the four floors, each walls of its own colour", "[dark][darkmanor]")
{
	Manor play;
	play.stillCreatures();
	const std::string groundWall = play.get("playing.floor1.house.walls.1").drawn.picture->color;

	play.climb(18);
	REQUIRE(play.floor() == "playing.floor2");
	CHECK(play.get("playing.floor2.house.walls.1").drawn.picture->color != groundWall);
	// Up the stairs the candle is where it was, which on this floor is no stairs.
	play.frames(30);
	CHECK(play.floor() == "playing.floor2");

	play.stillCreatures();
	play.climb(1);
	REQUIRE(play.floor() == "playing.floor3");
	play.stillCreatures();
	play.climb(18);
	REQUIRE(play.floor() == "playing.floor4");

	// And down again, by the stairs of the top floor.
	play.stillCreatures();
	play.climb(15);
	CHECK(play.floor() == "playing.floor3");
}

TEST_CASE("darkmanor.xml: the key goes with the candle and opens a locked door, and a locket part found stays on the map", "[dark][darkmanor]")
{
	Manor play;
	play.stillCreatures();

	// A locked door stops the candle without the key.
	{
		Manor keyless;
		keyless.stillCreatures();
		keyless.climb(18);
		REQUIRE(keyless.floor() == "playing.floor2");
		keyless.stillCreatures();
		keyless.place(14, 5);
		keyless.walk(KeyCode::A, 40);
		CHECK(keyless.get("playing.floor2.door").isVisible);
		CHECK(keyless.candle().position.x > 12 * 40.0f);
	}

	// The key, picked up on the ground floor, is carried up the stairs.
	Object& key = play.get("playing.floor1.key");
	play.place(4, 5);
	play.walk(KeyCode::D, 10);
	play.climb(18);
	REQUIRE(play.floor() == "playing.floor2");
	CHECK(play.game.isShown(key));

	// The door of the locked room opens to the candle with the key.
	Object& door = play.get("playing.floor2.door");
	REQUIRE(door.isVisible);
	play.stillCreatures();
	play.place(14, 5);
	play.walk(KeyCode::A, 40);
	CHECK_FALSE(door.isVisible);

	// The part inside: dark until a light finds it, then always seen.
	Object& piece = play.get("playing.floor2.piece1");
	REQUIRE(piece.isVisible);
	play.place(12, 7);
	play.frames(1);
	CHECK(piece.dark.hidden);
	play.tap(KeyCode::Space);
	play.frames(1);
	CHECK(piece.dark.hidden); // a match below the room: its wall is in the way
	play.place(12, 5);   // in the doorway
	play.frames(1);
	CHECK_FALSE(piece.dark.hidden);
	play.frames(300);
	CHECK_FALSE(piece.dark.hidden);
	play.candle().position = { piece.position.x + 25.0f, piece.position.y };
	play.walk(KeyCode::A, 15);
	CHECK(play.variable("parts") == Approx(1));
	CHECK_FALSE(piece.isVisible);
}

TEST_CASE("darkmanor.xml: a light finds nothing on the floors above it", "[dark][darkmanor]")
{
	Manor play;
	play.stillCreatures();
	const Object& piece = play.get("playing.floor2.piece1");
	play.candle().position = { piece.position.x + 25.0f, piece.position.y };
	play.tap(KeyCode::Space);
	play.frames(5);
	CHECK(piece.dark.hidden);
}

TEST_CASE("darkmanor.xml: a creature that reaches the candle costs a life, makes it flare, blows out the match and goes back", "[dark][darkmanor]")
{
	Manor play;
	Object& rat = play.get("playing.floor1.rat");
	const Vector2f start = rat.position;
	play.frames(120);
	CHECK(rat.position.x != start.x);

	play.tap(KeyCode::Space);
	play.frames(1);
	REQUIRE(play.candle().light > 200);
	rat.position = { play.candle().position.x + 4.0f, play.candle().position.y };
	play.frames(2);
	CHECK(play.variable("lives") == Approx(8));
	CHECK(play.candle().light == Approx(40));
	CHECK(rat.position.x == Approx(start.x));
	CHECK(rat.position.y == Approx(start.y));

	// The candle flares red and gutters, then looks as before.
	CHECK(play.candle().lookName() == "scared");
	play.frames(60);
	CHECK(play.candle().lookName() == "open");
}

TEST_CASE("darkmanor.xml: the whole locket brought back to the door wins, and no lives left loses", "[dark][darkmanor]")
{
	Manor play;
	play.stillCreatures();
	play.game.addTo({ "player", "parts" }, 3.0f);
	play.place(10, 10);
	play.frames(2);
	CHECK(play.state() == "playing");
	play.place(1, 11);
	play.frames(2);
	CHECK(play.state() == "over");
	CHECK(play.game.object("over.message").lookName() == "won");
	play.tap(KeyCode::Space);
	CHECK(play.state() == "title");

	Manor again;
	again.game.addTo({ "player", "lives" }, -9.0f);
	again.frames(2);
	CHECK(again.state() == "over");
	CHECK(again.game.object("over.message").lookName() == "lost");
}

TEST_CASE("a <light> with a <past class> does not shine through that class: a wall leaves the far side dark", "[dark]")
{
	// A lamp, a wall to its right, and a thing past the wall and one above it, all in reach.
	const Scratch file(box("lamp", 100, 300, "<light>200<past class=\"wall\" /></light>")
		+ "<object name=\"wall\" class=\"wall\"><sprite><rectangle><width>10</width><height>60</height></rectangle></sprite>"
			"<position><x>150</x><y>275</y></position><dark>unlit</dark></object>"
		+ box("behind", 200, 300, "<dark>unlit</dark>") + box("above", 200, 200, "<dark>unlit</dark>"), "<pop />");
	Played play(file.path);
	play.frames(2);
	CHECK(play.get("behind").dark.hidden);
	CHECK_FALSE(play.get("above").dark.hidden);
	CHECK_FALSE(play.get("wall").dark.hidden); // the wall itself is lit, on the lamp's side

	const Scratch bad(box("lamp", 0, 0, "<light>20<past class=\"wal\" /></light>"), "<pop />");
	CHECK_THROWS_WITH(Played(bad.path), Catch::Matchers::ContainsSubstring("no object has the class 'wal'"));
}
