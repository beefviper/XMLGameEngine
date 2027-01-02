// command.h
// XML Game Engine
// author: beefviper
// date: Sept 27, 2026

#pragma once

#include "audio/voice.h"
#include "engine/keys.h"
#include "game/name.h"
#include "game/types.h"
#include "picture/page.h"
#include "picture/bitmap.h"
#include "play/chasing.h"
#include "play/round.h"
#include "play/search.h"

#include <functional>
#include <map>
#include <memory>
#include <ostream>
#include <optional>
#include <string>
#include <tuple>
#include <type_traits>
#include <utility>
#include <variant>
#include <vector>

namespace xge
{
	// A small std::visit helper: overload{lambdas...} builds a callable overload
	// set out of several lambdas, one per Command alternative.
	template <typename... Ts>
	struct overload : Ts...
	{
		using Ts::operator()...;
	};

	template <typename... Ts>
	overload(Ts...) -> overload<Ts...>;

	// What kind of picture an Object shows.
	enum class ShapeKind { Unknown, Circle, Rectangle, Text, Image, Line };

	// What an object (or one of its looks) shows, as the window draws it,
	// worked out once at load (load/expr's buildPicture). Every picture
	// the engine draws itself (<line>s, a <bitmap>, an <svg>, a tether) is
	// a Line: its pixels are the object's bitmap, and `size` is the
	// bitmap's. The engine draws the rest too, when a window asks for the
	// object's picture (Window::pictureOf): a text, a circle, a
	// rectangle, an image file.
	struct Picture
	{
		ShapeKind kind{ ShapeKind::Unknown };
		Vector2f size{};             // a rectangle's, or a Line's drawing's
		float radius{};              // a circle's
		Name color;                  // a circle's, rectangle's or text's color name
		std::string text;            // a text's words as shown now
		int textSize{};              // a text's size in pixels
		Name font;                   // a text's font file, or one of the engine's (textFont)
		// A text's <page>; none: one line. `text` then holds its marks
		// (picture/page.h), and of this page so many letters are shown.
		static constexpr std::size_t kAllLetters = static_cast<std::size_t>(-1);
		std::shared_ptr<const PageLook> page;
		std::size_t pageShown{ 0 };
		std::size_t lettersShown{ kAllLetters };
		Name file;                   // an image's file, as written
		PictureId image;             // an image's pixels, flipped as asked (the game's Resources)
		bool flipHorizontal{ false }; // an image's, drawn mirrored
		bool flipVertical{ false };

		friend bool operator==(const Picture&, const Picture&) = default;
	};

	// A Picture held by pointer: an object's is its look's, one between
	// them, until something changes it (a text's words), when edit copies
	// a shared one first.
	struct HeldPicture
	{
		HeldPicture() = default;
		HeldPicture(Picture made) : held(std::make_shared<Picture>(std::move(made))) {}

		const Picture& shows() const noexcept
		{
			static const Picture none{};
			return held ? *held : none;
		}
		operator const Picture&() const noexcept { return shows(); }
		const Picture* operator->() const noexcept { return &shows(); }
		friend bool operator==(const HeldPicture& a, const HeldPicture& b) { return a.shows() == b.shows(); }
		Picture& edit()
		{
			if (!held) { held = std::make_shared<Picture>(); }
			else if (held.use_count() > 1) { held = std::make_shared<Picture>(*held); }
			return *held;
		}

	private:
		std::shared_ptr<Picture> held;
	};

	// --- Command: what a command tag in the XML becomes once it is loaded.
	// makeCommand() (game/command.cpp) is the one place that turns a WrittenCommand
	// into one of these.

	// <bounce />, <bounce>0.7</bounce>: off what it touched, mirrored about
	// the way the touched surface faces (a screen edge, a box's side, the
	// round of a circle, the slope of a drawn line), keeping that share of
	// the speed it came in with (1 when left out; above 1 it comes off
	// faster, a bumper). See xge::bounce.
	struct CmdBounce { float share{ 1.0f }; };
	struct CmdStick {};
	struct CmdReset {};
	struct CmdDie {};

	// <wrap /> - once the object has gone right off the screen through an edge,
	// it comes back in from the opposite one (see CommandExecutor::wrap).
	struct CmdWrap {};

	// <ride />, <ride>0.33</ride> - in a collision rule about an object it is
	// touching: the object rides along with that other one, at its velocity,
	// for as long as they keep touching, or for as long as that share of the
	// smaller of the two is over the other.
	struct CmdRide
	{
		float share{};
	};

	// <carry /> - in a collision rule about an object it is touching: the
	// object picks that one up and takes it wherever it goes, until it
	// <drop />s it (see Object::Carry). One thing at a time: picking up
	// another puts the first down, and taking one another object carries
	// takes it from that one.
	struct CmdCarry {};

	// <drop /> - the object puts down what it carries, where it is.
	struct CmdDrop {};

	// <track />, in an action an <input axis="..."> triggers: the object
	// goes where the control points, across the window (an Atari paddle).
	// With path="...", its middle goes that far along the path instead, from
	// the path's <start> (0) to the end of its last leg (1): a paddle on an
	// arc, a gun on a rail.
	struct CmdTrack
	{
		Name path;
		// On cells, with <onto class="..."/>s: the cell nearest where it
		// points that holds a piece of one of those classes.
		std::vector<Name> onto;
	};

	// <deflect>45</deflect> - in a collision rule about another object: a
	// bounce whose angle depends on where along the touched side of the other
	// object it hit. Square in the middle goes straight back out; at either
	// end it leaves at maxAngle degrees, towards that end; in between, in
	// proportion. The speed is kept (see CommandExecutor::deflect). A Volley
	// paddle.
	struct CmdDeflect
	{
		float maxAngle{};
	};

	// <knock /> - in a collision rule about another object: the two meet
	// as things with weight do, along the line through the point they touch
	// (see Touch::normal): the other is sent off with what the object was
	// carrying into it, shared out by their <mass>es, and the object keeps
	// what is left. Only what has a mass is moved; one without is as
	// heavy as can be (a wall, a paddle). A knock on a thing with no mass
	// goes through it: whatever with a mass rests against its far side is
	// knocked instead, and runs its own rules as touched on that side. `bounce` (0 to 1, 1 when left out) is how much of the
	// coming together turns into going apart: 1 is pool balls, 0 leaves the
	// knocked thing going no faster than what knocked it. Nothing happens
	// unless they are coming together. See CommandExecutor::knock.
	struct CmdKnock
	{
		float bounce{ 1.0f };
	};

	// <hole>6<rough>0.5</rough></hole> - in a collision
	// rule about another object: a round hole is cut in the object's own
	// picture (a sprite of <line>s or a <bitmap>), centered where what it
	// touched struck it: a shot through a bunker, a bomb crater. `rough` (0 to
	// 1, 0 when left out) is how much of the radius each pixel at the edge
	// may keep at random, so a rough hole has a ragged edge. What is cut away
	// is not drawn and, for a <type>pixel</type> collision, not touched; a
	// reset puts the picture back whole. See xge::cutHole.
	struct CmdHole
	{
		float radius{};
		float rough{};
	};

	struct CmdMove
	{
		Direction direction{};
		float step{};
		// On a cell map: held, it steps one cell at once, waits this many
		// seconds, then steps `step` cells a second while held (0: no wait).
		float wait{};
	};

	// <settle /> - on a cell map: a shape's cells are left where they are as
	// loose pieces of the map and the shape is gone; then the map's
	// <checks> are asked. See Game::settle.
	// falls: the map's loose pieces (of `fallClass`, if named) come down
	// first, each cell of the shape by itself.
	struct CmdSettle
	{
		bool falls{ false };
		Name fallClass{};
	};

	// <slide direction="down" /> - on a cell map: a cell at a time that way
	// until the next is refused, all at once; the refusal is a touch.
	struct CmdSlide
	{
		Direction direction{};
		// class=: every piece of that class on cells, the one nearest that
		// way first; refused when none moved.
		Name objClass{};
		// <columns />: only whole columns, over the empty ones that way.
		bool columns{ false };
	};

	// <clear /> - in a cell map's check: the pieces it found are taken out
	// of the game.
	struct CmdClear { Name target; }; // the text it empties; empty: the cells found

	// <collapse /> - in a cell map's check of full rows: every loose piece
	// above the row comes down one row.
	struct CmdCollapse {};

	// <fall /> - in a cell map's check: every loose piece of the map drops
	// down its column onto what is under it.
	struct CmdFall { Name objClass; }; // only pieces of this class fall; empty: all
	// The words of this class take the typed letter, or the letters of this
	// group that are it take a look.
	struct CmdType
	{
		Name objClass;
		Name group;
		Name sprite;
	};

	// <spell object= into=>: a word laid out over a group, a letter a
	// member, or over one row of it.
	struct CmdSpell
	{
		Name from;
		Name into;
		std::optional<int> row;
	};

	// <cycle /> - a shape's cells each move on to the next cell of its
	// outline, in reading order, the last to the first.
	struct CmdCycle { bool backward{ false }; };

	// A variable a command names, owner.variable, taken apart once when the
	// command is made: the owner (an object, a path to one, or for <set> a
	// group) and the variable after the last dot. For <set>, `variable`
	// may be one of the numbers every object has (velocity.x, heading).
	struct VariableName
	{
		Name owner;
		Name variable;

