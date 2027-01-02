// object.h
// XML Game Engine
// author: beefviper
// date: Sept 28, 2026

#pragma once

#include "picture/bitmap.h"
#include "picture/outline.h"
#include "game/command.h"
#include "game/condition.h"
#include "game/name.h"
#include "game/types.h"
#include "game/views.h"
#include "game/variables.h"
#include "play/seeing.h"

#include <algorithm>
#include <array>
#include <cstdint>
#include <memory>
#include <limits>
#include <optional>
#include <string>
#include <string_view>
#include <utility>
#include <vector>
#include <map>
#include <ostream>

namespace xge
{
	struct WindowDesc
	{
		std::string name;
		float width{};
		float height{};
		// <scale>: the window is this many times the game's width and
		// height, each of the game's pixels drawn as a square of them. The
		// game itself never sees it: positions, sizes and the mouse are in
		// the game's own pixels.
		int scale{ 1 };
		std::string background;
		std::string fullscreen;
		int framerate{};
	};

	// One <collision> rule about another object, still unparsed. class/object
	// let a rule only respond to a specific kind (or specific instance) of the
	// other object in the pair; empty means "matches anything". Only meaningful
	// for object-object collisions - a screen-edge collision (<collision
	// edge="...">) has no "other object" to filter against.
	struct WrittenCollisionRule
	{
		int line{ 0 }; // of its <collision> tag in the game file; 0 when not known
		std::string filterClass;
		std::string filterObject;

		// unless="class": the rule does not run while the object is at the
		// same moment touching something of that class - "water kills the
		// frog, unless it is also on a log". Empty means no exception.
		std::string unlessClass;

		// through="class": the rule runs only for a touch felt through
		// something of that class (a <knock> through a floor, see
		// CommandExecutor::knock), and a rule without it only for a touch
		// itself. Empty means a touch itself.
		std::string throughClass;

		// sprite="name": the rule only runs while the object running it shows
		// its sprite of that name (see <become>). Empty means whatever it shows.
		std::string whileSprite;

		// side="...": the rule only runs when the object is touched on that
		// side of its own (top, bottom, left, right, horizontal for left or
		// right, vertical for top or bottom). Empty means any side.
		std::string side;

		// hitbox="name", by="name": the rule only runs for a touch made with
		// this object's hitbox of that name, or by the other's (each one
		// worked out where the two meet; see touchesWith). Empty: any part.
		std::string hitbox;
		std::string by;

		// <condition>s, <all>s and <any>s before the commands: the rule only
		// runs while every one holds. Gathered as an <all> (join All); join
		// None means there are none. A <condition> with no class= or object= is
		// about the object running the rule (see nameSelf).
		WrittenCondition check;

		std::vector<WrittenCommand> commands;

		// For a rule that names `other` (the object it touched): every
		// object of the file it can touch, in full (see nameOther). Its
		// commands and test are made and checked at load for each, and kept
		// as made for the first; as it runs, other is the one touched.
		// Empty for a rule that does not name other.
		std::vector<std::string> touchable;

		// A <hears>: about a noise the other made, not a touch.
		bool heard{ false };
	};

	// How an object's shape is tested against others: as its bounding box
	// (Box, the default; a circle as a circle) or by the pixels actually drawn
	// (Pixel) - see play/collision.h.
	enum class CollisionType { Box, Pixel };

	// How a word is entered (an <entry>): typed, with the engine's own
	// keyboard when it is asked for with a pad or the mouse; on that keyboard
	// always; or each letter turned up and down.
	enum class EntryWay { Typed, Panel, Turned };
	inline constexpr std::pair<std::string_view, EntryWay> kEntryMethods[]{ { "panel", EntryWay::Panel }, { "turned", EntryWay::Turned } };
	// How a <menu>'s choices are chosen: by a mark moved among them, each by
	// its number, or one shown at a time.
	enum class MenuWay { Marked, Numbered, Turned };
	inline constexpr std::pair<std::string_view, MenuWay> kMenuNames[]{ { "marked", MenuWay::Marked }, { "numbered", MenuWay::Numbered }, { "turned", MenuWay::Turned } };
	inline constexpr std::pair<std::string_view, EntryWay> kEntryChoices[]{ { "typed", EntryWay::Typed }, { "panel", EntryWay::Panel }, { "turned", EntryWay::Turned } };

	// A <collision edge="...">, as its commands in an edge's list: `count` of
	// them from `first`. A verb refused ends the rule there. With sprite= or
	// unless= it runs only while the object shows that look and is not
	// touching anything of that class, looked at once as the rule comes (as
	// for a rule about another object).
	struct EdgeGuard
	{
		std::size_t first{ 0 };
		std::size_t count{ 0 };
		Name sprite;
		Name unlessClass;
		// Its <condition>s and <any>s, gathered as an <all> (join None when
		// it has none), and what they are made into: it runs only while it holds.
		WrittenCondition writtenCheck;
		std::optional<Condition> check;
		int line{ 0 }; // of its <collision> tag in the game file; 0 when not known
		float unlessShare{}; // CollisionRule::unlessShare
	};

	// One screen edge's rules: their commands in file order, and where each
	// rule is among them (guards). `Command` is a WrittenCommand as written, or
	// the Command it is made into.
	template <typename CommandType>
	struct EdgeRules
	{
		std::vector<CommandType> commands;
		std::vector<EdgeGuard> guards;
	};

	// The four screen edges' rules, by Edge (edges[edgeIndex(Edge::Left)]).
	template <typename CommandType>
	using EdgesRules = std::array<EdgeRules<CommandType>, 4>;

	constexpr std::size_t edgeIndex(Edge edge) noexcept { return static_cast<std::size_t>(edge); }

	// A <hitbox> as written: a "rectangle" (width by height) or a "circle"
	// (radius), its top left x, y from the picture's (each empty text when
	// left out: 0); or "inset", the picture's box pulled in from each side
	// by top, ...: each the most particular of the side's words given
	// (<top>, then <vertical>, then <all>), empty text when none (0).
	struct WrittenHitbox
	{
		std::string name;           // name=: what rules pick it by (empty: none)
		std::string kind;
		WrittenValue width;
		WrittenValue height;
		WrittenValue radius;
		WrittenValue x;
		WrittenValue y;
		WrittenValue top;
		WrittenValue bottom;
		WrittenValue left;
		WrittenValue right;
	};

	// One, worked out: an inset one, or a box (round: a circle filling it)
	// offset from the picture's top left.
	struct Hitbox
	{
		std::string name;
		bool inset{ false };
		float top{ 0.0f };
		float bottom{ 0.0f };
		float left{ 0.0f };
		float right{ 0.0f };
		Vector2f offset{};
		Vector2f size{};
		bool round{ false };
	};

	// How a <lockstep /> group moves.
	enum class March
	{
		Each,    // each by itself, all alike
		Block,   // as one thing, worked out once and looked for as one
		Ripple   // one of it a tick (play/ripple.h)
	};
	inline constexpr std::pair<std::string_view, March> kMarchNames[]{ { "each", March::Each }, { "block", March::Block }, { "ripple", March::Ripple } };

	struct WrittenCollisionData
	{
		bool enabled{ false };
		// <off />, here or in an outer group: on only once <touchable />,
		// <fire> or a <reveal> turns them on.
		bool off{ false };
		bool lockstep{ false };
		March march{ March::Each };
		CollisionType type{ CollisionType::Box };

		// <solid char="*" />s: with type pixel, the characters of a <bitmap>
		// whose pixels touch (a cube's top, not its sides); empty, all of them.
		std::string solid;

		// Its <hitbox>es: what it touches other objects with instead of its
		// picture, any of them a touch. None: the picture.
		std::vector<WrittenHitbox> hitboxes;

		// Each screen edge's <collision edge="..."> rules (addEdgeRule).
		EdgesRules<WrittenCommand> edges;
		// Rules about another object: a <collision> with a class= and/or
		// object= selector, or with no selector at all (matches anything), as
		// against the window's edges above.
		std::vector<WrittenCollisionRule> others;
	};

	// A parsed, ready-to-run version of WrittenCollisionRule.
	struct CollisionRule
	{
		int line{ 0 }; // WrittenCollisionRule::line
		Name filterClass;
		Name filterObject;
		Name unlessClass;
		// How much of it has to be on one of that class to count: the share
		// its own rule about them takes to ride one (CmdRide); 0, any touch.
		float unlessShare{};
		Name throughClass;          // see WrittenCollisionRule

		Name whileSprite;
		std::vector<Edge> sides;           // empty: any side
		Name hitbox;                // see WrittenCollisionRule
		Name by;
		std::optional<Condition> check;    // see WrittenCollisionRule::check
		std::vector<Command> commands;
		// For one naming other: its commands as made for each other thing
		// it can touch (WrittenCollisionRule::touchable), only until the load's
		// checks have seen them.
		std::vector<std::vector<Command>> loadChecks;
		bool heard{ false };               // see WrittenCollisionRule::heard
	};

	struct CollisionData
	{
		// (Whether they are on is the object's Moment::collisionsOn.)
		// Whether it has a <collisions> at all, on or <off />: one without
		// never touches, and as a maze wall is a wall for good.
		bool written{ false };
		int lockstep{ 0 };
		March march{ March::Each };
		CollisionType type{ CollisionType::Box };

		// Each screen edge's rules (see WrittenCollisionData::edges).
		EdgesRules<Command> edges;
		// Rules about another object (see WrittenCollisionData::others).
		std::vector<CollisionRule> others;
		// Its <hitbox>es (Object::hitboxes), an inset one placed on whatever
		// picture shows.
		std::vector<Hitbox> hitboxes;

		friend std::ostream& operator<<(std::ostream& o, CollisionData const& f);
	};

	// One <line> of a sprite drawn from lines: two points, measured in pixels
	// from the sprite's top left, and how it looks.
	struct WrittenLine
	{
		WrittenVector2 from;
		WrittenVector2 to;
		std::string color;           // "" means white
		std::optional<WrittenValue> thickness;  // when written; otherwise 1
	};

	// One <polygon> of a sprite of filled shapes: its corners in order, in
	// pixels from the sprite's top left, and its colour.
	struct WrittenPolygon
	{
		std::vector<WrittenVector2> points;
		std::string color;           // "" means white
	};

	// An object's <sprite>, as written: one shape, a drawing made of <line>s,
	// or a picture written as rows of text.
	// Which of the fields are used depends on `kind` (circle, rectangle, text,
	// image, line, polygon, bitmap or svg).
	struct WrittenOutline;

	// A text's <page>.
	struct WrittenPage
	{
		PageAlign align{ PageAlign::Left };
		PageMethod method{ PageMethod::First };
		std::optional<WrittenValue> width;
		std::optional<WrittenValue> height;
		std::optional<WrittenValue> gap;
		std::optional<WrittenValue> apart;
		std::optional<WrittenValue> rate;
		std::string sound;
	};

	// <filled from="left">: the side a bar fills from.
	enum class FillFrom { Left, Right, Top, Bottom };

	// A <filled> as it is drawn: a share of a picture, and what is shown in
	// its place while its number passes a test, and where it is not filled.
	struct Filling
	{
		struct Paint
		{
			Compare compare{ Compare::Shows };
			WrittenValue against;
			std::optional<Color> color;   // the picture's shape in it
			PictureId picture;            // or this one over the same place
		};
		FillFrom from{ FillFrom::Left };
		WrittenValue value;
		WrittenValue most;
		int steps{ 0 };               // 0: smooth
		std::vector<Paint> whens;
		std::optional<Paint> rest;
		// Of a group, which is filled one after another: which it is, and of
		// how many.
		std::size_t member{ 0 };
		std::size_t members{ 1 };

		// How much of this one is filled when `share` of them all is.
		float ownShare(float share) const noexcept;
	};

	struct WrittenSprite
	{
		std::string kind;

		// <sprite name="...">: what an <animation>'s <frame> calls it. Needed
		// when an object has more than one sprite.
		std::string name;

		std::vector<WrittenLine> lines;  // line: one or more
		std::vector<WrittenPolygon> polygons; // polygon: one or more

		// outline: the one it is, its tile's size in `width` and `height`
		// (given as it is put on its map, see placeOnMap).
		std::vector<WrittenOutline> outline;

		std::vector<std::string> bitmapRows; // bitmap: the <row>s, top to bottom
		// bitmap: each <color char="w">: the character and the name of its
		// color, in the order written (`color` is the '*'s).
		std::vector<std::pair<char, std::string>> bitmapColors;
		// bitmap: real pixels to a character; svg: real pixels to a unit of
		// the drawing; when written.
		std::optional<WrittenValue> scale;

		// svg: the file is `path` (as for an image). The part of the drawing to
		// take, in the drawing's units, is x, y, width and height, all four
		// given or none (then all of it). hide names elements to leave out.
		struct Region
		{
			WrittenValue x;
			WrittenValue y;
			WrittenValue width;
			WrittenValue height;
		};
		std::optional<Region> svgRegion;
		std::vector<std::string> svgHide;

		WrittenValue radius;             // circle
		WrittenValue width;              // rectangle; cell: the size it is made (an item)
		WrittenValue height;             // rectangle; cell
		WrittenValue size;               // text

		// A text: its pieces, in order (see WrittenTextPiece); a <number>
		// that is just an owner.variable stays live (see Object::BoundText).
		std::vector<WrittenTextPiece> text;
		std::optional<WrittenPage> page;
		// Each style its pieces name, as applyStyles found it.
		struct Ink
		{
			std::string style;
			WrittenValue size;       // empty: the text's own, as are the others
			std::string color;
			std::string font;
		};
		std::vector<Ink> inks;

		std::string path;            // image, svg

		// cell: a picture cut from the game's <sheet> called `sheet`, the
		// cell at `column` and `row` (from 1), or with an svgRegion the part
		// it says; drawn `scale` pixels to the
		// sheet's, or (a pack's faces) made `width` by `height` when given.
		std::string sheet;
		WrittenValue column;
		WrittenValue row;

		// tether: the two objects whose middles
		// the line joins, drawn again every frame, and how thick it is
		// (empty text: 1).
		std::string tetherFrom;
		std::string tetherTo;
		WrittenValue thickness;

		std::string flip;            // image: "", "horizontal" or "vertical"
		std::string color;           // "" means white (or the style's)
		std::string font;            // text: a font file, or one of the engine's (readFont); "" means the style's, or the smooth one

		// text and bitmap: style="...", a <style> of the game's <styles>,
		// which gives what the sprite leaves out (see applyStyles).
		std::string style;
		// bitmap: what applyStyles took from the style, the plain color and
		// the characters, which a <become style> swaps for another's.
		bool styleColor{ false };
		std::string styleChars;

		// bitmap: the characters whose pixels a pixel collision touches with,
		// copied from the object's <solid char>s (see markSolid); empty, all.
		std::string solid;

		// A look that moves, a named <animation>: the sprites its <frame>s
		// pick, in order, each shown `interval` seconds (or its own, in
		// `times`), round and round, or through one time (`once`). The fields
		// above are its first frame's. Empty for a still look.
		std::vector<WrittenSprite> frames;
		WrittenValue interval;
		std::vector<WrittenValue> times;
		// Each frame's own <hitbox>es, one list a frame, or none at all when
		// no frame has any: touched with too while that frame shows.
		std::vector<std::vector<WrittenHitbox>> frameHitboxes;
		std::vector<std::vector<WrittenCommand>> frameCommands;   // as WrittenFrames::frameCommands
		bool once{ false };
		bool stepped{ false };   // as WrittenFrames::stepped
		// <then>: the look a once look goes to when it ends (empty, the look
		// before it), and the commands it runs then.
		std::string thenSprite;
		std::vector<WrittenCommand> thenCommands;
	};

	// An <outline> as written: a wall drawn from its edge inward, and the
	// pictures given for its shapes, by their tags.
	struct WrittenOutline
	{
		// A <band>, a <gap> (no color, `clear`) or a <bitmap>'s pattern.
		struct Band
		{
			std::optional<WrittenValue> thickness;   // none: everything still inside
			std::string color;
			bool clear{ false };
			std::vector<WrittenSprite> pattern;      // the one bitmap, for a pattern
		};
		std::string objClass;   // what the wall goes on into; "": its own group
		std::optional<WrittenValue> margin;
		std::optional<WrittenValue> radius;
		std::vector<Band> bands;
		struct Shape
		{
			std::string tag;
			WrittenSprite sprite;
		};
		std::vector<Shape> shapes;
	};

