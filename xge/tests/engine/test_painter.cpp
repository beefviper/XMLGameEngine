// test_painter.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include "engine/resources.h"
#include "engine/unseen.h"
#include "game/game.h"
#include "load/xml.h"
#include "scratch.h"
#include "window/painter.h"
#include "window/picture.h"

#include <cstddef>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <random>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

using namespace xge;

namespace
{
	Bitmap filled(int width, int height, std::uint8_t red, std::uint8_t alpha = 255)
	{
		Bitmap picture;
		picture.width = width;
		picture.height = height;
		for (int i = 0; i < width * height; ++i) { picture.rgba.insert(picture.rgba.end(), { red, 200, 30, alpha }); }
		return picture;
	}

	int redAt(const Bitmap& picture, int x, int y) { return picture.rgba[static_cast<std::size_t>(y * picture.width + x) * 4]; }

	// A row of so many things 4 wide and 4 high, the first red 1, the next red 2...
	struct Row
	{
		Resources resources;
		std::vector<PictureId> pictures;

		explicit Row(int count)
		{
			for (int i = 0; i < count; ++i) { pictures.push_back(resources.own(filled(4, 4, static_cast<std::uint8_t>(i + 1)))); }
		}

		// Which of them are seen, in a frame of the painter's.
		std::vector<int> seen(Painter& painter)
		{
			painter.begin("black");
			for (std::size_t i = 0; i < pictures.size(); ++i) { painter.show({ pictures[i], static_cast<float>(i) * 5.0f, 2.0f, 4.0f, 4.0f, i, 0 }); }
			const Bitmap& frame = painter.paint();
			std::vector<int> found;
			for (int i = 0; i < static_cast<int>(pictures.size()); ++i) { if (redAt(frame, i * 5 + 1, 3) == i + 1) { found.push_back(i); } }
			return found;
		}
	};

	// A game file of a test's own, gone when the test is.
	class TempGameFile
	{
	public:
		explicit TempGameFile(const std::string& text) : file(scratchName("descriptions/screen.xml")) { std::ofstream(file) << text; }
		~TempGameFile()
		{
			std::error_code ignored;
			std::filesystem::remove(file, ignored);
		}
		TempGameFile(const TempGameFile&) = delete;
		TempGameFile& operator=(const TempGameFile&) = delete;
		const std::string& path() const noexcept { return file; }

	private:
		std::string file;
	};

	std::string screenGame(const std::string& screen)
	{
		return R"(<?xml version="1.0"?><game><window name="t"><width>60</width><height>40</height></window>)" + screen + R"(<variables><variable name="tide">0</variable></variables><states><state name="playing"><objects>
			<object name="lamps" class="lamp"><sprite><rectangle><width>4</width><height>4</height><color>red</color></rectangle></sprite>
				<position><x>1</x><y>1</y></position><variables><variable name="most">2</variable></variables></object>
			</objects><inputs /></state></states></game>)";
	}

	std::string whyNot(const std::string& screen)
	{
		const TempGameFile file(screenGame(screen));
		try { const Game game(file.path()); }
		catch (const std::exception& error) { return error.what(); }
		return {};
	}
}

TEST_CASE("the three ways to draw show the same picture, whatever moves, comes, goes or changes", "[painter]")
{
	Resources resources;
	std::mt19937 random(7);
	const auto upTo = [&](int most) { return static_cast<int>(random() % static_cast<unsigned>(most)); };
	std::vector<Painter::Shown> things;
	for (std::uint64_t by = 0; by < 20; ++by)
	{
		const float across = static_cast<float>(4 + upTo(20));
		things.push_back({ resources.own(filled(4 + upTo(8), 4 + upTo(8), static_cast<std::uint8_t>(upTo(256)), by % 3 ? 255 : 90)),
			static_cast<float>(upTo(80)) - 10.0f, static_cast<float>(upTo(60)) - 10.0f, across, across, by, by % 2 ? 0 : Painter::Shown::kUncounted });
	}

	Painter whole(64, 48, DrawWay::Whole);
	Painter changed(64, 48, DrawWay::Changed);
	Painter lines(64, 48, DrawWay::Lines);
	std::size_t byWhole = 0;
	std::size_t byChanged = 0;
	for (int frame = 0; frame < 300; ++frame)
	{
		Painter::Shown& moved = things[random() % things.size()];
		switch (upTo(5))
		{
		case 0: moved.left += 3.0f; break;
		case 1: moved.top -= 2.5f; break;
		case 2: resources.redraw(moved.picture, [&](Bitmap& picture) { picture = filled(5, 5, static_cast<std::uint8_t>(upTo(256))); }); break;
		case 3: std::swap(moved, things[random() % things.size()]); break;   // over and under
		default: break;
		}
		const std::size_t without = random() % (things.size() * 2);
		for (Painter* painter : { &whole, &changed, &lines })
		{
			if (frame >= 100) { painter->limitTo({ 1 + frame % 3 }, frame >= 200); }
			painter->begin(frame % 50 < 25 ? "black" : "darkblue");
			for (std::size_t i = 0; i < things.size(); ++i) { if (i != without) { painter->show(things[i]); } }
			painter->paint();
		}
		byWhole += whole.pixelsDrawn();
		byChanged += changed.pixelsDrawn();
		INFO("frame " << frame);
		REQUIRE(whole.picture().rgba == changed.picture().rgba);
		REQUIRE(whole.picture().rgba == lines.picture().rgba);
	}
	CHECK(byChanged < byWhole);
	CHECK(lines.pixelsKept() == 64);
	CHECK(changed.pixelsKept() == 64 * 48);
}

