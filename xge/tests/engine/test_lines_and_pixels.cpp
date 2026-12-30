// test_lines_and_pixels.cpp
// XML Game Engine
// author: beefviper
// date: Sept 30, 2026
//
// Catch2 tests for the <line> shape and for collisions of type pixel: lines
// drawn into a bitmap when the game loads, a sprite made of them, and a
// collision that sweeps the bounding boxes first and then asks whether pixels
// really touch. Also the other things Touchdown needed that are small
// enough to test here: <acceleration>, <thrust direction>, <stop /> and a
// collision rule's condition on the speed as the touch happened.
//
// Objects for the geometry tests are built by hand; small games are written to
// a scratch file and loaded by a real xge::Game. None of it needs a window.

#include "scratch.h"
#include "file_text.h"
#include "engine/resources.h"
#include "picture/bitmap.h"
#include "picture/font.h"
#include "play/collision.h"
#include "play/executor.h"
#include "engine/folder.h"
#include "game/game.h"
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
#include <memory>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using Catch::Matchers::ContainsSubstring;
using Catch::Matchers::WithinAbs;

namespace
{
	LineSegment segment(float x1, float y1, float x2, float y2, int thickness = 1)
	{
		LineSegment line;
		line.x1 = x1;
		line.y1 = y1;
		line.x2 = x2;
		line.y2 = y2;
		line.color = colorFromName("white");
		line.thickness = thickness;
		return line;
	}

	// An object whose sprite is these lines, placed at (x, y), as load/expr would make it.
	Object lineObject(const std::string& name, const std::vector<LineSegment>& lines, float x, float y, CollisionType type = CollisionType::Pixel)
	{
		Object object;
		static NameStore names;
		static Resources pictures;
		object.name = names.of(name);
		object.drawn.picture.edit().kind = ShapeKind::Line;
		object.drawn.bitmap = pictures.own(rasterizeLines(lines));
		object.size = { static_cast<float>(object.drawn.bitmap->width), static_cast<float>(object.drawn.bitmap->height) };
		object.position = { x, y };
		object.collisionsOn = true;
		object.kind->collisionData.type = type;
		return object;
	}

	Object rectangleObject(const std::string& name, float width, float height, float x, float y)
	{
		Object object;
		static NameStore names;
		object.name = names.of(name);
		object.drawn.picture.edit().kind = ShapeKind::Rectangle;
		object.size = { width, height };
		object.position = { x, y };
		object.collisionsOn = true;
		return object;
	}

	Object circleObject(const std::string& name, float radius, float x, float y)
	{
		Object object;
		static NameStore names;
		object.name = names.of(name);
		object.drawn.picture.edit().kind = ShapeKind::Circle;
		object.size = { radius * 2, radius * 2 };
		object.position = { x, y };
		object.collisionsOn = true;
		return object;
	}

	// Removes a scratch game file when it goes out of scope, pass or fail.
	struct ScratchFile
	{
		std::filesystem::path path;

		explicit ScratchFile(std::filesystem::path where) : path(std::move(where)) {}
		ScratchFile(const ScratchFile&) = delete;
		ScratchFile& operator=(const ScratchFile&) = delete;
		ScratchFile(ScratchFile&& other) noexcept : path(std::move(other.path)) { other.path.clear(); }
		~ScratchFile()
		{
			if (path.empty()) { return; }
			std::error_code ignored;
			std::filesystem::remove(path, ignored);
		}
	};

	ScratchFile writeScratch(const std::string& name, const std::string& xml)
	{
		ScratchFile scratch{ std::filesystem::temp_directory_path() / scratchName(name) };
		std::ofstream out(scratch.path);
		out << xml;
		return scratch;
	}

	std::string gameXml(const std::string& objects, const std::string& shows)
	{
		return "<game>"
			"<window name=\"test\"><width>800</width><height>600</height><background>black</background>"
			"<framerate>60</framerate></window>"
			"<variables><variable name=\"g\">1800</variable></variables>"
			"<states><objects>" + objects + "</objects>"
			"<state name=\"playing\"><shows>" + shows + "</shows>"
			"<inputs><input button=\"space\"><pop /></input></inputs></state></states>"
			"</game>";
	}

	struct Loaded
	{
		ScratchFile file;
		Game game;

		explicit Loaded(const std::string& xml) :
			file(writeScratch("xge_test_lines.xml", xml)),
			game(file.path.string())
		{
		}
	};

	void measure(Game& game)
	{
		for (auto& object : game.getCurrentObjects())
		{
			object.size = measureShapeSize(object.drawn.picture);
		}
	}

	const std::string kHut =
		"<object name=\"hut\">"
		"<sprite>"
		"<line><from><x>0</x><y>10</y></from><to><x>10</x><y>0</y></to><color>red</color></line>"
		"<line><from><x>10</x><y>0</y></from><to><x>20</x><y>10</y></to><thickness>2</thickness></line>"
		"</sprite>"
		"<position><x>30</x><y>40</y></position>"
		"<velocity><x>0</x><y>0</y></velocity>"
		"<collisions><type>pixel</type></collisions>"
		"</object>";