	// An <animation> as written: its name (empty for an object's one
	// animation, a look's name for a look that moves), how long each picture
	// is shown, and the names of the sprites it shows, in order.
	struct WrittenFrames
	{
		std::string name;
		WrittenValue interval;
		std::vector<std::string> frames;
		// Each frame's own <seconds>, one a frame, or none at all when no
		// frame has its own; an empty value is the animation's (see
		// frameTimeGiven).
		std::vector<WrittenValue> times;
		// Each frame's own <hitbox>es, one list a frame, or none at all when
		// no frame has any: touched with too while that frame shows.
		std::vector<std::vector<WrittenHitbox>> frameHitboxes;
		// Each frame's own commands, one list a frame, or none at all when no
		// frame has any: run as the animation moves on to that picture.
		std::vector<std::vector<WrittenCommand>> frameCommands;
		// <once />: plays through one time, not round and round.
		bool once{ false };
		// <stepped />: the object moves only as the picture changes.
		bool stepped{ false };
		// <then sprite="...">: the look it goes to when it ends, and the
		// commands it runs then. Only with once.
		std::string thenSprite;
		std::vector<WrittenCommand> thenCommands;
		// Frames cut from a sheet (<cell>s and runs of <cells>), named for
		// the animation and numbered ("walk.1", "frame.1" for an unnamed
		// one), each also among `frames`: sprites the object gains.
		std::vector<WrittenSprite> cells;
	};

	// A game's <style name="...">: what a <text> (a size and a color) or a
	// <bitmap> (a scale and colors) can take by style="..." instead of saying
	// them. Any may be left out.
	struct WrittenStyle
	{
		std::string name;
		WrittenValue size;               // empty: the style gives no size
		std::string color;           // empty: the style gives no color
		std::string font;            // a text's font, as a sprite's; empty: the style gives none
		// A bitmap's: its <scale> (when written), and its other colors, a
		// character each.
		std::optional<WrittenValue> scale;
		std::vector<std::pair<char, std::string>> bitmapColors;
	};

	// An object's <animation>: the sprites it shows one after the other, each
	// for `interval` seconds, round and round. The frames are the object's own
	// <sprite>s picked out by name, in the order the <frame>s are written.
	struct WrittenAnimation
	{
		WrittenValue interval;
		std::vector<WrittenSprite> frames;
		std::vector<WrittenValue> times;   // as WrittenFrames::times
		std::vector<std::vector<WrittenHitbox>> frameHitboxes;   // as WrittenFrames::frameHitboxes
		std::vector<std::vector<WrittenCommand>> frameCommands;   // as WrittenFrames::frameCommands
		bool once{ false };            // as WrittenFrames::once
		bool stepped{ false };         // as WrittenFrames::stepped
		std::vector<WrittenCommand> thenCommands;   // as WrittenFrames::thenCommands
	};

	// Whether a frame's entry in `times` holds a time of its own, rather
	// than standing for the animation's.
	inline bool frameTimeGiven(const WrittenValue& time)
	{
		return time.kind != WrittenValue::Kind::Expression || !time.text.empty() || time.operations;
	}

	// One of a cell map's <checks> (see WrittenCell::cells): what it asks of the
	// map after something settles, and what it does for each answer. "full"
	// is a row every cell of which holds a loose piece (of the class, when
	// it names one).
	// The ways an <edge> drawn on a tile runs, as bits.
	enum EdgeWays : std::uint8_t
	{
		kEdgeAcross = 1,
		kEdgeDown = 2,
		kEdgeFalling = 4, // down to the right
		kEdgeRising = 8,  // up to the right
	};

	// The cell that way from a cell, counting from 1 ({ 0, 0 } for none): the
	// one so many columns and rows on; on a map with edges, the cell at the
	// far end of the edge drawn from it that way (a way of one step only).
	inline std::pair<int, int> cellThatWay(int columns, int rows, const std::vector<bool>* gaps, const std::vector<std::uint8_t>* edges,
		int column, int row, int across, int down) noexcept
	{
		const auto inside = [&](int c, int r) { return c >= 1 && r >= 1 && c <= columns && r <= rows; };
		const auto tile = [&](int c, int r) { return static_cast<std::size_t>((r - 1) * columns + (c - 1)); };
		const auto isCell = [&](int c, int r) { return inside(c, r) && (!gaps || !(*gaps)[tile(c, r)]); };
		if (!edges)
		{
			if (!isCell(column + across, row + down)) { return { 0, 0 }; }
			return { column + across, row + down };
		}
		if ((across == 0 && down == 0) || across < -1 || across > 1 || down < -1 || down > 1) { return { 0, 0 }; }
		const std::uint8_t way = down == 0 ? kEdgeAcross : across == 0 ? kEdgeDown : across == down ? kEdgeFalling : kEdgeRising;
		int c = column + across;
		int r = row + down;
		bool crossed = false;
		while (inside(c, r) && ((*edges)[tile(c, r)] & way) != 0)
		{
			c += across;
			r += down;
			crossed = true;
		}
		if (!crossed || !isCell(c, r)) { return { 0, 0 }; }
		return { c, r };
	}

	struct WrittenCheck
	{
		std::string kind;
		std::string objClass;
		std::vector<WrittenCommand> commands;
		// A <line>'s <atleast>: how many alike in a row; a <connects>', how
		// many alike each beside the next (0: it joins two edges instead).
		int count{ 0 };
		// <straight />: across and down only, no slants.
		bool straight{ false };
		// <alike variable="hue" />: alike by that variable's value, not by group.
		std::string alike;
		// A <connects>: the edges its chain joins.
		Edge from{ Edge::Top };
		Edge to{ Edge::Bottom };
		// A <line>'s <moved />: only a line through the cell a piece was
		// just put in or moved to.
		bool moved{ false };
		// A <line>'s <take />: whoever makes it takes one of the other side's
		// pieces before the turn passes.
		bool take{ false };
		// <take><spare /></take>: not a piece standing in such a line, unless
		// every piece of its side does.
		bool spare{ false };
	};

	// A map's <view>: by a method, or by its three pairs of numbers.
	struct WrittenMapView
	{
		std::string name;
		std::optional<ViewWay> way;
		WrittenVector2 across;
		WrittenVector2 down;
		WrittenVector2 up;
		std::optional<WrittenVector2> position;
		bool keysByScreen{ false };
	};

	// Where a cell of a group laid out in <columns> and <rows> goes. Its slot
	// is as big as its row's sprite, the slots of a row follow one another
	// left to right with a gap before each, and the rows follow one another
	// down the same way (see load/expr::layOutCells). A cell whose own sprite
	// is another size sits in the middle of its slot.
	struct WrittenCell
	{
		int column{ 0 };             // from 1; 0 for anything that is not a cell
		int row{ 0 };                // from 1
		std::string columnName;      // <columns name=>: what its column is also called (an item's rank)
		std::string rowName;         // <rows name=>: what its row is also called (an item's suit)
		WrittenSprite slot;              // its row's sprite, as the row first shows it
		WrittenValue gapBefore;          // the gap before its column, in its row (0 in column 1)
		WrittenValue gapAbove;           // the gap above its row (0 in row 1)
		WrittenValue drop;               // how much lower each column is than the one before it (<slope>; empty: 0)

		// A place on a <map> (load/xml's readMap), when mapColumn is above 0:
		// the map's name, the tile's column and row counting from 1, how many
		// columns and rows the map has, and the size of a tile. The object
		// sits in the middle of its tile (load/expr::layOutCells), measured
		// from the map's <position>, which is the object's own.
		std::string map;
		int mapColumn{ 0 };
		int mapRow{ 0 };
		// between="right" or "down": it starts half a tile on from its tile,
		// between it and the next, as the mouse of Crumbs does.
		enum class Between { None, Right, Down };
		Between between{ Between::None };
		int mapColumns{ 0 };
		int mapRows{ 0 };
		WrittenValue tileWidth;
		WrittenValue tileHeight;

		// On a map with <cells />: its pieces move a cell at a time, a move
		// that is refused is a touch, and what the map asks after something
		// settles on it (its <checks>). Every piece of the map carries them.
		bool cells{ false };
		std::vector<WrittenCheck> checks;
		// A cell of several tiles: how many, and whether they run across
		// (else down). The tile above is then the whole cell.
		int stack{ 1 };
		bool stackAcross{ false };
		// <cells><hex />: rows each half a tile further right.
		bool hex{ false };
		// <cells><gap char>: the map's tiles that are no cell (see WrittenMap).
		std::shared_ptr<const std::vector<bool>> gaps;
		// <cells><edge char>: the ways each tile joins cells (see WrittenMap).
		std::shared_ptr<const std::vector<std::uint8_t>> edges;
		// Its <view>s (see WrittenMapView).
		std::shared_ptr<const std::vector<WrittenMapView>> views;

		// The character of the map's rows that picked it ('\0' for none).
		char character{};
	};

	// One <wall class="wall" sprite="normal" /> of a <maze>: the objects of
	// that class on the map stop the walker, while it shows that look (any
	// look, when sprite is empty).
	struct MazeWall
	{
		Name objClass;
		Name sprite;
	};

	// A <slow class="tunnel">0.5</slow> of a <maze>: on a tile holding
	// something of that class, the walker goes at that share of its speed.
	struct MazeSlow
	{
		Name objClass;
		float share{ 1.0f };
	};

	// An object's <maze map="maze">: the <map> whose tiles it walks ("" for
	// an object that walks none), what is a wall to it, and where it goes
	// slower. See play/maze.h.
	struct WrittenMaze
	{
		std::string map;
		std::vector<MazeWall> walls;
		std::vector<MazeSlow> slows{};
		std::vector<Name> ladders{};
		std::vector<Name> stands{};
		std::optional<WrittenValue> falling{};
	};

	// What a holder <accepts> on top (<condition>s on the arriving member,
	// total="count" <equal>1 for one at a time), and what may start it
	// when it is empty (<empty>'s <condition>s; none: anything). A holder
	// with no <accepts> takes nothing but what is put back on it.
	struct HolderRule
	{
		bool given{ false };
		bool one{ false };
		// <follow />: a trick. Any item leads (the first on the empty
		// holder); after it, an item of the suit led, unless the hand laying
		// holds none. <breaks>: suits that may not lead until one has been
		// laid on the holder since the items were gathered, unless the hand
		// holds nothing else. <trumps>: an item of these suits beats every
		// item of the others, whatever was led.
		// trickBy: the variable followed, as written.
		bool follow{ false };
		Name trickBy;
		std::vector<Name> breaks;
		std::vector<Name> trumps;
		// <accepts> of a <holds>: rules on the arriving member's variable.
		// `kind` compares it with `amount`, or, `top`, with the top one's
		// `topVariable` (empty: the same variable) plus `amount`
		// (<equal>top.rank - 1</equal>). Total: what is laid at once, that
		// variable added up, is `amount`. `rules` hold while something is
		// held, `emptyRules` (<empty>) for the first.
		struct VarRule
		{
			enum class Kind { Equal, Unequal, Above, Below, AtLeast, AtMost, Total };
			Kind kind{ Kind::Equal };
			Name variable;
			float amount{};
			bool top{ false };
			Name topVariable;
		};
		std::vector<VarRule> rules;
		std::vector<VarRule> emptyRules;
		// <any>: at least one of these holds too. <wild variable=>: what
		// keeps all of `wildRules` goes on anything, and the holder then
		// waits for a call: the one who laid it names a value of
		// `wildVariable` (from 1), which its top then counts as.
		std::vector<VarRule> anyRules;
		std::vector<VarRule> wildRules;
		Name wildVariable;
		// A trick's <opens>: what leads the first trick since the items were
		// gathered (the hand holding it leads it); its <first>: what goes on
		// that trick while the hand holds anything else that may.
		std::vector<VarRule> opens;
		std::vector<VarRule> firstRules;
	};

	// A held member (an item; see load/expr.cpp): the worths it may count
	// for, lowest first, and the holder it starts in.
	struct ItemOf
	{
		Name startHolder;
		std::vector<float> worths;
	};

	// <patterns name="poker">: what a holder's items may make, the lowest
	// first; a holder with <score patterns="poker"> is scored by them. Each
	// <pattern> is one or more parts that must all hold among the items
	// scored: <alike variable>N (N items with one value of the variable;
	// two <alike>s of one variable, two values) and <run variable>N (N
	// values in a row; by worth, an item counting any of its worths).
	struct WrittenPatterns
	{
		enum class Part { Alike, Run };
		struct Pattern
		{
			std::string name;
			std::vector<std::pair<Part, int>> parts;
			std::vector<std::string> by;    // each part's variable=, as written
		};
		std::string name;
		std::vector<Pattern> patterns;
	};

	// A <patterns> set as played, its names held as Names.
	struct Patterns
	{
		using Part = WrittenPatterns::Part;
		struct Pattern
		{
			Name name;
			std::vector<std::pair<Part, int>> parts;
			std::vector<Name> by;   // each part's variable=
		};
		Name name;
		std::vector<Pattern> patterns;
	};

	// A <particle> as written (play/particles.h): each number, where it is a
	// <random>, drawn by each particle for itself.
	struct WrittenParticle
	{
		std::string name;
		std::string objClass;
		int line{ 0 };
		std::optional<WrittenValue> count;
		WrittenValue life;
		std::optional<WrittenValue> speed;
		std::optional<WrittenValue> spread;
		std::optional<WrittenValue> accelerationX;
		std::optional<WrittenValue> accelerationY;
		std::optional<WrittenValue> drag;
		std::vector<std::string> colors;
		std::vector<WrittenValue> sizes;
		std::vector<WrittenValue> opacities;
		std::optional<WrittenSprite> sprite;
		int pieces{ 0 };
		std::optional<int> most;
	};

	struct WrittenObject
	{
		std::string name;
		int line{ 0 }; // of its tag (a member: its group's) in the game file; 0 when not known
		std::string objClass;

		// What the object looks like: its only <sprite>, or, when it has an
		// <animation>, the first frame (the one it starts on).
		WrittenSprite sprite;
		bool hasAnimation{ false };
		WrittenAnimation animation;

		// An object's looks: its <sprite>s, each named, when it has more than
		// one and no animation (sprite is the first). Empty otherwise.
		std::vector<WrittenSprite> looks;
		bool isVisible{ true };

		// <hidden />: in play, moving and colliding, but never drawn
		// (an exit, a trigger zone).
		bool isDrawn{ true };

		// <exists>false</exists>: written, so rules and spawns can name it,
		// but not in the game until a <spawn> makes one (Object::exists).
		bool exists{ true };

		// <surface>: it is ground, which may slow or grip what is on it.
		bool hasSurface{ false };

