// test_headings.cpp
// XML Game Engine
// author: beefviper
// date: Oct 1, 2026
//
// A drawing of lines at every heading (rasterizeTurned, whole degrees), the
// picture of the heading an object is at being the one shown and tested, and
// the mistakes a game file can make with headings, drag and spawns, tried with
// Void Drift.

#include "scratch.h"
#include "file_text.h"
#include "picture/bitmap.h"
#include "play/executor.h"
#include "engine/folder.h"
#include "game/game.h"
#include "load/xml.h"
#include "xml/document.h"
#include "load/xsd.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <algorithm>
#include <cmath>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using Catch::Matchers::ContainsSubstring;
using Catch::Matchers::WithinAbs;

namespace
{
	void measure(Game& game)
	{
		for (auto& object : game.getCurrentObjects())
		{
			object.size = measureShapeSize(object.drawn.picture);
		}
	}

	// A game in the "playing" state, ready to be stepped a frame at a time.
	struct Field
	{
		Game game{ "descriptions/voiddrift.xml" };
		CommandExecutor executor{ game };

		Field()
		{
			measure(game);
			game.setCurrentState("playing");
		}

		Object& ship() { return game.object("ship"); }
		Object& named(const std::string& name) { return game.object(name); }
		float score() { return ship().variable.at("score"); }
		float lives() { return ship().variable.at("lives"); }
		std::string state() { return game.getCurrentState().name; }

		// The members of one of the playing state's groups that exist (its
		// full name is playing.<name>), copies made at run time among them.
		std::vector<Object*> group(const std::string& name)
		{
			std::vector<Object*> members;
			for (auto& object : game.getCurrentObjects())
			{
				if (object.exists && object.inGroup("playing." + name)) { members.push_back(&object); }
			}
			return members;
		}

		int inPlay(const std::string& name)
		{
			int count = 0;
			for (Object* object : group(name)) { if (object->isVisible) { ++count; } }
			return count;
		}

		void key(const char* action, bool down)
		{
			executor.executeInput(Command{ CmdTriggerAction{ "ship", action } }, down);
			game.settleSpawns(); // what a key spawns joins the game at once, not at the next frame
		}

		void frames(int count)
		{
			for (int i = 0; i < count; ++i)
			{
				game.updateObjects(xge::kSixtieth);
			}
		}

		// Moves every shard in play out of the way, to the far corner, and the
		// hunters and their shots out of play.
		void clearTheMiddle()
		{
			for (const char* name : { "bigshards", "mediumshards", "smallshards" })
			{
				for (Object* shard : group(name)) { shard->position = { 740, 540 }; shard->velocity = {}; }
			}
			hideHunters();
		}

		void hideHunters()
		{
			for (const char* name : { "hunter", "smallhunter", "huntershot", "wildshot" })
			{
				for (auto& object : game.getCurrentObjects())
				{
					if (object.name == "playing." + std::string(name) || object.inGroup("playing." + std::string(name)))
					{
						object.isVisible = false;
						object.collisionsOn = false;
					}
				}
			}
		}

		Vector2f centre(const Object& object) { return object.position + object.size * 0.5f; }
	};

	// The solid pixels of a bitmap, as the top, bottom, left and right-most.
	struct Extent
	{
		int top = 1 << 30;
		int bottom = -1;
		int left = 1 << 30;
		int right = -1;
	};

	Extent extentOf(const Bitmap& bitmap)
	{
		Extent extent;
		for (int y = 0; y < bitmap.height; ++y)
		{
			for (int x = 0; x < bitmap.width; ++x)
			{
				if (!bitmap.solidAt(x, y)) { continue; }
				extent.top = std::min(extent.top, y);
				extent.bottom = std::max(extent.bottom, y);
				extent.left = std::min(extent.left, x);
				extent.right = std::max(extent.right, x);
			}
		}
		return extent;
	}

	LineSegment line(float x1, float y1, float x2, float y2, int thickness = 2)
	{
		LineSegment segment;
		segment.x1 = x1;
		segment.y1 = y1;
		segment.x2 = x2;
		segment.y2 = y2;
		segment.thickness = thickness;
		return segment;
	}
}

