// test_views.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

// The ways to show a map: where its places go on the screen, what covers
// what, and that the game behind them is the same one.

#include "played.h"
#include "window/picture.h"
#include "window/view.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <array>
#include <cstddef>
#include <cstdint>
#include <exception>
#include <optional>
#include <string>
#include <vector>

using Catch::Matchers::WithinAbs;
using played::Played;
using xge::Vector2f;
using xge::ViewWay;

namespace
{
	const Vector2f kTile{ 24.0f, 24.0f };
	const Vector2f kMiddle{ 320.0f, 240.0f };

	xge::SeenGround groundBy(ViewWay way) { return xge::SeenGround(xge::viewBy(way, kTile), { kMiddle - Vector2f{ 120.0f, 96.0f }, kTile, { 10.0f, 8.0f } }); }

	Vector2f topLeftBy(ViewWay way, Vector2f place, Vector2f size, float height)
	{
		const Vector2f foot = groundBy(way).footOf(place, size, height);
		return { foot.x - size.x * 0.5f, foot.y - size.y };
	}

	struct Viewed
	{
		explicit Viewed(ViewWay way) { xge::giveView(way); }
		~Viewed() { xge::giveView(std::nullopt); }
		Viewed(const Viewed&) = delete;
		Viewed& operator=(const Viewed&) = delete;
	};

	std::array<int, 3> colorAt(const xge::Bitmap& picture, int x, int y)
	{
		const std::uint8_t* pixel = picture.rgba.data() + (static_cast<std::size_t>(y) * static_cast<std::size_t>(picture.width) + static_cast<std::size_t>(x)) * 4;
		return { pixel[0], pixel[1], pixel[2] };
	}

	constexpr std::array<int, 3> kRed{ 255, 0, 0 };
	constexpr std::array<int, 3> kBlue{ 0, 0, 255 };

	// A red block in the middle tile of three by three, and a blue one, which
	// is written first and so drawn under it, on `tile`'s place.
	std::string twoBlocks(const std::string& rows)
	{
		const std::string block = "<sprite><rectangle><width>24</width><height>24</height><color>";
		return "<map name=\"yard\"><tile><width>24</width><height>24</height></tile><position><x>284</x><y>204</y></position>" + rows
			+ "<object name=\"blue\" char=\"b\">" + block + "blue</color></rectangle></sprite></object>"
			+ "<object name=\"red\" char=\"r\">" + block + "red</color></rectangle></sprite></object></map>";
	}
}

TEST_CASE("a view: the middle of the map stays, and a tile goes where the view says", "[views]")
{
	for (const auto& [name, way] : xge::kViewNames)
	{
		INFO(name);
		const Vector2f middle = groundBy(way).onScreen(kMiddle);
		CHECK_THAT(middle.x, WithinAbs(static_cast<double>(kMiddle.x), 0.001));
		CHECK_THAT(middle.y, WithinAbs(static_cast<double>(kMiddle.y), 0.001));
	}
	const Vector2f across = groundBy(ViewWay::Isometric).onScreen(kMiddle + Vector2f{ 24.0f, 0.0f }) - kMiddle;
	const Vector2f down = groundBy(ViewWay::Isometric).onScreen(kMiddle + Vector2f{ 0.0f, 24.0f }) - kMiddle;
	CHECK_THAT(across.x, WithinAbs(18.0, 0.001));
	CHECK_THAT(across.y, WithinAbs(9.0, 0.001));
	CHECK_THAT(down.x, WithinAbs(-18.0, 0.001));
	CHECK_THAT(down.y, WithinAbs(9.0, 0.001));
}

TEST_CASE("a view: a place on the screen is found again on the ground", "[views]")
{
	for (const auto& [name, way] : xge::kViewNames)
	{
		INFO(name);
		const xge::SeenGround ground = groundBy(way);
		for (const Vector2f place : { Vector2f{ 12.0f, 400.0f }, Vector2f{ 320.0f, 7.0f }, Vector2f{ 601.0f, 333.0f } })
		{
			const Vector2f found = ground.onGround(ground.onScreen(place));
			CHECK_THAT(found.x, WithinAbs(static_cast<double>(place.x), 0.01));
			CHECK_THAT(found.y, WithinAbs(static_cast<double>(place.y), 0.01));
		}
	}
}

