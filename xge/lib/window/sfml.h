// sfml.h
// XML Game Engine
// author: beefviper
// date: Sept 28, 2026

#pragma once

#include "window/window.h"

#include <SFML/System.hpp>
#include <SFML/Window.hpp>
#include <SFML/Graphics.hpp>

#include <memory>
#include <optional>

namespace xge
{
	class SFMLWindow : public Window
	{
	public:
		// Throws std::runtime_error if the window cannot be made.
		explicit SFMLWindow(const WindowDesc& windowDesc);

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
		// The view is drawn at the window's own size, so a thing moves by
		// parts of a game pixel.
		bool onWholePixels() const noexcept override { return false; }

	private:
		sf::RenderWindow window;
		sf::String shownTitle;
		bool fullscreen{ false };
		sf::Vector2u windowedSize;                // to go back to from the whole screen
		std::optional<sf::Vector2i> windowedAt;   // none when it opened on the whole screen
		sf::View view;  // the game's own pixels, placed in the window by fitView

		void fitView();
		float fitNow{ 1.0f };  // window pixels to a game pixel, as fitView left it
		Textures<sf::Texture> textures{ *this };

		// The texture of its picture, which all that show it share.
		const sf::Texture& textureOf(const Shown& shown);

		static KeyCode sfmlKeyToKeyCode(sf::Keyboard::Key key) noexcept;
	};
}
