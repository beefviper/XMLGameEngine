// picture.h
// XML Game Engine
// author: beefviper
// date: Nov 14, 2026

#pragma once

#include "window/painter.h"
#include "window/window.h"

#include <cstddef>
#include <functional>
#include <string>
#include <utility>
#include <vector>

namespace xge
{
	// A window that is a picture: the engine draws the frame into one image,
	// from the same pictures every window shows (Window::pictureOf), with
	// no library and no screen. xgecli --picture writes it as a PNG, so a game
	// can be looked at with no window at all.
	//
	// It is the game's size times its <scale>, as a window would open. Like
	// NullWindow it is never closed by anyone and has no keys. A game whose
	// <screen> the engine draws is drawn in one too, which its window shows.
	class PictureWindow : public Window
	{
	public:
		explicit PictureWindow(const WindowDesc& windowDesc, DrawWay way = DrawWay::Whole);

		// Which of the painter's limits counts each object, or none.
		void countBy(std::function<std::size_t(const Object&)> limitOf) { countedBy = std::move(limitOf); }
		Painter& painter() noexcept { return painting; }

		bool isOpen() const override { return open; }
		void close() override { open = false; }
		void init(std::vector<Object>& objects) override;
		std::vector<std::pair<KeyCode, bool>> pollEvents() override { return {}; }
		void clear(const std::string& colorName) override;
		void prepare(Object& object) override { object.drawn.visualDirty = false; }
		void draw(Object& object) override;
		void show(const Shown& shown) override;
		void display() override { painting.paint(); }
		float fit() const override { return scale; }

		// The last frame displayed, whole.
		Bitmap capture() override { return painting.picture(); }

	private:
		bool open{ true };
		float scale{ 1.0f };
		Painter painting;
		std::function<std::size_t(const Object&)> countedBy;
	};

	class Game;
	// Gives the picture's painter the game's <most>s as they are now.
	void limit(PictureWindow& picture, Game& game);

	// The game as it looks now, in one image, whatever window it plays in,
	// which is left as it was.
	Bitmap pictureNow(Game& game);

	// Writes the picture as a PNG file; false if the file cannot be written.
	bool writePng(const Bitmap& picture, const std::string& file);
}
