// test_outlines.cpp
// XML Game Engine
// author: beefviper
// date: Dec 28, 2026
//
// Walls that draw themselves (<outline>): the bands round every shape, what a
// tile goes on into, the pictures given for shapes, and what is turned away.

#include "played.h"
#include "picture/outline.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <algorithm>
#include <cmath>
#include <filesystem>
#include <fstream>
#include <string>
#include <system_error>

using namespace xge;
using Catch::Matchers::ContainsSubstring;
using played::Played;

namespace
{
	const Color red{ 255, 0, 0, 255 };
	const Color green{ 0, 255, 0, 255 };
	const Color blue{ 0, 0, 255, 255 };

	OutlineBand band(float thickness, const Color& color)
	{
		OutlineBand made;
		made.thickness = thickness;
		made.color = color;
		return made;
	}

	// The letter of the color on a pixel, '.' where nothing is drawn and '?'
	// for a mix, as on a smoothed edge.
	char at(const Bitmap& picture, int x, int y)
	{
		const std::size_t from = static_cast<std::size_t>(y * picture.width + x) * 4;
		const std::vector<std::uint8_t>& pixels = picture.rgba;
		if (pixels[from + 3] == 0) { return '.'; }
		const auto is = [&](const Color& color)
		{
			return pixels[from] == color.r && pixels[from + 1] == color.g && pixels[from + 2] == color.b && pixels[from + 3] == 255;
		};
		return is(red) ? 'r' : is(green) ? 'g' : is(blue) ? 'b' : '?';
	}

	std::string row(const Bitmap& picture, int y)
	{
		std::string said;
		for (int x = 0; x < picture.width; ++x) { said += at(picture, x, y); }
		return said;
	}

	// A tile of 32 with three bands of 3, 4 in from its edge.
	OutlineDrawing banded(float radius)
	{
		return { 32, 32, 4.0f, radius, { band(3, red), band(3, green), band(3, blue) } };
	}

	// The band a place so far in from the edge is in, or ' ' this near to
	// where two meet.
	char bandAt(float depth)
	{
		for (const float edge : { 0.0f, 3.0f, 6.0f, 9.0f })
		{
			if (std::abs(depth - edge) < 0.8f) { return ' '; }
		}
		return depth < 0 ? '.' : depth < 3 ? 'r' : depth < 6 ? 'g' : depth < 9 ? 'b' : '.';
	}

	// A game of one map, tiles of 10 from 0, 0, its rows and what is on it,
	// with the <pictures> given and the commands on the space bar.
	class Mapped
	{
	public:
		Mapped(const std::string& rows, const std::string& pieces, const std::string& onSpace = "<pop />", const std::string& pictures = "")
		{
			std::ofstream out(path);
			out << "<game><window name=\"t\"><width>200</width><height>200</height><background>black</background><framerate>60</framerate></window>"
				"<variables><variable name=\"unused\">0</variable></variables>"
				"<states><state name=\"playing\"><objects><map name=\"maze\"><tile><width>10</width><height>10</height></tile>"
				"<position><x>0</x><y>0</y></position>" << rows << pieces << "</map></objects>"
				"<inputs><input button=\"space\">" << onSpace << "</input></inputs></state></states>"
				<< (pictures.empty() ? "" : "<pictures>" + pictures + "</pictures>") << "</game>";
		}
		~Mapped()
		{
			std::error_code ignored;
			std::filesystem::remove(path, ignored);
		}
		Mapped(const Mapped&) = delete;
		Mapped& operator=(const Mapped&) = delete;

		const std::string path = scratchName("descriptions/outline_scratch.xml");
	};

	std::string wallsOf(const std::string& outline)
	{
		return "<group name=\"walls\" char=\"#\" class=\"wall\">" + outline + "</group>";
	}
	std::string sprite(const std::string& inside, const std::string& name = "")
	{
		return "<sprite" + (name.empty() ? "" : " name=\"" + name + "\"") + "><outline>" + inside + "</outline></sprite>";
	}
	const std::string redLine = "<band><thickness>2</thickness><color>red</color></band>";

	std::string loadError(const Mapped& file)
	{
		try { Game game(file.path); }
		catch (const std::exception& thrown) { return thrown.what(); }
		return {};
	}

