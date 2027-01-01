// test_picture_scale.cpp
// XML Game Engine
// author: beefviper
// date: Nov 14, 2026
//
// Catch2 tests for pictures drawn at a window's size (Window::pictureOf,
// SettledFit in window/window.h): in a window bigger than the game, a text,
// a circle and a rectangle are drawn with more pixels, so they stay sharp,
// while the game's sizes stay its own; a bitmap keeps its pixels. And for how
// a picture is handed to a graphics card (Window::shownOf): turned, flipped
// and tinted by it, with no copies made.

#include "engine/resources.h"
#include "game/object.h"
#include "window/null.h"
#include "window/window.h"

#include <catch2/catch_test_macros.hpp>

#include <cmath>
#include <cstddef>
#include <cstdint>
#include <cstdlib>
#include <memory>
#include <random>
#include <string>
#include <utility>
#include <vector>

using namespace xge;

namespace
{
	// The names these hand-made objects are given, held once.
	NameStore heldNames;

	Object text(const std::string& words, int size)
	{
		Object object;
		object.drawn.picture.edit().kind = ShapeKind::Text;
		object.drawn.picture.edit().text = words;
		object.drawn.picture.edit().textSize = size;
		object.drawn.picture.edit().color = heldNames.of("white");
		return object;
	}

	// What a window at `scale` shows for the object.
	Bitmap shownAt(const Object& object, float scale)
	{
		static NullWindow window;
		window.setPictureScale(scale);
		return *window.pictureOf(object);
	}
}

TEST_CASE("a text drawn at twice the scale has twice the pixels and the same game size", "[picture_scale]")
{
	const Object title = text("VOLLEY", 64);
	const Vector2f size = title.pictureSize();
	const Bitmap once = shownAt(title, 1.0f);
	const Bitmap twice = shownAt(title, 2.0f);

	CHECK(static_cast<float>(once.width) == size.x);
	CHECK(static_cast<float>(once.height) == size.y);
	// The font's own rounding at another size moves an edge a pixel at most.
	CHECK(std::abs(twice.width - 2 * once.width) <= 2);
	CHECK(std::abs(twice.height - 2 * once.height) <= 2);
	CHECK(title.pictureSize().x == size.x);
	CHECK(title.drawnAtScale());

	// A pixel font at its own multiple doubles exactly.
	Object score = text("SCORE", 16);
	score.drawn.picture.edit().font = heldNames.of("@pixel");
	CHECK(shownAt(score, 2.0f).width == 2 * shownAt(score, 1.0f).width);
}

TEST_CASE("a circle and a rectangle are drawn by the engine, at any scale", "[picture_scale]")
{
	Object ball;
	ball.drawn.picture.edit().kind = ShapeKind::Circle;
	ball.drawn.picture.edit().radius = 5.0f;
	ball.drawn.picture.edit().color = heldNames.of("red");

	const Bitmap small = shownAt(ball, 1.0f);
	CHECK(small.width == 10);
	CHECK(small.height == 10);
	CHECK(small.solidAt(5, 5));
	CHECK_FALSE(small.solidAt(0, 0));          // a corner is outside the round
	CHECK(shownAt(ball, 3.0f).width == 30);
	CHECK(shownAt(ball, 2.5f).width == 25);

	Object paddle;
	paddle.drawn.picture.edit().kind = ShapeKind::Rectangle;
	paddle.drawn.picture.edit().size = { 10.0f, 50.0f };
	paddle.drawn.picture.edit().color = heldNames.of("white");
	const Bitmap tall = shownAt(paddle, 2.0f);
	CHECK(tall.width == 20);
	CHECK(tall.height == 100);
	CHECK(tall.solidAt(0, 0));
	CHECK(tall.solidAt(19, 99));
	CHECK(paddle.pictureSize().x == 10.0f);
}

TEST_CASE("a bitmap keeps its own pixels at any scale", "[picture_scale]")
{
	Object ship;
	ship.drawn.picture.edit().kind = ShapeKind::Line;
	Bitmap drawn;
	drawn.width = 4;
	drawn.height = 2;
	drawn.rgba.assign(4 * 2 * 4, 255);
	Resources resources;
	ship.drawn.bitmap = resources.own(std::move(drawn));

	CHECK_FALSE(ship.drawnAtScale());
	NullWindow window;
	window.setPictureScale(3.0f);
	CHECK(window.pictureOf(ship) == ship.drawn.bitmap);   // the very same, not a copy
}