TEST_CASE("a drawing of lines can be made at every heading, all the same size", "[voiddrift][bitmap]")
{
	// An arrow pointing up: a shaft and a head.
	const std::vector<LineSegment> arrow = { line(10, 0, 10, 24), line(10, 0, 4, 8), line(10, 0, 16, 8) };

	const Bitmap first = rasterizeTurned(arrow, 0);

	for (int degrees = 0; degrees < 360; ++degrees)
	{
		const Bitmap bitmap = rasterizeTurned(arrow, static_cast<float>(degrees));
		CHECK(bitmap.width == first.width);
		CHECK(bitmap.height == first.height);
		CHECK(bitmap.width == bitmap.height);
	}

	// Heading 0 is the drawing as it was written: tall, and the same size as
	// the plain drawing is not required, but it is upright.
	const Extent upright = extentOf(first);
	CHECK((upright.bottom - upright.top) > (upright.right - upright.left));

	// A quarter of the way round it lies on its side, pointing right: wide, and
	// the tip is the right-most pixel in the middle row of the picture.
	const Bitmap quarter = rasterizeTurned(arrow, 90);
	const Extent sideways = extentOf(quarter);
	CHECK((sideways.right - sideways.left) > (sideways.bottom - sideways.top));
	CHECK(quarter.solidAt(sideways.right, quarter.height / 2));

	// Half way round it is upside down: its tip is now at the bottom.
	const Bitmap half = rasterizeTurned(arrow, 180);
	CHECK(half.solidAt(half.width / 2, extentOf(half).bottom));

	// Three quarters: pointing left.
	const Bitmap three = rasterizeTurned(arrow, 270);
	CHECK(three.solidAt(extentOf(three).left, three.height / 2));
}

TEST_CASE("the middle of the drawing stays at the middle of the picture at every heading", "[voiddrift][bitmap]")
{
	// A dot-like cross about (10, 10): its middle must stay put as it turns.
	const std::vector<LineSegment> cross = { line(0, 10, 20, 10), line(10, 0, 10, 20) };

	for (int degrees = 0; degrees < 360; ++degrees)
	{
		const Bitmap bitmap = rasterizeTurned(cross, static_cast<float>(degrees));
		CHECK(bitmap.solidAt(bitmap.width / 2, bitmap.height / 2));
	}
}

TEST_CASE("a heading is taken to the nearest whole degree and wrapped round", "[voiddrift][bitmap]")
{
	const std::vector<LineSegment> arrow = { line(10, 0, 10, 24), line(10, 0, 4, 8), line(10, 0, 16, 8) };
	const auto same = [&](float a, float b) { return rasterizeTurned(arrow, a).rgba == rasterizeTurned(arrow, b).rgba; };

	CHECK(same(360.0f, 0.0f));
	CHECK(same(361.0f, 1.0f));
	CHECK(same(-90.0f, 270.0f));
	CHECK(same(0.4f, 0.0f));
	CHECK(same(44.6f, 45.0f));
	CHECK_FALSE(same(0.0f, 90.0f));

	// A degree is a step of its own: at the far end of a long drawing it moves
	// the line by a pixel or more.
	const std::vector<LineSegment> pole = { line(0, 0, 0, 300) };
	CHECK(rasterizeTurned(pole, 10.0f).rgba != rasterizeTurned(pole, 11.0f).rgba);
}

TEST_CASE("no lines, or a negative coordinate, are turned away", "[voiddrift][bitmap]")
{
	CHECK(rasterizeTurned({}, 0.0f).width == 0);
	CHECK_THROWS_AS(rasterizeTurned({ line(-1, 0, 5, 5) }, 0.0f), std::invalid_argument);
}

TEST_CASE("voiddrift.xml loads with a ship that has a heading, shots, shards and pools", "[voiddrift]")
{
	Field field;
	const Object& ship = field.ship();

	CHECK(ship.drawn.picture->kind == ShapeKind::Line);
	CHECK(ship.kind->collisionData.type == CollisionType::Pixel);
	CHECK(ship.turning.hasHeading);
	CHECK(ship.heading == 0.0f);
	REQUIRE(ship.drawn.turnables.size() == 1);
	CHECK(ship.drawn.bitmap->rgba == ship.drawn.turnables[0]->at(0.0f).rgba);
	CHECK_THAT(ship.motion.drag, WithinAbs((std::log(2.0f) / 0.57f), 1e-5f));
	CHECK(ship.size.x == static_cast<float>(ship.drawn.bitmap->width));
	CHECK(ship.size.x == ship.size.y);

	// It starts in the middle of the screen.
	CHECK_THAT(field.centre(ship).x, WithinAbs(400.0f, 1.0f));
	CHECK_THAT(field.centre(ship).y, WithinAbs(300.0f, 1.0f));

	CHECK(field.group("bigshards").size() == 4);

	// Only the big shards exist to begin with; the shots and the smaller shards
	// are descriptions, copied when they are fired or spawned.
	CHECK_FALSE(field.named("shot").exists);
	CHECK_FALSE(field.named("mediumA").exists);
	CHECK_FALSE(field.named("smallC").exists);
	CHECK(field.inPlay("bigshards") == 4);
	CHECK(field.inPlay("mediumshards") == 0);
	CHECK(field.inPlay("smallshards") == 0);
	CHECK(field.inPlay("shot") == 0);

	CHECK(field.lives() == 3.0f);
	CHECK(field.score() == 0.0f);
	CHECK(field.state() == "playing");
}