		// <most>: how many spawned of it can exist at once (0: no limit).
		int most{ 0 };
		int shifts{ 1 };   // its Kind::shifts
		WrittenVector2 writtenPosition;
		WrittenVector2 writtenVelocity;
		// Each of these only when written.
		std::optional<WrittenVector2> writtenAcceleration;
		std::optional<WrittenValue> writtenHeading;
		std::optional<WrittenVector2> writtenPivot;  // the point of the picture its heading turns about
		std::optional<WrittenValue> writtenDrag;
		std::optional<WrittenValue> writtenFriction;
		std::optional<WrittenValue> writtenMass;
		// <surface>: the drag and grip it gives as ground (hasSurface,
		// above), each if written.
		std::optional<WrittenValue> writtenSurfaceDrag;
		std::optional<WrittenValue> writtenSurfaceGrip;
		// <flow>, in a <surface>, an <air> or a <water>: how fast that goes.
		std::optional<WrittenVector2> writtenFlow;
		// <air> or <water>: something to be in, and its <drag> if written.
		bool hasAir{ false };
		bool hasWater{ false };
		std::optional<WrittenValue> writtenFluidDrag;
		// <gravity>: the pull on what is inside it.
		std::optional<WrittenVector2> writtenGravity;
		// <density>: how heavy it is for its size, water being 1.
		std::optional<WrittenValue> writtenDensity;
		// Under a map's <view>: <tall>, how high it stands up, its picture the
		// top; <lies />, its picture is flat on the ground; <flat />, the view
		// leaves it where it is.
		std::optional<WrittenValue> writtenTall;
		bool lies{ false };
		bool flat{ false };
		// <sprite view=>: its look of that name ("": its one) under that view.
		struct SpriteByView
		{
			std::string view;
			WrittenSprite sprite;
		};
		std::vector<SpriteByView> spritesByView;
		// <body>: it stacks, topples and hangs with the others (play/solver.h);
		// <upright />: it never turns; its <bounce> if written.
		bool hasBody{ false };
		bool upright{ false };
		std::optional<WrittenValue> writtenBodyBounce;
		// <tie from= to=>: what it is instead of a thing with a picture: a
		// pin, rod, spring or rope between two bodies, drawn as a tether is.
		struct WrittenTie
		{
			std::string kind;
			std::optional<WrittenVector2> from;   // where on each, from its middle
			std::optional<WrittenVector2> to;
			std::optional<WrittenValue> length;
			std::optional<WrittenValue> links;
			std::optional<WrittenValue> bounces;
			std::optional<WrittenValue> fade;
			std::optional<WrittenValue> holds;
		};
		std::optional<WrittenTie> tie;
		// <pull object="sun">strength</pull>s: what pulls it, and how hard.
		std::vector<std::pair<std::string, WrittenValue>> writtenPulls;
		// <seek object="ship">degrees</seek>: what it turns toward, and how
		// fast; seekTarget empty for none.
		std::string seekTarget;
		WrittenValue writtenSeek;
		// <light>radius</light>, only when written.
		std::optional<WrittenValue> writtenLight;
		// <sight>: how wide and how far it sees, each only when written, the
		// classes it does not see through and the color its cone is drawn in.
		bool hasSight{ false };
		std::optional<WrittenValue> writtenAngle;
		std::optional<WrittenValue> writtenReach;
		std::vector<std::string> sightPast;
		SightWay sightWay{ SightWay::Line };
		std::optional<WrittenValue> writtenSightTile;
		std::string sightColor;
		// <light>'s <past class>es: what its light does not shine through.
		std::vector<std::string> lightPast;
		SightWay lightWay{ SightWay::Line };
		std::optional<WrittenValue> writtenLightTile;
		// Its <angle>, <color> and <flicker>, each only when written.
		std::optional<WrittenValue> writtenLightAngle;
		std::string lightColor;
		std::optional<WrittenValue> writtenFlicker;
		// Its <stream>: how many of which <particle> a second.
		struct WrittenStream
		{
			std::string particle;
			WrittenValue rate;
			bool across{ false };
			bool under{ false };
		};
		std::optional<WrittenStream> stream;
		// <opacity>, only when written.
		std::optional<WrittenValue> writtenOpacity;
		// <filled>: how much of its picture is drawn, a bar.
		struct WrittenFilled
		{
			FillFrom from{ FillFrom::Left };
			WrittenValue value;
			WrittenValue most;
			int steps{ 0 };          // 0: smooth
			// What a part of it shows: a color, or a picture. A <when>'s holds
			// while the value passes its test; the <rest> has none.
			struct Paint
			{
				WrittenCondition::Test test{ WrittenCondition::Test::Shows };
				WrittenValue against;
				std::string color;
				std::optional<WrittenSprite> picture;
			};
			std::vector<Paint> whens;
			std::optional<Paint> rest;
		};
		std::optional<WrittenFilled> filled;
		// Of its group, all filled as one bar: which it is, and of how many.
		std::size_t filledMember{ 0 };
		std::size_t filledMembers{ 1 };
		// <dark>unlit</dark> or <dark>unseen</dark>; "" for neither.
		std::string dark;
		// <altitude> with its <start>, <rise>, <fall> and <bounce>, each
		// optional; only when hasAltitude.
		bool hasAltitude{ false };
		WrittenValue writtenAltitude;
		WrittenValue writtenRise;
		WrittenValue writtenFall;
		WrittenValue writtenAltitudeBounce;
		// <shadow object="ball" />: what it is the shadow of; "" for nothing.
		std::string shadowOf;
		std::string facing;          // "" when the object has no <facing>
		// <poses>: the look for each way it can be moving, by the pose's
		// name (standing, walking, skidding, rising, falling); empty for none.
		std::map<std::string, std::string> poses;
		// <joins>: on a cell map, the look for where the piece it is joined
		// to lies (alone, left, right, up, down); empty for none.
		std::map<std::string, std::string> joins;
		// <mirror>left</mirror>: going that way, its pictures are drawn
		// flipped left to right; "" for never.
		std::string mirror;
		// <grip>: how much of the way to what its moves ask for its velocity
		// goes each frame, only when written; otherwise 1, all of it.
		std::optional<WrittenValue> writtenGrip;

		// Every number of its motion, light and altitude that was written
		// (not its pulls' or its variables', which go with a name, nor its
		// pictures' or commands'): what a copy's name and a scene's names
		// are looked for in.
		template <typename Visit> void forEachValue(Visit&& visit)
		{
			for (WrittenValue* each : { &writtenPosition.x, &writtenPosition.y, &writtenVelocity.x, &writtenVelocity.y, &writtenSeek, &writtenAltitude, &writtenRise, &writtenFall, &writtenAltitudeBounce })
			{
				visit(*each);
			}
			for (std::optional<WrittenVector2>* each : { &writtenAcceleration, &writtenPivot, &writtenFlow, &writtenGravity })
			{
				if (*each) { visit((*each)->x); visit((*each)->y); }
			}
			if (stream) { visit(stream->rate); }
			if (filled)
			{
				visit(filled->value);
				visit(filled->most);
				for (WrittenFilled::Paint& each : filled->whens) { visit(each.against); }
			}
			if (room) { visit(*room); }
			if (dial) { for (WrittenValue* each : { &dial->min, &dial->max, &dial->step }) { visit(*each); } }
			for (std::optional<WrittenValue>* each : { &writtenHeading, &writtenDrag, &writtenFriction, &writtenMass, &writtenSurfaceDrag, &writtenSurfaceGrip, &writtenFluidDrag, &writtenDensity, &writtenTall, &writtenBodyBounce, &writtenLight, &writtenLightAngle, &writtenFlicker, &writtenOpacity, &writtenAngle, &writtenReach, &writtenGrip })
			{
				if (*each) { visit(**each); }
			}
			if (!tie) { return; }
			for (std::optional<WrittenVector2>* each : { &tie->from, &tie->to })
			{
				if (*each) { visit((*each)->x); visit((*each)->y); }
			}
			for (std::optional<WrittenValue>* each : { &tie->length, &tie->links, &tie->bounces, &tie->fade, &tie->holds })
			{
				if (*each) { visit(**each); }
			}
		}
		// <moves>: on a map with <cells />, the moves a piece of a board
		// game may make when <place>d (see Object::MoveSet); a set with a
		// sprite= is the one for that look, the one without for the others.
		struct WrittenPieceMove
		{
			bool jump{ false };
			bool leap{ false };     // <leap>: over any piece, taking nothing
			bool slide{ false };    // <slide>: on along the way until blocked
			bool fly{ false };      // <fly>: to any empty cell of the map
			int flyAtMost{};        // ...only while its class has at most this many on the map (0: always)
			std::string objClass;   // a jump's: what it may go over; a step's or slide's: what it may take
			int x{};
			int y{};
		};
		struct WrittenMoveSet
		{
			std::string sprite;
			bool forced{ false };
			std::vector<WrittenPieceMove> moves;
			std::string promote;    // <promote sprite=>: the look it takes...
			int promoteRow{};       // ...on reaching this row
			struct WrittenFlank
			{
				std::string objClass;   // what it traps in a line
				bool straight{ false }; // across and down only
			};
			std::vector<WrittenFlank> flanks;   // <flank>: a new piece is <put> where it traps
			bool fall{ false };             // <fall />: a piece put drops down its column
			std::vector<std::string> on;    // <on class>: a piece put goes only on one of these, in its place
			std::string closeClass;          // <close class object>: a put walling in a piece of closeClass...
			std::string closeObject;         // ...puts a copy of closeObject in its cell
			std::string toward;              // <toward class>: where the pieces are going
			int supply{};                    // <supply>: put this many before any moves (0: no such phase)
			// <route>, <steps>, <hit> (see Object::Route): its cells in order,
			// a whole cell counting from 1 each.
			std::vector<std::pair<int, int>> route;
			bool routeStart{ false };
			bool routeEnd{ false };
			int home{};
			std::string steps;
			std::string stepsInto;
			std::vector<std::string> hits;
		};
		std::vector<WrittenMoveSet> moveSets;
		// <marks>: on a picker, the pieces it shows on a map of cells for
		// what it holds and can do (see Object::MarkSet); a set with a
		// sprite= while it shows that look, the one without always.
		struct WrittenMark
		{
			std::string kind;       // held, moves, movable, put, last
			std::string object;     // what is put in each cell marked
			std::string objClass;   // movable, put: whose pieces
			std::string variable;   // only while this is not 0 ("" always)
		};
		struct WrittenMarkSet
		{
			std::string sprite;
			std::vector<WrittenMark> marks;
		};
		std::vector<WrittenMarkSet> markSets;
		// <holds>: a place that holds members of a class (Object::Holder), as written.
		struct WrittenHolder
		{
			bool is{ false };
			WrittenValue spreadX;           // <spread>: each item on from the one below (empty text: 0)
			WrittenValue spreadY;
			WrittenValue lookSpreadX;       // <spread sprite>: each item showing that look instead
			WrittenValue lookSpreadY;
			WrittenValue startCount;        // <starts>: what it is sent at the start (empty text: none)
			WrittenValue startMore;         // a group's: each holder after the first, this many more
			bool startShuffled{ false }; // <starts> > <order group><random />: what starts in it is shuffled
			std::string pickedInto;     // <picked><send into>N: picking from it sends that many there (none: into the hand's own holder)
			std::optional<WrittenValue> pickedSends;
			std::string emptyFrom;      // <picked><empty><send from>: picking from it empty brings that holder's back
			bool emptyRandom{ false };  // <empty><order><random /></order>: put back in random order, not turned over
			WrittenValue emptyLeave;        // <empty><send><leave>: that many of the top items stay (empty text: none)
			WrittenValue spreadWidth;       // <spread><width>: the spread is never wider (empty text: no limit)
			int spreadMost{};           // <spread><most>: only the top that many spread, the rest square under them (0: all)
			std::string spreadMostName; // <spread><most> naming a variable instead
			bool carry{ false };        // <carry />: a face-up item can be taken with all above it
			WrittenValue lift;              // <lift>: the item a hand points at, lifted out of the fan by that much (empty text: none)
			bool selecting{ false };    // <selecting>: its items may be selected
			std::string selectFrom;     // <selecting from=>: only while it shows that look (empty: always)
			int selectMost{};           // <selecting><most>: how many at once (0: any number)
			WrittenValue selectLift;        // <selecting><lift>: a selected item lifted out of the fan by that much
			bool hasPoints{ false };    // <counts>: what its face-up items add up to
			WrittenValue pointsMost;        // <counts><atmost>: highs only while the total stays at most this (empty text: no limit)
			std::string score;          // <score patterns=>: scored by those patterns (empty: not scored)
			std::string scoreWith;      // <score><with object=>: with that holder's items too
			int scoreFull{};            // <with><full>: that holder holds this many when all are dealt (0: as it is)
			int scoreBest{};            // <score><best>: the best this many of the items (0: all)
			std::string melds;          // <score patterns=><melds />: its items laid out in groups that make those patterns (empty: none)
			int meldsBest{};            // <score><best> with <melds />: the best this many of the items (0: all)
			std::string meldsOnto;      // <score><onto object>: the holder whose melds its items left over lay off onto (empty: none)
			HolderRule takes;
			// <holds class sprite>: the class it holds, as written, and the
			// looks its words name: the look laid members show (none: each
			// keeps its own), the one a second <spread> is for, and
			// <top sprite>'s, which a member left on top turns to.
			std::string holdsClass;
			std::string holdsSprite;
			std::string spreadSprite;
			std::string topSprite;
			std::string pickedSound;    // <picked><play sound>: sounded when picking from it sends
			std::vector<std::string> orderBy; // <order><by variable>s: kept in order by these, the first first
			std::string counts;         // <counts variable>: the holder's own variable of that name, its face-up members' added
		};
		WrittenHolder holder;
		// <owns object=>: the holder of its own (a player's items), as
		// written.
		// <turns sprite=> on a group: its members take turns, in order,
		// the first first; one off its turn shows that look (none: as it
		// is). <think> on a member: the computer plays it.
		bool takesTurns{ false };
		std::string turnsSprite;
		std::vector<WrittenCommand> think;
		bool hand{ false };             // a picker of a held class: points at holders and carries what it picks (Object::Hand)
		std::string handHolder;         // <owns object=>: its own holder (items held by a player)
		std::string ownsClass;          // <owns class=>: the pieces a player of a board game moves
		int handSeat{};                 // its seat, a players group member's number: which player, for a trick's `winner` (0 none)
		int handTeam{};                 // <team>: the side it plays for, partners alike (0 none)
		int handHolds{ 1 };             // <pick><most>: from how many holders it may hold one at once
		ItemOf item;                    // a held member's worths and start (empty for anything else)
		bool held{ false };
		WrittenMaze maze;                // <maze>: the map it walks, if any
		// <shape>: on a cell map, the cells it fills, a <row> of characters
		// each, top to bottom; and the object of the map each character
		// picks, by its name. A character nothing picks is an empty cell.
		// Empty for an object that is no shape.
		std::vector<std::string> shapeRows;
		std::map<char, std::string> shapePieces;
		// <chain object="body" />: on a map with <cells />, the pieces of
		// that name or group behind it follow its trail (empty for none).
		std::string chain;
		// <trail object="line" />: on a map with <cells />, each cell it
		// steps out of and leaves empty gets a copy of that piece.
		std::string trail;
		// <field>: its picture is a field claimed by drawing lines across
		// it; the colours of what is claimed, of the lines and of a line
		// being drawn (empty for none).
		struct WrittenField
		{
			std::string claimed;
			std::string lines;
			std::string drawing;
			std::string fuse;
		};
		std::optional<WrittenField> field;
		// <rides object="field">: it keeps to that field's lines; with
		// <draws />, it may leave them across the open part, drawing.
		struct WrittenRider
		{
			std::string field;
			bool draws{ false };
			std::optional<WrittenValue> fuse;
		};
		std::optional<WrittenRider> rider;
		// <entry>: a word typed by a person.
		struct WrittenEntry
		{
			EntryWay way{ EntryWay::Typed };
			std::optional<WrittenValue> most;
			bool letters{ false };
			bool capitals{ false };
			bool digits{ false };
			bool spaces{ false };
			std::string keyboardStyle;
			std::optional<WrittenValue> x;
			std::optional<WrittenValue> y;
		};
		std::optional<WrittenEntry> entry;
		// <menu>, on a group: its members are choices. Read, it is an object
		// of the group's name, and each member says which choice it is.
		struct WrittenMenu
		{
			MenuWay way{ MenuWay::Marked };
			std::string style;       // <marked>: how the marked one looks
			std::string sprite;
			std::string sound;
			std::string pointer;     // <pointer object>
			bool dials{ false };     // one of them has a <dial>
		};
		std::optional<WrittenMenu> menu;
		std::size_t choice{ 0 };     // of its group's menu, from 1; 0 for none
		// <things holder="bag">: shows one of the things kept there, in its
		// place among those of its group.
		struct WrittenThings
		{
			std::string holder;      // or <here />: those the scene played shows
			bool here{ false };
			std::string objClass;
			bool alike{ false };     // those called alike share a place
		};
		std::optional<WrittenThings> things;
		std::optional<WrittenValue> room;    // <room>: the most things it keeps
		// <dial>: a number a choice steps.
		struct WrittenDial
		{
			std::string variable;
			WrittenValue min;
			WrittenValue max;
			WrittenValue step{ WrittenValue::expression("1") };
		};
		std::optional<WrittenDial> dial;
		// <sway>: turning back and forth about its pivot by itself.
		struct WrittenSway
		{
			WrittenValue degrees;
			WrittenValue seconds;
		};
		std::optional<WrittenSway> sway;
		// <words>: the <word>s it may hold, one drawn as it comes into play,
		// or the <list> they are in; neither: it holds what it is given.
		struct WrittenWords
		{
			std::vector<std::string> words;
			std::string list;
		};
		std::optional<WrittenWords> words;
		std::vector<std::string> answersTo; // <called>: its <word>s
		std::string listed;              // and its <content>
		std::vector<WrittenTimer> timers;
		WrittenCollisionData writtenCollisionData;
		std::map<std::string, std::vector<WrittenCommand>> action;
		std::map<std::string, WrittenValue> variable;