	// One object with a mistake to make: what goes between <sprite> and <position>.
	std::string objectWith(const std::string& sprite, const std::string& collisions = "")
	{
		return "<object name=\"thing\"><sprite>" + sprite + "</sprite>"
			"<position><x>0</x><y>0</y></position><velocity><x>0</x><y>0</y></velocity>"
			"<collisions>" + collisions + "</collisions></object>";
	}
}

// ---------------------------------------------------------------- drawing

TEST_CASE("a horizontal line is drawn as a row of pixels with nothing around it", "[lines]")
{
	const Bitmap bitmap = rasterizeLines({ segment(0, 0, 4, 0) });

	CHECK(bitmap.width == 5);
	CHECK(bitmap.height == 1);
	for (int x = 0; x < 5; ++x) { CHECK(bitmap.solidAt(x, 0)); }

	// Outside the bitmap is empty, not an error.
	CHECK_FALSE(bitmap.solidAt(5, 0));
	CHECK_FALSE(bitmap.solidAt(-1, 0));
	CHECK_FALSE(bitmap.solidAt(0, 1));
}

TEST_CASE("a slanted line has no gaps, and either end can come first", "[lines]")
{
	for (const auto& line : { segment(0, 0, 9, 4), segment(9, 4, 0, 0) })
	{
		const Bitmap bitmap = rasterizeLines({ line });

		CHECK(bitmap.width == 10);
		CHECK(bitmap.height == 5);

		// One pixel in every column from end to end, each within a row of the last.
		int previousRow = -1;
		for (int x = 0; x < 10; ++x)
		{
			int row = -1;
			for (int y = 0; y < 5; ++y)
			{
				if (bitmap.solidAt(x, y)) { row = y; break; }
			}
			REQUIRE(row >= 0);
			if (previousRow >= 0) { CHECK(std::abs(row - previousRow) <= 1); }
			previousRow = row;
		}

		CHECK(bitmap.solidAt(0, 0));
		CHECK(bitmap.solidAt(9, 4));
	}
}

TEST_CASE("thickness widens a line to a square brush and adds to the picture's size", "[lines]")
{
	const Bitmap bitmap = rasterizeLines({ segment(2, 2, 6, 2, 3) });

	CHECK(bitmap.width == 9);   // up to x 6, and the brush reaches 2 pixels past it
	CHECK(bitmap.height == 5);  // y 2 and the brush's 3 rows
	CHECK_FALSE(bitmap.solidAt(1, 2));
	for (int y = 2; y < 5; ++y)
	{
		for (int x = 2; x < 9; ++x) { CHECK(bitmap.solidAt(x, y)); }
	}
	CHECK_FALSE(bitmap.solidAt(2, 1));
}

TEST_CASE("a thick line at any angle is every pixel whose middle is within half its thickness", "[lines]")
{
	for (int turn = 0; turn < 48; ++turn)
	{
		const int thickness = 2 + turn % 5;
		const float angle = static_cast<float>(turn) * 0.131f;
		const Vector2f from{ 60.0f, 60.0f };
		const Vector2f to{ std::round(60.0f + 55.0f * std::cos(angle)), std::round(60.0f + 55.0f * std::sin(angle)) };
		LineSegment line = segment(from.x, from.y, to.x, to.y);
		line.thickness = thickness;
		const Bitmap bitmap = rasterizeLines({ line });
		const float half = static_cast<float>(thickness) / 2.0f;
		const Vector2f along = to - from;
		bool same = true;
		for (int y = 0; y < bitmap.height; ++y)
		{
			for (int x = 0; x < bitmap.width; ++x)
			{
				const Vector2f middle = Vector2f{ static_cast<float>(x) + 0.5f - half, static_cast<float>(y) + 0.5f - half } - from;
				const float share = std::clamp(dotOf(middle, along) / dotOf(along, along), 0.0f, 1.0f);
				const float away = lengthOf(middle - along * share);
				if (std::abs(away - half) > 0.001f && (away < half) != bitmap.solidAt(x, y)) { same = false; }
			}
		}
		INFO("turn " << turn);
		CHECK(same);
	}
}

TEST_CASE("a later line covers an earlier one where they meet, and a gap stays transparent", "[lines]")
{
	LineSegment first = segment(0, 0, 5, 0);
	first.color = colorFromName("red");
	LineSegment second = segment(3, 0, 8, 0);
	second.color = colorFromName("blue");

	const Bitmap bitmap = rasterizeLines({ first, second });
	const auto pixel = [&](int x, int channel) { return bitmap.rgba[static_cast<std::size_t>(x) * 4 + static_cast<std::size_t>(channel)]; };

	CHECK(pixel(1, 0) == 255); // red
	CHECK(pixel(4, 2) == 255); // blue covers red
	CHECK(pixel(4, 0) == 0);
	CHECK(pixel(8, 3) == 255);

	const Bitmap gap = rasterizeLines({ segment(0, 0, 1, 0), segment(6, 0, 7, 0) });
	CHECK(gap.solidAt(1, 0));
	CHECK_FALSE(gap.solidAt(3, 0));
	CHECK(gap.solidAt(6, 0));
}

