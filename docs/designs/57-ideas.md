# Ideas not built

**Status:** All ideas; nothing here is decided or built unless it says so.

## Scrolling and screen regions

- Gap: the language describes non-scrolling games (every built game fits one screen). Scrolling needs a camera, a world larger than the window, and often a fixed area (status bar).
- Where scrolling could live: **on the camera** (world fixed, a camera object follows a target; most natural, and the camera can use the motion vocabulary), **on the world** (whole world offsets; simple for auto-scroll, awkward when objects need world and screen coordinates), **on regions** (screen divided into bands each with its own scroll; how old hardware did it: a fixed HUD, parallax cheaply, no special cases).
- Camera behaviors to name: rigid follow, dead zone, lead in the facing direction; lock to the room (screen by screen) or to a track (auto-scroll); forward-only or free.
- Coordinates: dotted references would need a world/screen qualifier.
- Level data options: a grid map where characters or numbers stand for object names, expanded at load (close to a group in columns and rows); lists of named placements; tile layers for static scenery with objects for everything that acts; a legend plus rows in XML like academic VGDL.
  - Open: one layer or several, and a tile that fires a rule on entry (a trigger next to object collisions; suggested element names hitbox, map, tile).
  - Routes and branches are level data (named exits leading to regions), not a verb.

### A first shape, to be talked over

Suggested, not decided: this defines version 2, so the author wants to go through it again before any of it is built.