	// What is drawn at a place in the window, by the piece whose tile it is on.
	char shown(Played& play, int x, int y)
	{
		for (const Object& object : play.game.getCurrentObjects())
		{
			if (!object.exists || !object.isVisible || !object.drawn.outline) { continue; }
			const int left = static_cast<int>(object.position.x);
			const int top = static_cast<int>(object.position.y);
			if (x >= left && x < left + 10 && y >= top && y < top + 10) { return at(*object.drawn.bitmap, x - left, y - top); }
		}
		return ' ';
	}
}

TEST_CASE("outline: bands lie side by side along a straight wall", "[outline]")
{
	const Bitmap across = drawOutline(banded(4), JoinedLeft | JoinedRight);
	std::string down;
	for (int y = 0; y < 32; ++y) { down += at(across, 0, y); }
	CHECK(down == "....rrrgggbbb......bbbgggrrr....");
	CHECK(row(across, 5) == std::string(32, 'r'));

	OutlineDrawing gapped{ 10, 10, 1.0f, 0.0f, { band(1, red), band(2, green), band(0, blue) } };
	gapped.bands[1].clear = true;
	CHECK(row(drawOutline(gapped, JoinedUp | JoinedDown), 4) == ".r..bb..r.");
}

TEST_CASE("outline: every band keeps its thickness round a bend, a radius less than the bands are deep too", "[outline]")
{
	for (const float radius : { 1.0f, 4.0f, 10.0f, 16.0f })
	{
		INFO("radius " << radius);
		const Bitmap bend = drawOutline(banded(radius), JoinedRight | JoinedDown);
		const float round = std::max(radius, 10.0f);
		const float middle = 4.0f + round;
		int outside = 0;
		int inside = 0;
		for (int y = 0; y < 32; ++y)
		{
			for (int x = 0; x < 32; ++x)
			{
				const float u = static_cast<float>(x) + 0.5f;
				const float v = static_cast<float>(y) + 0.5f;
				const float inward = u < middle && v < middle ? round - std::hypot(u - middle, v - middle) : std::min(u, v) - 4.0f;
				const float turn = std::min(radius, 4.0f);
				const float from = 32.0f - 4.0f + turn;
				const float backward = u > from || v > from ? 28.0f - std::min(u, v) : std::hypot(u - from, v - from) - turn;
				const char expected = bandAt(std::min(inward, backward));
				if (expected == ' ' || std::abs(inward - backward) < 1.0f) { continue; }
				if (at(bend, x, y) != expected) { ++(inward < backward ? outside : inside); }
			}
		}
		CHECK(outside == 0);
		CHECK(inside == 0);
	}
}

TEST_CASE("outline: with no radius a corner is square", "[outline]")
{
	const Bitmap bend = drawOutline(banded(0), JoinedRight | JoinedDown);
	CHECK(at(bend, 4, 4) == 'r');
	CHECK(at(bend, 7, 7) == 'g');
	CHECK(at(bend, 10, 10) == 'b');
	CHECK(at(bend, 3, 3) == '.');
}

TEST_CASE("outline: an end, a T, a cross and a block come of the same rule", "[outline]")
{
	const Bitmap end = drawOutline(banded(16), JoinedRight);
	CHECK(at(end, 5, 16) == 'r');     // round at the closed side
	CHECK(at(end, 5, 5) == '.');
	CHECK(at(end, 31, 5) == 'r');     // and open at the other

	const Bitmap tee = drawOutline(banded(4), JoinedLeft | JoinedRight | JoinedDown);
	CHECK(row(tee, 5) == std::string(32, 'r'));
	CHECK(row(tee, 31) == "....rrrgggbbb......bbbgggrrr....");

	const Bitmap cross = drawOutline(banded(4), JoinedLeft | JoinedRight | JoinedDown | JoinedUp);
	CHECK(row(cross, 0) == "....rrrgggbbb......bbbgggrrr....");
	CHECK(row(cross, 16) == std::string(32, '.'));

	OutlineDrawing filled = banded(4);
	filled.bands.push_back(band(0, red));
	const Bitmap middle = drawOutline(filled, 255);
	CHECK(row(middle, 0) == std::string(32, 'r'));
	CHECK(row(middle, 31) == std::string(32, 'r'));
}