		// The <group> this object is a member of, or empty for a plain
		// <object>. A group is written once in the file and read as one
		// WrittenObject per member (see load/xml.cpp), so from here on a member
		// is an ordinary object that also remembers which group it came from.
		std::string groupName;
		// Its group's number, the same for all its members (see Kind); 0
		// for a plain <object>, which is a kind of its own.
		int kind{ 0 };
		// The groups around that group, outermost first, when groups are
		// written inside one another; each of their names means this object too.
		std::vector<std::string> outerGroups;

		// Whether `group` is this object's group or one around it.
		bool inGroup(const std::string& group) const
		{
			return !group.empty() && (groupName == group || std::find(outerGroups.begin(), outerGroups.end(), group) != outerGroups.end());
		}

		// Whether `name` names it: its own name, or a group it is in.
		bool named(const std::string& wanted) const { return name == wanted || inGroup(wanted); }

		// Where it goes in its group's <columns> and <rows>, when it is a cell.
		WrittenCell cell;

		// A cell's sheet <cell>s that leave out a column or a row take the
		// cell's own (a pack's faces are a sheet's grid): its sprite, looks
		// and animation frames. Made once the cell knows its place.
		void takeOwnCell()
		{
			const auto own = [&](WrittenSprite& each)
			{
				if (each.kind != "cell" || each.svgRegion) { return; }
				const auto unset = [](const WrittenValue& value) { return value.kind == WrittenValue::Kind::Expression && value.text.empty(); };
				if (unset(each.column)) { each.column = WrittenValue::expression(std::to_string(cell.column)); }
				if (unset(each.row)) { each.row = WrittenValue::expression(std::to_string(cell.row)); }
			};
			own(sprite);
			for (WrittenSprite& look : looks) { own(look); }
			for (WrittenSprite& frame : animation.frames) { own(frame); }
		}

		// A cell's row and column are variables of its own, `row` and
		// `column`, and the same under the names its group gives them
		// (<rows name="suit">). Returns a name its group gives that it has
		// a variable of already (none: empty), which it keeps.
		std::string numberCell()
		{
			std::string clash;
			for (const auto& [called, number] : { std::pair{ std::string("row"), cell.row }, std::pair{ std::string("column"), cell.column },
				std::pair{ cell.rowName, cell.row }, std::pair{ cell.columnName, cell.column } })
			{
				if (called.empty() || variable.count(called)) { if (!called.empty() && called != "row" && called != "column" && clash.empty()) { clash = called; } continue; }
				variable[called] = WrittenValue::expression(std::to_string(number));
			}
			return clash;
		}

		// Who owns it: empty for one of the game's own <objects>; the state's
		// name for one of a state's; and that and the scene's path
		// (playing.room1) for one of a scene's. Set when the states and
		// scenes are laid out (game/scenes.h), never read from the file.
		std::string ownerState;
		std::string ownerScene;
	};

	// Where a maze walker is headed (see play/maze.h): what its last <go>, <hunt>
	// or <wander> said, and the tile it last chose its way at, so that it
	// chooses once a tile.
	struct Walk
	{
		enum class Mode { None, Go, Hunt, Wander };
		Mode mode{ Mode::None };
		float speed{};

		// <go>: the way it turns at the first gap, and keeps going.
		Direction wish{ Direction::Up };

		// <hunt>: what it is after, and how its target is found from that.
		CmdHunt hunt;

		// The tile it last chose at, and the way it was going then: a way
		// changed by anything else (a <reverse />) lets it choose again.
		int chosenColumn{ -1 };
		int chosenRow{ -1 };
		bool chose{ false };
		Direction going{ Direction::Up };

		// How many <go>, <hunt> and <wander>s it has been given: a field's
		// rider heeds a new one where it is (play/fields.cpp).
		int orders{ 0 };
	};

	// A maze walker (<maze>): the map it walks, what stops it, what slows
	// it, and where it is headed now: what its last <go>, <hunt> or
	// <wander> said. It keeps to the middle of a lane, stops at a wall and
	// turns only where there is a gap; a reset stops it. A part
	// (Parts::mazes), for an object written with <maze>. See play/maze.h.
	struct Maze
	{
		Name map;
		std::vector<MazeWall> walls;
		std::vector<MazeSlow> slows;
		// <ladder class>es make the maze upright, seen from the side: the
		// walker goes up only on a ladder and falls, `falling` fast, where
		// no wall, ladder or <stand class> holds it up. See play/maze.h.
		std::vector<Name> ladders;
		std::vector<Name> stands;
		float falling{};
		Walk walk;
	};

	// What held keys drive, each by Direction (static_cast<size_t>; its
	// four real values, Up/Down/Left/Right). Set by an action's verb while
	// its key is held, cleared when it is let go (see playOneFrame). A part
	// (Game::parts().drives), given on the first key that drives it.
	struct Drive
	{
		// A <move>'s step held each way: 0 for a way not held, else the
		// magnitude of the action's own step.
		// holdStep (verbs/move.cpp) recombines all four into
		// velocity.x/velocity.y on every key transition, so holding Down
		// and tapping Up cancels out to a standstill, and releasing Up
		// afterward resumes moving Down, rather than leaving it stopped.
		// Also what lets two axes combine into an 8-way diagonal from a
		// 4-way D-pad.
		std::array<float, 4> moveStep{};
		// Where its keys go by the screen under a map's <view>: the ways on
		// the flat map that are right and down on the screen.
		struct ByScreen
		{
			Vector2f right;
			Vector2f down;
		};
		std::optional<ByScreen> byScreen;
		// The velocity the ways held ask for.
		Vector2f wanted() const noexcept
		{
			const auto held = [&](Direction way) { return moveStep[static_cast<std::size_t>(way)]; };
			const Vector2f ways{ held(Direction::Right) - held(Direction::Left), held(Direction::Down) - held(Direction::Up) };
			if (!byScreen) { return ways; }
			const Vector2f flat = byScreen->right * ways.x + byScreen->down * ways.y;
			const float length = lengthOf(flat);
			return length > 0.0f ? flat * (lengthOf(ways) / length) : Vector2f{};
		}
		// A <thrust direction> held each way, and the variable (if any)
		// each one burns.
		std::array<float, 4> thrust{};
		std::array<Name, 4> thrustBurn{};
		// Turning held (only Left and Right are used): degrees a second.
		std::array<float, 4> turn{};
		// Thrust held along the heading, for each action that thrusts,
		// with the variable it burns, so that forward and back held
		// together add up.
		std::map<Name, std::pair<float, Name>> thrustAhead;
	};

	// A hand: the holder it points at (its full name) and the item of it
	// (index from the bottom; -1: the holder itself, empty), the items it
	// holds and the holder they came from, and whether the mouse moves it
	// (the items then follow the pointer, `grab` off it). A part
	// (Parts::hands), for an object whose action picks up held items.
	struct Hand
	{
		Name own;        // holder=: its own holder, as written, or none
		int seat{};             // <seat>: which player (0 none)
		int team{};             // <team>: its side; a partner is another hand on it (0 none)
		int holds{ 1 };         // <holds>: from how many holders it holds items at once
		// Holding items from more than one holder: each item taken after
		// the first, and the holder it came from.
		std::vector<std::pair<int, Name>> also;
		Name holder;
		int at{ -1 };
		std::vector<int> held;
		Name from;
		bool mouse{ false };    // moved by the mouse last, not the keys
		bool over{ false };     // the mouse is over the holder pointed at (or an item of it)
		Vector2f grab{};
	};

	// Items (game/holders.cpp). A holder, a part (Parts::holders): its rules
	// and the items it holds, bottom first (each an item's number, Game::itemAt), and its live
	// numbers. Laid out by Game::layOutItems, never moved by the frame.
	struct Holder
	{
		Name holdsClass;   // <holds class sprite>, as written
		Name holdsSprite;
		Name topSprite;    // <top sprite>: what a member left on top shows
		Vector2f spread{};        // <spread>: each item on from the one below
		Vector2f lookSpread{};    // <spread sprite>: each item showing that look
		Name spreadSprite;
		int startCount{};
		int startMore{};
		bool startShuffled{ false };
		Name pickedInto;
		int pickedSends{};
		// <picked><send>options.draw</send>: how many, a number read at each
		// pick (empty: pickedSends, fixed at load).
		std::string pickedCount;
		Name emptyFrom;
		bool emptyRandom{ false };
		int emptyLeave{};
		Name pickedSound;
		std::vector<Name> orderBy;
		float spreadWidth{};
		int spreadMost{};         // <spread><most>: only the top that many spread (0: all)
		std::string spreadMostName;
		bool carry{ false };
		float lift{};
		// <selecting from><most><lift>: its items may be selected (a hand's
		// <select />), at most `selectMost` at once, while it shows the look
		// `selectFrom` (none: always); a selected item is drawn lifted.
		// `selected`, live: how many are.
		bool selecting{ false };
		Name selectFrom;
		int selectMost{};
		float selectLift{};
		float selected{};
		float pointsMost{};     // 0: no limit
		Name counts;     // <counts variable>: as written (empty: none)
		std::vector<int> broken;  // the suits of its <breaks> laid on it since the items were gathered
		std::vector<int> played;  // a trick's: every item laid on it since the items were gathered
		Name score;      // as written
		Name scoreWith;
		int scoreFull{};
		int scoreBest{};
		Name melds;      // as written
		int meldsBest{};
		Name meldsOnto;  // <onto object>: laying off onto that holder's melds (live `laidoff`)
		bool scoreDue{ false };  // its items changed since it was last scored
		HolderRule takes;
		std::vector<int> items;
		// The live number `items`: how many the holder holds. A holder that
		// takes <wild> items: `calling` is 1 while a wild card on top waits
		// for a suit to be called, `called` the suit called (from 1; 0 none).
		float itemCount{};
		float hidden{};           // live: how many it holds face down
		float calling{};
		float called{};
		// The live number `points`: its face-up items' worths added up, each
		// as high as it may count while the total stays within <counts><atmost>.
		float points{};
		// A <score>d holder: the best of its items (and the shared ones)
		// by its patterns: `pattern` the highest they make (from 1 as
		// written; 0 none) and `strength` to compare (higher wins); `odds`,
		// in percent, how often it beats as many unseen items when the
		// shared holder is made up to full (a tie counts half).
		float pattern{};
		float strength{};
		float odds{};
		// Whether anything reads its `odds` (Game::markOddsRead): a thousand
		// deals are tried to work them out, so holders nobody asks skip them.
		bool oddsRead{ true };
		// A <follow /> holder (a trick): `lead`, the suit of its first item
		// (from 1; 0 empty), and `winner`, the seat of the hand that laid
		// the item winning it: the highest trump, else the highest of the
		// suit led.
		float lead{};
		float winner{};
		// With <opens>: `opener`, the seat of the hand holding what leads the
		// first trick, while nothing has been laid on it (0 after, or none).
		float opener{};
		// A hand's own holder in a game with a trick: `tricks`, how many
		// tricks its items should take (a reckoning by high items, trumps
		// and short suits, as a player counts them to bid).
		float tricks{};
		// A holder scored with <melds />: `deadwood`, the points of its items in no
		// group, the groups chosen to leave the fewest.
		float deadwood{};
		// With <onto>: the deadwood left once what will join the other
		// holder's melds has joined them.
		float laidoff{};
	};

	// An object's handle: its slot in the game, and which object that slot
	// holds (a slot freed by a despawn is used again with the next
	// generation, so a handle kept from before finds nothing). The default
	// handle is no object's.
	struct ObjectId
	{
		std::uint32_t index{ kNoSlot };
		std::uint32_t generation{};

		static constexpr std::uint32_t kNoSlot = 0xFFFFFFFFu;
		explicit operator bool() const noexcept { return index != kNoSlot; }
		friend bool operator==(ObjectId, ObjectId) = default;
	};

	// The numbers and flags of an object that change as it plays and that a
	// reset puts back: where it is and how it goes, which way it faces, its
	// light and height, whether it is in play, touches things and exists,
	// the scene it is in, and its variables. An object is one (its current
	// values, with no prefix: object.position), and holds two more: `start`,
	// how it started (worked out from its WrittenObject, and drawn again when a
	// <random> start is), and `before`, how it was when the last frame
	// ended (only what the next frame reads of it, see Object::Before). The
	// WrittenObject itself, the file's text, is the fourth.
	struct Moment
	{
		Vector2f position;
		Vector2f velocity;

		// A constant pull on the velocity, that much more a second (gravity
		// is an acceleration with only a y) - see playOneFrame. <stop /> takes
		// it away and a reset brings it back.
		Vector2f acceleration;

		// Which way the object faces: degrees clockwise from straight up, so
		// 0 is up, 90 is right, 180 is down; always from 0 up to (not
		// including) 360. Only an object whose file gives it a <heading>
		// turns (see Object::Turning).
		float heading{};

		// An object with a <pivot>: the whole degrees of the heading its
		// position was last laid out for, so that the pivot stays where it is
		// on the screen as it turns (Object::showHeading).
		int pivotDegrees{};

		// Which way an object with a <facing> faces, one of the four
		// directions, without turning its picture (see Object::hasFacing).
		Direction facing{ Direction::Up };

		// <light>: how far round its middle it lights, while it is in play;
		// 0 for no light. <altitude>: how high it is off the ground, and how
		// fast that is going up (see Object::Aloft).
		float light{};
		float altitude{};
		float rise{};

		// <opacity>: how much of it is there to see, from 0, clear, to 1.
		float opacity{ 1.0f };

		// In play: shown, and touching things when its collisions are on. die()
		// takes it out of play and stops its collisions.
		bool isVisible{ true };
		bool collisionsOn{ false };

		// Whether it is in the game at all. One that does not exist is never
		// in play, and nothing (a <reveal>, a <fire>) brings it back; it is
		// a description that a <spawn> makes copies of. <despawn /> takes an
		// object out of the game; a spawned one is gone for good when the
		// frame ends, one the file wrote stays, not existing, until a reset.
		bool exists{ true };

		// The scene it is in (see WrittenObject::ownerState): an object carried
		// into another scene (<enter>) belongs to that one from then on.
		Name ownerScene;

		// Its <variable>s by name, and its named timers' time left.
		Variables variable;
	};

	// The way `way` points once turned that many degrees clockwise (on the
	// screen, where y grows downward), as a picture is turned.
	Vector2f turnedBy(const Vector2f& way, float degrees) noexcept;

	// What the objects of one kind have alike and never change while they
	// play (their rules, actions and timers): the members of a <group>, or
	// a piece and the copies spawned of it (WrittenObject::kind). Made for each object as it loads, checked
	// for each, then shared by the kind (Evaluator::shareKinds).
	struct Kind
	{
		CollisionData collisionData;
		std::map<Name, std::vector<Command>> action;
		std::vector<Timer> timers;   // their clocks are each object's (Parts::clocks)
		// <shifts>: the timers of one in so many are looked at each tick, by
		// all the time since the last look; 1: all, every frame.
		int shifts{ 1 };
		int written{ 0 };   // WrittenObject::kind

		// <called>: the words it answers to in an order, in capitals (none:
		// it is not found by one), and how it is listed by <names>.
		std::vector<std::string> answersTo;
		std::string listed;
	};

	struct Object : Moment
	{
		// Its handle (Game::find); given when it joins the game.
		ObjectId id;

		// With <shifts>: the seconds its timers have yet to be told of.
		float untold{ 0.0f };

		// WrittenObject::line, for the messages of the checks made once all is loaded.
		int line{ 0 };

		// What the next frame reads of how the last one left it: whether it
		// moved, or came into play or into view (playOneFrame).
		struct Before
		{
			Vector2f position;
			bool collisionsOn{ false };
			bool isVisible{ true };
			Before& operator=(const Moment& moment) noexcept
			{
				position = moment.position;
				collisionsOn = moment.collisionsOn;
				isVisible = moment.isVisible;
				return *this;
			}
		};
		Before before;