TEST_CASE("pictures are drawn again once a resize has held still a quarter second", "[picture_scale]")
{
	SettledFit fit{ 2.0f };

	// Opened at 2: nothing to do.
	CHECK_FALSE(fit.update(2.0f, 0.0));
	CHECK_FALSE(fit.update(2.0f, 1.0));

	// Dragged: each new size starts the wait again.
	CHECK_FALSE(fit.update(2.3f, 1.0));
	CHECK_FALSE(fit.update(2.6f, 1.1));
	CHECK_FALSE(fit.update(3.0f, 1.2));
	CHECK_FALSE(fit.update(3.0f, 1.4));

	// Let go: once, a quarter second after the last change.
	const auto settled = fit.update(3.0f, 1.45);
	REQUIRE(settled);
	CHECK(*settled == 3.0f);
	CHECK_FALSE(fit.update(3.0f, 2.0));

	// Back to the size it was drawn at before the wait ends: nothing to redraw.
	CHECK_FALSE(fit.update(2.5f, 3.0));
	CHECK_FALSE(fit.update(3.0f, 3.1));
	CHECK_FALSE(fit.update(3.0f, 4.0));
}

namespace
{
	// A window that only notes what it is given to show.
	class NotingWindow : public NullWindow
	{
	public:
		void prepare(Object& object) override { Window::prepare(object); }
		void draw(Object& object) override { Window::draw(object); }
		std::vector<Shown> shown;

	protected:
		void show(const Shown& one) override { shown.push_back(one); }
	};

	std::shared_ptr<Turnable> turnable(Resources& resources, const std::string& key)
	{
		auto made = std::make_shared<Turnable>();
		made->resources = &resources;
		made->key = key;
		return made;
	}
}

TEST_CASE("a turning picture is shown as it was drawn, with how far to turn it", "[picture_scale][heading]")
{
	Resources resources;
	const auto drawing = turnable(resources, "ship");
	Bitmap drawn;
	drawn.width = 4;
	drawn.height = 2;
	drawn.rgba.assign(4 * 2 * 4, 255);
	drawing->picture = resources.own(std::move(drawn));

	Object ship;
	ship.drawn.picture.edit().kind = ShapeKind::Line;
	ship.drawn.turnables = { drawing };
	ship.position = { 10.0f, 20.0f };
	ship.heading = 30.0f;
	ship.showHeading();
	CHECK(ship.size.x == 5.0f);   // the square it turns in

	NotingWindow window;
	window.usePictures(resources);
	window.draw(ship);
	REQUIRE(window.shown.size() == 1);
	CHECK(window.shown[0].picture == drawing->picture);
	CHECK(window.shown[0].degrees == 30.0f);
	CHECK(window.shown[0].size.x == 4.0f);
	CHECK(std::abs(window.shown[0].position.x - 10.5f) < 0.05f);   // in the middle of it
	CHECK(std::abs(window.shown[0].position.y - 21.5f) < 0.05f);
	CHECK_FALSE(window.shown[0].smooth);

	// However far it turns, no more pictures and no more textures.
	const std::size_t held = resources.pictureCount();
	const std::size_t made = window.texturesMade();
	for (int degrees = 0; degrees < 360; degrees += 7)
	{
		ship.heading = static_cast<float>(degrees);
		ship.showHeading();
		window.draw(ship);
	}
	CHECK(resources.pictureCount() == held);
	CHECK(window.texturesMade() == made);
}

TEST_CASE("a turning drawing of lines is shown as bars, with round ends on thick ones", "[picture_scale][heading]")
{
	Resources resources;
	const auto drawing = turnable(resources, "hand");
	drawing->lines = { { 0.0f, 0.0f, 10.0f, 0.0f, { 255, 0, 0, 255 }, 1 }, { 0.0f, 0.0f, 10.0f, 0.0f, { 0, 255, 0, 255 }, 3 } };
	Object hand;
	hand.drawn.picture.edit().kind = ShapeKind::Line;
	hand.drawn.turnables = { drawing };
	hand.heading = 90.0f;
	hand.showHeading();

	NotingWindow window;
	window.usePictures(resources);
	window.draw(hand);
	REQUIRE(window.shown.size() == 4);   // a thin bar; a thick one and its two ends
	CHECK(window.shown[0].size.x == 11.0f);
	CHECK(window.shown[0].size.y == 1.0f);
	CHECK(std::abs(window.shown[0].degrees - 90.0f) < 0.01f);
	CHECK(window.shown[0].tint.r == 255);
	CHECK(window.shown[0].tint.g == 0);
	CHECK(window.shown[1].size.y == 3.0f);
	CHECK(window.shown[1].tint.g == 255);
	CHECK(window.shown[2].picture == window.shown[3].picture);
	// Straight down, through the middle of the square.
	const float middle = hand.size.x / 2.0f;
	CHECK(std::abs(window.shown[2].position.x + 1.5f - middle) < 0.01f);
	CHECK(std::abs(window.shown[3].position.y - window.shown[2].position.y - 10.0f) < 0.01f);
}

