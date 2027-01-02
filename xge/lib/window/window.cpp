// window.cpp
// XML Game Engine
// author: beefviper
// date: Sept 28, 2026

#include "window/window.h"
#include "window/view.h"
#include "picture/color.h"
#include "picture/font.h"
#include "picture/shapes.h"

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <cstdio>
#include <string>

namespace xge
{
	namespace
	{
		// A number in a picture's key, exactly.
		std::string keyNumber(float number)
		{
			char text[32];
			const int written = std::snprintf(text, sizeof text, "%.9g", static_cast<double>(number));
			return std::string(text, static_cast<std::size_t>(written));
		}
	}

	PictureId Window::pictureOf(const Object& object)
	{
		if (const Turnable* drawing = object.turningDrawing()) { return drawing->turned(std::max(object.drawn.turnedDegrees, 0)); }
		const PictureId shown = pictureNow(object);
		if (!shown.get()) { return gamePictures->picture("nothing", [] { return Bitmap{}; }); }
		if (!object.mirror.flipped) { return shown; }
		return gamePictures->picture("mirrored|" + std::to_string(shown.index()), [&] { return flipBitmap(*shown, true, false); });
	}

	void Window::prepare(Object& object)
	{
		Ready& now = readied[object.name];
		if (!object.drawn.visualDirty && now.picture && (!object.drawnAtScale() || now.drawnAt == pictureScale())) { return; }
		now.picture = pictureNow(object);
		now.drawnAt = pictureScale();
		object.drawn.visualDirty = false;
		for (const Shown& shown : shownOf(object)) { ready(shown); }
	}

	LaidPictures& Window::laid()
	{
		if (!laidPictures) { laidPictures = std::make_shared<LaidPictures>(); }
		return *laidPictures;
	}

	void Window::darken(const Night& night, Vector2f size, std::size_t layer)
	{
		if (nights.size() <= layer) { nights.resize(layer + 1); }
		Laid& laidNow = nights[layer];
		if (!laidNow.picture || laidNow.night != night || laidNow.size != size)
		{
			laidNow.night = night;
			laidNow.size = size;
			gamePictures->redraw(laidNow.picture, [&](Bitmap& bitmap) { paintNight(night, size, bitmap); });
		}
		const auto cell = static_cast<float>(night.cell());
		Shown dark;
		dark.picture = laidNow.picture;
		dark.size = Vector2f{ static_cast<float>(dark.picture->width), static_cast<float>(dark.picture->height) } * cell;
		dark.smooth = night.way == DarkWay::Smooth;
		dark.multiplies = true;
		static const Name theDark = Name::of("the dark");
		dark.of = theDark;
		ready(dark);
		show(dark);
	}

	void Window::drawParticles(const Particles::Cloud& cloud, const std::function<Vector2f(Vector2f)>& placed)
	{
		static const Name particle = Name::of("a particle");
		const ParticleKind& kind = *cloud.kind;
		Shown shown;
		shown.of = particle;
		shown.picture = kind.picture;
		const Vector2f shape = kind.picture ? Vector2f{ 1.0f, static_cast<float>(kind.picture->height) / static_cast<float>(kind.picture->width) } : Vector2f{ 1.0f, 1.0f };
		Color last{ 0, 0, 0, 0 };
		Particles::eachOf(cloud, [&](const ParticleDot& now)
		{
			const auto alpha = static_cast<std::uint8_t>(std::lround(now.opacity * 255.0f));
			if (alpha == 0 || !(now.size > 0.0f)) { return; }
			if (!kind.picture && now.color != last)
			{
				last = now.color;
				shown.picture = gamePictures->picture("dot|" + std::to_string(last.r) + "," + std::to_string(last.g) + "," + std::to_string(last.b), [&] { return Bitmap{ 1, 1, { last.r, last.g, last.b, 255 }, {} }; });
			}
			shown.size = shape * now.size;
			shown.position = placed(now.middle) - shown.size * 0.5f;
			if (onWholePixels())
			{
				shown.size = { std::max(1.0f, std::round(shown.size.x)), std::max(1.0f, std::round(shown.size.y)) };
				shown.position = { std::round(shown.position.x), std::round(shown.position.y) };
			}
			shown.tint.a = alpha;
			shown.number = ++dotsShown;
			ready(shown);
			show(shown);
		});
	}

