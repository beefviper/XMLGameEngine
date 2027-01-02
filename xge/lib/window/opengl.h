// opengl.h
// XML Game Engine
// author: beefviper
// date: Oct 1, 2026

#pragma once

#include "window/window.h"

#include <string>
#include <utility>
#include <vector>

struct GLFWwindow;

namespace xge
{
	// GLFW makes the window and reads the keys; each object is a textured
	// rectangle in plain OpenGL 1.1, which every system library exports, so
	// no OpenGL loader is needed.
	class OpenGLWindow : public Window
	{
	public:
		// Throws std::runtime_error if GLFW cannot make a window.
		explicit OpenGLWindow(const WindowDesc& windowDesc);
		~OpenGLWindow() override;

		bool isOpen() const override;
		void close() override;
		std::pair<int, int> position() const override;
		void setPosition(int x, int y) override;
		void setTitle(const std::string& title) override;
		void toggleFullscreen() override;
		std::vector<KeyChange> pollEvents() override;
		Controls controls() override;
		void clear(const std::string& colorName) override;
		void display() override;
		float fit() const override;
		Bitmap capture() override;

	protected:
		void ready(const Shown& shown) override;
		void show(const Shown& shown) override;

	private:
		GLFWwindow* window{ nullptr };
		int width{ 0 };
		int height{ 0 };
		// <window><scale>: window pixels to one of the game's.
		int scale{ 1 };
		int windowedX{ 100 };   // where it goes back to from the whole screen
		int windowedY{ 100 };

		// Keys the GLFW callback has seen since pollEvents() last looked.
		std::vector<KeyChange> pendingKeys;

		Textures<unsigned int> textures{ *this };
		// The texture of its picture, which all that show it share.
		unsigned int textureOf(const Shown& shown);

		static void keyCallback(GLFWwindow* window, int key, int scancode, int action, int mods);
		static void characterCallback(GLFWwindow* window, unsigned int character);

		void setUpProjection() const;
	};
}