		// The name as written (player.score) taken apart at its last dot.
		static VariableName of(const std::string& written);

		// As written.
		std::string written() const { return owner + "." + variable; }

		friend bool operator==(const VariableName&, const VariableName&) = default;
		// Told apart by the two names' ids.
		struct Hash
		{
			std::size_t operator()(const VariableName& name) const noexcept
			{
				return std::hash<Name>{}(name.owner) * 31u + std::hash<Name>{}(name.variable);
			}
		};
	};

	// <inc variable="ownerName.variableName" /> - add 1 (or, for <inc variable="...">5</inc>,
	// the amount) to that object's named <variable> and refresh every text object whose display is bound to it (see
	// Game::addTo and Object::BoundText).
	struct CmdIncrement
	{
		VariableName target;
		float amount{ 1.0f };
	};

	// <copy variable="player.score" into="best.score" /> - puts the number one
	// variable holds now into another, and refreshes every text bound to that
	// one (see Game::copyVariable). Both are owner.variable. A high score:
	// a condition copies the score into the best whenever it is above it.
	struct CmdCopy
	{
		VariableName from;
		VariableName into;
	};

	// <copy word="you" into="hero" /> - the word one object holds, held by
	// the other too.
	struct CmdCopyWord
	{
		Name from;
		Name into;
	};

	// <ask object="you" /> - a word is typed into it (game/asking.h).
	struct CmdAsk { Name target; };

	// <rank variable="entry.score" into="table" /> - the entry goes into a
	// table of the best, a <group> whose members are its places, the best
	// first: it takes the place of the first member whose variable of that
	// name is below its own, with every variable it has that the member has,
	// and the members from there on move down a place, the last one falling
	// off. Below them all, nothing happens. See Game::rank.
	struct CmdRank
	{
		VariableName entry;    // the entry and what orders it
		Name table;     // the group
	};

	// <alternate><player state="player1" /><player state="player2" /></alternate> -
	// the game from here is played by that many players taking turns, each
	// with a game of their own, all starting as the game is now. The first
	// player plays first; each player's state= (optional) is pushed whenever
	// their turn comes up, a screen saying whose it is. See Game::startTurns.
	struct CmdAlternate
	{
		std::vector<Name> players;
	};

	// <demo /> - the game's recorded <demo> plays, the attract mode: a new
	// game, played by the keys recorded, until a key is pressed or the
	// recording ends, and then a new game again. See Engine.
	struct CmdDemo {};

	// <fullscreen /> - the window fills the screen, or goes back to the window
	// it was. See Engine::update.
	struct CmdFullscreen {};

	// <people>2</people> - the first that many seats are people's, the rest
	// the computer's where a state's <computer seat> plays them.
	struct CmdPeople { int count{ 1 }; };

	// <draw random="fen">: those random numbers so many on, or back.
	struct CmdDraw
	{
		Name random;
		bool back{ false };
		int times{ 1 };
	};

	// <switch view="turned">: each map that has that view is seen in it, or
	// each in its next (by 1) or previous (by -1), after gliding there.
	struct CmdSwitch
	{
		Name view;
		int by{ 0 };
		float seconds{ 0.0f };
	};

	// <pass /> - the turn passes to the next player still in: this player's
	// game is put away as it is, theirs comes back. See Game::passTurn.
	// By a member of a group that takes turns, the next member's turn; with
	// member=, the turn of the group's member of that number (0: nobody's),
	// the group named by object= or else the doer's. See Game::passPlayers.
	struct CmdPass
	{
		Name group;
		int member{ -1 };
	};

	// <out /> - this player is out of the game, and the turn passes; when
	// another is still in, nothing after it in the list runs, and when none
	// is, what follows does (<out /><reset />). See Game::passTurn.
	struct CmdOut {};

	// <dec variable="ownerName.variableName" /> - the opposite of <inc />: takes 1 off that
	// object's named <variable> and
	// refreshes every text bound to it.
	struct CmdDecrement
	{
		VariableName target;
		float amount{ 1.0f };
	};

	// <hop direction="up">distance</hop> - in an object's own <action>: one
	// step of `distance` pixels a press (a diagonal goes it along both, or
	// <x> and <y>). `direction` is the way it then faces, `step` the whole
	// hop. With <seconds> it takes that long through the air, touching
	// nothing until it lands; its <arc> is how high it is drawn at half way.
	struct CmdHop
	{
		Direction direction{};
		float distance{};
		Vector2f step{};
		float seconds{};
		float arc{};
		// On cells, with <onto class="..."/>s: to the nearest cell that way
		// holding a piece of one of those classes (Game::hopOnto).
		std::vector<Name> onto;
	};

	// <hunt object="pip"><hop><x>32</x><y>48</y><seconds>0.3</seconds></hop></hunt>
	// - a hunt by hops, for an object that walks no maze: of the four hops
	// it could make (the diagonals with an <x> and a <y>, else up, down,
	// left and right by its distance), the one that lands nearest the
	// middle of the nearest in play of that name or <group>, among those that
	// stay in the window; a tie goes up before down, then left before right.
	// One hop each time it runs (a timer), so it hunts at its own pace:
	// the hornet in Cube Hop. A hop under way, or nothing to hunt, and it stays.
	struct CmdHuntHop
	{
		Name target;
		float across{};
		float down{};
		bool diagonal{ false };
		float seconds{};
		float arc{};
	};

	// <land /> - in a collision rule about another object: coming down onto
	// its top, the object stands on it. It is put on the top, its fall stops,
	// and for the next frame it is on the ground, which a <jump> needs. Touching
	// any other side, or going up, does nothing, so a platform is solid from
	// above only. See landOnto in verbs/land.cpp.
	struct CmdLand {};

	// <jump>height</jump> - only ever in an object's own <action>: a jump up
	// under the object's own pull (its <acceleration>), rising `height`
	// pixels before it falls again. Only from the ground (after a <land />),
	// and the way across is fixed at the take-off: a held key does not steer
	// it until it lands. Scaffold's jump. See CommandExecutor::jump.
	struct CmdJump
	{
		float height{};
	};

	// <climb direction="up" class="ladder">step</climb> (or down) - only ever
	// in an object's own <action>, held like a <move>: while the object stands
	// at, or is on, an object of that class, it goes up or down it `step`
	// pixels a second, lined up with its middle, with no pull and no <land />
	// on the way, and no walking off it until it reaches either end. See
	// playOneFrame.
	struct CmdClimb
	{
		Direction direction{};
		float step{};
		Name ladderClass;
	};

	// <chase object="player">90<near>100</near></chase> - the
	// object heads straight for the middle of the nearest one in play of that
	// name or <group>, at `speed` pixels a second; within `near` pixels of it
	// (0 when left out: never) it stops instead. Once: a timer that repeats
	// it keeps it on the trail. `way` is how it heads for it (method=); with an
	// <avoid>, round those of a class or name, as `avoidBy` finds the way: on
	// tiles of that size (0: its own), or with its corners rounded so much.
	struct CmdChase
	{
		Name target;
		float speed{};
		float stopWithin{}; // not "near": windows.h defines near (and far) as nothing
		ChaseWay way{ ChaseWay::Straight };
		Name avoidClass;
		Name avoidObject;
		AvoidWay avoidBy{ AvoidWay::Field };
		float avoidTile{};
		float avoidBend{};
		bool avoids() const noexcept { return !avoidClass.empty() || !avoidObject.empty(); }
	};

	// <flock class="starling">110<near>60</near><apart>2</apart>...</flock> -
	// the object goes on at `speed` the way all that pulls it adds up to, its
	// own way now counting 1: of those within `reach` pixels, away from the
	// close, as the others go, to their middle; and to or from the nearest of
	// some others. Once, as <chase>.
	struct CmdFlock
	{
		struct Pull
		{
			bool away{ false };
			Name objClass;
			Name object;
			float weight{};
		};
		Name objClass;
		Name object;
		float speed{};
		float reach{};
		float apart{};
		float alike{};
		float together{};
		std::vector<Pull> pulls;
	};

	// <go direction="left">2</go> - only ever in an object's own <action>,
	// once for each press, for an object that walks a <maze>: it turns that
	// way at the first gap there is and keeps going, `speed` pixels a second,
	// until a wall stops it; turned straight round, it goes back at once.
	// The mouse's stick in Crumbs. See play/maze.h.
	struct CmdGo
	{
		Direction direction{};
		float speed{};
	};

	// <hunt object="mouse">2<ahead>4</ahead><with object="ginger"
	// /><retreat object="corner">8</retreat></hunt> - for an object that walks
	// a <maze>: from now on, at every tile, it takes the open way (never back
	// the way it came) whose next tile is nearest its target, as Crumbs'
	// cats do. The target is the middle of the nearest one in play of that
	// name or <group>; `ahead` tiles in front of the way that one faces;
	// with a partner, as far past that point again as the partner is short of
	// it (Patch's pincer); and while the hunter is within `retreatWithin`
	// tiles of what it hunts, the middle of `retreatTo` instead (Socks backing
	// off). Kept until another <hunt>, a <go>, a <wander> or a reset. See
	// play/maze.h.
	struct CmdHunt
	{
		Name target;
		float speed{};
		float ahead{};
		Name partner;
		Name retreatTo;
		float retreatWithin{};
		// <search />: the first step of the shortest way to the target's tile
		// (play/search.h), not the next tile nearest it, and how it is found.
		bool search{ false };
		WaySearch method{ WaySearch::Breadth };
		int tiles{ 0 };   // it looks at a tick, going on where it left off; 0: all at once
	};