TEST_CASE("voiddrift.xml loads under every XML backend, checked against the schema", "[voiddrift]")
{
	for (const XmlBackend backend : { XmlBackend::Xerces, XmlBackend::TinyXml2, XmlBackend::PugiXml, XmlBackend::RapidXml })
	{
		Game game{ readGame("descriptions/voiddrift.xml", backend) };

		const Object& ship = game.object("ship");
		CHECK(ship.turning.hasHeading);
		CHECK_THAT(ship.motion.drag, WithinAbs((std::log(2.0f) / 0.57f), 1e-5f));
		CHECK(ship.drawn.turnables.size() == 1);

		int descriptions = 0;
		int turns = 0;
		int thrusts = 0;
		int breaks = 0;
		for (const Object& object : game.getCurrentObjects())
		{
			if (!object.exists) { ++descriptions; }
			for (const auto& [name, commands] : object.kind->action)
			{
				for (const Command& command : commands)
				{
					if (std::holds_alternative<CmdTurn>(command)) { ++turns; }
					if (std::holds_alternative<CmdThrust>(command)) { ++thrusts; }
				}
			}
			for (const auto& rule : object.kind->collisionData.others)
			{
				for (const Command& command : rule.commands)
				{
					if (const auto* live = std::get_if<CmdLive>(&command); live && live->written->verb == "spawn") { ++breaks; }
				}
			}
		}

		CHECK(descriptions == 3 + 3 + 3 + 1); // three shapes of each smaller shard, the three shots, and the ship's wreck
		CHECK(turns == 2);
		CHECK(thrusts == 1);
		CHECK(breaks == (4 + 3) * 4 + 1); // every big shard and medium shape hands out smaller ones, hit by a shot, a hunter or either hunter's shot; a hit ship its wreck
	}
}

TEST_CASE("the picture shown and tested is the one for the heading", "[voiddrift][heading]")
{
	Field field;
	Object& ship = field.ship();
	const auto upright = ship.drawn.bitmap;

	// 22 frames at 4 degrees is 88: very nearly a quarter turn, and a different
	// picture; the visual is marked to be rebuilt.
	ship.drawn.visualDirty = false;
	field.key("right", true);
	field.frames(22);
	field.key("right", false);

	CHECK(ship.drawn.bitmap != upright);
	CHECK(ship.drawn.visualDirty);
	CHECK(ship.drawn.bitmap->width == upright->width);
	CHECK(ship.drawn.bitmap->height == upright->height);

	// It is drawn at the heading to the nearest whole degree, 88, which is all
	// but a quarter turn: the nose is the right-most pixel, near the middle.
	CHECK(ship.drawn.turnedDegrees == 88);
	CHECK(ship.drawn.bitmap->rgba == ship.drawn.turnables[0]->at(88.0f).rgba);
	const Extent nose = extentOf(*ship.drawn.bitmap);
	const int middle = ship.drawn.bitmap->height / 2;
	CHECK((ship.drawn.bitmap->solidAt(nose.right, middle - 1) || ship.drawn.bitmap->solidAt(nose.right, middle) || ship.drawn.bitmap->solidAt(nose.right, middle + 1)));
	CHECK(nose.right - nose.left > nose.bottom - nose.top);

	// A full turn comes back to the first picture.
	field.key("right", true);
	field.frames(68); // 88 + 272 = 360
	field.key("right", false);
	CHECK_THAT(ship.heading, WithinAbs(0.0f, 1e-2f));
	CHECK(ship.drawn.bitmap->rgba == upright->rgba);
}

