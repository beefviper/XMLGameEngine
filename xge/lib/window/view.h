// view.h
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#pragma once

#include "game/object.h"
#include "game/views.h"

#include <array>
#include <cstddef>
#include <cstdint>
#include <map>
#include <unordered_map>
#include <vector>

namespace xge
{
	class Game;
	class Resources;
	class Window;

	// A picture laid on the ground of a map as a view shows it, or stood up
	// `tall` pixels with the picture as its top and darker sides below.
	struct LaidPicture
	{
		Bitmap bitmap;
		Vector2f corner;   // its top left, from the whole pixel it is drawn at
	};

	// `size` is the picture's on the flat map, `part` how far into a pixel of
	// the screen its own top left is.
	LaidPicture layPicture(const Bitmap& picture, Vector2f size, const SeenGround& ground, Vector2f part, int tall);

	// The pictures a window has laid under views, each kept while it is shown.
	class LaidPictures
	{
	public:
		// One more frame: those not shown for some are let go of, their
		// pictures drawn in again.
		void begin();

		// The object, whose top left is at `topLeft` on the flat map, off the
		// ground by `height`, showing `picture` that is `size` there.
		void show(Window& window, Resources& resources, const Object& object, PictureId picture, Vector2f topLeft, Vector2f size, float height, const SeenGround& ground);

	private:
		using Key = std::array<std::int64_t, 12>;
		struct Laid
		{
			PictureId picture;
			Vector2f corner;
			std::size_t shown{};
		};
		std::map<Key, Laid> laid;
		std::vector<PictureId> spare;
		std::unordered_map<Name, Name> names;
		std::size_t frame{};
		Object stand{};
	};

	// One picture of the game: its background, what is drawn still (a paused
	// game behind its pause), then all that is in play, a map in its view.
	void drawGame(Window& window, Game& game);
}