TEST_CASE("a view: what keeps the grid straight keeps every picture in its place, and height goes its way", "[views]")
{
	const Vector2f place{ 100.0f, 50.0f };
	const Vector2f size{ 20.0f, 30.0f };
	for (const ViewWay way : { ViewWay::Above, ViewWay::Fronts, ViewWay::Leaning })
	{
		const Vector2f shown = topLeftBy(way, place, size, 0.0f);
		CHECK_THAT(shown.x, WithinAbs(static_cast<double>(place.x), 0.001));
		CHECK_THAT(shown.y, WithinAbs(static_cast<double>(place.y), 0.001));
	}
	CHECK_THAT(topLeftBy(ViewWay::Fronts, place, size, 10.0f).y, WithinAbs(40.0, 0.001));
	const Vector2f leant = topLeftBy(ViewWay::Leaning, place, size, 10.0f);
	CHECK_THAT(leant.x, WithinAbs(105.0, 0.001));
	CHECK_THAT(leant.y, WithinAbs(45.0, 0.001));
}

TEST_CASE("a view: the nearer thing covers the further, whichever is written first", "[views][picture]")
{
	// Across and down a tile each: on a diamond, straight below. The middle
	// tile's block comes down to 244, the other 18 less far; both are 24 tall.
	const Viewed viewed(ViewWay::Isometric);
	const auto upperAndShared = [](const std::string& rows)
	{
		const played::Scratch file(twoBlocks(rows), "<pop />");
		Played play(file.path);
		play.frames(1);
		const xge::Bitmap picture = xge::pictureNow(play.game);
		return std::array{ colorAt(picture, 320, 209), colorAt(picture, 320, 224) };
	};
	CHECK(upperAndShared("<row>r,,</row><row>,b,</row><row>,,,</row>") == std::array{ kRed, kBlue });
	CHECK(upperAndShared("<row>b,,</row><row>,r,</row><row>,,,</row>") == std::array{ kBlue, kRed });
}

TEST_CASE("a view: the game behind it is the same one", "[views]")
{
	const auto placesAfter = [](int frames)
	{
		Played play("descriptions/crumbs.xml");
		play.tap(xge::KeyCode::Num1);
		std::vector<float> places;
		for (int i = 0; i < frames; i += 60)
		{
			play.frames(60);
			xge::pictureNow(play.game);
			for (const xge::Object& object : play.game.getCurrentObjects())
			{
				places.push_back(object.position.x);
				places.push_back(object.position.y);
				places.push_back(object.altitude);
			}
		}
		return places;
	};
	const std::vector<float> asItIs = placesAfter(600);
	for (const auto& [name, way] : xge::kViewNames)
	{
		INFO(name);
		const Viewed viewed(way);
		CHECK(placesAfter(600) == asItIs);
	}
}

namespace
{
	// A yard of five tiles by five with a hero in the middle, and whatever
	// else the map and the hero are given; the space bar does `onSpace`.
	std::string yard(const std::string& views, const std::string& hero = "", const std::string& more = "")
	{
		return "<map name=\"yard\"><tile><width>24</width><height>24</height></tile><position><x>300</x><y>200</y></position>" + views
			+ "<row>.....</row><row>.....</row><row>..@..</row><row>.....</row><row>.....</row>"
			"<object name=\"hero\" char=\"@\"><sprite><rectangle><width>24</width><height>24</height><color>red</color></rectangle></sprite>" + hero
			+ "<actions><action name=\"up\"><move direction=\"up\">60</move></action></actions></object>" + more + "</map>";
	}
	const std::string kTwoViews = "<view name=\"plain\" method=\"above\" /><view name=\"turned\" method=\"isometric\" /><view name=\"fronts\" method=\"fronts\" />";

	std::string whyRefused(const std::string& objects, const std::string& onSpace = "<pop />")
	{
		const played::Scratch file(objects, onSpace);
		try { Played play(file.path); }
		catch (const std::exception& error) { return error.what(); }
		return "";
	}

	std::string nameNow(Played& play) { return play.game.views().nameNow(play.game).str(); }
}

TEST_CASE("a <view> in a game file shows the map its way, and a <switch> goes to another", "[views]")
{
	SECTION("by name")
	{
		const played::Scratch file(yard(kTwoViews), "<switch view=\"turned\" />");
		Played play(file.path);
		play.frames(1);
		CHECK(nameNow(play) == "plain");
		const Vector2f before = play.get("hero").position;
		play.tap(xge::KeyCode::Space);
		play.frames(2);
		CHECK(nameNow(play) == "turned");
		CHECK(play.get("hero").position == before);
		const Vector2f corner = play.game.views().seen(play.game)->onScreen({ 300.0f, 200.0f });
		const Vector2f beside = play.game.views().seen(play.game)->onScreen({ 324.0f, 200.0f });
		CHECK_THAT(beside.x - corner.x, WithinAbs(18.0, 0.001));
		CHECK_THAT(beside.y - corner.y, WithinAbs(9.0, 0.001));
	}
	SECTION("to the next, round to the first")
	{
		const played::Scratch file(yard(kTwoViews), "<switch><next /></switch>");
		Played play(file.path);
		for (const char* expected : { "turned", "fronts", "plain" })
		{
			play.tap(xge::KeyCode::Space);
			play.frames(2);
			CHECK(nameNow(play) == expected);
		}
	}
	SECTION("to the previous, round to the last")
	{
		const played::Scratch file(yard(kTwoViews), "<switch><previous /></switch>");
		Played play(file.path);
		for (const char* expected : { "fronts", "turned", "plain" })
		{
			play.tap(xge::KeyCode::Space);
			play.frames(2);
			CHECK(nameNow(play) == expected);
		}
	}
}