		// What it showed when the last frame ended: a picture that changed
		// can touch what the old one did not, though nothing moved (a
		// hippo's mouth opening under Ivy in Vine Run). So can a body that has
		// come to rest: its rules may wait for that.
		struct Shown
		{
			std::size_t look{};
			std::size_t animationIndex{};
			Vector2f size{};
			bool mirrored{ false };
			bool rests{ false };
			bool operator==(const Shown& other) const noexcept
			{
				return look == other.look && animationIndex == other.animationIndex && size == other.size && mirrored == other.mirrored && rests == other.rests;
			}
		};
		Shown shownBefore;
		Shown shown() const noexcept { return { looks.shown, animation.index, size, mirror.flipped, atRest }; }
		// Whether it was carried along the last frame (see `riding`).
		bool rodeBefore{ false };

		// The frame is over: how it is now is how it was before the next.
		void remember()
		{
			before = *this;
			shownBefore = shown();
			rodeBefore = riding != Vector2f{};
			placed = false;
		}

		// What this object is called. Unique: a member of a group is the
		// group's name and its number (logrow3.2), a cell of a group laid out
		// in <columns> and <rows> the group's name, its column and its row,
		// counting from 1 (shards.3.2), unless either is given a name.
		Name name;

		// The <group> this object is a member of ("logrow3" for logrow3.1,
		// logrow3.2, ...), or empty. It can be used wherever the XML names an
		// object (a state's <show>, object= in a rule or
		// condition, <reset object="..." />) to mean every member at once.
		Name groupName;
		// The groups around that one, outermost first (see WrittenObject).
		NameList outerGroups;

		// Whether `group` is this object's group or one around it.
		bool inGroup(Name group) const
		{
			return !group.empty() && (groupName == group || std::find(outerGroups.begin(), outerGroups.end(), group) != outerGroups.end());
		}

		// Whether `name` names it: its own name, or a group it is in.
		bool named(Name wanted) const { return name == wanted || inGroup(wanted); }
		Name objClass;

		// A spawned copy: the name of the object it was spawned from, which
		// is also its group, so whatever names that object names it too
		// (shot.1, shot.2 for copies of shot). Empty for an object the file
		// wrote. `most` is how many copies of this one may exist at once (0:
		// no limit), from <most>.
		Name copyOf;
		int most{ 0 };
		bool isCopy() const noexcept { return !copyOf.empty(); }

		// Named in the game's <keeps>: a full <reset /> passes it over, so it
		// keeps what it holds (a best score) from one game to the next.
		bool kept{ false };

		// Whether it is drawn while in play (see WrittenObject::isDrawn).
		bool isDrawn{ true };

		// Loaded or reset since the last frame ended: where it is when the
		// next frame starts is its place, not a move (playOneFrame). One
		// reset by a rule in the middle of a frame has moved, there and then:
		// Pip set down on the top block by a balloon lands on it.
		bool placed{ true };

		// Whether its start (position, velocity or a <variable>) draws a
		// <random>: a reset then draws it again (Game::drawStartAgain).
		bool startDrawsRandom{ false };
		// A flight is under way (Flight).
		bool airborne{ false };

		// The state it belongs to (see WrittenObject::ownerState); its scene is
		// the Moment's ownerScene.
		Name ownerState;

		// How far <shift> has moved the place it goes home to (a path's
		// <home />) since it was last put back.
		Vector2f shifted;

		// How it turns: whether it has a heading at all, the point it turns
		// about and how far it turned this frame.
		struct Turning
		{
			// Whether it has a <heading> (Moment::heading): only then does it turn
			// (a <turn> in its actions), get pushed along it (a <thrust>) or fire
			// along it (a <fire>). A sprite of <line>s or a <bitmap> that has a heading is kept
			// once as it was written (Drawn::turnables, shared by every object
			// made from the one definition) and shown, and touched with, at the
			// heading's nearest whole degree - see showHeading. A graphics card
			// turns it as it draws, and a touch looks its points up turned back.
			bool hasHeading{ false };

			// <pivot>: it turns about that point of its picture, not its middle;
			// pivotFromMiddle is the way from the middle of the picture as drawn
			// (unturned) to it. See showHeading and pivotOnScreen.
			bool hasPivot{ false };
			Vector2f pivotFromMiddle;

			// How many degrees it turned this frame (clockwise is more), from the
			// heading the last frame left it at: the move sweeps the turn through
			// the frame as it sweeps a velocity, and what it touches meets a
			// surface going that fast where they touch (velocityAt). 0 for one
			// put somewhere (a reset) and for anything that does not turn.
			float spin{};
			// The step that spin was turned over, in seconds:
			// its speed of turning is spin / spinOver.
			float spinOver{ 1.0f };
		};
		Turning turning;

		// An <animation>: the pictures it shows in turn (all one size, and
		// `bitmap` is whichever is showing), how many seconds each one stays
		// for, how long the one showing has been, and which one it is (an index into
		// bitmaps). Only an object that is shown and in play moves on; a
		// reset starts it again at the first. A sprite of one picture has
		// none of this. See advanceAnimation.
		// What an animation is, made as it loads and shared by every object
		// that shows it (an object's own animation, or a look that moves).
		struct Frames
		{
			std::vector<PictureId> bitmaps;
			// How long each picture shows, in seconds.
			float seconds{};
			// Each picture's own time in seconds, when a <frame> has its own
			// <seconds>; empty, every one `seconds`.
			std::vector<float> times;
			// Each picture's own <hitbox>es, touched with as well as the
			// object's while it shows; empty when none has any.
			std::vector<std::vector<Hitbox>> hitboxes;
			// Each picture's own commands, run as it comes up (Game::frameCameUp);
			// empty when none has any.
			std::vector<std::vector<Command>> commands;
			// <once />: the animation plays through one time. At its end a look
			// goes back to the look before (Animation::lookBefore); an object's
			// one animation stays on its last picture and is done.
			bool once{ false };
			// <stepped />: it moves only on the step its picture changes, the
			// whole way its velocity took it over the time since the last
			// change (see Animation::since).
			bool stepped{ false };
			// <then>'s commands, run when it ends.
			std::vector<Command> then;
		};
		// Frames held to be shown or changed: none is an empty Frames. edit
		// gives one of its own to change (a copy, if it was shared).
		struct HeldFrames
		{
			std::shared_ptr<Frames> held;
			const Frames& shows() const noexcept
			{
				static const Frames none{};
				return held ? *held : none;
			}
			Frames& edit()
			{
				if (!held) { held = std::make_shared<Frames>(); }
				else if (held.use_count() > 1) { held = std::make_shared<Frames>(*held); }
				return *held;
			}
		};
		struct Animation
		{
			// The frames showing: its own animation's, or the look's.
			HeldFrames frames;
			// The seconds the picture `index` has shown so far (a double, so a
			// slow animation counted in many short steps stays true).
			double elapsed{};
			std::size_t index{};
			// A <once /> animation played through: an object's one animation
			// stays on its last picture. A look goes back to `lookBefore` (the
			// last look shown that was not itself once).
			std::size_t lookBefore{};
			bool done{ false };
			// <stepped />: the time since the picture last changed (`since`,
			// in seconds); `share` is how much of that time this step moves
			// (0 between changes). See motionOf. `shareBefore` is the step
			// before's, so this step's edge checks, made before the move, see
			// where that step left it, and a bounce can take it back.
			float since{};
			float share{};
			float shareBefore{};
		};
		Animation animation;
		// The hitboxes of the picture showing (often none).
		const std::vector<Hitbox>& frameHitboxes() const noexcept
		{
			static const std::vector<Hitbox> none;
			return animation.index < animation.frames.shows().hitboxes.size() ? animation.frames.shows().hitboxes[animation.index] : none;
		}

		// What one call of advanceAnimation did.
		enum class AnimationStep { Stayed, Moved, Ended };

		// Spends `owed` seconds on the picture showing. When its time is up
		// the next is shown (marking the visual to be rebuilt) and what is
		// left of `owed` stays in it, for the next call to spend there: a
		// step that passes several pictures calls until it Stayed. Ended: an
		// animation that plays once has just ended. Stayed for an object
		// with no animation.
		AnimationStep advanceAnimation(float& owed);

		// Back to the first picture, from the start of its time.
		void restartAnimation();

		// Whether picture `picture` of the look `look` (of its one animation,
		// for an object with no looks) has commands of its own to run.
		bool hasFrameCommands(std::size_t look, std::size_t picture) const noexcept
		{
			const auto& frames = looks.all().empty() ? animation.frames.shows().commands : look < looks.all().size() ? looks.all()[look].frames.shows().commands : animation.frames.shows().commands;
			return picture < frames.size() && !frames[picture].empty();
		}

		// A live <seconds> (Follow::Part::Seconds): `seconds` for every picture of that animation that has no time of its own
		// (frame npos) or for that one picture, of the look `look` (npos: the
		// object's one animation), and for the animation playing when it is
		// that one. A picture already showing keeps the time it has counted.
		void timeAnimation(std::size_t look, std::size_t frame, float seconds);

		// Points `bitmap` at the picture animation.index names (turned to the
		// heading, if it turns) and marks the visual to be rebuilt.
		void showAnimationFrame();

		// Where its turning point is on the screen: the pivot, or the middle.
		Vector2f pivotOnScreen() const;

		// <swing>: a stroke of `seconds` from the heading it started with,
		// turning `by` degrees (less than 0: counterclockwise), eased (still
		// at both ends, fastest half way). `done` is how far through it is, 0
		// to 1: held, it goes on; let go, it comes back. seconds 0: it has
		// never swung. See playOneFrame.
		struct Swing
		{
			float seconds{};
			float by{};
			float done{};
			bool held{ false };
		};

		// <sway>: turning back and forth by itself, `degrees` either side of
		// the heading it started with, there and back every `seconds`, as a
		// rope or a lamp on a chain; `age` is how long it has swayed (a reset
		// starts it again). See playOneFrame.
		struct Sway
		{
			float degrees{};
			float seconds{};
			float age{};
		};

		// <words>: the word it holds, drawn from `list` as it comes into
		// play (loaded, spawned or reset), and how many of its letters are
		// still to type: its live number `untyped`. See verbs/type.cpp.
		struct Word
		{
			SharedWords list;
			int row{};   // of the group laid out in rows it is a member of, from 1
			std::string word;
			float left{};
			float length{};

			// This one instead, none of it typed.
			void hold(const std::string& next);

			// The letters still to type, the first of them next.
			std::string rest() const;
			// Another word of the list, none of it typed.
			void draw();
		};

		// <entry>: its word is typed by a person once it is asked for
		// (Asking). Its <done> is the action of that name.
		struct Entry
		{
			// The look of the letters on the engine's own keyboard.
			struct Letters
			{
				int size{};
				std::string color;
				std::string font;
			};
			EntryWay way{ EntryWay::Typed };
			std::size_t most{};
			bool letters{ false };
			bool capitals{ false };
			bool digits{ false };
			bool spaces{ false };
			Letters keys;
			std::optional<float> x;   // where its keyboard is, if it was said
			std::optional<float> y;
		};
		static inline const Name entryDone{ "@done" };

		// <menu>: the object of its group's name; see Menus.
		struct Menu
		{
			MenuWay way{ MenuWay::Marked };
			Name sprite;             // the look of the marked one
			Name sound;              // heard as the mark moves
			Name pointer;            // kept beside the marked one
			bool dials{ false };
			float marked{ 1.0f };    // live: which is marked, from 1
			// The one that shows it now, and the look it had before.
			ObjectId shownOn;
			Name before;
		};
		// A choice of the menu of its group. Its <chosen> is the action of
		// that name.
		struct Choice
		{
			std::size_t number{};    // from 1
			int column{ 1 };
			int row{ 1 };
			struct Dial
			{
				VariableName variable;
				float min{};
				float max{};
				float step{ 1.0f };
			};
			std::optional<Dial> dial;
		};
		// <things>: a place that shows one of them; see Things.
		struct ThingPlace
		{
			Name holder;             // none: those the scene played shows
			Name objClass;
			bool alike{ false };
			bool words{ false };     // a text, which says what it is called
			ObjectId thing;          // the one it shows now, the first of those alike
			float count{};           // live: how many it stands for, 0 when empty
		};
		// <room>: the most things it keeps.
		struct Room
		{
			float most{};
		};
		static inline const Name choiceChosen{ "@chosen" };
		// Those a <told> keeps its commands under: one for a deed, and one for
		// anything else.
		static std::string toldOf(const std::string& deed) { return deed.empty() ? "@told" : "@told " + deed; }
		// An action's tag, for a message.
		static std::string tagOfAction(const std::string& name);
		// An action's name, or the tag of one the writer gave no name.
		static std::string spokenAction(const std::string& name) { return name.starts_with('@') ? tagOfAction(name) : name; }

		// How fast the point `at` of it is going: its velocity, and its spin
		// about its turning point.
		Vector2f velocityAt(const Vector2f& at) const;

		// Whether it has a <facing> (Moment::facing): which way it faces, one
		// of the four directions, without turning its picture. It follows the last <move> or <hop> made, and a <fire> leaves the
		// middle of that side, moving that way at the projectile's own speed:
		// a man in a maze shoots the way he last walked, a shard facing
		// down drops its sparks below it. An object with no <facing> fires from
		// its top, at the projectile's own velocity, as before. See
		// fireProjectile in verbs/fire.cpp.
		bool hasFacing{ false };

		// Its place on a <map> (see WrittenCell): the map's name ("" for an object
		// no map placed), its tile counting from 0, and the map's top left,
		// the size of a tile and how many tiles across and down it is. The
		// maps a walker finds its way on are made from these (play/maze.h).
		// A part (Parts::mapPlaces, Game::mapOf), for a piece of a map only.
		struct MapPlace
		{
			Name name;
			int column{};
			int row{};
			char character{}; // what picked it in the map's rows ('\0' for none)
			Vector2f origin{};
			Vector2f tile{};
			int columns{};
			int rows{};
			// A cell of several tiles (<cells><height>): how many, and whether
			// they run across. Its pieces stack in them (CellMaps::layStacks).
			int stack{ 1 };
			bool stackAcross{ false };
			// <cells><hex />: each row half a tile further right than the one
			// above, and six cells beside each (besideCells).
			bool hex{ false };
			// <cells><gap char>: the tiles that are no cell, a row after
			// another (none: every tile is one).
			std::shared_ptr<const std::vector<bool>> gaps;
			// <cells><edge char>: the ways the edge drawn on each tile runs.
			std::shared_ptr<const std::vector<std::uint8_t>> edges;
			// Its <view>s; none when it says none.
			std::shared_ptr<const std::vector<MapView>> views;
			// Whether a cell (counting from 1) is on the map and no gap.
			bool isCell(int cellColumn, int cellRow) const noexcept
			{
				if (cellColumn < 1 || cellRow < 1 || cellColumn > columns || cellRow > rows) { return false; }
				return !gaps || !(*gaps)[static_cast<std::size_t>((cellRow - 1) * columns + (cellColumn - 1))];
			}
			// The cell that way from a cell (counting from 1; 0, 0 for none).
			std::pair<int, int> thatWay(int cellColumn, int cellRow, int across, int down) const noexcept
			{
				return cellThatWay(columns, rows, gaps.get(), edges.get(), cellColumn, cellRow, across, down);
			}
			// The middle of a cell (counting from 1) on the screen.
			Vector2f middleOf(int cellColumn, int cellRow) const noexcept
			{
				const float shift = hex ? 0.5f * static_cast<float>(cellRow - 1) : 0.0f;
				return origin + Vector2f{ (static_cast<float>(cellColumn) - 0.5f + shift) * tile.x, (static_cast<float>(cellRow) - 0.5f) * tile.y };
			}
			// The map it was written on. Sent to another (a next-piece box), it
			// is only shown there: its timers do not count and its actions do
			// not run until it is back (Game::awayFromHome).
			Name home;
		};
		// On a map with <cells /> (see WrittenCell::cells): it moves a cell at a
		// time, and a move that is refused touches what refused it (see
		// game/cells.cpp). Its cell part's place is the cell it is in. Kept
		// in the object, not its map place: every frame asks it of each.
		bool onCells{ false };

