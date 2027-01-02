// picture.cpp
// XML Game Engine
// author: beefviper
// date: Nov 14, 2026

#include "window/picture.h"

#include "game/game.h"
#include "window/view.h"

#include <plutovg.h>

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <cstdint>

namespace xge
{
	PictureWindow::PictureWindow(const WindowDesc& windowDesc, DrawWay way) :
		scale(static_cast<float>(std::max(1, windowDesc.scale))),
		painting(static_cast<int>(std::lround(windowDesc.width * scale)), static_cast<int>(std::lround(windowDesc.height * scale)), way)
	{
		setPictureScale(scale);
	}

	void PictureWindow::init(std::vector<Object>& objects)
	{
		for (Object& object : objects) { prepare(object); }
	}

	void PictureWindow::clear(const std::string& colorName)
	{
		painting.begin(colorName);
	}

	void PictureWindow::draw(Object& object)
	{
		prepare(object);
		// Where it goes, in the frame's pixels: from a whole game pixel,
		// stretched over its size, as a window draws it.
		const Vector2f size = object.pictureSize();
		painting.show({ pictureOf(object), std::floor(object.position.x) * scale, std::floor(object.position.y) * scale, size.x * scale, size.y * scale,
			static_cast<std::uint64_t>(object.id.index) << 32 | object.id.generation, countedBy ? countedBy(object) : Painter::Shown::kUncounted, opacityOf(object) });
	}

	// Only what no object shows comes this way: particles and the dark.
	void PictureWindow::show(const Shown& shown)
	{
		// No object's own number is this high: those count up from nothing.
		const std::uint64_t noObject = std::uint64_t{ 0xffffffff - shown.number } << 32;
		painting.show({ shown.picture, shown.position.x * scale, shown.position.y * scale, shown.size.x * scale, shown.size.y * scale,
			noObject | shown.picture.index(), Painter::Shown::kUncounted, shown.tint.a, shown.multiplies });
	}

	void limit(PictureWindow& picture, Game& game)
	{
		picture.painter().limitTo(game.mostOnLine(), game.screen().flicker);
		picture.countBy([&game](const Object& object) { return game.limitOf(object); });
	}

	namespace
	{
		// Each pixel as a square of them.
		Bitmap enlarged(const Bitmap& picture, int scale)
		{
			Bitmap large;
			large.width = picture.width * scale;
			large.height = picture.height * scale;
			large.rgba.reserve(picture.rgba.size() * static_cast<std::size_t>(scale) * static_cast<std::size_t>(scale));
			for (int y = 0; y < large.height; ++y)
			{
				for (int x = 0; x < large.width; ++x)
				{
					const auto from = picture.rgba.begin() + (static_cast<std::ptrdiff_t>(y / scale) * picture.width + x / scale) * 4;
					large.rgba.insert(large.rgba.end(), from, from + 4);
				}
			}
			return large;
		}
	}

	Bitmap pictureNow(Game& game)
	{
		// Drawing marks each object's picture as made, which the game's own
		// window has to see for itself: those marks are put back.
		std::vector<Object>& objects = game.getCurrentObjects();
		std::vector<bool> dirty;
		dirty.reserve(objects.size());
		for (const Object& object : objects) { dirty.push_back(object.drawn.visualDirty); }

		// As the engine draws it, at the game's own size, when it does.
		const bool drawnHere = game.drawnBy() != DrawWay::Hardware;
		WindowDesc desc = game.getWindowDesc();
		const int scale = std::max(1, desc.scale);
		if (drawnHere) { desc.scale = 1; }
		PictureWindow picture(desc);
		if (drawnHere) { limit(picture, game); }
		drawGame(picture, game);

		for (std::size_t at = 0; at < objects.size(); ++at) { objects[at].drawn.visualDirty = dirty[at]; }
		return drawnHere ? enlarged(picture.capture(), scale) : picture.capture();
	}

	bool writePng(const Bitmap& picture, const std::string& file)
	{
		if (picture.width <= 0 || picture.height <= 0) { return false; }
		plutovg_surface_t* surface = plutovg_surface_create(picture.width, picture.height);
		if (!surface) { return false; }
		plutovg_convert_rgba_to_argb(plutovg_surface_get_data(surface), picture.rgba.data(), picture.width, picture.height, plutovg_surface_get_stride(surface));
		const bool written = plutovg_surface_write_to_png(surface, file.c_str());
		plutovg_surface_destroy(surface);
		return written;
	}
}