	// <noise>120<past class="wall" /></noise> - heard this once, at the end
	// of the step, by everything in play with a <hears> about its maker,
	// within `reach` pixels of the maker's middle, with nothing of the
	// classes `past` between. See Game::hearNoises.
	struct CmdNoise
	{
		float reach{};
		std::vector<Name> past;
	};

	// <remember object="hero" /> - the object keeps in mind where the
	// nearest in play of that name is now, or, of the maker of a noise it is
	// hearing, where the noise was; <forget /> - and no longer.
	struct CmdRemember
	{
		Name target;
	};
	struct CmdForget {};

	// <throw who="other">400<fade>120</fade></throw> - everything in play of
	// that name with a <mass> gains that much speed, over its mass, straight
	// away from the middle of the object running it: less the further off,
	// and nothing at `fade` pixels. See Game::throwAway.
	struct CmdThrow
	{
		Name target;
		float speed{};
		std::optional<float> fade;
	};

	// <wander>1</wander> - for an object that walks a <maze>:
	// at every tile it takes an open way at random, never back the way it
	// came: a frightened cat. Kept as a <hunt> is.
	struct CmdWander
	{
		float speed{};
	};

	// <aim object="player" /> - the object turns to the nearest one in play
	// of that name or <group>: its next <fire>s go straight at where that was,
	// at any angle, and its <facing> (or <heading>) turns that way. Kept until
	// it aims again, is reset, or a key moves it. With <lined>8</lined>, only
	// along one of the eight ways (across, up or down, or a true diagonal),
	// when that one is within 8 pixels of one; otherwise it is refused, and
	// what follows it in the timer does not run. See aimAtNearest in verbs/aim.cpp.
	struct CmdAim
	{
		Name target;
		bool lined{ false };
		float within{};
		Name lead;  // <lead object="shot" />: where the target will be when a shot of that piece's speed meets it
	};

	// <become sprite="blue" /> - the object shows another of its named
	// <sprite>s from now on (its look; a reset goes back to the first), or,
	// with object="name", every object of that name or <group> does: a row of
	// ice turning blue when it is stood on, a light going green. A collision
	// rule with sprite="..." runs only while its object shows that sprite, so
	// a look is also a simple state. With from="normal", only an object
	// showing that look changes: the cats take fright, but not the eyes of
	// one already chased off. See Object::looks. With style="angry" (beside or
	// instead of sprite=) its bitmaps that take a style take that one instead:
	// the same pictures in other colors, a palette swap (Object::Looks::palettes).
	struct CmdBecome
	{
		Name sprite; // empty: the look stays
		Name target; // empty: the object running the command
		Name from;   // from="normal": only one showing that look; empty: any
		Name style;  // empty: the colors stay
	};

	// <reveal object="house">count</reveal> - brings back the first `count`
	// (1 when left out) objects of that name or <group> that are out of play
	// (inactive at the start, or taken out by <die />), each where it started
	// and at its own starting velocity. Where <release> puts them in the
	// middle of the object running it (rocks breaking), this puts them where
	// they belong: a snow house built a block at a time, a door that appears.
	struct CmdReveal
	{
		Name target;
		int count{ 1 };
	};

	// <reverse /> - the object's velocity turns round, both ways at once: a
	// fire imp dancing along the top of the screen changing its mind (from a <timer>),
	// or anything bouncing back off something it has no edge to bounce from.
	struct CmdReverse {};

	// <thrust direction="up" burn="fuel">144</thrust> - only ever in an
	// object's own <action>: while the key is held the object's velocity
	// gains `amount` pixels a second each second in that direction (a thruster), where
	// <move> would set the velocity itself. burn names one of the object's own
	// <variable>s that 60 a second is taken off while the thrust is on, and the
	// thrust does nothing while it is at 0 or below (fuel); empty means free
	// (see playOneFrame).
	struct CmdThrustAcross
	{
		Direction direction{};
		float amount{};
		Name burn;
	};

	// <turn direction="counterclockwise">180</turn> (or clockwise) - only ever in an object's own
	// <action>: while the key is held the object's heading changes by `rate`
	// degrees a second, counterclockwise for left and clockwise for right
	// (see Object::heading, playOneFrame). Held like a <move>.
	struct CmdTurn
	{
		Direction direction{};
		float rate{};
	};

	// <thrust burn="fuel">0.12</thrust> - only ever in an object's own <action>:
	// while the key is held the object's velocity changes by `amount` every
	// frame along the way it is facing (its heading), where <thrust direction> pushes
	// along an axis. burn works as it does there.
	struct CmdThrust
	{
		float amount{};
		Name burn;
	};

	// <swing direction="counterclockwise"><degrees>60</degrees><seconds>0.1</seconds></swing>
	// - only ever in an object's own <action>: while the key is held the
	// heading turns that many degrees that way (as <turn>: counterclockwise takes from
	// the heading, right adds) in a stroke `seconds` long, starting from
	// still, fastest half way, slowing to a stop; let go, it comes back the
	// same way to the heading it started with (a flipper). `by` is the turn
	// with its sign (counterclockwise below 0). See playOneFrame.
	struct CmdSwing
	{
		float by{};
		float seconds{};
	};

	// <release object="mediumrocks">2</release> - in a collision rule: puts
	// <stop /> - in a collision rule: the object comes to rest where it is and
	// stays there. Its velocity goes to 0, it is no longer pulled by its
	// <acceleration> or pushed by a held <thrust>, until a reset gives
	// those back. A landing.
	struct CmdStop {};

	struct CmdPushState
	{
		Name name;
	};

	// <pop /> - back to the state underneath. <pop state="wave2" /> - this
	// state goes and that one takes its place, so moving on (a wave, a room)
	// does not grow the stack the way a <push> would.
	struct CmdPopState
	{
		Name name;
	};

	// <play sound="bounce" /> - starts one of the game's <sounds> (see audio/sound.h
	// and audio/audio.h). Anywhere a command can go: a collision rule, an object's
	// action (on the press), a key in a state, a condition. The game only asks
	// for it (Sounds::request); Engine hands it to the Audio backend.
	struct CmdPlay
	{
		Name sound;
	};

	// <silence sound="thrust" /> - stops one of the game's sounds if it is
	// playing: above all a sound that loops (<loop />), which otherwise plays
	// until something silences it. Anywhere <play> can go.
	struct CmdSilence
	{
		Name sound;
	};

	// <fire object="projectileName" /> - spawn/launch a named projectile object
	struct CmdFire
	{
		Name projectileName;
	};

	// Cells about an object on a map of cells, a place a thing can be in:
	// <here /> its own cell (on any map of cells laid in the
	// same place), <around /> the eight cells round it (<straight />: only
	// the four beside it), there too, <beside direction="down-left" /> the
	// one cell that way. <alike variable="v" /> in <around>: only pieces
	// whose v is the object's own.
	struct CellPlace
	{
		enum class Where { None, Here, Around, Beside };
		Where where{ Where::None };
		bool straight{ false };
		Name alike;
		// <beside>: that way, a cell across and a cell down (0: none).
		int across{};
		int down{};
	};

	// <trigger object="objectName" action="actionName" /> - only ever appears in a
	// State's <input> list; triggers one of another object's own named <action> entries.
	// from="normal": only those of them showing that look run it.
	struct CmdTriggerAction
	{
		Name object;
		Name action;
		Name from{};
		// In a key's commands: how many after it are its <otherwise>, run
		// only when its action is refused (Engine::runAsPress).
		int otherwise{ 0 };
		// With places: each thing found (Doer::found), each one once a press
		// however the actions call one another (Minesweeper's flood).
		bool aboutFound{ false };
	};

	// <reset object="objectName" /> - only ever appears in a State's <input> or
	// <condition> (unlike the bare, untargeted CmdReset above, which is
	// also what a collision's own <reset /> produces); resets that named
	// object's position, velocity, and every <variable> back to their
	// starting values (see Game::resetObject).
	struct CmdResetObject
	{
		Name target;
	};

	// <follow path="dive" /> - the object sets off along one of the game's
	// <paths> (see Path): from an object's own rule, action or timer, that
	// object; with object="name", every object of that name or <group>, each
	// `stagger` seconds after the one before, so a line of them flies in one
	// behind another. An object already on a path finishes it first. See
	// Game::follow and Game::applyPaths.
	struct CmdFollow
	{
		Name path;
		Name target; // empty: the object running the command
		float stagger{};
		// With target: only this many of them, the nearest the object
		// running it that are not on a path already (0: all).
		int nearest{ 0 };
	};

	// <shift object="swarm"><x>2</x></shift> - moves every object of that
	// name or group by x across and y down, and the place each goes home to
	// (a path's <home />) with it. One on a path keeps on its path, and comes
	// home to the shifted place: Swarm Dive's formation sways. A reset puts
	// the place back. See Game::shift.
	struct CmdShift
	{
		Name target;
		Vector2f by;
	};

	// How an <enter> or a <reset> says which scene: by name, by a way of the
	// current scene, or by its place in the file, from the current one or
	// counted from 1. See Game::sceneMeant.
	enum class ScenePlace { None, Next, Previous, Current, Number };
	struct WhichScene
	{
		Name scene{};
		Name way{};
		ScenePlace place{ ScenePlace::None };
		float number{ 0.0f };
	};