- **A scene has its own world and camera.** `<world>` gives the size; left out, it is the window's, and today's games do not change. A state is what the player is doing, a scene where (`scene` keeps its name for now, the author): an overworld, a town and a cave are scenes of `playing`, each its own size; an inventory is a state pushed over it.
- **Every position is a world position.** The engine turns it into a screen one for drawing, and a pointer's back, so a game file never does.
- **`edge=` is the world's edge.** The view's edge needs a word too: a shot that ends as it leaves the screen.
- **Three cameras first:** following an object (with a still zone in the middle), a screen at a time, and flying a `<path>`. The camera stops at the world's edges by itself. Smoothing, shake, zoom and a split screen are optional words for later.
- **What is off the screen keeps moving,** with a word for what waits until first seen.
- **[Layers](#layers-right-after-the-camera) come right after it:** without them the score scrolls away with the world.
- **Many scenes:** a scene is entered only by its name or a way, so Crates writes `next` and `again` in its rooms by hand. Entering the next one, this one again, or one by number would help games of one screen too.

### Layers, right after the camera

Suggested, not decided, and talked over again with the camera: the two are closely linked.

```xml
<layers>
  <layer name="sky"><order>10</order><scroll>0.1</scroll><repeat /></layer>
  <layer name="playfield"><order>30</order></layer>
  <layer name="hud"><order>100</order><scroll>0</scroll></layer>
</layers>
<object name="cloud" layer="sky"> ... </object>
```

- **A name and an optional number** (the author's idea, after BASIC's line numbers): the name is what a game calls it, the number where it is drawn. Left out, the engine numbers them as written. Gaps let a scene put a layer of its own between two of the game's.
- **`<scroll>`** is the share of the camera's movement it follows: 1 left out, less for hills far off, 0 for one that never moves.
- **Nothing is reserved for a HUD** (the author): any object on any layer may be told to keep its place in the window, and one that does is a display. The layer's names are the game's own.
- **`<repeat />`** tiles it without end.
- **Drawing only.** What touches what is still said by class.
- Open: which layer a thing is on that names none (suggested: one is marked the usual one).

### A box to look through

Wanted by the author with the camera: a text longer than its box, sliding through it. It is the camera again, smaller: something large, and a box that shows a part. So it should be one idea, a **view**, of which the window is the first.

- A scrolling text: a story, what was said before, credits rolling, a ticker along one line.
- A long list or menu, the marked one kept in sight; an inventory larger than its box.
- A small map of the whole world, and a second player's half of the screen: a view of the world at another scale or place.

## Walls that draw themselves

Suggested, for [the plan's block M](../plan.md#m-maps-that-draw-themselves). A map should say only where the walls are; corners, ends and T shapes come from which neighbours are walls too. The engine draws them, and any piece can be given a picture instead, as a picture anywhere is either drawn by the engine or brought by the game:

- **An outline, drawn by the engine** (the author's idea: neon lines, or a pattern bent round the corners). It is worked out from the edge of the whole wall inward: lines of a thickness and a color, one inside the other, then a fill; or a small pattern of characters whose first row lies along the edge, repeated along it.
  - Measuring from the edge is what makes it one rule: a bend, an end, a T and a block three tiles thick need nothing of their own. Tried on Crumbs' maze, all three came out right.
  - A margin keeps the wall in from its tile, and a radius rounds the corners.
  - A pattern's length should divide the tile, or it does not meet itself; at a T or a tight bend it breaks a little.
- **A piece's own picture, over the outline** (the author's idea: always let more be said). Name a piece, such as the corner, and give it any picture (a file, an SVG, a bitmap of characters); every tile of that shape takes it, turned to fit, and the rest keep the outline. A connector on each corner of a plain pipe is one override; a wall all in pictures is every piece overridden, so there is one system, not two.
  - The pieces: alone, end, straight, bend, tee and cross for walls one tile thick. A thick block also has a side and an inside, which only the diagonal neighbours tell from a tee and a cross.
  - A picture fills its tile and has to meet the lines at the tile's edge; that is the artist's to match.
  - One tile alone is already sayable: a character of its own, in the same class.
- It is drawn again where a wall is taken away.
- `<joins>` (Capsules) already picks a look by where the other half lies; see whether the two can be one word.

## Targets and capability profiles (long term)

- One game description, several **targets** with their own limits: resolution, color count and palette rules, sprites per frame and scanline, sprite size and colors, audio channels, input devices, memory.
  - The toolchain does its best and **reports what it gave up**: too many objects (some dropped or flickered), a sprite using too many colors (reduced), "a file named here could be recreated by hand".
  - The list of assets to redo is the useful part.
  - A recording (a `<sound>` with a `<path>`) cannot go to a target with only a sound chip: it would be reported, or stood in for by a note.
  - The declarative version is stronger than a 8-bit toolkit that swaps target code, because the description has no machine code.
- Old hardware tricks the language might say or know about: reusing the sprite budget mid-frame, a sprite-vs-background hit as a timing signal to split the screen (fixed status bar, scrolling playfield), scanline interrupts. These are implementation techniques; the declarative layer would say there are two regions and a limit and the target decides how.
- Null and software backends: a null implementation of each subsystem removes "does it exist" checks (null audio makes play-a-sound always safe; a scripted null input drives tests and AI players); a software renderer is the last fallback.
- Tables as data: keep a machine's capability or instruction table in a file, translate it once at start-up into handlers, then never look up strings in the hot path. The same shape fits target profiles and verb names resolved at load.
- Open: in the XML or a separate profile file; how much of a degradation report is possible without running the game.

## Machine-readable view of a running game

- Export a compact state (positions, velocities, score, brick grid) each frame or step so an AI agent or test reads structured text instead of pixels.
  - Pieces: frame-step the game, or split a fast reflex controller from a slow decision loop; render to a texture and dump a PNG per step for vision; for existing commercial games, emulators with frame stepping, save states, RAM search and scripting (BizHawk, RetroArch).
  - The author's larger goal: an AI that reverse-engineers a game the way a person does (find the lives counter by losing a life) and describes the scene in plain English.
- Built so far: `xgecli --frames N --seed S` steps a game with no window, `--keys` plays a `<demo>` back, `--dump` writes the state as XML, `--picture` draws the last frame into a PNG, and `--log` with `--picture-every` tells what happens, with pictures and the numbers behind them ([the command line](52-cli.md)).
- Relevance: an engine whose whole state is declared in XML is easy to export from. A null input driven by a scripted or learned player through the same command queue as a human ([states-and-conditions](07-states-and-conditions.md)).

## Game and mechanic ideas

- **Volley variants.** Contact-point angle with velocity transfer (partly built as `<deflect>`, [collisions](20-collisions.md)); energy Volley (paddles that move a little toward or away from the ball, absorbing or adding speed, small horizontal range); a third paddle driven by both players (many-to-one bindings; fairness: shorter, or solid only for the defender).
- **A game that mocks bad play:** doing badly earns power-ups with sarcastic messages, doing well takes things away (dynamic difficulty made visible); needs conditions that read performance and change stats. **Unwinnable starts:** guarantee a solvable setup or flag one that is not.
- **Combat resolution styles** (candidates for a battle verb): pairwise (matched one to one, the weaker dies), aggregate/attrition (each side loses a share by strength ratio; the stronger loses less but never nothing), dominance (the stronger wins with near-zero loss). RPG variants: using the target's stat against it, damage as a fraction of max health, reflecting a share of damage.
- **Placement and packing:** large bases on a grid; with a one-cell gap a destroyed base leaves a hole that fits one enemy base, with two cells it fits four. Footprint and spacing are game parameters worth exposing; failure modes depend non-linearly on spacing.
- **Balance math, as value helpers:** saturate (0 to 1), diminishing returns, smooth steps, switching a term off by multiplying with a comparison result ([values-and-names](04-values-and-names.md)).
- Observations: a successful game's new mechanics become a genre named after it; simulators keep adding fidelity (a physics layer may be asked to model a machine); some games hide a very different game under a simple opening (how much of a game should one XML file hold).
- Candidate next games: a step on from Swarm Dive (a capture beam, a formation that breathes).

## Smaller ideas

- A rule that must be looked at every frame even when nothing moves (show and hide exist: `<reveal>` and `<die />`); a general way to say where in a sequence of rules a touch falls if `unless` is not enough ([collisions](20-collisions.md)).
- Evenly spaced group members (`count`, `gap`).
- Polish: a per-glyph or per-value offset in the text vocabulary (a score "1" looks too close to the center line).
- Performance-driven conditions, state predicates (no moves left, a timer).

## Looked at for the plan and left out

Large pieces weighed when [the plan's blocks](../plan.md) were proposed, and why each is not there.

- **Games in several languages:** the shipped games say few words, and text is one glyph after another, so many scripts could not be drawn anyway. An optional word can come after 1.0 without breaking a file.
- **Phones and touch:** a target's job, not the engine's: `web-js` writes a page any phone opens, and what is missing is buttons to touch.
- **Reading other description languages** (VGDL, PuzzleScript): their rules are find and replace on a grid or collisions alone, so what came in would be neither theirs nor good XML here.