TEST_CASE("endpoints are rounded to whole pixels, no lines make an empty bitmap, a negative coordinate is refused", "[lines]")
{
	const Bitmap rounded = rasterizeLines({ segment(0.4f, 0.0f, 2.6f, 0.0f) });
	CHECK(rounded.width == 4); // 0 to 3
	CHECK(rounded.solidAt(3, 0));

	const Bitmap none = rasterizeLines({});
	CHECK(none.width == 0);
	CHECK(none.height == 0);
	CHECK(none.rgba.empty());
	CHECK_FALSE(none.solidAt(0, 0));

	CHECK_THROWS_AS(rasterizeLines({ segment(-1, 0, 4, 0) }), std::invalid_argument);
}

TEST_CASE("a picture or text larger than 4096 pixels on a side is refused before it is drawn", "[lines]")
{
	// A damaged file once asked for a line out at 1e9, which wanted hundreds of gigabytes.
	CHECK_THROWS_AS(rasterizeLines({ segment(0, 0, 1.0e9f, 4) }), std::invalid_argument);
	CHECK_THROWS_AS(rasterizeLines({ segment(0, 0, 5000, 4) }), std::invalid_argument);
	CHECK_THROWS_AS(rasterizePolygons({ FilledPolygon{ { { 0.0f, 0.0f }, { 1.0e9f, 0.0f }, { 0.0f, 9.0f } }, {} } }), std::invalid_argument);
	CHECK(rasterizeLines({ segment(0, 0, 4000, 4) }).width == 4001);
	CHECK_THROWS_AS(drawText("hello", 100000, Color{}, "@smooth"), std::invalid_argument);
}

TEST_CASE("two one-pixel lines can cross without touching a pixel, two-pixel lines cannot", "[lines]")
{
	// Why thickness matters to a pixel collision: crossing slants can slip
	// between each other's pixels when they are one pixel wide.
	const Object thin1 = lineObject("a", { segment(0, 0, 5, 5) }, 0, 0);
	const Object thin2 = lineObject("b", { segment(0, 5, 5, 0) }, 0, 0);
	CHECK_FALSE(pixelsOverlap(thin1, thin2));

	const Object thick1 = lineObject("a", { segment(0, 0, 5, 5, 2) }, 0, 0);
	const Object thick2 = lineObject("b", { segment(0, 5, 5, 0, 2) }, 0, 0);
	CHECK(pixelsOverlap(thick1, thick2));
}

// ------------------------------------------------------ pixel collisions

TEST_CASE("boxes that overlap are not a hit when the pixels do not, for a pixel object", "[pixel]")
{
	// An L: a vertical stroke and a floor, the top right of its box empty.
	const std::vector<LineSegment> ell = { segment(0, 0, 0, 9), segment(0, 9, 9, 9) };
	const Object shape = lineObject("ell", ell, 100, 100);
	const Object inCorner = rectangleObject("dot", 3, 3, 106, 101); // in the box, in the empty part
	const Object onStroke = rectangleObject("dot", 3, 3, 98, 104);  // across the vertical stroke

	REQUIRE(usesPixels(shape, inCorner));
	CHECK_FALSE(objectsOverlap(shape, inCorner));
	CHECK_FALSE(objectsOverlap(inCorner, shape));
	CHECK(objectsOverlap(shape, onStroke));
	CHECK(objectsOverlap(onStroke, shape));

	// The same shape as a plain box is hit by both: the box test is the default.
	const Object asBox = lineObject("ell", ell, 100, 100, CollisionType::Box);
	REQUIRE_FALSE(usesPixels(asBox, inCorner));
	CHECK(objectsOverlap(asBox, inCorner));
}

TEST_CASE("a circle is solid as a circle against a pixel object", "[pixel]")
{
	const Object ground = lineObject("ground", { segment(0, 10, 29, 10, 2) }, 100, 100);
	// Radius 5: the line's two rows are at y 110 and 111.
	const Object touching = circleObject("ball", 5, 110, 106);
	const Object above = circleObject("ball", 5, 110, 100);
	const Object pastTheEnd = circleObject("ball", 5, 130, 100); // its box reaches the end of the line, the circle itself does not

	CHECK(objectsOverlap(ground, touching));
	CHECK_FALSE(objectsOverlap(ground, above));
	CHECK_FALSE(objectsOverlap(ground, pastTheEnd));
}