	// <enter scene="room2" /> - that scene (its path, playing.room2) becomes
	// the current one of its state: its objects come into play and the last
	// one's stop where they are, kept as they were for when it is entered
	// again. What the state's own objects carry goes along. See Game::enter.
	// <enter way="east" /> (`way` set, `scene` empty) goes where the current
	// scene's way of that name leads, worked out when it runs.
	// <enter><next /></enter> (`place`) goes to another by its place in the
	// file. One that is not there is refused, and the <otherwise> runs.
	struct CmdEnterScene
	{
		WhichScene which;
	};

	// <reset scene="room1" /> - every object of that scene back as it started
	// (as <reset object> puts one back), and its timers started over: a room
	// full of robots again. See Game::resetScene. <reset way="out" /> resets
	// the scene that way of the current scene leads to, <reset><current />
	// </reset> the current one.
	struct CmdResetScene
	{
		WhichScene which;
	};

	// <set variable="ball.speed">value</set> - puts the value, worked out as
	// it runs, into a variable (owner.variable, and every text showing it is
	// refreshed), or into one of the numbers every object has: owner.x,
	// owner.y (its top left), owner.velocity.x, owner.velocity.y and
	// owner.heading. See Game::setNumber.
	struct CmdSet
	{
		VariableName target;
		float value{};
		// group=: the target's owner is a group, and each member takes it.
		bool everyMember{ false };
	};

	// <spawn object="shots"> with a <count>, a <position>, a <velocity> and
	// an <acceleration>, each optional - `count` new copies of the piece
	// `target` (a group: its members in turn, or at random), each put where the position says (its
	// top left, or, for a half that is <centered>, its middle; a half left
	// out, the spawner's middle) and going as the velocity says. Past its
	// <most>: no more. The values are worked out as it runs, so they can say
	// where the object spawning it is (self.x) and how it is going. See
	// CommandExecutor::spawn.
	struct CmdSpawn
	{
		Name target;
		// <count>N</count>: how many copies (1 when left out).
		int count{ 1 };
		std::optional<float> x;
		std::optional<float> y;
		bool centerX{ false };
		bool centerY{ false };
		std::optional<float> velocityX;
		std::optional<float> velocityY;
		std::optional<float> accelerationX;
		std::optional<float> accelerationY;
		// <random />: one of a group's members at random, not in turn.
		bool random{ false };
		// <member>N</member>: the group's member of that number, from 1.
		std::optional<float> member;
		// On a cell map: the column and row its top left cell goes in,
		// counting from 1 (left out: 1).
		std::optional<float> column;
		std::optional<float> row;
		// into=: the map of cells it goes on, when not its own.
		Name into;
		// <free />: in a free cell of the map, at random; with <below>N</below>,
		// one under row N.
		bool free{ false };
		int freeBelow{ 0 };
	};

	// <grow /> - an object with a <chain>: one link longer, at the tail,
	// on its next step.
	struct CmdGrow {};

	// <split /> - a piece of a <chain>: the chain is cut there. The piece
	// leaves it; the links behind it are a chain of their own, led by the
	// first of them, which takes the head's going, look and variables.
	struct CmdSplit {};

	// <fill object="land" class="line" /> - a piece on cells: the pieces of
	// that class and its own cell become `piece`, and so does every area
	// shut in by them and pieces of `piece`'s class that holds nothing.
	struct CmdFill
	{
		Name piece;
		Name lineClass;
	};

	// <through />: in a rule for a refused cell step, the step is made
	// after all, into the cell with what is there (Mossworm's turn down
	// onto a stone).
	struct CmdThrough {};

	// <shove />: in a rule for a refused cell step, what is in the way is
	// moved one cell on, the way it was met (a crate pushed); the step goes
	// on if that left the cell free. The shoved piece's own step touches
	// what is beyond it, so a crate against a wall or another crate stays.
	struct CmdShove {};

	// <merge variable="value" />: in a rule for a refused cell step, when
	// the piece in the way has the same number in that variable, it is
	// taken away and its number added to the mover's, and the step goes on.
	// A piece merged once does not merge again in the same <slide>.
	struct CmdMerge
	{
		Name variable;
	};

	// <undo />: the pieces on maps of cells, and every object's variables,
	// back as they were before the last press that moved a piece.
	struct CmdUndo {};

	// A <condition> in an action: its commands run, in order, while its
	// test about the object running the action holds (Minesweeper's flood
	// goes on only from a square with no mines round it). The test is made
	// once every object is known (WhenBody, in game/condition.h).
	struct WhenBody;
	struct CmdWhen
	{
		std::shared_ptr<WhenBody> body;
	};

	// <pick class="red" />: a picker over a board game's map of cells takes
	// up the piece of that class in its cell (column and row), one with a
	// move it can make; refused when there is none, or while the piece it
	// holds must jump on. See Game::pickPiece.
	// <only />: the one piece of that class that has a move, wherever the
	// picker is, when only one has (a jump that must be made).
	// <own />: only of the holder the picker <owns>, not of one it draws from.
	struct CmdPick
	{
		Name objClass;
		bool only{ false };
		bool own{ false };
	};

	// <place />: the piece the picker holds makes the one of its moves
	// that ends in the picker's cell. Refused when none does, and while
	// the piece can jump on (the turn is not over). See Game::placePiece.
	// By a picker of what a <holds> holds (a hand of cards), <pick /> takes
	// what it points at and <place /> lays what it holds where it points,
	// or with into= on the first of those holders that accepts it.
	struct CmdPlace
	{
		Name into;
		Name object;        // the thing placed; empty: the one running it
		Name scene;         // where to
		bool here{ false }; // the current scene
	};

	// <take />: the picker takes the other side's piece in its cell, owed
	// by a line with <take /> its last put or move made.
	struct CmdTake
	{
	};

	// <select />: a hand selects the item it points at in a <selecting>
	// holder, or lets it go again. Refused when the holder is not
	// selecting now, or holds its most already.
	struct CmdSelect
	{
	};

	// <call object="discard" />: a hand names the suit of the card it points
	// at in its own holder for that holder, waiting with a <wild> card on top.
	// Refused when the holder is not waiting or no card of its own is pointed at.
	struct CmdCall
	{
		Name holder;
	};

	// <put class="black" />: a picker puts a new piece of that class (a
	// copy of the first written) in its cell of the pieces' map. Refused
	// when the cell is taken, and, when the pieces' moves have <flank>s,
	// where it traps no line; the pieces it traps turn into its kind. See
	// Game::putPiece.
	// A piece put whose <moves> have a <close> may wall in a piece beside
	// it and claim it; then the put counts as refused, so the turn does
	// not pass.
	struct CmdPut
	{
		Name objClass;
	};

	// <count class="black" into="score.black" />: how many objects of that
	// class are in play now (pieces put this frame too), into a variable.
	struct CmdCount
	{
		Name objClass;
		VariableName target;
		// With places: how many were found (Doer::found).
		bool aboutFound{ false };
	};

	// <match group="guess" with="code" variable="hue" into="board.right" />:
	// how many members of the two (groups, or holders bottom first) hold
	// the same number at the same place, into a variable; with
	// <anywhere />, how many numbers the two share wherever they are, each
	// member counted once. With no variable it is their letters that are
	// compared, and either may be an object with a word. The members of
	// group= (of one of its rows, with <row>) can take a look by how each
	// did: matched at its place, elsewhere or nowhere.
	struct CmdMatch
	{
		Name group;
		Name with;
		Name variable;
		VariableName target;
		bool anywhere{ false };
		Name right;
		Name elsewhere;
		Name nowhere;
		std::optional<int> row;
	};

	// <send object from into>: the object's piece on map `from` goes to map
	// `into`, in that column and row (left out: the cell it is in).
	// With no object=, members of a held class: <send from into>N</send>
	// the top N of holder `from` (or <all />; from a group: every member,
	// wherever it is) into holder `into`, showing `sprite` if given
	// (Game::sendHeld).
	struct CmdSend
	{
		Name target;
		Name from;
		Name into;
		std::optional<float> column;
		std::optional<float> row;
		bool held{ false };
		int count{};
		bool all{ false };
		Name sprite;
		bool selected{ false };  // <selected />: only the selected items, wherever they lie in it
		bool fits{ false };      // <fits />: one top item that a holder of into= accepts, from the first holder of from= that has one
	};

	// <order group><random /></order>: what that holder holds, in a random
	// order (Game::orderHeld).
	struct CmdOrder
	{
		Name group;
	};

	// <despawn /> - the object takes itself out of the game; with object=,
	// every object of that name or group (Game::despawn). Not the same as
	// <die />, which leaves it in the game, out of play, for a <reveal> or a
	// <fire> to bring back: a despawned object is not there at all.
	struct CmdDespawn
	{
		Name target;
	};

	// <cut /> - the <tie> running it is parted; with object=, every one of that
	// name or group.
	struct CmdCut
	{
		Name target;
	};

	// <read object="story" /> - the rest of the letters of its page, or the
	// next page; refused on the last.
	struct CmdRead { Name target; };

	// <burst particle="spark" /> - those particles, all at once, from the object
	// running it, or with object= from each of that name or group.
	struct CmdBurst
	{
		Name target;
		Name particle;
		bool across{ false };   // from anywhere on it, not its middle
		bool under{ false };    // drawn under it, not over
	};

