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

	xge::SeenGround groundBy(ViewWay way) { return xge::SeenGround(xge::viewBy(way, kTile), kTile, kMiddle); }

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
		CHECK_THAT(middle.x, WithinAbs(kMiddle.x, 0.001));
		CHECK_THAT(middle.y, WithinAbs(kMiddle.y, 0.001));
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
			CHECK_THAT(found.x, WithinAbs(place.x, 0.01));
			CHECK_THAT(found.y, WithinAbs(place.y, 0.01));
		}
	}
}

TEST_CASE("a view: what keeps the grid straight keeps every picture in its place, and height goes its way", "[views]")
{
	const Vector2f place{ 100.0f, 50.0f };
	const Vector2f size{ 20.0f, 30.0f };
	for (const ViewWay way : { ViewWay::Above, ViewWay::Fronts, ViewWay::Leaning })
	{
		const Vector2f shown = groundBy(way).standing(place, size, 0.0f);
		CHECK_THAT(shown.x, WithinAbs(place.x, 0.001));
		CHECK_THAT(shown.y, WithinAbs(place.y, 0.001));
	}
	CHECK_THAT(groundBy(ViewWay::Fronts).standing(place, size, 10.0f).y, WithinAbs(40.0, 0.001));
	const Vector2f leant = groundBy(ViewWay::Leaning).standing(place, size, 10.0f);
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