		// <moves>: what a piece of a board game may do when a picker
		// <place>s it (game/cells.cpp). A step goes to the empty cell that
		// many cells across and down; a jump goes over a piece of its class
		// that far away into the empty cell beyond, and takes it. The set
		// for the look showing is used, else the one for no look. forced:
		// while any piece of its class can jump, it may only jump.
		// promote: reaching promoteRow, it shows that look. flanks: a new
		// piece of its kind is <put> only in an empty cell from which a line
		// of one or more pieces of a flank's class runs (any of the eight
		// ways, or across and down only when straight) and ends in a piece
		// of its own class; the pieces in those lines turn into its kind.
		// fall: a piece put goes to the lowest free cell of the picker's
		// column. close: a piece put that walls in a piece of closeClass beside
		// it (no place left round it) puts a copy of closeObject there.
		// A set with no steps or jumps is one of pieces put.
		struct Flank
		{
			Name objClass;
			bool straight{ false };
		};
		// <step>, <jump> or <slide>: x and y the cells a step goes. A jump
		// goes over a piece of objClass into the cell beyond, taking it; a
		// slide goes on along the way, a cell at a time, until a piece or the
		// edge stops it. A step or slide with an objClass may end on a piece
		// of that class, taking it.
		struct PieceMove
		{
			bool jump{ false };
			bool slide{ false };
			// <leap>: over any piece into the empty cell beyond, taking
			// nothing; the piece may leap on, or stop.
			bool leap{ false };
			// <fly>: to any empty cell of the map, only while its class has
			// at most flyAtMost pieces there (0: always).
			bool fly{ false };
			int flyAtMost{};
			Name objClass;
			int x{};
			int y{};
		};
		// <route>: the cells a piece goes along, in order; the first its
		// start when `start` (where a piece hit waits, and comes in from
		// before any other of its class moves), the last its end when `end`
		// (borne off, once every piece of the class is within `home` cells
		// of it). A move goes as many cells along as the worth of an item
		// `steps` holds, which is then sent `into`; a turn uses as many of
		// them as it can. Landing on a lone piece of a class it `hits`
		// sends that piece to its own start; two or more stop it.
		struct Route
		{
			struct Cell
			{
				int column{};
				int row{};
			};
			std::vector<Cell> cells;
			bool start{ false };
			bool end{ false };
			int home{};
			Name steps;
			Name into;
			std::vector<Name> hits;
		};
		struct MoveSet
		{
			std::optional<std::size_t> look;
			bool forced{ false };
			std::vector<PieceMove> moves;
			std::optional<std::size_t> promoteLook;
			int promoteRow{};
			std::vector<Flank> flanks;
			bool fall{ false };
			std::vector<Name> on;
			Name closeClass;
			Name closeObject;
			// <toward class>: where the pieces are going, the cells holding a
			// piece of that class on a map laid in the same place.
			Name toward;
			// <supply>N</supply>: a side puts N of these before any of them
			// moves (0: they are only moved, or only put).
			int supply{};
			Route route;
			bool puts() const noexcept { return moves.empty() && route.cells.empty(); }
		};
		struct Moves
		{
			std::vector<MoveSet> sets;
			// How many moves it can make now: the live number `moves`, counted
			// before the conditions each frame (a side with none left is stuck).
			// A piece whose set has <flank>s counts the cells a new piece of its
			// kind could be put in as well.
			float count{};
			// On a <route>: how far along it is (the live number `along`), 0
			// at its start; -1 off it.
			float along{ -1.0f };
			// <toward>: 1 on a cell it is going to (the live number `arrived`).
			float arrived{};
		};

		// <marks>: copies of the mark pieces put in the cells marked (see
		// Game::showMarks), made again only when what is marked changes.
		struct Mark
		{
			enum class Kind { Held, Moves, Movable, Put, Last, Landing };
			Kind kind{ Kind::Held };
			Name object;
			Name objClass;
			Name variable;
		};
		struct MarkSet
		{
			std::optional<std::size_t> look;
			std::vector<Mark> marks;
		};
		// An item (a held member, a part: Parts::items): what it is (its start holder and worths, as
		// ItemOf), its number (from 1, every held member of the game in turn),
		// the hand that last laid it and whether its face is up.
		struct Item
		{
			bool is{ false };
			Name startHolder;
			std::vector<float> worths;
			int number{};
			int laidBy{};           // the seat of the hand that last laid it (0 none)
			bool faceUp{ false };
			bool selected{ false }; // selected in a <selecting> holder (forgotten on leaving it)
		};
		// A member of a group that takes <turns> (`takes`): the look it shows
		// off its turn (`sprite`; none: as it is). Its live `turn` is 1 on its
		// turn, else 0. <owns class=>: the pieces it moves; a picker's
		// <put />, <pick /> and a <think> with no class= take those of the
		// member on its turn.
		// A part (Parts::turns), only for a member that takes them.
		struct Turns
		{
			bool takes{ false };
			Name sprite;
			Name ownsClass;
			int seat{};     // its number in its group, from 1
			float person{}; // live: 1 while a person has its seat, else 0 (the computer's)
			// The <supply> of the class it owns: how many it starts with,
			// and the live number `supply`, how many it has still to put.
			int supplyStart{};
			float supply{};
			// Live, for draws, the same on every member of its group: how
			// many times the pieces have stood as they stand now with the same
			// player to move (`repeats`), and how many turns have passed
			// since a piece came or went (`quiet`).
			float repeats{};
			float quiet{};
			// Live: the cells its pieces have still to go along their route
			// (a race's pip count), worked out as the turn passes.
			float pips{};
		};

		// Drawn after everything with a smaller one; 0 keeps the file's order
		// (items and hands are drawn above the rest).
		int drawOrder{};
		struct Marked
		{
			Name object;
			int column{};
			int row{};
			bool operator==(const Marked&) const = default;
		};
		// A picker's <marks>: its sets, the cells marked now, and the copies
		// of the mark pieces put in them.
		struct Marks
		{
			std::vector<MarkSet> sets;
			std::vector<Marked> marked;
			std::vector<Name> copies;
		};
		// A picker (it runs <pick>) and a cursor that moves <onto> pieces, with
		// its <marks>. A part (Parts::pickers): one written with <marks> has it
		// from the start, and the first pick, place, hop or track gives it.
		struct Picker
		{
			// The piece it holds ("" for none), and whether that piece is in
			// the middle of a run of jumps, which it must finish.
			Name picked;
			bool inChain{ false };
			// The run is of leaps, which it may end by placing the piece
			// where it stands.
			bool leaping{ false };
			// A line with <take /> was made: its next press must <take /> one
			// of the other side's pieces (the live number `taking`).
			bool taking{ false };
			// The cells the last move it placed went from and to (0 for none).
			int fromColumn{};
			int fromRow{};
			int toColumn{};
			int toRow{};
			// A hop up or down <onto> pieces keeps to the column the first of
			// them started from (keptColumn), while it is still in the cell the
			// last one left it in (keptAt): a text cursor's way.
			int keptColumn{};
			std::pair<int, int> keptAt{};
			// A <track> <onto> pieces: where the control points, in pixels, each
			// half as it last came (below 0: not yet).
			Vector2f pointer{ -1.0f, -1.0f };
			// Its <marks>: its sets, the cells marked now and the copies put in them.
			Marks marks;
		};
		// One of the map's <checks>, made ready.
		struct CellCheck
		{
			std::string kind;
			Name objClass;
			std::vector<Command> commands;
			int count{ 0 };
			bool straight{ false };
			Name alike;
			Edge from{ Edge::Top };
			Edge to{ Edge::Bottom };
			bool moved{ false };
			bool take{ false };
			bool spare{ false };
			// A <connects> with <atleast>: a patch of so many, wherever it is.
			bool joinsSoMany() const { return kind == "connects" && count > 0; }
		};
		// What a check found: the map, the row (counting from 1) and the
		// pieces, which its <clear /> and <collapse /> act on.
		struct CellMatch
		{
			Name map;
			int row{};
			std::vector<Name> pieces;
		};

		// A <shape>: the cells it fills, from its top left (column and row
		// from 0) with the object each is a copy of, and how big the square
		// it turns in is. While it is in play its cells are copies of those
		// objects, named in cell.shapeParts, which move and turn with it; the
		// shape itself is never drawn and touches nothing but by its moves.
		// quarter counts its quarter turns clockwise (0 to 3), which the
		// standard kicks of a turn go by.
		struct ShapeCell
		{
			int column{};
			int row{};
			Name piece;
		};

		// What a piece on a map with <cells /> has beyond its place: its
		// <chain>, the map's checks, its <shape> and a held <move>
		// (game/cells.cpp). A part (Parts::cells): a piece of a cell map, a
		// chain or a shape has one from the start, a piece sent into a cell
		// map is given one.
		struct Cells
		{
			// Where it is on its map: the cell, counting from 1 (the live
			// numbers column and row; 0 for one not on cells), and what goes
			// with the place. A reset puts back `start`.
			struct Place
			{
				float column{};
				float row{};
				// How many pieces (what has <moves>) stand on its cell, on any
				// map laid where its map is, itself left out (the live number
				// `covered`).
				float covered{};

				// A <go>: going that way, a cell every goEvery seconds, the
				// next in goWait.
				bool going{ false };
				Direction goWay{ Direction::Up };
				float goEvery{};
				float goWait{};

				// A <chain>: its links in order from the one behind it (found
				// from where they lie when empty), and how many it is to grow
				// by. Its links are known (found, or given by a <split />): a
				// link lost is dropped, never looked for again where they lie.
				std::vector<Name> chainLinks;
				int chainGrow{};
				bool chainKnown{ false };

				// A piece with <joins>, settled: the other cells of the shape
				// it came in, which it falls with while they are there.
				std::vector<Name> joinedWith;
			};
			Place place;
			Place start;

			// <chain object>: what its links are (see WrittenObject::chain).
			Name chain;
			// <trail object>: what it leaves in the cells it steps out of.
			Name trail;
			// The map's <checks>, made ready (each piece of the map has them).
			std::vector<CellCheck> checks;
			// A <shape> (ShapeCell above): its cells now and at the start,
			// the size of the square it turns in, its quarter turns and the
			// names of the copies in play.
			std::vector<ShapeCell> shape;
			std::vector<ShapeCell> shapeStart;
			int shapeSize{};
			int quarter{};
			std::vector<Name> shapeParts;
			// A cell of a shape in play: the shape's name (empty once it has
			// settled, or for a piece that was never in a shape).
			Name shapeOwner;
			// The <move>s held, the last pressed last: it is the one that
			// steps, and let go it leaves the one held before it. Each its
			// way and the seconds between its steps (see CmdMove::wait),
			// and the seconds until the next step.
			struct HeldMove
			{
				Direction way{ Direction::Up };
				float every{};
			};
			std::vector<HeldMove> held;
			float heldWait{};
		};

		// A timed <hop> under way (a flight), a part (Parts::flights) while
		// `airborne`: the whole way it goes, the
		// seconds it takes, and the seconds flown so far (a double, so many
		// short steps add up to the whole). Until `flown` reaches `seconds`
		// the object is in the air: it touches no other object
		// (playOneFrame). A reset lands it where it starts. `arc` is how high
		// it is drawn at the halfway point (its altitude, up then down).
		struct Flight
		{
			Vector2f whole{};
			float seconds{};
			float arc{};
			double flown{};
		};

		// A field claimed by drawing lines across it (<field>, play/fields.cpp).
		// Points are the field's own pixels from its top left. `open` is the
		// part not claimed: one polygon of lines across and down, going
		// clockwise on the screen, whose edge is the line riders keep to;
		// `claimed` the parts cut off. `claimed` is the share cut off, in
		// whole hundredths (its live number). A part (Parts::fields).
		struct Field
		{
			Color openColor;
			Color claimedColor;
			Color linesColor;
			Color drawingColor;
			Color fuseColor;
			std::vector<Vector2f> open;
			std::vector<std::vector<Vector2f>> parts;
			float startArea{};
			float claimed{};
			// Laid out from its picture's size its first time in play and
			// after a reset.
			bool laidOut{ false };
			// Its picture: the lines and parts as `base`, drawn again when
			// they change, with each line being drawn on top.
			PictureId picture;
			Bitmap base;
			bool redraw{ true };
			bool showsDrawing{ false };
		};

		// One that keeps to a field's lines (<rides>, play/fields.cpp): how its
		// <go>, <hunt> or <wander> steers it, whether it is under way and
		// the way it is going; and, for one that <draws /> and is out
		// drawing, the line so far: where it left the lines and each turn
		// since, and where it is now. A part (Parts::riders).
		struct Rider
		{
			Name field;
			bool draws{ false };
			Walk walk;
			bool moving{ false };
			// Walk::orders when it last heeded one.
			int heard{ 0 };
			std::vector<Vector2f> drawing;
			Vector2f at{};
			Direction going{ Direction::Up };
			// Held along the edge into a corner: that key, still held, does not
			// go on out drawing; pressed again, it does.
			std::optional<Direction> cornered;
			// Part of a pixel's step carried to the next frame, out drawing.
			float carried{};
			// <fuse>: its speed in pixels a second (0: none), how far along
			// the line drawing it has burnt, and whether it reached the rider.
			float fuseSpeed{};
			float burnt{};
			bool fused{ false };
		};
		bool isAirborne() const noexcept { return airborne; }

		// Standing, jumping and climbing. `grounded` is true for the frame
		// after a <land /> stood the object on something (playOneFrame
		// clears it as each frame's move starts, so it lasts exactly until the
		// next landing is worked out); a <jump> needs it. `jumping` is a jump
		// under way: the way across stays as it was at the take-off until the
		// next landing. `climbing` is on a ladder (playOneFrame): no
		// pull, no landing, no walking off.
		struct Footing
		{
			bool grounded{ false };
			bool jumping{ false };
			bool climbing{ false };
		};
		Footing footing;

		// What a <climb> asked of it, a part (Parts::climbs) given by the
		// first: `activeClimb` is the step held up (0) and down (1), and
		// `climbClass` what it climbs.
		struct Climb
		{
			std::array<float, 2> activeClimb{};
			Name climbClass;
			// A climb a rule or timer started, not a key: let go at the end.
			bool climbOnce{ false };
		};

		// Where an <aim> or a diagonal move pointed it: the way its next
		// <fire>s go (a unit vector). A move, hop or jump by key, or a reset,
		// drops it.
		std::optional<Vector2f> aim;

		// A <follow> under way, a part (Parts::onPaths; see Path,
		// Game::applyPaths): the path's name, which of its legs is being flown, what is left of
		// that step to go (straight from here to its end, and how much of its
		// bend is still to turn), whether the leg has set off yet (its commands run
		// once, as it does), and how many seconds are left to wait before the
		// first leg (a <stagger>). A reset, a <die /> or a <reveal> ends it.
		struct OnPath
		{
			Name name;
			std::size_t leg{};
			Vector2f left{};
			float bendLeft{};
			bool legStarted{ false };
			float wait{};
			float standing{};
		};

		// The looks <become> switches between: each named sprite as the window
		// backends draw it (its Picture, and the bitmap for a bitmap or a
		// drawing of lines), shared by every object made from the definition.
		// looks.shown is the one showing; a reset shows the first again. An object
		// with one sprite, or one unnamed animation, has none. A look that
		// moves (a named <animation>) has its pictures in `frames`, each
		// with its time, and `bitmap` the first.
		struct Look
		{
			Name name;
			HeldPicture picture;
			PictureId bitmap;
			// Drawn by what is beside it, as Drawn::outline.
			std::shared_ptr<const Outline> outline;
			// A look that moves: its frames (none for a still look).
			HeldFrames frames;
			// <then>: the look to go to when it ends, in place of the look
			// before.
			std::optional<std::size_t> thenLook;
			// For an object with a <heading>: the look's pictures (one, or
			// one a frame) kept to be turned to it (see `turnables`).
			std::vector<std::shared_ptr<const Turnable>> turnables;
		};

		// The name of the look showing ("" for an object with none).
		Name lookName() const;

		// The names its <hitbox>es have, each once.
		std::vector<std::string> hitboxNames() const;

		// The palettes a <become style="..."> can give it: its pictures
		// drawn again with the colors that style gives, its bitmaps that
		// take a style taking that one instead. The first is as loaded (its
		// name empty); the others, one for each style= that can reach it,
		// are drawn as the game loads and shared by its copies. looks.worn
		// is the one worn; a reset puts the first back on. Empty when
		// nothing changes its colors.
		struct Palette
		{
			Name name;
			PictureId bitmap;
			std::vector<PictureId> animation;
			std::vector<Look> looks;
		};

