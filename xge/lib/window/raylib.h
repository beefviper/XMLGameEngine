// raylib.h
// XML Game Engine
// author: beefviper
// date: Sept 28, 2026

#pragma once

#include "window/window.h"

#include <raylib.h>

#include <array>
#include <cstddef>
#include <string>
#include <utility>
#include <vector>

namespace xge
{
	class RaylibWindow : public Window
	{
	public:
		// Throws std::runtime_error if raylib cannot start.
		explicit RaylibWindow(const WindowDesc& windowDesc);
		~RaylibWindow() override;

		bool isOpen() const override;
		void close() override;
		std::pair<int, int> position() const override;
		void setPosition(int x, int y) override;
		void setTitle(const std::string& title) override;
		void toggleFullscreen() override;
		std::vector<std::pair<KeyCode, bool>> pollEvents() override;
		Controls controls() override;
		void clear(const std::string& colorName) override;
		void display() override;
		float fit() const override;
		Bitmap capture() override;

	protected:
		void ready(const Shown& shown) override;
		void show(const Shown& shown) override;

	private:
		// <window><scale>: window pixels to one of the game's.
		float scale{ 1.0f };

		bool isOpenFlag{ false };

		// How each key (by raylib's key number) was the last time
		// pollEvents() looked, so it can report only what changed.
		std::array<bool, 512> keyWasDown{};

		// Whether display() has to finish the frame itself - swap the buffers,
		// read the keyboard and window - because
		// this raylib was built with SUPPORT_CUSTOM_FRAME_CONTROL, which makes
		// EndDrawing() do neither. Worked out once, after the first frame.
		bool frameControlChecked{ false };
		bool manualFrameControl{ false };
		Textures<Texture2D> textures{ *this };
		// The texture of its picture, which all that show it share.
		const Texture2D& textureOf(const Shown& shown);
	};
}