TEST_CASE("outline: a pattern lies with its first row along the edge and repeats along it", "[outline]")
{
	OutlineDrawing bricks{ 8, 8, 0.0f, 0.0f, { OutlineBand{} } };
	OutlineBand& pattern = bricks.bands.front();
	pattern.thickness = 2;
	pattern.pattern.width = 2;
	pattern.pattern.height = 2;
	pattern.pattern.rgba = { 255, 0, 0, 255, 0, 255, 0, 255,   0, 0, 255, 255, 0, 0, 255, 255 };
	const Bitmap across = drawOutline(bricks, JoinedLeft | JoinedRight);
	CHECK(row(across, 0) == "rgrgrgrg");
	CHECK(row(across, 1) == "bbbbbbbb");
	CHECK(row(across, 3) == "........");
	CHECK(row(across, 6) == "bbbbbbbb");
	CHECK(row(across, 7) == "rgrgrgrg");
}

TEST_CASE("outline: the shape of a tile and how far it is turned", "[outline]")
{
	const auto is = [](int joined, OutlineShape shape, int quarters)
	{
		const TurnedShape found = outlineShapeOf(static_cast<std::uint8_t>(joined));
		return found.shape == shape && found.quarters == quarters;
	};
	CHECK(is(0, OutlineShape::Alone, 0));
	CHECK(is(JoinedRight, OutlineShape::End, 0));
	CHECK(is(JoinedDown, OutlineShape::End, 1));
	CHECK(is(JoinedLeft, OutlineShape::End, 2));
	CHECK(is(JoinedUp, OutlineShape::End, 3));
	CHECK(is(JoinedLeft | JoinedRight, OutlineShape::Straight, 0));
	CHECK(is(JoinedUp | JoinedDown, OutlineShape::Straight, 1));
	CHECK(is(JoinedRight | JoinedDown, OutlineShape::Bend, 0));
	CHECK(is(JoinedUp | JoinedRight, OutlineShape::Bend, 3));
	CHECK(is(JoinedRight | JoinedDown | JoinedDownRight, OutlineShape::Corner, 0));
	CHECK(is(JoinedLeft | JoinedRight | JoinedDown, OutlineShape::Tee, 0));
	CHECK(is(JoinedLeft | JoinedRight | JoinedDown | JoinedDownLeft | JoinedDownRight, OutlineShape::Side, 0));
	CHECK(is(JoinedLeft | JoinedRight | JoinedDown | JoinedDownRight, OutlineShape::Tee, 0));
	CHECK(is(JoinedLeft | JoinedRight | JoinedDown | JoinedUp, OutlineShape::Cross, 0));
	CHECK(is(255, OutlineShape::Middle, 0));
}

TEST_CASE("outline: a wall goes on into its own group or its class, and is drawn again as one is taken away", "[outline]")
{
	const Mapped file("<row>#d#</row>",
		"<object name=\"door\" char=\"d\" class=\"wall\"><sprite><outline class=\"wall\">" + redLine + "</outline></sprite></object>" + wallsOf(sprite(redLine)));
	Played play(file.path);
	play.frames(1);
	CHECK(shown(play, 9, 5) == 'r');       // walls join only their own group
	CHECK(shown(play, 10, 5) == '.');      // the door joins every wall
	CHECK(shown(play, 19, 5) == '.');

	const Mapped joined("<row>###</row>", wallsOf(sprite(redLine) + "<actions><action name=\"go\"><die /></action></actions>"),
		"<trigger object=\"walls.2\" action=\"go\" />");
	Played line(joined.path);
	line.frames(1);
	CHECK(shown(line, 9, 5) == '.');
	CHECK(shown(line, 0, 5) == 'r');       // the edge of the map ends a wall
	line.tap(KeyCode::Space);
	line.frames(2);
	CHECK(shown(line, 15, 5) == ' ');
	CHECK(shown(line, 9, 5) == 'r');
	CHECK(shown(line, 20, 5) == 'r');
}

