// views.h
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#pragma once

#include "game/name.h"
#include "game/types.h"

#include <map>
#include <memory>
#include <optional>
#include <string_view>
#include <utility>
#include <vector>

namespace xge
{
	class Game;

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

	// One <view> of a map: where one tile across, one tile down and one pixel
	// of height go on the screen.
	struct MapView
	{
		Name name{};
		Vector2f across{};
		Vector2f down{};
		Vector2f up{};
		// <position>: the top left of the box its ground fills on the screen;
		// none: its middle stays where it is on the flat map.
		std::optional<Vector2f> position{};
		// <keys method="screen" />: up is up the screen, not along the grid.
		bool keysByScreen{ false };
	};
	MapView viewBy(ViewWay way, Vector2f tile) noexcept;

	// Where a map lies, flat.
	struct MapGround
	{
		Vector2f origin{};
		Vector2f tile{};
		Vector2f tiles{};   // how many across and down
		Vector2f middle() const noexcept { return origin + Vector2f{ tile.x * tiles.x, tile.y * tiles.y } * 0.5f; }
	};

	// A map's ground under a view: its places on the screen, and back.
	class SeenGround
	{
	public:
		SeenGround(const MapView& view, const MapGround& ground) noexcept;

		// On the way from one to the other: 0 the first, 1 the second.
		static SeenGround between(const SeenGround& first, const SeenGround& second, float way) noexcept;

		Vector2f onScreen(Vector2f place, float height = 0.0f) const noexcept;
		Vector2f onGround(Vector2f screen) const noexcept;

		// How far on the screen a step on the flat map goes.
		Vector2f stepOnScreen(Vector2f step) const noexcept { return across * step.x + down * step.y; }

		// The step on the flat map that goes that way on the screen, as long
		// as the one asked for.
		Vector2f stepToward(Vector2f onTheScreen) const noexcept;

		// Where the middle of the foot of a picture goes that stands at the
		// place it has on the flat map: under the middle of the ground it
		// takes, as far before it as that ground reaches.
		Vector2f footOf(Vector2f topLeft, Vector2f size, float height) const noexcept;

		// How near the viewer a place is: the nearer is drawn over the
		// further.
		float nearness(Vector2f place) const noexcept;

		Vector2f upward() const noexcept { return up; }

	private:
		Vector2f across;  // a pixel of the flat map across, on the screen
		Vector2f down;
		Vector2f up;      // where what stands up goes, a pixel of its height
		Vector2f rise;    // and what is off the ground: up too from straight above
		Vector2f middle;  // the map's, flat
		Vector2f shown;   // and on the screen
		Vector2f unmoved(Vector2f screen) const noexcept;
	};

	// Which view each map is seen in, and how far on its way there it is.
	class Views
	{
	public:
		// <switch>: every map that has a view of that name goes to it, or
		// each to its next (by 1) or its previous (by -1), round from the
		// last to the first; over so many seconds.
		void switchTo(Game& game, Name view, int by, float seconds);

		// Back to the first of each: a new game.
		void startAgain() noexcept { shown.clear(); }

		void pass(float seconds) noexcept;

		// The ground of the map in play that says its views (or, by a view
		// given for every game, of the largest one), as it is shown now;
		// none where nothing is shown but as it is.
		std::optional<SeenGround> seen(Game& game) const;

		// The name of the view it is shown in, or is on its way to.
		Name nameNow(Game& game) const;

		// The ground, where keys go by the screen; none where by the grid.
		std::optional<SeenGround> keysBy(Game& game) const;

	private:
		struct Showing
		{
			std::size_t at{};
			std::optional<SeenGround> from{};
			float seconds{};
			float passed{};
		};
		std::map<Name, Showing> shown;   // by the map's name

		struct InPlay;
		static std::optional<InPlay> mapInPlay(Game& game);
		SeenGround groundOf(const InPlay& map) const;
		const MapView* viewOf(const InPlay& map) const;
	};
}
