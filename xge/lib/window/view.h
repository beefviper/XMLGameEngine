// view.h
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#pragma once

#include "game/object.h"

#include <optional>
#include <string_view>
#include <utility>
#include <vector>

namespace xge
{
	class Game;
	class Window;

	// How a map is shown. The game goes on in its flat grid whichever it is:
	// only where things are drawn, and what covers what, is the view's.
	enum class ViewWay
	{
		Above,      // as it is
		Fronts,     // as it is, height going up the screen
		Leaning,    // as it is, height going up and to the right
		Isometric,  // turned to a diamond, two pixels across for one down
		Slanted     // the same, its two ways at different slants
	};

	inline constexpr std::pair<std::string_view, ViewWay> kViewNames[]{
		{ "above", ViewWay::Above }, { "fronts", ViewWay::Fronts }, { "leaning", ViewWay::Leaning },
		{ "isometric", ViewWay::Isometric }, { "slanted", ViewWay::Slanted } };

	// How every game loaded from now on shows its maps, whatever its file
	// says (xgecli --view); none: as the file says.
	std::optional<ViewWay> givenView() noexcept;
	void giveView(std::optional<ViewWay> way) noexcept;

	// Where one tile across, one tile down and one pixel of height go on the
	// screen.
	struct MapView
	{
		Vector2f across{};
		Vector2f down{};
		Vector2f up{};
	};
	MapView viewBy(ViewWay way, Vector2f tile) noexcept;

	// A map's ground under a view: its places on the screen, and back. The
	// middle of the map is where it was.
	class SeenGround
	{
	public:
		SeenGround(const MapView& view, Vector2f tile, Vector2f middle) noexcept;

		Vector2f onScreen(Vector2f place, float height = 0.0f) const noexcept;
		Vector2f onGround(Vector2f screen) const noexcept;

		// Where the top left of a picture goes that stands upright at the
		// place it has on the flat map: its middle over its own place, its
		// foot as far before that as the ground it takes reaches.
		Vector2f standing(Vector2f topLeft, Vector2f size, float height) const noexcept;

		// How near the viewer a place is: the nearer is drawn over the
		// further.
		float nearness(Vector2f place) const noexcept;

	private:
		Vector2f across;  // a pixel of the flat map across, on the screen
		Vector2f down;
		Vector2f up;
		Vector2f middle;
	};

	// The ground of the largest map in play, as the view given shows it;
	// none with no such map, or seen from above as it is.
	std::optional<SeenGround> seenGround(Game& game);

	// One picture of the game: its background, what is drawn still (a paused
	// game behind its pause), then all that is in play, each map in its view.
	void drawGame(Window& window, Game& game);
}