	// <untouchable /> - the object running it, or with object= every object
	// of that name or group, touches nothing and nothing touches it, while
	// it stays in play: drawn, moving, running its timers. <touchable />
	// turns its collisions back on (Game::setTouchable).
	struct CmdUntouchable
	{
		Name target;
	};
	struct CmdTouchable
	{
		Name target;
	};

	// <hold button="up" /> - only in a <condition> of a state's <computer>:
	// while that condition holds the computer holds the button down, as a
	// player would, and lets it go when it no longer does. See
	// Game::computerButtons.
	struct CmdHold
	{
		KeyCode button{};
	};

	// <think class="white" object="cursor" button="space"> - only in a
	// <condition> of a state's <computer>: while it holds, the computer
	// plays the board game pieces of that class. It looks `depth` moves
	// ahead (each side's in turn), weighing pieces by `worths` (by look;
	// 1 for any other), picks the best, then walks the picker to the
	// piece and to each cell of its move, a cell at a time, pressing the
	// button on each as a player would. See Game::think (game/think.cpp).
	struct CmdThink
	{
		Name objClass;
		Name picker;
		KeyCode button{};
		int depth{ 4 };
		std::vector<std::pair<std::string, float>> worths;
		Name computer;         // computer=: the <computers> entry it plays as
		Name by;               // by= on a member: the object whose look names it, looked at as it plays
	};

	struct WrittenCommand;
	struct WrittenCondition;
	struct LoadedCommand;

	// A command whose numbers name something that changes while the game
	// runs: made again from what was written each time it runs
	// (Game::makeNow). `loaded` is it as made at load, which says its kind
	// (shapeOf); `namesSelf` and `namesOther` say whom it is made for.
	struct CmdLive
	{
		std::shared_ptr<const WrittenCommand> written;
		std::shared_ptr<const LoadedCommand> loaded;
		std::string where;
		bool namesSelf{ false };
		bool namesOther{ false };   // the same for other, in a rule about touching
	};

	// Which things <names> lists: what is called something, of a class, in the
	// current scene or held by an object.
	struct NamesListed
	{
		Name objClass;
		Name holder;       // empty: what is here
		std::string none;  // said when there is none
	};

	enum class TextPieceKind { Words, Number, Choice, Word, Place, Names, Speaker };

	// A piece of a text as an object shows it (see WrittenTextPiece): what it
	// shows now, and, for a number that follows a variable, its owner and
	// name.
	struct TextPiece
	{
		TextPieceKind kind{ TextPieceKind::Words };
		std::string shown;
		Name owner;
		Name variable;
		std::vector<std::string> choices;
		NamesListed names;
		bool opens{ false };         // the first of a <paragraph>
		std::size_t ink{ 0 };        // which of its page's (PageLook::inks)
	};

	// What a number shows as a piece of that kind: itself, or the word of
	// `choices` it picks (0 the first; below 0 the first, past the
	// end the last).
	std::string showPiece(TextPieceKind kind, float value, const std::vector<std::string>& choices = {});

	// What a text of these pieces reads: one space between two.
	std::string joinText(const std::vector<TextPiece>& pieces);
	// The same for a page, with its marks (picture/page.h) and no space before
	// a comma or what ends a sentence.
	std::string joinPage(const std::vector<TextPiece>& pieces);

	// <say object="story">You take it.</say>: one more paragraph at the foot of
	// a text's page, whose oldest lines go when it is full. A piece's ink is
	// which of `styles` it is drawn with, from 1; 0: the text's own.
	// In a <talk> it is what `target` says (<say who="cook">), or nobody, in
	// the talk's own box (Talks).
	struct CmdSay
	{
		Name target;
		std::vector<TextPiece> pieces;
		std::vector<Name> styles;
		bool inTalk{ false };
	};

	// <talk name="cook" />: that talk begins (game/talks.h).
	struct CmdTalk { Name name; };
	// <again />: back to the answers this one is among.
	struct CmdAgain {};

	// <obey word="you" with="bag" />: the deed and the thing in a typed line
	// found, and what they are <told> done (Game::answerTo). With deed=, that
	// deed and no thing.
	struct CmdObey
	{
		Name word;
		Name deed;
		Name with;
	};

	using Command = std::variant<
		CmdBounce, CmdStick, CmdReset, CmdDie, CmdWrap, CmdRide, CmdCarry, CmdDrop, CmdTrack, CmdDeflect, CmdKnock, CmdHole, CmdReverse,
		CmdMove, CmdHop, CmdHuntHop, CmdLand, CmdJump, CmdClimb, CmdChase, CmdFlock, CmdGo, CmdHunt, CmdWander, CmdAim, CmdThrustAcross, CmdTurn, CmdThrust, CmdSwing, CmdStop, CmdIncrement, CmdDecrement, CmdCopy, CmdCopyWord, CmdSpell, CmdSay, CmdTalk, CmdAgain, CmdObey, CmdAsk, CmdRank, CmdAlternate, CmdPass, CmdOut, CmdDemo, CmdFullscreen, CmdPeople, CmdDraw, CmdSwitch, CmdPushState, CmdPopState,
		CmdFire, CmdCut, CmdBurst, CmdRead, CmdTriggerAction, CmdResetObject, CmdPlay, CmdSilence, CmdBecome, CmdReveal, CmdFollow, CmdShift, CmdEnterScene, CmdResetScene, CmdSet, CmdSpawn, CmdSend, CmdDespawn, CmdUntouchable, CmdTouchable, CmdHold, CmdSettle, CmdSlide, CmdClear, CmdCollapse, CmdFall, CmdCycle, CmdGrow, CmdSplit, CmdFill, CmdThrough, CmdShove, CmdMerge, CmdUndo, CmdWhen, CmdPick, CmdPlace, CmdTake, CmdSelect, CmdPut, CmdOrder, CmdCount, CmdMatch, CmdThink, CmdCall, CmdLive, CmdType, CmdNoise, CmdRemember, CmdForget, CmdThrow>;

	struct LoadedCommand
	{
		Command command;
	};

	// What kind of command it is: itself, or for one made as it runs, the
	// command it was at load.
	const Command& shapeOf(const Command& command) noexcept;

	// --- What the XML says, before any of it is evaluated.

	struct WrittenOperation;
	struct WrittenCondition;

	// A value in the XML: an element's content wherever a number is wanted.
	// A text (one number or one name), a <random>, an operation (Formula),
	// or in a <position> a <centered>, <left>, <right>, <top> or <bottom>
	// (Centered), which centerOnOwnSize makes a text once the object's name
	// is final. A new kind is a Kind here, a case in load/xml's readValue
	// and one in load/expr's evaluate.
	struct WrittenValue
	{
		enum class Kind { Expression, Random, Formula, Centered, Asked };

		Kind kind{ Kind::Expression };

		// Expression: the expression. Centered: where the middle goes, or
		// empty. Otherwise unused.
		std::string text;

		// Centered with an <offset>: how far from the window's middle the
		// object's middle goes (right or down; negative, left or up), an
		// expression. `text` is then empty. Otherwise empty.
		std::string offset;

		// Centered: which of the object's own sides goes to the window's: its
		// middle to the middle (<centered>), its left or top to the window's
		// (<left>, <top>: Start), its right or bottom to the window's (<right>,
		// <bottom>: End), then `offset` in from that side. An edge holds no text.
		enum class Edge { Middle, Start, End };
		Edge edge{ Edge::Middle };
		// Centered with object=: the object whose sides and middle it is
		// measured from, as it starts, in place of the window's. Empty: the window.
		std::string against;

		// Random: the named numbers it draws from; empty, the game's usual ones.
		std::string source;
		// Random: the two ends, each itself an expression. Neither, with a
		// source: the number itself.
		std::string min;
		std::string max;

		// Formula: the one operation it is. Shared, not copied, when a value
		// is. Random with an end that is an operation: one operation "random"
		// of two operands, `min` and `max` (each an expression or an operation),
		// and min and max above left empty.
		std::shared_ptr<const std::vector<WrittenOperation>> operations;

		// Asked: <count class="enemy" /> or <distance object="hero" />, of the
		// things this condition is about (its places too): how many they are
		// (its total is count), or how far the nearest is from what its last
		// place, a <nearest>, is measured from.
		std::shared_ptr<const WrittenCondition> asks;

		// update="live": worked out again every frame from what it reads, not
		// once as the game loads. Only an object's <variable>, the halves of
		// its <position> and its <heading> take it (Object::follows).
		bool live{ false };

		static WrittenValue expression(std::string text)
		{
			WrittenValue value;
			value.text = std::move(text);
			return value;
		}

		// Every expression written inside this value, for the ones that only
		// need to look at what the expressions name (see
		// load/expr::sizeDependenciesOf). The operands of an operation are names
		// and numbers, and are listed the same way.
		std::vector<const std::string*> expressions() const;

		// Whether working it out draws a <random> (itself, or one inside a
		// operation), so it comes out different each time.
		bool drawsRandom() const;
	};

	// An <x>/<y> pair, each still a WrittenValue.
	struct WrittenVector2
	{
		WrittenValue x;
		WrittenValue y;
	};

	// One operand of an operation: the number it is, and the role it plays
	// (`value`, or a test word such as `atleast`; see operationShape).
	struct WrittenOperand
	{
		std::string role;
		WrittenValue value;
	};