	void Window::draw(Object& object)
	{
		for (const Shown& shown : shownOf(object)) { show(shown); }
	}

	const std::vector<Window::Shown>& Window::shownOf(Object& object)
	{
		prepare(object);
		showing.clear();
		Shown whole;
		whole.picture = readied[object.name].picture;
		whole.position = onWholePixels() ? Vector2f{ std::floor(object.position.x), std::floor(object.position.y) } : object.position;
		whole.size = object.pictureSize();
		whole.flipped = object.mirror.flipped;
		whole.smooth = object.drawnAtScale();
		whole.of = object.name;
		whole.tint.a = opacityOf(object);

		const Turnable* drawing = object.turningDrawing();
		if (!drawing)
		{
			showing.push_back(whole);
			return showing;
		}

		// Lines cross each other, and a round end its bar: seen through, they
		// are one picture, turned by the engine.
		if (!drawing->lines.empty() && whole.tint.a < 255)
		{
			whole.picture = pictureOf(object);
			showing.push_back(whole);
			return showing;
		}
		whole.degrees = static_cast<float>(std::max(object.drawn.turnedDegrees, 0));
		if (!drawing->lines.empty())
		{
			showLines(*drawing, whole);
			return showing;
		}
		// In the middle of the square it turns in. Half a pixel across from
		// the square's own, a pixel of the screen would be on the line between
		// two of its own: a little less than half settles which, the one the
		// engine takes (turnBitmap).
		constexpr float settled = 1.0f / 32.0f;
		const Vector2f size{ static_cast<float>(drawing->picture->width), static_cast<float>(drawing->picture->height) };
		whole.picture = drawing->picture;
		whole.position += (whole.size - size) * 0.5f - Vector2f{ settled, settled };
		whole.size = size;
		showing.push_back(whole);
		return showing;
	}

	void Window::showLines(const Turnable& drawing, const Shown& square)
	{
		if (!dot)
		{
			dot = gamePictures->picture("white dot", [] { return Bitmap{ 1, 1, { 255, 255, 255, 255 }, {} }; });
		}
		const Vector2f middle = square.position + square.size * 0.5f;
		const auto [aboutX, aboutY] = middleOfLines(drawing.lines);
		const Vector2f about{ aboutX, aboutY };
		const auto placed = [&](float x, float y) { return middle + turnedBy(Vector2f{ x, y } - about, square.degrees); };
		for (const LineSegment& line : drawing.lines)
		{
			const int thickness = std::max(line.thickness, 1);
			const auto thick = static_cast<float>(thickness);
			const Vector2f from = placed(line.x1, line.y1);
			const Vector2f to = placed(line.x2, line.y2);
			const Vector2f along = to - from;
			// Half a pixel more at each end: a thin line has the whole of the
			// pixels there, and a thick one no gap before its round end.
			const float length = std::hypot(along.x, along.y) + 1.0f;

			Shown bar = square;
			bar.picture = dot;
			bar.size = { length, thick };
			bar.position = (from + to) * 0.5f - bar.size * 0.5f;
			bar.degrees = std::atan2(along.y, along.x) * 180.0f / 3.14159265358979323846f;
			bar.tint = line.color;
			showing.push_back(bar);
			if (thickness == 1) { continue; }

			Round& round = rounds[thickness];
			if (!round.picture || round.drawnAt != pictureScale())
			{
				round.picture = gamePictures->picture("white round|" + std::to_string(thickness) + "|" + keyNumber(pictureScale()),
					[&]
					{
						Bitmap drawn = drawCircle(thick / 2.0f, { 255, 255, 255, 255 }, pictureScale());
						// White where it is clear too, so smoothing finds no dark to mix in at its edge.
						for (std::size_t i = 0; i < drawn.rgba.size(); ++i) { if (i % 4 != 3) { drawn.rgba[i] = 255; } }
						return drawn;
					});
				round.drawnAt = pictureScale();
			}
			for (const Vector2f& end : { from, to })
			{
				Shown cap = bar;
				cap.picture = round.picture;
				cap.size = { thick, thick };
				cap.position = end - cap.size * 0.5f;
				cap.degrees = 0.0f;
				cap.smooth = true;
				showing.push_back(cap);
			}
		}
	}