TEST_CASE("outline: a shape's own picture is turned to fit, and the rest keep the bands", "[outline]")
{
	const std::string arrow = "<end><bitmap><row>rg</row><scale>5</scale><color char=\"r\">red</color><color char=\"g\">green</color></bitmap></end>";
	const Mapped file("<row>###</row><row>..#</row>", wallsOf(sprite(redLine + arrow)));
	Played play(file.path);
	play.frames(1);
	CHECK(shown(play, 2, 5) == 'r');       // goes on to the right, as it is drawn
	CHECK(shown(play, 7, 5) != 'r');
	CHECK(shown(play, 25, 18) == 'r');     // goes on up: a turn of three quarters
	CHECK(shown(play, 25, 12) != 'r');
	CHECK(shown(play, 15, 5) == '.');      // the straight one between keeps the lines
	CHECK(shown(play, 15, 0) == 'r');

	// A block's tile takes the thin shape's picture when it has none.
	const std::string square = "<rectangle><width>10</width><height>10</height><color>blue</color></rectangle>";
	const Mapped block("<row>##</row><row>##</row>", wallsOf(sprite(redLine + "<bend>" + square + "</bend>")));
	Played thick(block.path);
	thick.frames(1);
	CHECK(shown(thick, 5, 5) == 'b');
	CHECK(shown(thick, 15, 15) == 'b');
}

TEST_CASE("outline: another look of a wall is another outline, joined as the first", "[outline]")
{
	const Mapped file("<row>###</row>", wallsOf(sprite(redLine, "plain") + sprite("<band><color>blue</color></band>", "lit")), "<become object=\"walls\" sprite=\"lit\" />");
	Played play(file.path);
	play.frames(1);
	CHECK(shown(play, 10, 5) == '.');
	play.tap(KeyCode::Space);
	play.frames(2);
	CHECK(shown(play, 10, 5) == 'b');
	CHECK(shown(play, 29, 9) == 'b');
}

TEST_CASE("outline: one of the <pictures>, with some of it changed", "[outline]")
{
	const std::string neon = "<outline name=\"neon\"><margin>1</margin>" + redLine + "</outline>";
	const auto taken = [&](const std::string& outline) { return "<sprite>" + outline + "</sprite>"; };
	const Mapped file("<row>#..o</row>", wallsOf(taken("<outline from=\"neon\" />"))
		+ "<group name=\"others\" char=\"o\">" + taken("<outline from=\"neon\"><band><color>blue</color></band></outline>") + "</group>", "<pop />", neon);
	Played play(file.path);
	play.frames(1);
	CHECK(shown(play, 0, 5) == '.');
	CHECK(shown(play, 1, 5) == 'r');
	CHECK(shown(play, 5, 5) == '.');
	CHECK(shown(play, 30, 5) == '.');
	CHECK(shown(play, 31, 5) == 'b');
	CHECK(shown(play, 35, 5) == 'b');
	CHECK_THAT(loadError(Mapped("<row>#</row>", wallsOf(taken("<outline from=\"leon\" />")), "<pop />", neon)), ContainsSubstring("names no <outline> of the <pictures>"));
}

TEST_CASE("outline: what it turns away", "[outline]")
{
	const auto error = [](const std::string& outline) { return loadError(Mapped("<row>##</row>", wallsOf(sprite(outline)))); };
	CHECK(error(redLine).empty());
	CHECK_THAT(error("<margin>5</margin>" + redLine), ContainsSubstring("leaves nothing of its tile"));
	CHECK_THAT(error("<band><thickness>11</thickness></band>"), ContainsSubstring("reach further in than its tile is wide"));
	CHECK_THAT(error("<band><thickness>0</thickness></band>"), ContainsSubstring("a number of pixels above 0"));
	CHECK_THAT(error("<band><color>red</color></band>" + redLine), ContainsSubstring("that one comes last"));
	CHECK_THAT(error("<band><color>rad</color></band>"), ContainsSubstring("rad"));

	const played::Scratch loose("<object name=\"p\">" + sprite(redLine) + "<position><x>0</x><y>0</y></position></object>", "<pop />");
	CHECK_THROWS_WITH(Game(loose.path), ContainsSubstring("is for a piece of a <map>"));
}

TEST_CASE("map: between= puts each of a group half a tile on", "[map]")
{
	const std::string dots = "<sprite><rectangle><width>2</width><height>2</height></rectangle></sprite>";
	const Mapped file("<row>x..x</row>", "<group name=\"dots\" char=\"x\" between=\"right\">" + dots + "</group>");
	Played play(file.path);
	CHECK(play.get("dots.1").position.x == 9.0f);
	CHECK(play.get("dots.2").position.x == 39.0f);
	CHECK(play.get("dots.1").position.y == 4.0f);
}