TEST_CASE("held thrust shows the flickering flame, turned with the ship; letting go puts it out", "[voiddrift][heading]")
{
	Field field;
	field.clearTheMiddle();
	Object& ship = field.ship();
	const Vector2f size = ship.size;
	CHECK(ship.lookName() == "coasting");
	const auto coasting = ship.drawn.bitmap;

	// Turned a quarter, then thrust: the flame shows at that heading, and
	// flickers with the plain ship every three frames.
	field.key("right", true);
	field.frames(22);
	field.key("right", false);
	const auto turned = ship.drawn.bitmap;
	field.key("thrust", true);
	field.frames(1);
	CHECK(ship.lookName() == "burning");
	CHECK(ship.drawn.bitmap != turned);
	CHECK(ship.drawn.bitmap->rgba == ship.drawn.turnables[0]->at(88.0f).rgba);
	CHECK(ship.size == size);
	bool flickered = false;
	for (int i = 0; i < 6; ++i)
	{
		field.frames(1);
		if (ship.drawn.bitmap->rgba == turned->rgba) { flickered = true; }
	}
	CHECK(flickered);

	field.key("thrust", false);
	field.frames(1);
	CHECK(ship.lookName() == "coasting");
	CHECK(ship.drawn.bitmap->rgba == turned->rgba);
	CHECK(ship.drawn.bitmap->rgba != coasting->rgba);
}

namespace
{
	std::string voiddriftWith(const std::string& from, const std::string& to)
	{
		std::ifstream in("descriptions/voiddrift.xml");
		REQUIRE(in.good());
		std::string xml = fileText(in);
		xml.erase(std::remove(xml.begin(), xml.end(), '\r'), xml.end());
		const auto at = xml.find(from);
		REQUIRE(at != std::string::npos);
		xml.replace(at, from.size(), to);
		return xml;
	}

	// Writes `xml` beside the games (so the schema path resolves), loads it as a
	// Game, and removes it again.
	struct Scratch
	{
		std::filesystem::path path{ scratchName("descriptions/voiddrift_scratch.xml") };

		explicit Scratch(const std::string& xml)
		{
			std::ofstream out(path);
			out << xml;
		}
		Scratch(const Scratch&) = delete;
		Scratch& operator=(const Scratch&) = delete;
		~Scratch()
		{
			std::error_code ignored;
			std::filesystem::remove(path, ignored);
		}
	};
}

TEST_CASE("a turn or a thrust on an object with no heading is reported when the game loads", "[voiddrift][errors]")
{
	const Scratch scratch{ voiddriftWith("<heading>0</heading>", "") };
	CHECK_THROWS_WITH(Game{ scratch.path.string() }, ContainsSubstring("heading"));
}

TEST_CASE("a spawn of something that is not in the game is reported when it loads", "[voiddrift][errors]")
{
	const Scratch scratch{ voiddriftWith("<spawn object=\"mediumshards\">", "<spawn object=\"nosuchshards\">") };
	CHECK_THROWS_WITH(Game{ scratch.path.string() }, ContainsSubstring("nosuchshards"));
}

TEST_CASE("a drag that is not a half-life of 0 or more is reported when it loads", "[voiddrift][errors]")
{
	const Scratch scratch{ voiddriftWith("<drag>drag</drag>", "<drag>-1</drag>") };
	CHECK_THROWS_WITH(Game{ scratch.path.string() }, ContainsSubstring("drag"));
}

TEST_CASE("both schema checkers turn away a turn that is not clockwise or counterclockwise", "[voiddrift][schema]")
{
	const Scratch scratch{ voiddriftWith("<turn direction=\"counterclockwise\">", "<turn direction=\"up\">") };

	auto weak = XmlDocumentFactory::create(XmlBackend::TinyXml2);
	REQUIRE(weak->load(scratch.path.string()));
	XsdLiteValidator validator;
	REQUIRE(validator.loadSchema(findSchema("descriptions/volley.xml", "../xgedef.xsd").string(), XmlBackend::TinyXml2));
	CHECK_FALSE(validator.validate(*weak->getRootElement()));

	auto strong = XmlDocumentFactory::create(XmlBackend::Xerces);
	CHECK_FALSE(strong->load(scratch.path.string()));
}

TEST_CASE("a heading, a drag and an active are read from the file", "[voiddrift][parsing]")
{
	Game game{ "descriptions/voiddrift.xml" };

	const Object& ship = game.object("ship");
	CHECK(ship.turning.hasHeading);
	CHECK(game.startOf(ship).heading == 0.0f);
	CHECK_THAT(ship.motion.drag, WithinAbs((std::log(2.0f) / 0.57f), 1e-5f));
	CHECK(ship.drawn.turnables.size() == 1);

	for (const Object& object : game.getCurrentObjects())
	{
		if (object.groupName == "playing.mediumshards" || object.groupName == "playing.smallshards" || object.groupName == "playing.shot")
		{
			CHECK_FALSE(object.isVisible);
		}
	}
}
