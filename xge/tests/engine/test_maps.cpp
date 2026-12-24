// test_maps.cpp
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026
//
// What a <map> of characters and the walkers of a <maze> turn away, what a
// group on a map takes, and a bitmap's <color char>.

#include "scratch.h"
#include "game/game.h"
#include "picture/bitmap.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <cmath>
#include <filesystem>
#include <fstream>
#include <string>
#include <system_error>
#include <vector>

using namespace xge;
using Catch::Approx;
using Catch::Matchers::ContainsSubstring;

namespace
{
	std::string loadError(const std::string& xml)
	{
		const std::filesystem::path path = scratchName("descriptions/map_scratch.xml");
		{
			std::ofstream out(path);
			out << xml;
		}
		std::string error;
		try
		{
			Game game(path.string());
		}
		catch (const std::exception& thrown)
		{
			error = thrown.what();
		}
		std::error_code ignored;
		std::filesystem::remove(path, ignored);
		return error;
	}

	// A small game around a <map>, with `objects` in place of OBJECTS.
	std::string mapGame(const std::string& objects)
	{
		return R"(<game>
  <window name="t"><width>200</width><height>200</height><background>black</background><framerate>60</framerate></window>
  <variables><variable name="tile">10</variable></variables>
  <states>
    <state name="playing">
      <objects>
)" + objects + R"(
      </objects>
      <inputs><input button="space"><pop /></input></inputs>
    </state>
  </states>
</game>)";
	}

	const std::string kWallSprite = "<sprite><rectangle><width>10</width><height>10</height><color>blue</color></rectangle></sprite>";
	const std::string kDotSprite = "<sprite><rectangle><width>2</width><height>2</height><color>white</color></rectangle></sprite>";
}

TEST_CASE("map: what a <map> turns away", "[map]")
{
	const std::string walls = "<group name=\"walls\" char=\"#\" class=\"wall\">" + kWallSprite + "</group>";
	const auto map = [](const std::string& rows, const std::string& pieces)
	{
		return "<map name=\"maze\"><tile><width>tile</width><height>tile</height></tile><position><x>0</x><y>0</y></position>" + rows + pieces + "</map>";
	};

	CHECK(loadError(mapGame(map("<row>###</row><row>#.#</row><row>###</row>", walls))).empty());
	CHECK_THAT(loadError(mapGame(map("<row>###</row><row>#.</row>", walls))), ContainsSubstring("every row is as wide as the map"));
	CHECK_THAT(loadError(mapGame(map("<row>###</row>", walls + "<group name=\"more\" char=\"#\">" + kWallSprite + "</group>"))), ContainsSubstring("is picked by"));
	CHECK_THAT(loadError(mapGame(map("<row>#x#</row>", walls + "<group name=\"none\" char=\"y\">" + kDotSprite + "</group>"))), ContainsSubstring("on no tile"));
	CHECK_THAT(loadError(mapGame(map("<row>x#x</row>", walls + "<object name=\"p\" char=\"x\">" + kDotSprite + "</object>"))), ContainsSubstring("which is on 2 tiles"));
	CHECK_THAT(loadError(mapGame(map("<row>#xx</row>", walls + "<object name=\"p\" char=\"x\">" + kDotSprite + "</object>"))), ContainsSubstring("write it once, on the first"));
	CHECK(loadError(mapGame(map("<row>#x#</row>", walls + "<object name=\"p\" char=\"x\" between=\"right\">" + kDotSprite + "</object>"))).empty());
	CHECK(loadError(mapGame(map("<row>#x#</row><row>###</row>", walls + "<object name=\"p\" char=\"x\" between=\"down\">" + kDotSprite + "</object>"))).empty());
	CHECK_THAT(loadError(mapGame(map("<row>#x#</row>", walls + "<object name=\"p\" char=\"x\">" + kDotSprite + "<position><x>0</x><y>0</y></position></object>"))),
		ContainsSubstring("map/object: unexpected element <position>"));
	CHECK_THAT(loadError(mapGame(map("<row>###</row>", ""))), ContainsSubstring("has nothing on it"));
	CHECK_THAT(loadError(mapGame("<object name=\"p\" char=\"x\">" + kDotSprite + "<position><x>0</x><y>0</y></position></object>")), ContainsSubstring("attribute 'char' is not declared for <object>"));
}

