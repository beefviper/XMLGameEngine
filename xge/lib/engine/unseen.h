// unseen.h
// XML Game Engine
// author: beefviper
// date: Dec 27, 2026

#pragma once

#include "engine/engine.h"
#include "game/game.h"
#include "load/xml.h"

#include <functional>
#include <memory>
#include <set>
#include <string>

namespace xge
{
	// A game played with no window and no sound, a step at a time, as fast as
	// it goes: what xgecli's --frames, --playtest and --make-demo and the
	// games' tests all play on. Its keys are pressed on engine(), its mouse
	// and pads are controls(), and pictureNow (window/picture.h) shows it.
	class Unseen
	{
	public:
		explicit Unseen(const std::string& gameFile, XmlBackend backend = XmlDocumentFactory::defaultBackend(), const MapRows& rows = {});
		// `copies` makes others of it, for a computer to try moves on.
		explicit Unseen(GameData written, std::function<std::unique_ptr<Game>()> copies = {});

		Game& game() noexcept { return playing; }
		Engine& engine() noexcept { return machine; }

		void step(float seconds);
		unsigned long steps() const noexcept { return stepsPlayed; }
		double seconds() const noexcept { return secondsPlayed; }

		// Where the mouse is and what the pads do, seen by the next step.
		Controls& controls() noexcept { return at; }

		// The sounds begun since `quiet`.
		const std::set<std::string>& heard() const noexcept { return sounds; }
		void quiet() noexcept { sounds.clear(); }

	private:
		Controls at;
		std::set<std::string> sounds;
		Game playing;
		Engine machine;
		unsigned long stepsPlayed{ 0 };
		double secondsPlayed{ 0.0 };
	};
}