TEST_CASE("a fast mover is stopped where pixels meet, not where the boxes do", "[pixel]")
{
	// A one-pixel post ten high, dropped 100 pixels in one step onto a thin
	// line 50 down, inside a box of its own that starts at y 50.
	const Object post = lineObject("post", { segment(0, 0, 0, 9) }, 10, 0);
	const Object ground = lineObject("ground", { segment(0, 40, 99, 40, 2) }, 0, 50); // the line is at y 90 and 91

	const auto hit = sweepObjects(post, { 0, 100 }, ground, { 0, 0 });

	REQUIRE(hit);
	// The post's last pixel row meets the line's first just past y 80.
	CHECK_THAT(hit->time * 100.0f, WithinAbs(80.5f, 0.6f));
	CHECK(hit->edgeOfSecond == Edge::Top);

	// As plain boxes they would have met where the ground's box begins, at y 40.
	const Object postBox = lineObject("post", { segment(0, 0, 0, 9) }, 10, 0, CollisionType::Box);
	const Object groundBox = lineObject("ground", { segment(0, 40, 99, 40, 2) }, 0, 50, CollisionType::Box);
	const auto boxHit = sweepObjects(postBox, { 0, 100 }, groundBox, { 0, 0 });
	REQUIRE(boxHit);
	CHECK_THAT(boxHit->time * 100.0f, WithinAbs(40.0f, 0.001f));
}

TEST_CASE("a mover already inside the box finds the pixel touch later in the step", "[pixel]")
{
	const Object post = lineObject("post", { segment(0, 0, 0, 9) }, 10, 60);
	const Object ground = lineObject("ground", { segment(0, 40, 99, 40, 2) }, 0, 50);

	REQUIRE_FALSE(objectsOverlap(post, ground)); // boxes overlap, pixels do not
	const auto hit = sweepObjects(post, { 0, 30 }, ground, { 0, 0 });

	REQUIRE(hit);
	CHECK_THAT(60.0f + hit->time * 30.0f, WithinAbs(80.5f, 0.6f));
}

TEST_CASE("a mover that passes the pixels by is not a hit, and one already touching is a hit at once", "[pixel]")
{
	const Object ground = lineObject("ground", { segment(0, 40, 99, 40, 2) }, 0, 50);

	// Across the whole step the post never reaches the line: it stops short.
	const Object shortPost = lineObject("post", { segment(0, 0, 0, 9) }, 10, 0);
	CHECK_FALSE(sweepObjects(shortPost, { 0, 75 }, ground, { 0, 0 }));

	// Nowhere near the box at all.
	const Object farAway = lineObject("post", { segment(0, 0, 0, 9) }, 300, 0);
	CHECK_FALSE(sweepObjects(farAway, { 0, 100 }, ground, { 0, 0 }));

	// Already on the line.
	const Object resting = lineObject("post", { segment(0, 0, 0, 9) }, 10, 85);
	const auto hit = sweepObjects(resting, { 0, 1 }, ground, { 0, 0 });
	REQUIRE(hit);
	CHECK(hit->time == 0.0f);
}

TEST_CASE("a plain box mover is solid all over against a pixel object's pixels", "[pixel]")
{
	const Object ground = lineObject("ground", { segment(0, 40, 99, 40, 2) }, 0, 50);
	const Object crate = rectangleObject("crate", 10, 10, 20, 0);

	const auto hit = sweepObjects(crate, { 0, 100 }, ground, { 0, 0 });

	REQUIRE(hit);
	CHECK_THAT(hit->time * 100.0f, WithinAbs(80.5f, 0.6f)); // its bottom edge meets the line
	CHECK(hit->edgeOfSecond == Edge::Top);

	// Moving sideways into the side of the ground's box: the line's first pixel is at x 0.
	const Object slider = rectangleObject("crate", 10, 10, -50, 82);
	const auto side = sweepObjects(slider, { 100, 0 }, ground, { 0, 0 });
	REQUIRE(side);
	CHECK(side->edgeOfSecond == Edge::Left);
}

// ------------------------------------------------------------- loading

TEST_CASE("a sprite of lines is drawn when the game loads and has the size of its picture", "[lines][xml]")
{
	Loaded loaded{ gameXml(kHut, "<show object=\"hut\" />") };
	const Object& hut = loaded.game.object("hut");

	REQUIRE(hut.drawn.picture->kind == ShapeKind::Line);
	REQUIRE(hut.drawn.bitmap);

	// From x 0 to 20 and y 0 to 10, the second pair two pixels thick: 22 by 12.
	CHECK(hut.drawn.bitmap->width == 22);
	CHECK(hut.drawn.bitmap->height == 12);
	CHECK(hut.drawn.picture->size == Vector2f{ 22.0f, 12.0f });
	CHECK(hut.kind->collisionData.type == CollisionType::Pixel);

	// Known without a window, like a circle's or a rectangle's.
	const Vector2f size = measureShapeSize(hut.drawn.picture);
	CHECK(size.x == 22.0f);
	CHECK(size.y == 12.0f);

	// The first line is red, the second the default white.
	CHECK(hut.drawn.bitmap->rgba[(10 * 22 + 0) * 4 + 0] == 255);
	CHECK(hut.drawn.bitmap->rgba[(10 * 22 + 0) * 4 + 1] == 0);
	CHECK(hut.drawn.bitmap->rgba[(0 * 22 + 10) * 4 + 1] == 255);
}