	// One arithmetic operation: `op` is the tag (add,
	// subtract, multiply, divide, smallest, largest, absolute, clamp). The
	// first operand of the four arithmetic ones is combined with each of the
	// others in turn, left to right, so that `a - b - c` is one subtract with
	// three values.
	struct WrittenOperation
	{
		std::string op;
		std::vector<WrittenOperand> operands;
	};

	// What an arithmetic tag is: its name, the role of its first operand and of
	// the others, how many operands it takes (`most` 0 for no limit), the role
	// of its last when that differs (clamp's <atmost>), and how it is printed:
	// infix with `symbol`, or as `function(a, b)` when symbol is 0.
	struct OperationShape
	{
		const char* tag;
		const char* first;
		const char* rest;
		char symbol;
		const char* function{ nullptr };
		std::size_t fewest{ 2 };
		std::size_t most{ 0 };
		const char* last{ nullptr };

		// <compare>: its second operand is named for the test, one of
		// isComparisonWord's (<value>a</value><atleast>b</atleast>), not `rest`.
		bool compares{ false };

		// The role the operand at `index` plays.
		const char* roleAt(std::size_t index) const noexcept
		{
			if (index == 0) { return first; }
			if (last && most > 0 && index + 1 == most) { return last; }
			return rest;
		}
	};

	// The shape of an arithmetic tag, or null when the tag is not one.
	const OperationShape* operationShape(const std::string& tag);

	// Every operation tag, for a mistake: "<add>, ... or <clamp>".
	std::string operationTags();

	// The tests of a <compare>, the same words as a condition's: above,
	// below, atleast, atmost, equal.
	bool isComparisonWord(const std::string& word);

	// A value as one line of text, the way a game is printed: an expression as
	// written, an operation tree in infix with its brackets.
	std::string valueText(const WrittenValue& value);

	// A <sound> as written (load/xml.cpp reads it, and load/expr.cpp turns it
	// into a SoundDesc, audio/sound.h).

	// One <note> or <rest> as written: <note pitch="C5" to="C6" wave="noise">0.1</note>.
	// wave, pitch and to are left as the words in the file; length is a value
	// (an expression or a value tag), in seconds.
	// A sound's or part's envelope and pan as written: each value empty
	// text when not given; a part's start from its sound's.
	struct WrittenVoice
	{
		WrittenValue attack;
		WrittenValue decay;
		WrittenValue sustain;
		WrittenValue release;
		bool curved{ false };
		WrittenValue pan;
		bool follow{ false }; // <pan><follow /></pan>
	};

	struct WrittenNote
	{
		bool rest{ false };
		std::string wave;   // "" means the sound's own
		std::string pitch;
		std::string to;     // "" means no slide
		WrittenValue length;
		unsigned part{ 0 }; // which <part> it is in, from 0 (0 for a sound of one part)
		WrittenVoice voice; // its sound's envelope and pan, as its part changes them
	};

	// A <wave> as written: its picture or its register read, its other
	// numbers to work out (empty text when not given).
	struct WrittenWave
	{
		MadeWave made;
		WrittenValue by;
		WrittenValue depth;
		WrittenValue fade;
		WrittenValue ring;
	};

	// One <sound name="..." wave="square"> as written; volume is empty text
	// when the sound gives no <volume>.
	struct WrittenSound
	{
		std::string name;
		std::string wave;   // "" means square
		bool loop{ false }; // <loop />
		WrittenValue volume;
		std::vector<WrittenNote> notes;
		std::string path;   // a recording (<path>), in place of notes
		WrittenValue pan;   // a recording's <pan>; empty text for the middle
		bool follow{ false }; // <pan><follow /></pan>: it sits where the object playing it is
	};

	// --- A verb's own data as written: what its tag says besides the names
	// every command may have, each part named for what it is there and a
	// std::optional when it may be left out. A struct is named for its tag
	// (WrittenInc for <inc>). A verb without one yet reads into WrittenCommand's
	// shared fields. values() lists its numbers, for
	// WrittenCommand::forEachValue.

	// One piece of a <text> or a <say>, in the order written: a fixed label
	// (<content>), a number (<number>), what its object is or holds, or the
	// names of some things.
	struct WrittenTextPiece
	{
		using Kind = TextPieceKind;
		Kind kind{ Kind::Words };
		std::string words;           // Words; Names: for none
		WrittenValue value;              // Number, Choice (which, from 0)
		std::vector<std::string> choices; // Choice: its <word>s
		bool opens{ false };         // the first of a <paragraph>
		std::string style;           // what it is drawn with in place of the text's own
		// Word (<word />): its object's word, of one that is typed off the
		// letters still to type; in a <say>, that of `object`. Place
		// (<place />): which of its group it is.
		std::string object;          // Word; Names: what holds them (empty: what is here)
		std::string objClass;        // Names

		bool hasNumber() const noexcept { return kind == Kind::Number || kind == Kind::Choice; }
	};

	// <bounce>N</bounce>: the share of its speed it keeps; left out, all.
	struct WrittenBounce
	{
		std::optional<WrittenValue> share;
		static auto values(auto& own) { return std::tie(own.share); }
	};

	// <hop>: one distance as its content, or a diagonal's <x> across and <y>
	// up or down; its <seconds> through the air (left out: at once) and the
	// <arc> it is drawn off its way (left out: none). On cells, its <onto
	// class>es: what it may land on (nothing else written: one cell). A
	// <hunt>'s <hop> is one too, its direction chosen as it hunts.
	struct WrittenHop
	{
		std::optional<WrittenValue> distance;
		std::optional<WrittenVector2> diagonal;
		std::optional<WrittenValue> seconds;
		std::optional<WrittenValue> arc;
		std::vector<std::string> onto;
		static auto values(auto& own) { return std::tie(own.distance, own.diagonal, own.seconds, own.arc); }
	};

	// <spawn object="...">: its <count> (left out: one); where the copy goes
	// (<position>, a half may be <centered>; on a cell map a <column> and a
	// <row>, or <free /> with the row it goes <below>), how it is going
	// (<velocity>, <acceleration>), each half left out when not written; and
	// of a group, <random /> or the <member> of that number.
	struct WrittenSpawn
	{
		std::optional<WrittenValue> count;
		std::optional<WrittenValue> positionX;
		std::optional<WrittenValue> positionY;
		std::optional<WrittenValue> velocityX;
		std::optional<WrittenValue> velocityY;
		std::optional<WrittenValue> accelerationX;
		std::optional<WrittenValue> accelerationY;
		std::optional<WrittenValue> column;
		std::optional<WrittenValue> row;
		bool free{ false };
		std::optional<WrittenValue> freeBelow;
		bool random{ false };
		std::optional<WrittenValue> member;
		static auto values(auto& own)
		{
			return std::tie(own.count, own.positionX, own.positionY, own.velocityX, own.velocityY, own.accelerationX, own.accelerationY,
				own.column, own.row, own.freeBelow, own.member);
		}
	};

	// <inc variable="...">N</inc> and <dec>: by how much; left out, 1.
	struct WrittenInc { std::optional<WrittenValue> by; static auto values(auto& own) { return std::tie(own.by); } };
	struct WrittenDec { std::optional<WrittenValue> by; static auto values(auto& own) { return std::tie(own.by); } };

	// <set variable="...">N</set>: what it is set to.
	struct WrittenSet { WrittenValue value; bool everyMember{ false }; static auto values(auto& own) { return std::tie(own.value); } };

	// <jump>N</jump>: how high.
	struct WrittenJump { WrittenValue height; static auto values(auto& own) { return std::tie(own.height); } };

	// <knock>N</knock>: how much of the knock bounces back, 0 to 1; left out, all.
	struct WrittenRide { std::optional<WrittenValue> share; static auto values(auto& own) { return std::tie(own.share); } };
	struct WrittenKnock { std::optional<WrittenValue> bounce; static auto values(auto& own) { return std::tie(own.bounce); } };

	// <pass member="N" />: whose turn it is next; left out, the next player's.
	struct WrittenPass { std::optional<WrittenValue> member; static auto values(auto& own) { return std::tie(own.member); } };

	// <reveal object="...">N</reveal>: how many are turned up; left out, one.
	struct WrittenReveal { std::optional<WrittenValue> count; static auto values(auto& own) { return std::tie(own.count); } };

	// <go>, <wander> and <climb>: how fast, in pixels a second.
	struct WrittenGo { WrittenValue speed; static auto values(auto& own) { return std::tie(own.speed); } };
	struct WrittenWander { WrittenValue speed; static auto values(auto& own) { return std::tie(own.speed); } };
	struct WrittenClimb { WrittenValue speed; static auto values(auto& own) { return std::tie(own.speed); } };

	// <follow path="..."><stagger>s</stagger><nearest>N</nearest></follow>:
	// the seconds between each one setting off, and how many nearest set
	// off (left out: all).
	struct WrittenFollow { std::optional<WrittenValue> stagger, nearest; static auto values(auto& own) { return std::tie(own.stagger, own.nearest); } };

	// <move direction="...">step<wait>s</wait></move>.
	struct WrittenMove { WrittenValue step; std::optional<WrittenValue> wait; static auto values(auto& own) { return std::tie(own.step, own.wait); } };

	// <turn direction="...">degrees a second</turn>; left out on a cell map.
	struct WrittenTurn { std::optional<WrittenValue> rate; static auto values(auto& own) { return std::tie(own.rate); } };

