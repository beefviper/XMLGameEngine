// backends.cpp
// XML Game Engine
// author: beefviper
// date: Oct 11, 2026

// Engine's constructor that picks its window and sound libraries by name,
// through the factories (window/window.cpp, audio/audio.cpp). Kept apart from engine/engine.cpp
// so a program built for one library makes its
// window and audio itself and leaves the factories out.

#include "engine/engine.h"

#include <exception>
#include <iostream>

namespace xge
{
	namespace
	{
		// The audio library asked for, or silence if it will not start (no
		// sound device, say): a game is still worth playing without sound.
		std::unique_ptr<Audio> makeAudioOrSilence(Game& game, AudioBackend backend)
		{
			StepClock clock(game.loadSteps());
			std::unique_ptr<Audio> made;
			try
			{
				made = AudioFactory::create(backend);
			}
			catch (const std::exception& error)
			{
				std::cerr << "warning: no sound: " << error.what() << '\n';
				made = std::make_unique<NullAudio>();
			}
			clock.done("start the sound");
			return made;
		}

		std::unique_ptr<Window> makeWindow(Game& game, WindowBackend backend)
		{
			StepClock clock(game.loadSteps());
			std::unique_ptr<Window> made = WindowFactory::create(game.getWindowDesc(), backend);
			clock.done("open the window");
			return made;
		}
	}

	Engine::Engine(Game& gameToRun, WindowBackend backend, AudioBackend audioBackend) :
		Engine(gameToRun, makeWindow(gameToRun, backend), makeAudioOrSilence(gameToRun, audioBackend))
	{
	}
}