TEST_CASE("the size of a sprite of lines can be used in an expression like any shape's", "[lines][xml]")
{
	const std::string second =
		"<object name=\"flag\"><sprite><rectangle><width>5</width><height>5</height></rectangle></sprite>"
		"<position><x><subtract><value><window><right /></window></value><value>hut.width</value></subtract></x><y>hut.height</y></position>"
		"<velocity><x>0</x><y>0</y></velocity>"
		"<collisions><off /></collisions></object>";
	Loaded loaded{ gameXml(kHut + second, "<show object=\"hut\" /><show object=\"flag\" />") };

	const Object& flag = loaded.game.object("flag");
	CHECK(flag.position.x == 800.0f - 22.0f);
	CHECK(flag.position.y == 12.0f);
}

TEST_CASE("a random coordinate is drawn once, so the picture and its size agree", "[lines][xml]")
{
	const std::string sprite =
		"<line><from><x>0</x><y>0</y></from><to><x><random><min>10</min><max>60</max></random></x><y>4</y></to></line>";

	for (int i = 0; i < 5; ++i)
	{
		Loaded loaded{ gameXml(objectWith(sprite), "<show object=\"thing\" />") };
		const Object& thing = loaded.game.object("thing");
		const Vector2f size = measureShapeSize(thing.drawn.picture);

		CHECK(size.x == static_cast<float>(thing.drawn.bitmap->width));
		CHECK(size.x >= 11.0f);
		CHECK(size.x <= 61.0f);
		CHECK(thing.drawn.bitmap->solidAt(thing.drawn.bitmap->width - 1, 4));
	}
}

TEST_CASE("mistakes in a sprite of lines are reported where they are", "[lines][xml]")
{
	const std::string line = "<line><from><x>0</x><y>0</y></from><to><x>9</x><y>9</y></to></line>";

	SECTION("a negative coordinate")
	{
		CHECK_THROWS_WITH(Loaded(gameXml(objectWith("<line><from><x>-3</x><y>0</y></from><to><x>9</x><y>9</y></to></line>"), "<show object=\"thing\" />")),
			ContainsSubstring("object 'thing'") && ContainsSubstring("negative coordinate"));
	}

	SECTION("a thickness under 1")
	{
		CHECK_THROWS_WITH(Loaded(gameXml(objectWith("<line><from><x>0</x><y>0</y></from><to><x>9</x><y>9</y></to><thickness>0</thickness></line>"), "<show object=\"thing\" />")),
			ContainsSubstring("object 'thing'") && ContainsSubstring("thickness"));
	}

	SECTION("a line missing its end")
	{
		CHECK_THROWS_WITH(Loaded(gameXml(objectWith("<line><from><x>0</x><y>0</y></from></line>"), "<show object=\"thing\" />")),
			ContainsSubstring("line[1]: expected <to> but the element ends"));
	}

	SECTION("lines mixed with another shape")
	{
		CHECK_THROWS_WITH(Loaded(gameXml(objectWith(line + "<circle><radius>4</radius></circle>"), "<show object=\"thing\" />")),
			ContainsSubstring("sprite[1]: unexpected element <circle>"));
	}

	SECTION("a collision type that is not one")
	{
		CHECK_THROWS_WITH(Loaded(gameXml(objectWith(line, "<type>round</type>"), "<show object=\"thing\" />")),
			ContainsSubstring("\"round\" is not a valid collisionShapeType"));
	}

	SECTION("pixel collisions on text, which only a window can draw")
	{
		const std::string text = "<text><content>hi</content><size>20</size></text>";
		CHECK_THROWS_WITH(Loaded(gameXml(objectWith(text, "<type>pixel</type>"), "<show object=\"thing\" />")),
			ContainsSubstring("object 'thing'") && ContainsSubstring("type>pixel"));
	}

}

TEST_CASE("type is box when it is left out, and a circle or rectangle can be pixel too", "[pixel][xml]")
{
	const std::string circle = "<circle><radius>4</radius></circle>";

	Loaded plain{ gameXml(objectWith(circle), "<show object=\"thing\" />") };
	CHECK(plain.game.object("thing").kind->collisionData.type == CollisionType::Box);
	CHECK_FALSE(plain.game.object("thing").drawn.bitmap);

	Loaded pixel{ gameXml(objectWith(circle, "<type>pixel</type>"), "<show object=\"thing\" />") };
	CHECK(pixel.game.object("thing").kind->collisionData.type == CollisionType::Pixel);
}

// ------------------------------------------- verbs and filters for landing

