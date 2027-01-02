// null.h
// XML Game Engine
// author: beefviper
// date: Nov 10, 2026

#pragma once

#include "window/window.h"

#include <string>
#include <utility>
#include <vector>

namespace xge
{
	// A window that is never opened (-w none), as NullAudio is sound that is
	// never heard: the game runs as it would in a real one, the window's size
	// the game's own, but nothing is drawn and no key is ever pressed. Every
	// size is the game's own already (Object::pictureSize), so it only marks
	// each picture made.
	class NullWindow : public Window
	{
	public:
		NullWindow() = default;
		explicit NullWindow(const WindowDesc& windowDesc);

		bool isOpen() const override { return open; }
		void close() override { open = false; }
		std::vector<std::pair<KeyCode, bool>> pollEvents() override { return {}; }
		void clear(const std::string& colorName) override { (void)colorName; }
		// Its textures are counted, not made: one a picture, and one each
		// time a text changes, which is not drawn to save the time.
		void prepare(Object& object) override
		{
			if (!object.drawn.visualDirty) { return; }
			if (object.drawn.picture->kind != ShapeKind::Text)
			{
				Window::prepare(object);
				return;
			}
			madeTexture();
			object.drawn.visualDirty = false;
		}
		void draw(Object& object) override { prepare(object); }
		void darken(const Night& night, Vector2f size, std::size_t layer) override { (void)night; (void)size; (void)layer; }
		void display() override {}

	protected:
		void ready(const Shown& shown) override { textures.of(shown.picture, [](const Bitmap&, char&) {}); }

	private:
		bool open{ true };
		Textures<char> textures{ *this };
	};
}