TEST_CASE("maze: what a walker's verbs and a look's timer turn away", "[map][maze]")
{
	const std::string piece = "<object name=\"p\">" + kDotSprite + "<position><x>0</x><y>0</y></position>";
	const std::string map = "<map name=\"maze\"><tile><width>tile</width><height>tile</height></tile><position><x>0</x><y>0</y></position><row>#.#</row>"
		"<group name=\"walls\" char=\"#\" class=\"wall\">" + kWallSprite + "</group></map>";

	CHECK_THAT(loadError(mapGame(map + piece + "<actions><action name=\"l\"><go direction=\"left\">1</go></action></actions></object>")),
		ContainsSubstring("walks neither"));
	CHECK_THAT(loadError(mapGame(map + piece + "<maze map=\"mase\"><wall class=\"wall\" /></maze></object>")), ContainsSubstring("no <map> of that name"));
	CHECK(loadError(mapGame(map + piece + "<maze map=\"maze\"><wall class=\"wall\" /></maze><actions><action name=\"l\"><go direction=\"left\">1</go></action></actions></object>")).empty());
	CHECK_THAT(loadError(mapGame(map + piece + "<timers><timer sprite=\"scared\"><after>1</after><die /></timer></timers></object>")), ContainsSubstring("no look of that name"));
	CHECK_THAT(loadError(mapGame(map + "<object name=\"p\">" + kDotSprite + "<position><x>0</x><y>0</y></position><timers><timer><after>1</after><become sprite=\"a\" from=\"b\" /></timer></timers></object>")),
		ContainsSubstring("no look of that name"));
}

TEST_CASE("map: a group on a map has every part an object has, heading to seek", "[map]")
{
	const std::string xml = mapGame("<map name=\"maze\"><tile><width>tile</width><height>tile</height></tile><position><x>0</x><y>0</y></position><row>#oo@</row>"
		"<group name=\"walls\" char=\"#\" class=\"wall\">" + kWallSprite + "</group>"
		"<group name=\"mines\" char=\"o\">" + kDotSprite + "<heading>90</heading><drag>1</drag><mass>2</mass><pull object=\"p\">900</pull><seek object=\"p\">180</seek></group>"
		"<object name=\"p\" char=\"@\">" + kDotSprite + "</object></map>");
	const std::filesystem::path path = scratchName("descriptions/map_scratch.xml");
	{
		std::ofstream out(path);
		out << xml;
	}
	struct Gone
	{
		std::filesystem::path file;
		~Gone() { std::error_code ignored; std::filesystem::remove(file, ignored); }
	} gone{ path };

	Game game(path.string());
	for (const char* name : { "mines.1", "mines.2" })
	{
		const Object& mine = game.object(name);
		CHECK(mine.heading == Approx(90));
		// a half-life of a second, kept as a loss rate: ln 2 / 1
		CHECK(mine.motion.drag == Approx(std::log(2.0)));
		CHECK(mine.motion.mass == Approx(2));
		const Object::Pull& pull = game.parts().pulls.get(mine.id);
		CHECK(pull.seek == "playing.p");
		CHECK(pull.seekRate == Approx(180));
	}
}

TEST_CASE("bitmap: a <color char> draws that character in its own color", "[map][bitmap]")
{
	const std::vector<std::string> rows{ "*w.", "w**" };
	const Bitmap bitmap = rasterizeRows(rows, 1, Color{ 255, 0, 0, 255 }, { { 'w', Color{ 255, 255, 255, 255 } } });
	REQUIRE(bitmap.width == 3);
	CHECK(bitmap.rgba.at(0) == 255); // * red
	CHECK(bitmap.rgba.at(1) == 0);
	CHECK(bitmap.rgba.at(4 + 1) == 255); // w white
	CHECK_FALSE(bitmap.solidAt(2, 0)); // . clear
	CHECK_THROWS(rasterizeRows(rows, 1, Color{ 255, 0, 0, 255 }, {}));
}