	std::array<Vector2f, 4> Window::cornersOf(const Shown& shown) noexcept
	{
		const Vector2f half = shown.size * 0.5f;
		const Vector2f middle = shown.position + half;
		const float left = shown.flipped ? half.x : -half.x;
		std::array<Vector2f, 4> corners{ Vector2f{ left, -half.y }, Vector2f{ -left, -half.y }, Vector2f{ left, half.y }, Vector2f{ -left, half.y } };
		for (Vector2f& corner : corners) { corner = middle + (shown.degrees != 0.0f ? turnedBy(corner, shown.degrees) : corner); }
		return corners;
	}

	PictureId Window::pictureNow(const Object& object)
	{
		const PictureId whole = wholePicture(object);
		const Filling* const filling = object.drawn.filling.get();
		if (!filling || !whole.get() || whole->width <= 0 || whole->height <= 0) { return whole; }

		const bool sideways = filling->from == FillFrom::Left || filling->from == FillFrom::Right;
		const bool backward = filling->from == FillFrom::Right || filling->from == FillFrom::Bottom;
		const auto length = static_cast<float>(sideways ? whole->width : whole->height);
		const int across = static_cast<int>(std::ceil(object.drawn.filled * length - 0.001f));
		const std::string from = std::to_string(whole.index()) + ',' + std::to_string(whole.version()) + ',' + std::to_string(across) + ',' + std::to_string(object.drawn.filledAs);
		DrawnFrom& bar = bars[object.id.index];
		if (bar.picture && bar.drawnFrom == from) { return bar.picture; }

		const auto partOf = [](const Filling::Paint& paint) { return FilledPart{ true, paint.color, paint.picture.get() }; };
		const FilledPart filled = object.drawn.filledAs < 0 ? FilledPart{} : partOf(filling->whens[static_cast<std::size_t>(object.drawn.filledAs)]);
		const FilledPart rest = filling->rest ? partOf(*filling->rest) : FilledPart{ false, {}, nullptr };
		gamePictures->redraw(bar.picture, [&](Bitmap& bitmap) { bitmap = drawFilled(*whole, sideways, backward, across, filled, rest); });
		bar.drawnFrom = from;
		return bar.picture;
	}

	PictureId Window::wholePicture(const Object& object)
	{
		const Picture& picture = object.drawn.picture;
		const float scale = pictureScale();
		switch (picture.kind)
		{
		case ShapeKind::Line:
			if (object.drawn.bitmap) { return object.drawn.bitmap; }
			break;
		case ShapeKind::Image:
			if (picture.image) { return picture.image; }
			break;
		case ShapeKind::Circle:
			return gamePictures->picture("circle|" + keyNumber(picture.radius) + "|" + picture.color.str() + "|" + keyNumber(scale),
				[&] { return drawCircle(picture.radius, colorFromName(picture.color), scale); });
		case ShapeKind::Rectangle:
			return gamePictures->picture("rectangle|" + keyNumber(picture.size.x) + "," + keyNumber(picture.size.y) + "|" + picture.color.str() + "|" + keyNumber(scale),
				[&] { return drawRectangle(picture.size.x, picture.size.y, colorFromName(picture.color), scale); });
		case ShapeKind::Text:
		{
			const int pixels = std::max(1, static_cast<int>(std::lround(static_cast<float>(picture.textSize) * scale)));
			const std::string page = picture.page ? picture.page->key + '\n' + std::to_string(picture.pageShown) + ',' + std::to_string(picture.lettersShown) + '\n' : std::string{};
			const std::string from = page + picture.text + '\n' + picture.font.str() + '\n' + std::to_string(pixels) + '\n' + picture.color.str();
			DrawnFrom& text = texts[object.id.index];
			if (text.picture && text.drawnFrom == from) { return text.picture; }
			gamePictures->redraw(text.picture, [&](Bitmap& bitmap) { bitmap = drawWords(picture, scale); });
			text.drawnFrom = from;
			return text.picture;
		}
		case ShapeKind::Unknown:
			break;
		}
		return gamePictures->picture("nothing", [] { return Bitmap{}; });
	}
}