TEST_CASE("a <switch> with <seconds> glides there", "[views]")
{
	const played::Scratch file(yard(kTwoViews), "<switch view=\"turned\"><seconds>1</seconds></switch>");
	Played play(file.path);
	const auto tileAcross = [&]
	{
		const xge::SeenGround ground = *play.game.views().seen(play.game);
		return ground.onScreen({ 324.0f, 200.0f }) - ground.onScreen({ 300.0f, 200.0f });
	};
	play.tap(xge::KeyCode::Space);
	play.frames(30);
	CHECK_THAT(tileAcross().x, WithinAbs(21.0, 0.3));
	CHECK_THAT(tileAcross().y, WithinAbs(4.5, 0.3));
	play.frames(40);
	CHECK_THAT(tileAcross().x, WithinAbs(18.0, 0.001));
	CHECK_THAT(tileAcross().y, WithinAbs(9.0, 0.001));
}

TEST_CASE("a <view> by its own numbers, at its own place", "[views]")
{
	const played::Scratch file(yard("<view name=\"own\"><across><x>20</x><y>4</y></across><down><x>-8</x><y>16</y></down><up><x>0</x><y>-1</y></up>"
		"<position><x>50</x><y>60</y></position></view>"), "<pop />");
	Played play(file.path);
	play.frames(1);
	const xge::SeenGround ground = *play.game.views().seen(play.game);
	// Five tiles each way: the box is as wide as 5 * 20 + 5 * 8.
	const Vector2f leftmost = ground.onScreen({ 300.0f, 320.0f });
	const Vector2f top = ground.onScreen({ 300.0f, 200.0f });
	CHECK_THAT(leftmost.x, WithinAbs(50.0, 0.001));
	CHECK_THAT(top.x, WithinAbs(90.0, 0.001));
	CHECK_THAT(top.y, WithinAbs(60.0, 0.001));
}

TEST_CASE("under a <view>, what is <tall> stands up, what <lies /> is under it, and what is <flat /> stays", "[views][picture]")
{
	const auto pictureOf = [](const std::string& hero)
	{
		const played::Scratch file(yard("<view name=\"fronts\" method=\"fronts\" />", hero), "<pop />");
		Played play(file.path);
		play.frames(1);
		return xge::pictureNow(play.game);
	};
	constexpr std::array<int, 3> black{ 0, 0, 0 };
	// The hero's tile is 348 to 372 across, 248 to 272 down.
	const xge::Bitmap tall = pictureOf("<tall>20</tall>");
	CHECK(colorAt(tall, 360, 227) == black);
	CHECK(colorAt(tall, 360, 229) == kRed);
	CHECK(colorAt(tall, 360, 251) == kRed);
	const std::array<int, 3> side = colorAt(tall, 360, 254);
	CHECK(side[0] > 100);
	CHECK(side[0] < 200);
	CHECK(colorAt(tall, 360, 271) == side);
	CHECK(colorAt(tall, 360, 273) == black);
	const xge::Bitmap lying = pictureOf("<lies />");
	CHECK(colorAt(lying, 360, 247) == black);
	CHECK(colorAt(lying, 360, 249) == kRed);
	CHECK(colorAt(lying, 360, 271) == kRed);

	const played::Scratch file(yard("<view name=\"turned\" method=\"isometric\"><position><x>0</x><y>0</y></position></view>", "<flat />"), "<pop />");
	Played play(file.path);
	play.frames(1);
	CHECK(colorAt(xge::pictureNow(play.game), 360, 260) == kRed);
}

