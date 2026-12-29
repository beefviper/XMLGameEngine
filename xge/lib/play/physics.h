// physics.h
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#pragma once

namespace xge
{
	// How a game's things are moved and their touches found. A game file does
	// not say: it is the program's choice, as its window library is, and what
	// a touch does is the same under each.
	struct Physics
	{
		enum class Method
		{
			Swept,     // one step of the time that passed, each touch found at its moment
			Stepped,   // many small steps, each moving everything a little and looking for what overlaps
			Whole      // the same in whole numbers: adds, shifts and compares
		};
		Method method{ Method::Swept };
		// Stepped and whole: at least so many steps a second. A frame is cut into equal
		// ones, however long it is.
		float rate{ 200.0f };
	};

	// What every game made from now on is played by, unless it is told
	// otherwise (Game::playBy).
	Physics usualPhysics() noexcept;
	void setUsualPhysics(const Physics& physics) noexcept;
}