		// Puts on palettes[index], keeping the look and where its animation
		// is, and marks the visual to be built again.
		void wearPalette(std::size_t index);

		// Shows looks[index], from its first picture if it moves, and marks
		// the visual to be built again.
		void showLook(std::size_t index);

		// <poses>: the look (an index into looks) for each Pose, every one
		// filled in (a pose left out takes another's, see load/expr), when
		// hasPoses. The pose is picked each frame from how it moves, while it
		// shows one of these looks (playOneFrame).
		enum class Pose { Standing, Walking, Skidding, Rising, Falling, Thrusting };

		// <joins>: the look (an index into looks) for where the piece it is
		// joined to lies, by Join, when hasJoins: the other cells of its
		// shape while it falls, the pieces in joinedWith once settled. Put
		// on at the end of each frame (Game::showJoins), while it shows one.
		enum class Join { Alone, Left, Right, Up, Down };

		// Its looks (`all`; `shown` is the one showing), the palettes it can
		// wear (`worn` the one on), and the looks of its poses and joins.
		// What never changes of them, made as it loads and shared by the
		// copies spawned of it (LookSet), and which it shows and wears.
		struct LookSet
		{
			std::vector<Look> all;
			// The look it starts as, and a reset brings back: the first, or
			// for one with <poses> its standing look.
			std::size_t first{ 0 };
			std::vector<Palette> palettes;
			std::array<std::size_t, 6> poses{};
			bool hasPoses{ false };
			std::array<std::size_t, 5> joins{};
			bool hasJoins{ false };
			// <sprite view=>: how a look is drawn under a view.
			struct ByView
			{
				Name view;
				Name look;
				HeldPicture picture;
				PictureId bitmap;
			};
			std::vector<ByView> byView;
			// Changed while it played (Looks::change): no longer as loaded.
			bool changed{ false };
		};
		struct Looks
		{
			std::shared_ptr<LookSet> set{ std::make_shared<LookSet>() };
			std::size_t shown{ 0 };
			std::size_t worn{ 0 };
			// Its looks in the palette it wears.
			const std::vector<Look>& all() const noexcept
			{
				return worn == 0 || worn >= set->palettes.size() ? set->all : set->palettes[worn].looks;
			}
			// The same, to change while it plays (a look's seconds): its
			// own set from then on, if it shared one.
			std::vector<Look>& change()
			{
				if (set.use_count() > 1) { set = std::make_shared<LookSet>(*set); }
				set->changed = true;
				return worn == 0 || worn >= set->palettes.size() ? set->all : set->palettes[worn].looks;
			}
		};
		Looks looks;

		// <mirror>: going `way` (left or right) its pictures are drawn flipped
		// left to right, when `on`; `flipped` is whether they are now.
		// `goingLeft` is the way across it last went: what keys it holds say,
		// else the hop or jump it is making, else its velocity (a stop leaves
		// it as it was). It is flipped as it is drawn, and as it is touched.
		struct Mirror
		{
			bool on{ false };
			Direction way{ Direction::Left };
			bool flipped{ false };
			bool goingLeft{ false };
		};
		Mirror mirror;

		// Whether its picture, as it shows now (turned, or flipped), touches
		// at this pixel.
		bool pictureTouchesAt(int x, int y) const noexcept;

		// The drawing it turns, as it shows; none for one that does not turn.
		const Turnable* turningDrawing() const noexcept;

		// Flips its picture, if it now goes the other way to the one it
		// is drawn for (see goingLeft).
		void faceMirror();

		// How it moves under what pushes it: its speed, what it loses each
		// frame, how it takes a knock.
		struct Motion
		{
			// How fast it goes (live number speed): worked out when read, except
			// while its touch rules run, when it is the speed as the touch happened
			// (speedHeld), so a rule that stops it does not change which rules after
			// it run: a landing and a crash on one pad.
			float speed{};
			bool speedHeld{ false };

			// <grip>: how fast its speed closes on the velocity its held moves
			// ask for, as a rate (kept over t is e to the -grip t; see
			// Evaluator::lossRate). Infinite, the default: at once. Finite, it
			// slides into a walk and out of one.
			float grip{ std::numeric_limits<float>::infinity() };

			// <drag>: how fast it loses its velocity, as a rate (kept over t is
			// e to the -drag t). 0, the default, is no drag at all; with drag
			// a thruster can no longer push it faster than a top speed.
			float drag{};

			// <friction>: at a touch with something that does not move, the speed
			// along its surface is cut by up to this share of the speed the touch
			// took off straight into it (a slide on a rough surface); and while it
			// lies on a surface (or wedged between two) that its own pull cannot
			// slide it along, it comes to rest (see Rest). 0: none.
			float friction{};

			// <mass>: how hard it is to knock (see CmdKnock). 0, when it has
			// none, is not knocked at all: a wall, a floor.
			float mass{};

			// <density>: how heavy it is for its size, water being 1; 0, when
			// it has none, is not held up by a <water>.
			float density{};

			// What its pull, thrust and drag changed its velocity by this
			// step, so the step's move is made at the mean of its velocity
			// before and after: a constant pull's v t + a t t / 2 (sweptMotion).
			// None again once a touch changes how it moves.
			Vector2f gained{};
		};
		Motion motion;

		// Seconds of blinking left (owner.blink): while above 0 it is drawn
		// only every other fifteenth of a second. It is in play all the while.
		float blink{};
		bool blinkedOut() const noexcept { return blink > 0.0f && static_cast<int>(blink * 15.0f) % 2 == 1; }

		// <surface>: this is ground. A thing with a <grip> whose middle is
		// over it has its drag and grip in place of its own (a surface that
		// gives neither leaves them as they are); the last surface in the
		// file's order wins. A part (Parts::surfaces), for a <surface> only.
		struct Surface
		{
			std::optional<float> drag;
			std::optional<float> grip;
		};
		// The drag and grip this object has this frame, its own or the
		// ground's under it, worked out by findGround (play/frame.cpp).
		struct Ground
		{
			float drag{};
			float grip{ std::numeric_limits<float>::infinity() };
			// It is a <surface> with a <flow>, going now.
			bool flows{ false };
		};
		Ground ground;

		// How fast a <surface>, an <air> or a <water> goes, and what a reset
		// puts back. A part (Parts::flows), for one with a <flow> only.
		struct Flow
		{
			Vector2f speed;
			Vector2f start;
		};
		// <air>, <water>: what is in it, and has a <mass>, is brought to its
		// speed, losing the difference at the rate `drag` for a mass of 1; and
		// a water holds up what has a <density>. A part (Parts::fluids).
		struct Fluid
		{
			float drag{};
			bool water{ false };
		};
		// <gravity>: what pulls each thing with a <mass> whose middle is in it,
		// in place of its own <acceleration>. A part (Parts::gravities).
		struct Gravity
		{
			Vector2f pull;
		};
		// What this object is in this frame, of those (findSurroundings,
		// play/frame.cpp): a rate its speed is lost at, over its mass; what the
		// flows add to it a second; how much of its own pull the water takes
		// off; and a gravity in place of its own.
		struct Surroundings
		{
			float drag{};
			Vector2f push;
			float lift{};
			std::optional<Vector2f> gravity;
			bool any{ false };
		};
		Surroundings around;

		// What something lies on, as it was: its name, where it was and the
		// way it faced.
		struct Support
		{
			Name name;
			Vector2f at;
			float heading{};
		};

		// At rest (`resting`, at `at`) on one thing, or wedged between two,
		// that do not move (`on`, as they were then): it neither moves nor
		// is pulled, until one of them moves or turns, or something moves it
		// or gives it a speed. Worked out by a touch with friction
		// (play/verbs.cpp's rub), which also keeps the last surface it
		// settled on, the way out of it and how many seconds ago
		// (`settledOn`, `settledNormal`, `settledAge`), for one wedged
		// between two. A part (Parts::rests), for an object with <friction>.
		struct Rest
		{
			bool resting{ false };
			std::vector<Support> on;
			Vector2f at;
			Support settledOn;
			Vector2f settledNormal;
			float settledAge{ 1000.0f };
		};

		// <body>: it is pushed, turned and held by every other body it touches
		// or is tied to, all worked out together (play/bodies.h). A part
		// (Parts::bodies), for an object with a <body> only.
		struct Body
		{
			// Its shape, from the middle of its picture as drawn upright: the
			// corners of a convex one, clockwise, or none and a radius.
			std::vector<Vector2f> corners;
			float radius{};
			// How much of the square it turns in is beside its picture, as
			// drawn, to the left and above.
			Vector2f margin;
			bool upright{ false };
			bool rough{ false };   // it says its <friction>
			float bounce{};

			// How fast it turns, in degrees a second, and how hard it was last
			// struck (live number struck), in pixels a second.
			float spin{};
			float struck{};
			// 1 once it has come to rest, until something stirs it (live number
			// resting).
			float resting{};
			// What speeds it up this frame, a second each second, and the rate
			// its speed is lost at; and whether its keys turn it, and how fast.
			Vector2f pull;
			float drag{};
			std::optional<float> turned;
			// Something held it from below as the last frame ended.
			bool stands{ false };
		};

		// <tie>: it keeps two bodies together (play/bodies.h). A part
		// (Parts::ties); the two are named by its Tether, which draws it.
		struct Tie
		{
			enum class Kind { Pin, Rod, Spring, Rope };
			Kind kind{ Kind::Rope };
			// Where on each, from its middle as drawn upright.
			std::optional<Vector2f> onFrom;
			std::optional<Vector2f> onTo;
			float length{};         // 0: as far apart as the two are when tied
			int links{ 1 };
			float bounces{};
			float damping{};
			float holds{};          // 0: whatever pulls it

			// As long as it is laid and whole (live numbers tied and pull).
			float tied{};
			float pulling{};
			// To be parted, or has been, and where if it was touched there.
			bool cut{ false };
			bool parted{ false };
			std::optional<Vector2f> cutAt;
			std::optional<Vector2f> touchedAt;

			// Where it lies, from one end to the other, and which piece of it
			// is missing.
			std::vector<Vector2f> lies;
			std::size_t gap{ static_cast<std::size_t>(-1) };
			std::vector<Vector2f> drawnAs;
			std::size_t drawnGap{ static_cast<std::size_t>(-1) };

			// Laid anew in the next frame.
			void tieAgain() noexcept
			{
				tied = 0.0f;
				pulling = 0.0f;
				cut = false;
				parted = false;
			}
		};

		// What draws it toward other things each frame (see playOneFrame). A
		// part (Parts::pulls), for an object with a <pull> or a <seek>.
		struct Pull
		{
			// <pull>: it is pulled toward the middle of the nearest of each
			// name or group in play, by that much more speed a second (gravity
			// toward a sun, a tractor beam, a magnet).
			std::vector<std::pair<Name, float>> toward;

			// <seek>: it turns the way it is going toward the middle of the
			// nearest of `seek` in play, by at most seekRate degrees, at the
			// same speed, and its heading with it if it has one: a homing
			// missile. Empty for none.
			Name seek;
			float seekRate{};
		};

		// <dark>: an object drawn only where there is light. Unlit, only while
		// some part of it is within a light; unseen, once that has happened,
		// from then until it is reset (fog of war). `hidden` is whether it is
		// hidden this frame; `seen` whether an unseen one has been lit.
		enum class Darkness { None, Unlit, Unseen };
		struct Dark
		{
			Darkness kind{ Darkness::None };
			bool seen{ false };
			bool hidden{ false };
		};
		Dark dark;

		// <altitude>: how high it is off the ground, which it is drawn
		// raised by while its position stays where it is on the ground (so
		// what it touches is what is under it); how fast that is going up
		// (rise, less each frame by fall); and how much of the rise is kept,
		// turned upward, when it comes down (bounce). It cannot go below
		// the ground. Altitude and rise are the Moment's; a reset puts back
		// those it started with. `has` is whether it has an <altitude>.
		//
		// <shadow object="ball" />: kept under that object each frame, its
		// middle at the other's middle on the ground, and shown while the
		// other is (shadowOf; "" for nothing). A part (Parts::alofts), for
		// an object with an <altitude> or a <shadow>.
		struct Aloft
		{
			bool has{ false };
			float fall{};
			float bounce{};
			Name shadowOf;
		};

		// The size of what it shows now, in whole pixels, as every window
		// draws it: its bitmap's, or its picture's (measureShapeSize).
		Vector2f pictureSize() const;

		// Whether what a window shows for it (Window::pictureOf) changes
		// with the window's scale: a text, a circle or a
		// rectangle. A window draws those again when its scale changes, and
		// smooths them when it stretches them; the others keep hard edges.
		bool drawnAtScale() const noexcept;

		// Draws `bitmap` again at the current heading (and, for an animated
		// object, the picture that is showing) when that is not what it
		// already is, and marks the visual to be rebuilt. Does nothing for an
		// object that does not turn.
		void showHeading();

		// Motion this object is given for one frame besides its own velocity.
		// `riding` is the velocity of whatever it is riding (a collision rule
		// with <ride />, e.g. a frog on a log): worked out again every frame,
		// it counts for movement and for edge checks like velocity does, but
		// is not the object's own, so an object that steps off is at rest.
		// `hopPending` is a hop queued by a hop.*() action, made at the start
		// of the next frame's move (playOneFrame).
		Vector2f riding{};
		// Under a map's <view>: how high it stands up (0: a picture stood
		// upright), its picture flat on the ground, or left where it is.
		struct UnderView
		{
			float tall{};
			bool lies{ false };
			bool flat{ false };
		};
		UnderView underView;
		// It has a <body>: others with one meet it through Parts::bodies.
		bool isBody{ false };
		// A body the solver has put to sleep (live number resting).
		bool atRest{ false };
		// It has a <tie>, which only bodies touch.
		bool isTie{ false };
		// How far its middle is from the flowing ground it rides, so that of
		// two belts under it the nearer carries it.
		float fromFlow{ std::numeric_limits<float>::infinity() };
		Vector2f hopPending{};

		// What it carries (<carry />): the name of one other object (`what`),
		// which goes where it goes, held where it was when it was picked up
		// (`offset` from this object's top left), until a <drop />, until
		// something else is picked up, or until either is out of play
		// (playOneFrame). `dropped` is what it last let go of: not picked up
		// again until the two have stopped touching, so it can be walked away
		// from. A part (Parts::carries), given by the first <carry />.
		// A carrier with a heading takes what it carries round its pivot as
		// it turns: `fromPivot` is the way from the pivot to the carried
		// thing's middle when it was picked up at `heading`.
		struct Carry
		{
			Name what;
			Vector2f offset{};
			Vector2f fromPivot{};
			float heading{};
			// Where the two touched, where a body is pinned to the body that
			// carries it.
			Vector2f touchedAt{};
			Name dropped;
		};

		// The object's own bounding box (width/height) in whole pixels, as
		// every window draws it (pictureSize): set for every object when the
		// game loads, with no window, and again whenever what it shows changes
		// size (a look, a heading, a text's words). Collision and physics
		// code only ever reads this field.
		Vector2f size{};

		// A position that reads a text's size (name.width), which changes as
		// its words do: Game::resolveSizeDependentPositions() works it out
		// again when one of sizesOf changes. sizesUsed: the sizes it was last
		// worked out from. cellOffset: a cell's offset from its group's
		// <position>, added back each time.
		struct SizeUse
		{
			std::vector<Name> sizesOf;
			std::vector<Vector2f> sizesUsed;
		};
		struct Layout
		{
			Vector2f cellOffset{};
		};
		Layout layout;

		// What it says update="live" of: a <variable>, a half of its
		// <position> (a group's, with this one's place in it added), its
		// <heading> or an animation's <seconds>, worked out again every frame
		// from what it reads (Game::follow), after the move and before the
		// conditions. No command may write one (load/check). The
		// position and heading first, then the variables, then the animations'
		// seconds, but one that reads another of them after it.
		struct Follow
		{
			enum class Part { X, Y, Heading, Variable, Seconds };
			Part part{ Part::Variable };
			Name variable;
			WrittenValue value;
			// Seconds: whose they are, the look (index into looks.all()) or the
			// object's one animation (npos), and which picture's (index into
			// its times) or every picture's that has none of its own (npos).
			std::size_t look{ std::string::npos };
			std::size_t frame{ std::string::npos };
		};
		// The picture as it was before a <hole> was first cut in it, which a
		// reset puts back. A part (Parts::unholed), given by the first hole
		// (xge::cutHole) and taken away by a reset.
		struct Unholed
		{
			PictureId bitmap;
		};