	// <thrust>N</thrust>: how hard it pushes.
	struct WrittenThrust { WrittenValue amount; static auto values(auto& own) { return std::tie(own.amount); } };

	// <deflect>degrees</deflect>: the widest angle it goes back off at.
	struct WrittenDeflect { WrittenValue widest; static auto values(auto& own) { return std::tie(own.widest); } };

	// <hole>radius<rough>share</rough></hole>.
	struct WrittenHole { WrittenValue radius; std::optional<WrittenValue> rough; static auto values(auto& own) { return std::tie(own.radius, own.rough); } };

	// <swing><degrees>N</degrees><seconds>s</seconds></swing>.
	struct WrittenSwing { WrittenValue degrees, seconds; static auto values(auto& own) { return std::tie(own.degrees, own.seconds); } };

	// <chase object="...">speed<near>N</near></chase>.
	struct WrittenChase
	{
		WrittenValue speed;
		std::optional<WrittenValue> near;
		ChaseWay way{ ChaseWay::Straight };
		std::string avoidClass;
		std::string avoidObject;
		AvoidWay avoidBy{ AvoidWay::Field };
		std::optional<WrittenValue> avoidTile;
		std::optional<WrittenValue> avoidBend;
		static auto values(auto& own) { return std::tie(own.speed, own.near, own.avoidTile, own.avoidBend); }
	};

	// <flock class="...">speed<near>N</near> and its pulls: a number each, and
	// for the last two to or from whom.
	struct WrittenFlock
	{
		WrittenValue speed, reach;
		std::optional<WrittenValue> apart, alike, together;
		struct Pull { bool away{ false }; std::string objClass, object; };
		std::vector<Pull> pulls;
		std::vector<WrittenValue> weights;   // of each pull
		static auto values(auto& own) { return std::tie(own.speed, own.reach, own.apart, own.alike, own.together, own.weights); }
	};

	// <aim object="..."><lined>N</lined></aim>: only when lined up within N.
	struct WrittenAim { std::optional<WrittenValue> lined; std::string lead; static auto values(auto& own) { return std::tie(own.lined); } };

	// <shift object="..."><x>N</x><y>N</y></shift>: by how far.
	struct WrittenShift { std::optional<WrittenValue> x, y; static auto values(auto& own) { return std::tie(own.x, own.y); } };

	// <hunt object="...">speed<ahead>N</ahead><with object="..." />
	// <retreat object="...">N</retreat><search /></hunt> in a maze (a hunt
	// by hops is a WrittenHop): tiles ahead of the one hunted, a partner, what
	// it backs off to within that many tiles, and the shortest way.
	struct WrittenThrow { WrittenValue speed; std::optional<WrittenValue> fade; static auto values(auto& own) { return std::tie(own.speed, own.fade); } };
	struct WrittenNoise { WrittenValue reach; std::vector<std::string> past; static auto values(auto& own) { return std::tie(own.reach); } };
	struct WrittenHunt
	{
		WrittenValue speed;
		std::optional<WrittenValue> ahead;
		std::string partner;
		std::string retreat;
		WrittenValue retreatWithin;
		bool search{ false };
		WaySearch method{ WaySearch::Breadth };
		int tiles{ 0 };
		static auto values(auto& own) { return std::tie(own.speed, own.ahead, own.retreatWithin); }
	};

	// <send>: on a cell map, the cell it goes to; holder to holder (and a
	// <distribute>), how many, or <all />.
	struct WrittenSend
	{
		std::optional<WrittenValue> column, row;
		std::optional<WrittenValue> count;
		bool all{ false };
		bool selected{ false };
		bool fits{ false };
		static auto values(auto& own) { return std::tie(own.column, own.row, own.count); }
	};

	// <pick><only /><most>N</most></pick>: pick the only piece that can
	// move; from how many holders a picker may hold one at once.
	struct WrittenPick { bool only{ false }; bool own{ false }; int most{ 0 }; static auto values(auto&) { return std::tie(); } };

	// <think button="..."><depth>N</depth><worth sprite="...">N</worth></think>.
	struct WrittenThink
	{
		std::string button;
		std::string computer;
		std::string by;
		std::optional<WrittenValue> depth;
		std::vector<std::pair<std::string, float>> worths;
		static auto values(auto& own) { return std::tie(own.depth); }
	};

	// <hold button="..." />: the key the computer holds down.
	struct WrittenHold { std::string button; static auto values(auto&) { return std::tie(); } };

	// <alternate><player state="..." />...</alternate>: each player's state
	// (empty for none).
	struct WrittenAlternate { std::vector<std::string> players; static auto values(auto&) { return std::tie(); } };

	// <track><onto class="..." /></track> on cells.
	struct WrittenTrack { std::vector<std::string> onto; static auto values(auto&) { return std::tie(); } };

	// <trigger>: in a key's input, how many commands after it are its
	// <otherwise>; with class=, the cells about the one running it.
	struct WrittenTrigger { int otherwise{ 0 }; static auto values(auto&) { return std::tie(); } };

	// <count class="..." into="..."><here /> or <around /></count>.

	// <settle><fall class="..." /></settle>.
	struct WrittenSettle { bool falls{ false }; std::string fallClass; static auto values(auto&) { return std::tie(); } };

	// <slide class><columns /></slide>: whole columns of it.
	struct WrittenSlide { bool columns{ false }; static auto values(auto&) { return std::tie(); } };

	// <match><anywhere /></match>: whether it compares anywhere, not by place
	// (group= and with= are kept as the command's object and from), and the
	// looks its members take.
	struct WrittenMatch
	{
		bool anywhere{ false };
		std::string right;
		std::string elsewhere;
		std::string nowhere;
		std::optional<WrittenValue> row;
		static auto values(auto& own) { return std::tie(own.row); }
	};
	struct WrittenPlacing { bool here{ false }; static auto values(auto&) { return std::tie(); } };
	struct WrittenSay { std::vector<WrittenTextPiece> pieces; bool inTalk{ false }; static auto values(auto& own) { return std::tie(own.pieces); } };
	struct WrittenTalkNamed { std::string name; static auto values(auto&) { return std::tie(); } };
	struct WrittenObey { std::string word; std::string deed; std::string with; static auto values(auto&) { return std::tie(); } };
	struct WrittenSpell { std::optional<WrittenValue> row; static auto values(auto& own) { return std::tie(own.row); } };

	// <people>2</people>: how many seats people take.
	struct WrittenPeople { int count{ 1 }; static auto values(auto&) { return std::tie(); } };

	// <enter><next /></enter>, <reset><number>3</number></reset>: which scene
	// by its place in the file.
	struct WrittenScenePlace { ScenePlace place{ ScenePlace::None }; std::optional<WrittenValue> number; static auto values(auto& own) { return std::tie(own.number); } };

	// <draw random="fen"><previous /><times>3</times></draw>.
	struct WrittenDraw { std::string random; bool back{ false }; std::optional<WrittenValue> times; static auto values(auto& own) { return std::tie(own.times); } };

	// <switch view="turned"><seconds>1</seconds></switch>.
	struct WrittenSwitch { std::string view; int by{ 0 }; std::optional<WrittenValue> seconds; static auto values(auto& own) { return std::tie(own.seconds); } };

	struct WrittenBurst { std::string particle; bool across{ false }; bool under{ false }; static auto values(auto&) { return std::tie(); } };

	using WrittenOwn = std::variant<std::monostate, WrittenBounce, WrittenHop, WrittenSpawn,
		WrittenInc, WrittenDec, WrittenSet, WrittenJump, WrittenKnock, WrittenPass, WrittenReveal, WrittenGo, WrittenWander, WrittenClimb,
		WrittenFollow, WrittenMove, WrittenTurn, WrittenThrust, WrittenDeflect, WrittenHole, WrittenSwing, WrittenChase, WrittenFlock, WrittenAim, WrittenShift,
		WrittenHunt, WrittenSend, WrittenPick, WrittenThink, WrittenHold, WrittenAlternate, WrittenTrack, WrittenTrigger, WrittenSettle, WrittenSlide, WrittenMatch, WrittenSpell, WrittenPlacing, WrittenSay, WrittenTalkNamed, WrittenObey, WrittenPeople, WrittenScenePlace, WrittenDraw, WrittenSwitch, WrittenNoise, WrittenThrow, WrittenRide, WrittenBurst>;

	// Each number among a verb's own parts that was written: a WrittenValue, or
	// an optional one, or pair, that holds something.
	template <typename Visit, typename... Parts> void visitValues(Visit& visit, Parts&... parts)
	{
		// A verb with no numbers has nothing to visit.
		if constexpr (sizeof...(Parts) > 0)
		{
			const auto one = [&](auto& part)
			{
				using Part = std::remove_const_t<std::remove_reference_t<decltype(part)>>;
				if constexpr (std::is_same_v<Part, WrittenValue>) { visit(part); }
				else if constexpr (std::is_same_v<Part, std::optional<WrittenValue>>) { if (part) { visit(*part); } }
				else if constexpr (std::is_same_v<Part, std::vector<WrittenTextPiece>>) { for (auto& each : part) { if (each.hasNumber()) { visit(each.value); } } }
				else if constexpr (std::is_same_v<Part, std::vector<WrittenValue>>) { for (auto& each : part) { visit(each); } }
				else
				{
					static_assert(std::is_same_v<Part, std::optional<WrittenVector2>>, "a verb's number is a WrittenValue, an optional one or an optional pair");
					if (part) { visit(part->x); visit(part->y); }
				}
			};
			(one(parts), ...);
		}
	}