TEST_CASE("a mirrored picture is shown flipped, and its corners change sides", "[picture_scale]")
{
	Resources resources;
	Object guy;
	guy.drawn.picture.edit().kind = ShapeKind::Line;
	Bitmap drawn;
	drawn.width = 2;
	drawn.height = 1;
	drawn.rgba = { 255, 0, 0, 255, 0, 0, 0, 0 };
	guy.drawn.bitmap = resources.own(std::move(drawn));
	guy.mirror.flipped = true;
	CHECK_FALSE(guy.pictureTouchesAt(0, 0));
	CHECK(guy.pictureTouchesAt(1, 0));

	NotingWindow window;
	window.usePictures(resources);
	window.draw(guy);
	REQUIRE(window.shown.size() == 1);
	CHECK(window.shown[0].picture == guy.drawn.bitmap);
	CHECK(window.shown[0].flipped);
	const auto corners = Window::cornersOf(window.shown[0]);
	CHECK(corners[0].x == 2.0f);   // its top left, now on the right
	CHECK(corners[1].x == 0.0f);

	// What the engine draws itself is a flipped picture.
	CHECK(window.pictureOf(guy)->solidAt(1, 0));
	CHECK_FALSE(window.pictureOf(guy)->solidAt(0, 0));
}

TEST_CASE("a touch sees exactly the pixels the engine would draw, at every heading", "[heading]")
{
	Resources resources;
	std::mt19937 random(3);
	const auto upTo = [&](int most) { return static_cast<float>(random() % static_cast<unsigned>(most + 1)); };
	const auto sameAtAll = [](const Turnable& drawing)
	{
		for (int degrees = 0; degrees < 360; ++degrees)
		{
			const Bitmap drawn = drawing.at(static_cast<float>(degrees));
			const TurnedDrawing looked = drawing.lookedUp(degrees);
			for (int y = -1; y <= drawn.height; ++y)
			{
				for (int x = -1; x <= drawn.width; ++x)
				{
					if (drawn.touchesAt(x, y) != looked.touchesAt(x, y)) { return false; }
				}
			}
		}
		return true;
	};
	for (int kind = 0; kind < 12; ++kind)
	{
		INFO("drawing " << kind);
		const auto drawing = turnable(resources, std::to_string(kind));
		if (kind < 8)
		{
			for (int i = 0; i < 4; ++i) { drawing->lines.push_back({ upTo(20), upTo(14), upTo(20), upTo(14), { 255, 255, 255, 255 }, kind % 4 + 1 }); }
			drawing->lines.push_back({ 5.0f, 5.0f, 5.0f, 5.0f, { 255, 255, 255, 255 }, kind % 4 + 1 });   // a point
		}
		else
		{
			Bitmap picture;
			picture.width = 9 + kind;
			picture.height = 12;
			for (int i = 0; i < picture.width * picture.height; ++i)
			{
				picture.rgba.insert(picture.rgba.end(), { 255, 255, 255, static_cast<std::uint8_t>(random() % 2 * 255) });
				if (kind > 9) { picture.touching.push_back(static_cast<std::uint8_t>(random() % 2)); }
			}
			drawing->picture = resources.own(std::move(picture));
		}
		CHECK(sameAtAll(*drawing));
	}
}

TEST_CASE("a window lets go of the texture of a picture the game has let go of", "[picture_scale]")
{
	// How many textures there are, by what they were last made of.
	class HoldingWindow : public NullWindow
	{
	public:
		std::size_t held{};

	protected:
		void ready(const Shown& shown) override
		{
			textures.of(shown.picture, [this](const Bitmap& picture, bool& full)
			{
				held -= full ? 1 : 0;
				full = !picture.rgba.empty();
				held += full ? 1 : 0;
			});
		}

	private:
		Textures<bool> textures{ *this };
	};

	Resources resources;
	const auto one = [] { return Bitmap{ 1, 1, { 255, 255, 255, 255 }, {} }; };
	Object wall;
	wall.drawn.picture.edit().kind = ShapeKind::Line;
	HoldingWindow window;
	window.usePictures(resources);
	for (int i = 0; i < 5; ++i)
	{
		const PictureId before = wall.drawn.bitmap;
		wall.drawn.bitmap = resources.own(one());
		resources.release(before);
		wall.drawn.visualDirty = true;
		window.prepare(wall);
		CHECK(window.held == 1);
	}
}