		// A part (Parts::follows), for an object that follows something only.
		struct Follows
		{
			std::vector<Follow> each;
			// Whether `part` (x, y, heading or a variable's name) is one it follows.
			bool has(const std::string& part) const;
		};

		// <sight>: how wide it sees, half to each side of the way it faces,
		// how far, and past what it does not. A part (Parts::sights), for a
		// thing with a <sight> only; one with none sees all round.
		struct Sight
		{
			float angle{ 360.0f };
			float reach{};
			float angleStart{ 360.0f };
			float reachStart{};
			std::vector<Name> past;
			SightWay way{ SightWay::Line };
			float tile{};                 // 0: its map's, or as large as it is
			std::optional<Color> color;   // none: its cone is not drawn
			// The corners of its cone, or of each tile of it, as last drawn
			// (Drawn::beneath).
			std::vector<Vector2f> cone;
		};

		// A <stream>: particles it gives all the while it is in play. A part
		// (Parts::streams).
		struct Stream
		{
			Name particle;
			float rate{};        // a second, a live number
			float start{};       // that as written
			bool across{ false };
			bool under{ false };
			float owed{};        // parts of one not given yet
			Vector2f corner;     // where it was when it last gave
			bool goingOn{ false };
		};

		// What a <light> has besides its reach: how wide it shines and what
		// it does not shine through (as a sight looks), its color, and how
		// much of its reach comes and goes. A part (Parts::lamps), for a
		// light with any of them only.
		struct Lamp
		{
			Sight shines;
			std::optional<Color> color;   // none: white
			float flicker{};
		};

		// What it has in mind (<remember>): a thing where that one was, in no
		// list, that a <hunt>, a <chase> or a <distance> for <remembered />
		// takes for its target. A part (Parts::memories), for a thing that
		// remembers something only.
		struct Memory
		{
			std::shared_ptr<Object> place;
		};

		// How it is drawn: what it shows now and what the backends and a
		// pixel collision read of it.
		struct Drawn
		{
			// What it shows now (one of its looks, or its one sprite).
			HeldPicture picture;

			// What a sprite of <line>s was drawn as, worked out when the game
			// loads (load/expr). The window backends draw it as a picture and a
			// collision of type pixel tests it; null for every other shape. Shared,
			// not copied, with every copy of the object.
			PictureId bitmap;

			// A wall's <outline>, for a sprite that is one: `bitmap` is its
			// picture for the walls beside it now (Game::joinOutlines).
			std::shared_ptr<const Outline> outline;

			// What is drawn just beneath it, a thing of no list: the cone of
			// its <sight> (Game::drawSights). Null for all others.
			std::shared_ptr<Object> beneath;

			// A <filled>: how a share of the picture is drawn, null for all
			// others; the share of it now, and which of its <when>s holds (-1:
			// none). See Game::fillBars.
			std::shared_ptr<const Filling> filling;
			float filled{ 1.0f };
			int filledAs{ -1 };

			// True until the active Window backend has built (or rebuilt) this
			// object's own visual - set again whenever something changes what
			// should be on screen for it (e.g. a bound text display's number
			// changing - see Game::setVariable/resetObject/resetAll) so the
			// backend knows to rebuild from its picture before its next draw()
			// instead of showing a stale image. Game/Engine never draw anything
			// themselves; they only ever flip this flag.
			bool visualDirty{ true };

			// A sprite of <line>s or a <bitmap> with a heading: as it was
			// written, shared by every object made from the one definition;
			// `bitmap` is the square it turns in, with it upright (see
			// Object::Turning).
			std::vector<std::shared_ptr<const Turnable>> turnables;

			// How it shows: the whole degrees of the heading and which of the
			// turnables, so that a heading that has not moved by a whole
			// degree costs nothing. -1 for nothing shown yet.
			int turnedDegrees{ -1 };
			std::size_t turnedFrame{};
			TurnedDrawing turned;   // for touches: that one, at those degrees
		};
		Drawn drawn;

		// A text that shows a variable (a <number> of paddle1.score): its
		// pieces, so it is put together again when one changes (Game::relabel).
		// A part (Parts::boundTexts); a text with none shows no variable.
		// With looks, each look's pieces (none for one that shows no
		// number), and `pieces` are those of `look`, the one last put
		// together.
		struct BoundText
		{
			std::vector<TextPiece> pieces;
			std::vector<std::vector<TextPiece>> looks;
			std::size_t look{ 0 };
		};

		// Where a text on a <page> is: its live numbers. A part
		// (Parts::readings). Kept in step by Game::turnPages.
		struct Reading
		{
			float page{ 1.0f };      // from 1
			float pages{ 1.0f };
			float unread{};          // letters of this page still to come
			float shown{};           // and those there are, with parts of one
			float talking{};         // 1 while a talk is on in it
			std::size_t at{ 0 };     // the page those are of
			std::string text;        // what was read so far, with its marks
			std::shared_ptr<const PageLook> look;
			// What it read before anything was said on it: a reset's.
			std::optional<HeldPicture> written;
		};

		// A <tether>: a line from the middle of the object `from` names to
		// the middle of `to`'s, drawn again every frame wherever the two are
		// (drawTethers in play/frame), this object's position and size
		// following it. A part (Parts::tethers), for a <tether> sprite only.
		struct Tether
		{
			Name from;
			Name to;
			int thickness{ 1 };
			Color color{};
			// The line as last drawn, the tether's own picture, and its two
			// ends in it.
			PictureId drawn;
			Vector2f drawnFrom;
			Vector2f drawnTo;
		};

		// Its <hitbox>es (see WrittenCollisionData), any of them a touch; none,
		// its picture's box. Its kind's: they are written with its rules.
		const std::vector<Hitbox>& hitboxes() const noexcept { return kind->collisionData.hitboxes; }

		// What every object of its kind has alike (see Kind), shared.
		std::shared_ptr<Kind> kind{ std::make_shared<Kind>() };

		friend std::ostream& operator<<(std::ostream& o, Object const& f);
	};

	// A <map> (load/xml's readMap): its
	// name, its rows of characters, a character a tile, where its top left
	// is, and the size of a tile.
	struct WrittenMap
	{
		std::string name;
		std::vector<std::string> rows;
		WrittenVector2 position;
		WrittenValue tileWidth;
		WrittenValue tileHeight;

		// <columns> and <rows>: how many tiles across and down, for a map
		// written without <row>s (0 for one with them, whose rows say).
		int columns{ 0 };
		int rowCount{ 0 };

		// <cells /> and the <checks> (see WrittenCell::cells).
		bool cells{ false };
		std::vector<WrittenCheck> checks;
		// <cells><width> or <height>: a cell is that many tiles, and the
		// pieces in it stack in its tiles (a backgammon point).
		int cellWidth{ 1 };
		int cellHeight{ 1 };
		// <cells><hex />: each row half a tile further right than the one
		// above, each cell with six beside it.
		bool hex{ false };
		// <cells><gap char>: the tiles written with it are no cell (true in
		// gaps, a row after another; none when it has no gap). Edge tiles
		// are gaps too.
		std::shared_ptr<const std::vector<bool>> gaps;
		// <cells><edge char>: for each tile, the ways an edge drawn there
		// runs (EdgeWays bits); none when it has no edge.
		std::shared_ptr<const std::vector<std::uint8_t>> edges;
		// Its <view>s (see WrittenMapView).
		std::shared_ptr<const std::vector<WrittenMapView>> views;

		int across() const noexcept { return rows.empty() ? columns : static_cast<int>(rows.front().size()); }
		int down() const noexcept { return rows.empty() ? rowCount : static_cast<int>(rows.size()); }
	};

	// <collision edge="...">: its commands added to each screen edge it names
	// (top, bottom, left, right; vertical is top and bottom, horizontal left
	// and right, all every one), noting where the rule is among them: it may
	// hold only to a look (sprite=) and be passed over while touching a class
	// (unless=). False for an edge= that names none of those.
	bool addEdgeRule(WrittenCollisionData& collisions, const std::string& edges, const std::vector<WrittenCommand>& commands,
		const std::string& sprite = {}, const std::string& unlessClass = {}, const WrittenCondition& check = {}, int line = 0);

	// The tiles of a map that show this character, row by row and each row
	// left to right: column, then row, counting from 0.
	std::vector<std::pair<std::size_t, std::size_t>> tilesOf(const WrittenMap& map, char character);

	// Puts an object on a tile of the map (column and row from 0): at the
	// map's <position>, which load/expr's layOutCells moves it on from to
	// the middle of the tile. The map's name means it too, outermost of
	// its names.
	void placeOnMap(WrittenObject& object, const WrittenMap& map, std::size_t column, std::size_t row, char character = '\0');

	// Puts an object where its character starts it on the map: its one tile,
	// or between two side by side on a map that is not a cell map. False
	// when the character is on no tile or on other tiles than those.
	bool startOnMap(WrittenObject& object, const WrittenMap& map, char character);

	// A piece of a cell map on none of its tiles: put on the map, not in
	// the game, waiting to be spawned, as a piece does.
	void waitOnMap(WrittenObject& object, const WrittenMap& map, char character = '\0');

	// What a cell map with nothing on it (a next-piece box) is in the game:
	// one undrawn piece, never in play, named map.cells, that holds where
	// the map is so that pieces can be spawned or sent onto it.
	WrittenObject mapHolder(const WrittenMap& map);

	// Each <shape> among objects[first] on gets the objects its characters
	// pick: of the same map, the one waiting piece or plain object picked
	// by that character, or the group whose members are on its tiles.
	void pickShapePieces(std::vector<WrittenObject>& objects, std::size_t first);

	// Gives every text and bitmap with a style= what it leaves out of that
	// style: a text's size and color, a bitmap's scale and colors (each char=
	// it does not give). A style no <style> has, or a text left with no
	// size, stops the load.
	void applyStyles(std::vector<WrittenObject>& objects, const std::vector<WrittenStyle>& styles);

	// The looks of an object with named <animation>s, from its `sprites`
	// (each named) and `animations` (each named): first each animation, a
	// look that moves (WrittenSprite::frames), then each sprite; it starts as
	// the first. A frame naming no sprite, or a look named twice, throws,
	// saying `where`.
	void lookWithAnimations(WrittenObject& object, const std::vector<WrittenSprite>& sprites, const std::vector<WrittenFrames>& animations, const std::string& where);

	// Gives every sprite of an object (its looks and animation frames too)
	// the characters its <collisions> say are solid (WrittenSprite::solid).
	void markSolid(std::vector<WrittenObject>& objects);

	// What an object's own rules, timers and actions leave to mean itself,
	// made its name (final, so after layOutScenes): a <trigger> with no
	// object=, a collision rule's <condition> with no class= or object=, and
	// self. at the start of a name in a command's value or variable=
	// (self.x, self.score).
	void nameSelf(std::vector<WrittenObject>& objects);

	// The same for one list of commands, run by the object `name` (a path's
	// step, run by whichever object flies it). The answer is whether the
	// list said anything of itself, so changed.
	bool nameSelfIn(std::vector<WrittenCommand>& list, const std::string& name);
	bool nameSelfIn(WrittenCommand& command, const std::string& name);

	// The tests in a list (a <condition>'s) made to say self of the object
	// testing them; the commands keep self (see nameSelf), a <trigger> with
	// no object= among them.
	void nameSelfInTests(std::vector<WrittenCommand>& list);

	// Whether a command says anything of self.
	bool namesSelf(const WrittenCommand& command);

	// A test's self made `name`, and a test that names nothing made about
	// `name` (with "self", one about the object testing it).
	void nameSelfInTest(WrittenCondition& condition, const std::string& name);

	// A copy of an object, named `to` where it was `from`: what its own
	// rules, timers, actions and values said of `from` by name they now say
	// of `to` (self says itself already). What a <spawn> makes a copy from.
	// Whether its rules, actions or timers named `from` (if not, the copy
	// is of its kind, Kind), and whether its animations' commands did (if
	// not, it shows the looks of the one copied, Looks::set).
	struct Renamed
	{
		bool kind{ false };
		bool looks{ false };
	};
	Renamed renameOwn(WrittenObject& object, const std::string& from, const std::string& to);
	// who="group" in what each object says made the name of its group;
	// in one in no group it stops the load.
	void nameGroup(std::vector<WrittenObject>& objects);

	// What a rule about another object leaves to mean the object it touched:
	// other, as the object a command names (object="other") or at the start
	// of a name (other.score), in its commands and its tests. It stays other,
	// found as the rule runs; nameOther lists what each such rule can touch
	// (not the object itself; one of its own state, or of none:
	// WrittenCollisionRule::touchable), and refuses one that can touch nothing.
	void nameOther(std::vector<WrittenObject>& objects);

	// The same for the conditions in states' and scenes' timers whose commands
	// name other, the things they find (WrittenCondition::finds).
	class WrittenState;
	void nameFound(std::vector<WrittenState>& states, const std::vector<WrittenObject>& objects);

	// Whether a command, or a test, says anything of other.
	bool namesOther(const WrittenCommand& command);
	bool namesOther(const WrittenCondition& condition);

	// other made `name` in a test.
	void nameOtherInTest(WrittenCondition& condition, const std::string& name);

	// The object `from` made `to` in a list of commands: as the object one
	// names, and at the start of a variable or a value. Whether any was.
	bool renameObjectIn(std::vector<WrittenCommand>& list, const std::string& from, const std::string& to);

	// One of the numbers every object has while the game runs, read and set
	// as owner.part (ball.x, ship.velocity.y): its top left, its velocity,
	// its heading, its altitude and rise, its light, its opacity and its blink. A
	// variable of the object's own of that name wins. The one list that
	// numberOf, <set> (Game::setNumber) and the expressions' live numbers
	// (Game::refreshLive) all go by: a new part is a row in liveParts.
	struct Parts;
	struct LivePart
	{
		const char* name;
		float& (*of)(Parts& parts, Object& object);
		bool notBelowZero;   // <set> keeps it at 0 or above
		// Whether an object can have it (its part is there); null: every
		// object. One that cannot reads 0 and is not linked (Game::refreshLive).
		bool (*has)(const Parts& parts, const Object& object);
	};
	const std::vector<LivePart>& liveParts();

	// The part of that name (velocity.x), or null.
	const LivePart* livePartNamed(const std::string& part);

	// The names of liveParts, in its order.
	const std::vector<std::string>& livePartNames();

	// The part of livePartNames() `name` ends with (after a dot), or ""
	// when it ends with none.
	std::string liveNumberPart(const std::string& name);

	// An object's number of that name as it is now: its own variable, or
	// else one of livePartNames() (a heading only if it has one); nothing
	// for neither. What a condition tests and compares with.
	std::optional<float> numberOf(const Parts& parts, const Object& object, const std::string& name);

	// Whether a text, or any text in a value (its operations' operands too),
	// names something of `owner`'s: `owner` a whole word, then a dot.
	bool saysOwner(const std::string& text, std::string_view owner);
	bool saysOwner(const WrittenValue& value, std::string_view owner);

	// Every name in `text` that starts with `from` (a whole word, followed
	// by a dot) made to start with `to` instead; whether any was.
	bool renameStart(std::string& text, const std::string& from, const std::string& to);

	// renameStart on every text in a value, its operations' operands too;
	// whether any changed.
	bool renameInValue(WrittenValue& value, const std::string& from, const std::string& to);

	// Makes each <centered> and side (<left>, <right>, <top>, <bottom>) of an
	// object's <position> the operation it means: where its middle goes,
	// less half its own width (or height), or its side on the window's,
	// named by the object's final name (so after layOutScenes).
	void centerOnOwnSize(std::vector<WrittenObject>& objects);

	// Where a <centered> puts the middle: the name, number or operation it
	// holds, its <offset> from `windowMiddle`, or `windowMiddle` itself.
	WrittenValue centeredMiddle(const WrittenValue& value, const std::string& windowMiddle);

	// What an object with no <sprite> is drawn as, which is never: an empty
	// rectangle (it only holds numbers; see WrittenObject::isDrawn).
	WrittenSprite nothingSprite();

	// Puts on the object's palette of that name (Object::Looks::palettes); false
	// (and nothing changes) if it has none of that name.
	bool wearPaletteNamed(Object& object, const std::string& name);
}
