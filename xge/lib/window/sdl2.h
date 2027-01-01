// sdl2.h
// XML Game Engine
// author: beefviper
// date: Sept 28, 2026

#pragma once

#include "window/window.h"

#include <SDL.h>

#include <array>

namespace xge
{
	class SDL2Window : public Window
	{
	public:
		// Throws std::runtime_error if SDL2 cannot make a window.
		explicit SDL2Window(const WindowDesc& windowDesc);
		~SDL2Window() override;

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
		SDL_Window* window{ nullptr };
		SDL_Renderer* renderer{ nullptr };
		// <window><scale>: window pixels to one of the game's.
		float scale{ 1.0f };
		int gameWidth{ 0 };
		int gameHeight{ 0 };
		bool fullscreen{ false };
		// Fitted to the whole screen by toggleFullscreen: the renderer's
		// logical size is the game's, which SDL letterboxes and scales.
		bool fitted{ false };

		// The pads opened so far (controls()), and whether SDL's game
		// controller part started.
		std::array<SDL_GameController*, padCount> pads{};
		bool padsInitialized{ false };
		bool isOpenFlag{ false };
		// The close button was pressed. isOpen() turns false at once, but
		// nothing is torn down until close() (the destructor), because the
		// frame that read the event is still going to clear and draw.
		bool closeRequested{ false };

		Textures<SDL_Texture*> textures{ *this };
		// The texture of its picture, which all that show it share (none for
		// an empty picture).
		SDL_Texture* textureOf(const Shown& shown);

		static KeyCode sdlKeyToKeyCode(SDL_Keycode key) noexcept;
	};
}