namespace
{
	// A ship with its own pull down, a thruster that burns fuel, and a floor it
	// stops on when it is slow and loses when it is fast.
	const std::string kShip =
		"<object name=\"ship\">"
		"<sprite><rectangle><width>10</width><height>10</height></rectangle></sprite>"
		"<position><x>100</x><y>0</y></position>"
		"<velocity><x>0</x><y>0</y></velocity>"
		"<acceleration><x>0</x><y>g</y></acceleration>"
		"<collisions>"
		"<collision object=\"floor\"><condition variable=\"speed\"><below>180</below></condition><inc variable=\"ship.landed\" /><stop /></collision>"
		"<collision object=\"floor\"><condition variable=\"speed\"><atleast>180</atleast></condition><inc variable=\"ship.crashed\" /><stop /></collision>"
		"</collisions>"
		"<actions>"
		"<action name=\"burn\"><thrust direction=\"up\" burn=\"fuel\">5400</thrust></action>"
		"<action name=\"free\"><thrust direction=\"right\">900</thrust></action>"
		"</actions>"
		"<variables><variable name=\"fuel\">3</variable><variable name=\"landed\">0</variable><variable name=\"crashed\">0</variable></variables>"
		"</object>"
		"<object name=\"floor\">"
		"<sprite><rectangle><width>400</width><height>20</height></rectangle></sprite>"
		"<position><x>0</x><y>500</y></position>"
		"<velocity><x>0</x><y>0</y></velocity>"
		"<collisions></collisions>"
		"</object>";

	struct Flight
	{
		Loaded loaded{ gameXml(kShip, "<show object=\"ship\" /><show object=\"floor\" />") };
		Game& game{ loaded.game };
		CommandExecutor executor{ game };

		Flight()
		{
			measure(game);
			game.setCurrentState("playing");
		}

		Object& ship() { return game.object("ship"); }
		void key(const char* action, bool down) { executor.executeInput(Command{ CmdTriggerAction{ "ship", action } }, down); }
		void frames(int count) { for (int i = 0; i < count; ++i) { game.updateObjects(xge::kSixtieth); } }
	};
}

TEST_CASE("an object's acceleration changes its velocity every frame, before it moves", "[acceleration]")
{
	Flight flight;
	REQUIRE(flight.ship().acceleration.y == 1800.0f);

	flight.frames(1);
	CHECK_THAT(flight.ship().velocity.y, WithinAbs(30.0f, 1e-3f));
	CHECK_THAT(flight.ship().position.y, WithinAbs(0.25f, 1e-4f)); // a t t / 2, the mean of its velocity before and after

	flight.frames(3);
	CHECK_THAT(flight.ship().velocity.y, WithinAbs(120.0f, 1e-3f));
	CHECK_THAT(flight.ship().position.y, WithinAbs(0.5f * 4.0f * 4.0f / 2.0f, 1e-3f));
}

TEST_CASE("only what is shown is pulled", "[acceleration]")
{
	Flight flight;
	flight.game.setCurrentState("playing");
	flight.ship().isVisible = false;

	flight.frames(5);

	CHECK(flight.ship().velocity.y == 0.0f);
}

TEST_CASE("thrust one way adds to the velocity while the key is held and stops when it is let go", "[acceleration]")
{
	Flight flight;
	flight.ship().acceleration = {};

	flight.key("free", true);
	flight.frames(4);
	CHECK_THAT(flight.ship().velocity.x, WithinAbs(60.0f, 1e-3f)); // not set to 15: it built up

	flight.key("free", false);
	flight.frames(4);
	CHECK_THAT(flight.ship().velocity.x, WithinAbs(60.0f, 1e-3f)); // and is kept, with nothing to slow it
}

TEST_CASE("thrust against the pull, and opposite thrusts cancel", "[acceleration]")
{
	Flight flight;

	flight.key("burn", true);
	flight.frames(1);
	CHECK_THAT(flight.ship().velocity.y, WithinAbs(30.0f - 90.0f, 1e-3f)); // pull down 30 a frame, push up 90

	flight.key("burn", false);
	flight.frames(1);
	CHECK_THAT(flight.ship().velocity.y, WithinAbs(-60.0f + 30.0f, 1e-3f));
}

TEST_CASE("thrust burns 60 of its variable a second, one a frame, and does nothing once it is gone", "[acceleration]")
{
	Flight flight;
	REQUIRE(flight.ship().variable.at("fuel") == 3.0f);

	flight.key("burn", true);
	flight.frames(2);
	CHECK(flight.ship().variable.at("fuel") == 1.0f);
	CHECK_THAT(flight.ship().velocity.y, WithinAbs(2 * (30.0f - 90.0f), 1e-3f));

	flight.frames(1);
	CHECK(flight.ship().variable.at("fuel") == 0.0f);
	const float withLastFuel = flight.ship().velocity.y;
	CHECK_THAT(withLastFuel, WithinAbs(3 * (30.0f - 90.0f), 1e-3f));

	// Still holding it, with nothing left: only the pull is left.
	flight.frames(2);
	CHECK(flight.ship().variable.at("fuel") == 0.0f);
	CHECK_THAT(flight.ship().velocity.y, WithinAbs(withLastFuel + 2 * 30.0f, 1e-3f));
}