TEST_CASE("nothing is drawn again when nothing changed", "[painter]")
{
	Row row(3);
	Painter painter(60, 40, DrawWay::Changed);
	row.seen(painter);
	CHECK(painter.pixelsDrawn() > 60 * 40);
	row.seen(painter);
	CHECK(painter.pixelsDrawn() == 0);
}

TEST_CASE("a line shows the first so many, and with turns all of them in time", "[painter]")
{
	Row row(5);
	Painter painter(60, 40, DrawWay::Lines);
	painter.limitTo({ 3 }, false);
	for (int frame = 0; frame < 3; ++frame) { CHECK(row.seen(painter) == std::vector<int>{ 0, 1, 2 }); }

	painter.limitTo({ 3 }, true);
	CHECK(row.seen(painter) == std::vector<int>{ 0, 1, 2 });
	CHECK(row.seen(painter) == std::vector<int>{ 0, 3, 4 });
	CHECK(row.seen(painter) == std::vector<int>{ 1, 2, 3 });
	std::vector<int> times(5, 0);
	for (int frame = 0; frame < 50; ++frame) { for (const int one : row.seen(painter)) { ++times[static_cast<std::size_t>(one)]; } }
	CHECK(times == std::vector<int>(5, 30));
}

TEST_CASE("a thing loses only the lines that are full", "[painter]")
{
	Resources resources;
	const PictureId picture = resources.own(filled(4, 8, 9));
	Painter painter(40, 20, DrawWay::Whole);
	painter.limitTo({ 1 }, false);
	painter.begin("black");
	painter.show({ picture, 0.0f, 0.0f, 4.0f, 8.0f, 1, 0 });
	painter.show({ picture, 10.0f, 4.0f, 4.0f, 8.0f, 2, 0 });
	const Bitmap& frame = painter.paint();
	CHECK(redAt(frame, 11, 7) == 0);
	CHECK(redAt(frame, 11, 8) == 9);
}

TEST_CASE("a <screen> is read, and each of its numbers followed", "[painter]")
{
	const TempGameFile file(screenGame(R"(<screen method="lines"><most class="lamp">lamps.most</most><most>7</most><flicker /></screen>)"));
	Unseen play(file.path());
	CHECK(play.game().drawnBy() == DrawWay::Lines);
	CHECK(play.game().screen().flicker);
	CHECK(play.game().mostOnLine() == std::vector<int>{ 2, 7 });
	play.game().setVariable(Name::of("lamps"), Name::of("most"), 5.0f);
	CHECK(play.game().mostOnLine() == std::vector<int>{ 5, 7 });
	play.game().drawBy(DrawWay::Hardware);
	CHECK(play.game().drawnBy() == DrawWay::Hardware);

	const TempGameFile plain(screenGame(""));
	CHECK(Game(plain.path()).drawnBy() == DrawWay::Hardware);
}

TEST_CASE("a <screen> that could not work stops the load", "[painter]")
{
	using Catch::Matchers::ContainsSubstring;
	CHECK(whyNot(R"(<screen method="whole" />)").empty());
	CHECK_THAT(whyNot(R"(<screen><most>4</most></screen>)"), ContainsSubstring("hardware draws all there is"));
	CHECK_THAT(whyNot(R"(<screen method="whole"><flicker /></screen>)"), ContainsSubstring("nothing is left out to take turns"));
	CHECK_THAT(whyNot(R"(<screen method="whole"><most>4</most><most>5</most></screen>)"), ContainsSubstring("two <most>s with no class="));
	CHECK_THAT(whyNot(R"(<screen method="whole"><most class="lamb">4</most></screen>)"), ContainsSubstring("no object has the class 'lamb'"));
	CHECK_THAT(whyNot(R"(<screen method="whole"><most>lamps.least</most></screen>)"), ContainsSubstring("'lamps.least' is no whole number"));
}