	// One command tag from the XML - <bounce/>, <inc variable="a.b"/>,
	// <move direction="up">step</move>, ... - before its number is worked out.
	// `verb` is the tag name; the names below are the attributes any command
	// may have, and its numbers and the rest of what it says are its own
	// (`own`).

	struct WrittenCommand
	{
		std::string verb;
		int line{ 0 }; // of its tag in the game file; 0 when not known
		std::string object;    // reset, fire, release, trigger, chase, aim
		std::string variable;  // inc, dec, copy (the one read), set (the one written)
		std::string into;      // copy (the one written)
		std::string state;     // push
		std::string action;    // trigger
		std::string direction; // move, hop, thrust, turn, climb
		std::string burn;      // thrust
		std::string sound;     // play
		std::string sprite;    // become
		std::string style;     // become: the palette its bitmaps take
		std::string path;      // follow
		std::string objClass;  // climb (what it climbs)
		std::string scene;     // enter, reset
		std::string way;       // enter, reset: a way of the current scene
		std::string from;      // become, trigger: only one showing this look
		bool aboutFound{ false }; // count, trigger: run once about all its condition found (WrittenCondition::ofCommand)
		// condition (a <condition> in an action): its test, and its commands
		// as the test's own (shared; copied before it is changed). An <enter>
		// with an <otherwise> is one too (WrittenCondition::tries).
		std::shared_ptr<WrittenCondition> test;

		// The verb's own data, as written, for a verb that has any (WrittenOwn).
		WrittenOwn own;

		// Every number it holds, written or not: what self, a copy's name, a
		// scene's names and live numbers are looked for in. Not its test's.
		template <typename Visit> void forEachValue(Visit&& visit) { eachValue(*this, visit); }
		template <typename Visit> void forEachValue(Visit&& visit) const { eachValue(*this, visit); }

	private:
		template <typename Command, typename Visit> static void eachValue(Command& command, Visit& visit)
		{
			std::visit([&](auto& written)
			{
				using Own = std::remove_const_t<std::remove_reference_t<decltype(written)>>;
				if constexpr (!std::is_same_v<Own, std::monostate>)
				{
					std::apply([&](auto&... parts) { visitValues(visit, parts...); }, Own::values(written));
				}
			}, command.own);
		}
	};

	// A <timer> as written: <every> (again and again) or <after> (once), a
	// number of seconds, then the commands it runs each time it goes off.
	// See Timer.
	struct WrittenTimer
	{
		bool repeat{ true };
		WrittenValue interval;
		std::vector<WrittenCommand> commands;
		std::string name; // name="...": a scene from= this one's can put another in its place
		std::string sprite; // sprite="blue": an object's timer that counts only while it shows that look
		int line{ 0 }; // of its tag in the game file; 0 when not known
	};

	// A count of seconds that comes this close to zero has reached it, so the
	// float sums of many short steps do not miss their moment by a hair.
	inline constexpr float kTimeSlack = 1e-4f;

	// A <timer>, on an object or in a state, made ready to run. It counts
	// the seconds of each step down; a step longer than what is left sets it
	// off and the rest counts toward the next round, so it goes off as often
	// as the time passed owes, however that time is cut into steps. The
	// interval is kept as written and worked out again each time the timer
	// starts over, so <every><random><min>1</min><max>3</max></random></every> waits a
	// different time each round. An object's timers count while it is shown
	// and in play; a state's while it is the current state. A reset starts
	// them over. See Game::updateTimers.
	struct Timer
	{
		bool repeat{ true };
		WrittenValue interval;
		std::vector<Command> commands;

		// sprite="blue": it counts only while its object shows that look, and
		// starts over whenever a <become> gives it that look (even the look it
		// shows already), so <after>6</after> is six seconds of being blue.
		// Empty: it counts whatever the object shows.
		Name sprite;

		// name="fuse": on an object, its time left is the object's number of
		// that name (bomb.fuse), whole seconds rounded up, kept by
		// Game::updateTimers; `seconds` is what it starts at. In a state or a
		// scene the name only lets a from= copy replace it.
		Name name;
		float seconds{};

		// Seconds until it goes off, while `counting`; not counting means not
		// started yet (worked out on the first step it counts). `done` is a
		// once-only timer that has gone off.
		// A double: a long timer counted down in many short steps stays
		// true to the ten-thousandth of a second.
		// A state's timer keeps its own; an object's are the object's
		// (Object::clocks), its timers being its kind's (Kind::timers).
		struct Clock
		{
			double secondsLeft{};
			bool counting{ false };
			bool done{ false };
		};
		Clock clock;
		int line{ 0 }; // WrittenTimer::line
	};

	// One leg of a path as written: a step of x and y (and the commands run as
	// it sets off), or home. See Path.
	struct WrittenPathStep
	{
		bool home{ false };
		bool again{ false };
		WrittenValue x;
		WrittenValue y;
		std::optional<WrittenValue> bend;
		// In place of x and y: a way (none: it stands) for so many tiles of
		// the map its follower walks, or seconds.
		std::optional<Direction> toward;
		std::optional<WrittenValue> tiles;
		std::optional<WrittenValue> seconds;
		std::vector<WrittenCommand> commands;
	};

	// A <path> as written, in the game's <paths>. See Path.
	struct WrittenPath
	{
		std::string name;
		WrittenValue speed;
		std::optional<WrittenVector2> start;  // <start>, when written
		std::vector<WrittenPathStep> steps;
	};

	struct PathStep
	{
		bool home{ false };
		bool again{ false };   // the path from its first leg, from where it is
		Vector2f by;
		// Instead of `by`: so many tiles that way, as large as those of the
		// map its follower walks.
		std::optional<Direction> tilesToward;
		float tiles{};
		float seconds{};       // it stands so long
		// Degrees it turns through on the way, clockwise more: an arc of a
		// circle from its start to `by` (0, straight).
		float bend{};
		std::vector<Command> commands;
		// A half that names something that changes (ship.x - self.x, where
		// self is the follower) is worked out as the step sets off.
		std::shared_ptr<const WrittenValue> liveX;
		std::shared_ptr<const WrittenValue> liveY;
		// Commands that say something of the follower (self.pays, a
		// <trigger> with no object=) are its own: made for each object that
		// can fly the path when the game loads (`ownBy`, by its name), and
		// for a copy made while it runs the first time it flies it, from
		// `ownWritten` with self made that one's name. `commands` are the rest.
		std::shared_ptr<const std::vector<WrittenCommand>> ownWritten;
		std::map<std::string, std::vector<Command>> ownBy;
	};

	// A path: a way through the window that objects <follow>, written once
	// and flown by any number of them (Swarm Dive's hornets flying in and
	// diving). It is a list of legs flown one after the other at `speed`
	// pixels a second: a step moves the object by `by` from wherever the step
	// began, and runs its commands (an object's own, as on a timer: firing,
	// a sound) as it sets off; home takes it back to where it started the
	// game (its <position>, moved by any <shift>), however far it has come.
	// With a start, the object is first put there; without, it sets off from
	// where it is. The numbers are worked out once, when the game loads,
	// except a step's that name something that changes (PathStep::liveX). A follower is moved
	// by its velocity like anything else, so it collides, and a <wrap /> on
	// the way carries it round without changing what is left of the step.
	struct Path
	{
		Name name;
		float speed{};
		std::optional<Vector2f> start;  // where 0 is; when written
		std::vector<PathStep> steps;
	};

	// Works out a WrittenValue to a number; makeCommand is given one so that it can
	// stay free of the expression library (and be tested without it).
	using ValueEvaluator = std::function<float(const WrittenValue&)>;

	// Turns what the XML says into the typed Commands the engine runs. This is
	// the one place that knows what each command tag means; an unknown tag or
	// direction throws std::runtime_error naming it, so a typo in a game file
	// is reported when it loads.
	Command makeCommand(const WrittenCommand& written, const ValueEvaluator& evaluate);
	std::vector<Command> makeCommands(const std::vector<WrittenCommand>& written, const ValueEvaluator& evaluate);

	// The picture's size, with no window needed: a circle's box and a
	// rectangle exactly as written (Object::pictureSize rounds them up to
	// the pixels drawn), a Line's bitmap, a text as drawText draws it, an
	// image's pixels (Picture::image, read as the game loads).
	// ShapeKind::Unknown is {0,0}.
	Vector2f measureShapeSize(const Picture& picture);

	// A text's words as it shows them, and those drawn `scale` times its size.
	std::string wordsShown(const Picture& picture);
	Bitmap drawWords(const Picture& picture, float scale = 1.0f);

	// A text that is one owner.variable name (paddle1.score, or
	// playing.room1.tally.kills), split at the last dot; nullopt for
	// anything else. A <number> in a text that names one stays live.
	std::optional<std::pair<std::string, std::string>> parseVariableReference(const std::string& expression);

	// Formats a live numeric value for on-screen display: whole numbers print
	// without a decimal point (scores, HP, ammo, ...), matching what someone
	// hand-typing a <text> content of 0 would have written.
	std::string formatDisplayNumber(float value);

	std::ostream& operator<<(std::ostream& o, const Command& command);
	std::ostream& operator<<(std::ostream& o, const Picture& picture);
	std::ostream& operator<<(std::ostream& o, const WrittenValue& value);
}
