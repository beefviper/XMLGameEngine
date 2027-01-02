// things.h
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#pragma once

#include "game/name.h"
#include "game/object.h"

namespace xge
{
	class Game;

	// <things>: what a bag keeps, shown in the places of a group, in the order
	// of the game file. A place with a picture has the thing's own over it; a
	// text says what the thing is called, and is not shown while it is empty.
	class Things
	{
	public:
		explicit Things(Game& owner) noexcept : game(owner) {}

		// What lies in each place; once a frame.
		void show();

		// A place of <things> with none in it.
		bool isEmpty(const Object& place) const;
		// Whose picture is over that of a place, if any's is.
		Object* shownIn(const Object& place);

		// Whether an object keeps all that its <room> says.
		bool isFull(Name holder) const;

		// While the <chosen> of a place runs: the thing that lies in it, which
		// an <obey deed=""> there is about.
		Object* chosen();
		class Choosing
		{
		public:
			Choosing(Things& of, const Object& place);
			~Choosing() { things.about = {}; }
			Choosing(const Choosing&) = delete;
			Choosing& operator=(const Choosing&) = delete;

		private:
			Things& things;
		};

	private:
		bool isOf(const Object::ThingPlace& place, const Object& thing) const;

		Game& game;
		ObjectId about;
	};
}