TEST_CASE("a held thrust is forgotten by a reset and the pull is given back by it", "[acceleration]")
{
	Flight flight;
	flight.key("burn", true);
	flight.frames(1);
	REQUIRE(flight.game.parts().drives.has(flight.ship().id));

	flight.game.resetObject("ship");

	CHECK(flight.ship().velocity.y == 0.0f);
	CHECK(flight.ship().acceleration.y == 1800.0f);
	CHECK_FALSE(flight.game.parts().drives.has(flight.ship().id));
	CHECK(flight.ship().variable.at("fuel") == 3.0f);
}

TEST_CASE("a condition on speed, as the touch happened, picks which rule about the floor runs", "[rules]")
{
	SECTION("slow, it lands")
	{
		Flight flight;
		flight.ship().position = { 100, 480 };
		flight.ship().velocity = { 0, 60 };
		flight.ship().acceleration = {};

		flight.frames(30);

		CHECK(flight.ship().variable.at("landed") == 1.0f);
		CHECK(flight.ship().variable.at("crashed") == 0.0f);
	}

	SECTION("fast, it crashes")
	{
		Flight flight;
		flight.ship().position = { 100, 480 };
		flight.ship().velocity = { 0, 480 };
		flight.ship().acceleration = {};

		flight.frames(30);

		CHECK(flight.ship().variable.at("landed") == 0.0f);
		CHECK(flight.ship().variable.at("crashed") == 1.0f);
	}

	SECTION("sideways speed counts too")
	{
		Flight flight;
		flight.ship().position = { 100, 480 };
		flight.ship().velocity = { 156.0f, 156.0f }; // each under 180, the two together over it
		flight.ship().acceleration = {};

		flight.frames(30);

		CHECK(flight.ship().variable.at("crashed") == 1.0f);
	}

	SECTION("exactly the limit is at least it, not below it")
	{
		Flight flight;
		flight.ship().position = { 100, 480 };
		flight.ship().velocity = { 0, 180 };
		flight.ship().acceleration = {};

		flight.frames(30);

		CHECK(flight.ship().variable.at("crashed") == 1.0f);
		CHECK(flight.ship().variable.at("landed") == 0.0f);
	}
}

TEST_CASE("stop brings an object to rest for good, and a reset gives it its motion back", "[rules]")
{
	Flight flight;
	flight.ship().position = { 100, 489.5f };
	flight.ship().velocity = { 0, 60 };
	flight.ship().acceleration = {};
	flight.key("free", true); // still held when it lands

	flight.frames(30);

	REQUIRE(flight.ship().variable.at("landed") == 1.0f);
	CHECK(flight.ship().velocity.x == 0.0f);
	CHECK(flight.ship().velocity.y == 0.0f);
	CHECK(flight.ship().acceleration.y == 0.0f);

	// Resting on the floor, held key and all, nothing moves it and it lands only once.
	const Vector2f where = flight.ship().position;
	flight.frames(60);
	CHECK(flight.ship().position == where);
	CHECK(flight.ship().variable.at("landed") == 1.0f);

	flight.game.resetObject("ship");
	CHECK(flight.ship().acceleration.y == 1800.0f);
	CHECK(flight.ship().variable.at("landed") == 0.0f);
}

TEST_CASE("the new tags read back the way they were written", "[rules][xml]")
{
	Flight flight;
	const Object& ship = flight.ship();

	REQUIRE(ship.kind->collisionData.others.size() == 2);
	CHECK(ship.kind->collisionData.others[0].check);
	CHECK(ship.kind->collisionData.others[1].check);

	REQUIRE(ship.kind->action.at("burn").size() == 1);
	const auto* burn = std::get_if<CmdThrustAcross>(&ship.kind->action.at("burn")[0]);
	REQUIRE(burn);
	CHECK(burn->direction == Direction::Up);
	CHECK(burn->amount == 5400.0f);
	CHECK(burn->burn == "fuel");

	const auto* free = std::get_if<CmdThrustAcross>(&ship.kind->action.at("free")[0]);
	REQUIRE(free);
	CHECK(free->burn.empty());

	REQUIRE(std::holds_alternative<CmdStop>(ship.kind->collisionData.others[0].commands.back()));
}

// ------------------------------------------------------------------ schema

namespace
{
	struct Verdict
	{
		bool weakAccepts;
		std::string weakMessage;
		bool strongAccepts;
	};

	// What the weak validator (through TinyXML2) and Xerces's real validation each
	// make of a document. The scratch file sits beside the games so that its
	// relative schema path resolves.
	Verdict judge(const std::string& xml)
	{
		const ScratchFile scratch{ scratchName("descriptions/lines_scratch.xml") };
		{
			std::ofstream out(scratch.path);
			out << xml;
		}

		Verdict verdict{};

		auto weak = XmlDocumentFactory::create(XmlBackend::TinyXml2);
		REQUIRE(weak->load(scratch.path.string()));
		XsdLiteValidator validator;
		REQUIRE(validator.loadSchema(findSchema("descriptions/volley.xml", "../xgedef.xsd").string(), XmlBackend::TinyXml2));
		verdict.weakAccepts = validator.validate(*weak->getRootElement());
		verdict.weakMessage = validator.getErrorMessage();

		auto strong = XmlDocumentFactory::create(XmlBackend::Xerces);
		verdict.strongAccepts = strong->load(scratch.path.string());

		return verdict;
	}