TEST_CASE("a <sprite view=\"...\"> is drawn in place of a thing's own under that view", "[views][picture]")
{
	const std::string other = "<sprite view=\"turned\"><rectangle><width>24</width><height>24</height><color>blue</color></rectangle></sprite>";
	std::string objects = yard(kTwoViews);
	objects.insert(objects.find("<actions>"), other);
	const played::Scratch file(objects, "<switch view=\"turned\" />");
	Played play(file.path);
	play.frames(1);
	CHECK(colorAt(xge::pictureNow(play.game), 360, 260) == kRed);
	play.tap(xge::KeyCode::Space);
	play.frames(2);
	CHECK(colorAt(xge::pictureNow(play.game), 360, 260) == kBlue);
}

TEST_CASE("keys go along the grid, or by the screen where the view says so", "[views]")
{
	const auto wayUp = [](const std::string& keys)
	{
		const played::Scratch file(yard("<view name=\"turned\" method=\"isometric\">" + keys + "</view>"), "<trigger object=\"hero\" action=\"up\" />");
		Played play(file.path);
		const Vector2f before = play.get("hero").position;
		play.engine.handleKeyPressed(xge::KeyCode::Space);
		play.frames(30);
		return play.get("hero").position - before;
	};
	const Vector2f byGrid = wayUp("");
	CHECK_THAT(byGrid.x, WithinAbs(0.0, 0.001));
	CHECK(byGrid.y < -20.0f);
	const Vector2f byScreen = wayUp("<keys method=\"screen\" />");
	CHECK_THAT(byScreen.x, WithinAbs(static_cast<double>(byScreen.y), 0.001));
	CHECK_THAT(lengthOf(byScreen), WithinAbs(static_cast<double>(lengthOf(byGrid)), 0.01));
	CHECK(byScreen.x < -10.0f);
}

TEST_CASE("the mouse points at the ground a <view> shows, and at the screen for what is <flat />", "[views][mouse]")
{
	const auto pointedAt = [](const std::string& hero)
	{
		std::string objects = yard("<view name=\"turned\" method=\"isometric\" />", hero);
		objects.insert(objects.find("<actions>") + 9, "<action name=\"steer\"><track /></action>");
		const auto steer = [](const std::string& axis) { return "</input><input axis=\"" + axis + "\"><trigger object=\"hero\" action=\"steer\" />"; };
		const played::Scratch file(objects, "<pop />" + steer("mouse.x") + steer("mouse.y"));
		Played play(file.path);
		play.frames(1);
		const Vector2f tile = play.game.views().seen(play.game)->onScreen({ 324.0f, 224.0f });
		xge::Controls controls;
		controls.pointerInside = true;
		controls.pointerX = tile.x;
		controls.pointerY = tile.y;
		play.engine.handleControls(controls);
		const Vector2f middle = play.get("hero").position + Vector2f{ 12.0f, 12.0f };
		return std::array{ middle, tile };
	};
	const auto [standing, unused] = pointedAt("");
	CHECK_THAT(standing.x, WithinAbs(324.0, 0.01));
	CHECK_THAT(standing.y, WithinAbs(224.0, 0.01));
	const auto [flat, pointer] = pointedAt("<flat />");
	CHECK_THAT(flat.x, WithinAbs(static_cast<double>(pointer.x), 0.01));
	CHECK_THAT(flat.y, WithinAbs(static_cast<double>(pointer.y), 0.01));
}

TEST_CASE("what a <view> cannot mean is refused", "[views]")
{
	CHECK(whyRefused(yard(kTwoViews)).empty());
	CHECK(whyRefused(yard(kTwoViews), "<switch view=\"turnd\" />").find("turned") != std::string::npos);
	CHECK(whyRefused(yard(""), "<switch><next /></switch>").find("no map of the game has a <view>") != std::string::npos);
	CHECK(whyRefused(yard(kTwoViews), "<switch />").find("one of them") != std::string::npos);
	CHECK(whyRefused(yard("<view name=\"a\" method=\"fronts\" /><view name=\"a\" method=\"above\" />")).find("is there twice") != std::string::npos);
	CHECK(whyRefused(yard("<view name=\"a\" />")).find("needs its <across>") != std::string::npos);
	CHECK(whyRefused(yard(kTwoViews, "<tall>20</tall><lies />")).find("one or the other") != std::string::npos);
	CHECK(whyRefused(yard(kTwoViews, "<tall>0</tall>")).find("more than 0") != std::string::npos);
	CHECK(whyRefused(yard("<view name=\"a\" method=\"isometric\"><keys method=\"screen\" /></view><cells />")).find("from cell to cell") != std::string::npos);
	std::string objects = yard(kTwoViews);
	objects.insert(objects.find("<actions>"), "<sprite view=\"trned\"><circle><radius>4</radius></circle></sprite>");
	CHECK(whyRefused(objects).find("turned") != std::string::npos);
}