	std::string readFile(const std::string& path)
	{
		std::ifstream in(path);
		REQUIRE(in.good());
		std::string text = fileText(in);
		text.erase(std::remove(text.begin(), text.end(), '\r'), text.end());
		return text;
	}

	// A shipped game with the first occurrence of `from` replaced by `to`.
	std::string gameWith(const char* file, const std::string& from, const std::string& to)
	{
		std::string xml = readFile(file);
		const auto at = xml.find(from);
		REQUIRE(at != std::string::npos);
		xml.replace(at, from.size(), to);
		return xml;
	}
}

TEST_CASE("both schema checkers accept Touchdown", "[lines][schema]")
{
	const Verdict verdict = judge(readFile("descriptions/touchdown.xml"));

	CHECK(verdict.weakAccepts);
	CHECK(verdict.strongAccepts);
}

TEST_CASE("both schema checkers turn away the same mistakes in lines, types and rules", "[lines][schema]")
{
	struct Mistake
	{
		const char* what;
		const char* from;
		const char* to;
		const char* weakSays; // part of the weak validator's message
	};

	const Mistake mistakes[] = {
		{ "a line with no end", "<to><x>34</x><y>0</y></to>", "", "to" },
		{ "a line with a corner it cannot hold", "<thickness>3</thickness>", "<thickness>3</thickness><corner />", "corner" },
		{ "a collision type that is not one", "<collisions><type>pixel</type></collisions>", "<collisions><type>round</type></collisions>", "round" },
		{ "an acceleration missing its y", "<y>gravity</y>", "", "y" },
		{ "a turn with no direction", "<turn direction=\"counterclockwise\">", "<turn>", "direction" },
	};

	for (const Mistake& mistake : mistakes)
	{
		DYNAMIC_SECTION(mistake.what)
		{
			const Verdict verdict = judge(gameWith("descriptions/touchdown.xml", mistake.from, mistake.to));

			CHECK_FALSE(verdict.weakAccepts);
			CHECK_THAT(verdict.weakMessage, ContainsSubstring(mistake.weakSays));
			CHECK_FALSE(verdict.strongAccepts);
		}
	}
}

TEST_CASE("an attribute the schema does not declare is turned away by both validators", "[lines][schema]")
{
	const Verdict verdict = judge(gameWith("descriptions/touchdown.xml", "<thrust burn=\"fuel\">", "<thrust fuel=\"fuel\">"));

	CHECK_FALSE(verdict.weakAccepts);
	CHECK_THAT(verdict.weakMessage, ContainsSubstring("is not declared for"));
	CHECK_FALSE(verdict.strongAccepts);
}

TEST_CASE("a polygon fills the pixels whose middles lie inside its corners", "[lines][polygon]")
{
	FilledPolygon square;
	square.points = { { 2.0f, 1.0f }, { 6.0f, 1.0f }, { 6.0f, 4.0f }, { 2.0f, 4.0f } };
	square.color = colorFromName("green");
	const Bitmap drawn = rasterizePolygons({ square });
	CHECK(drawn.width == 6);
	CHECK(drawn.height == 4);
	for (int y = 0; y < drawn.height; ++y)
	{
		for (int x = 0; x < drawn.width; ++x)
		{
			CHECK(drawn.solidAt(x, y) == (x >= 2 && x < 6 && y >= 1 && y < 4));
		}
	}

	// A slope: the row's middle decides, so a hill's edge is a clean stair.
	FilledPolygon hill;
	hill.points = { { 0.0f, 10.0f }, { 10.0f, 0.0f }, { 10.0f, 10.0f } };
	const Bitmap slope = rasterizePolygons({ hill });
	CHECK(slope.solidAt(9, 0));
	CHECK_FALSE(slope.solidAt(0, 0));
	CHECK(slope.solidAt(5, 5));
	CHECK_FALSE(slope.solidAt(3, 5));
	CHECK(slope.solidAt(0, 9));

	// A later one covers an earlier one.
	FilledPolygon over = square;
	over.color = colorFromName("red");
	const Bitmap both = rasterizePolygons({ square, over });
	CHECK(both.rgba[(2 * static_cast<std::size_t>(both.width) + 3) * 4] == 255);
}

TEST_CASE("a polygon needs three corners and none below 0, and an empty list draws nothing", "[lines][polygon]")
{
	FilledPolygon two;
	two.points = { { 0.0f, 0.0f }, { 4.0f, 4.0f } };
	CHECK_THROWS_AS(rasterizePolygons({ two }), std::invalid_argument);
	FilledPolygon below;
	below.points = { { 0.0f, 0.0f }, { 4.0f, -1.0f }, { 4.0f, 4.0f } };
	CHECK_THROWS_AS(rasterizePolygons({ below }), std::invalid_argument);
	CHECK(rasterizePolygons({}).rgba.empty());
}
