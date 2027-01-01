# Pictures

**Status:** Built: lines, polygons, bitmaps with inks and styles, palette swaps, SVG parts, picture sheets, tethers, flips, turning, holes, light and dark. Reference: [pictures](../reference/pictures.md).

## The one decision behind all of it

**The engine draws every picture it can, once, at load, into its own `Bitmap`; a window only shows that bitmap,** turned, mirrored or stretched as it is told ([the graphics card](75-the-graphics-card.md)). One path, `buildPicture` (`load/pictures.cpp`): read, draw, flip, keep a `Turnable` for objects with a heading. What an object shows is a typed `Picture`, never strings a backend parses. So:

- adding a picture kind changes no window backend, and every library shows the same pixels;
- an object's size is known without a window (`name.width` works in tests);
- a `pixel` collision tests exactly the pixels drawn;
- cells drawing the same picture share it.

Text and `<image>` files are made by the engine as well (plutovg reads both), so every size is known at load; they cannot be `pixel` yet. Keep new kinds on this path.

## Lines and polygons

- **`<line>`** (from, to, colour, thickness), drawn as round-ended bars of true width. Touchdown is drawn entirely from lines. Lines have no fill.
- **`<polygon>`** of `<point>`s, filled even-odd, its own kind (not mixed with lines), drawn once so `pixel`, `<hole>` and turning all work. Rejected: a `<fill />` on a closed run of lines (lines are redrawn when turned, losing holes).
- Rejected: a box with a list of parts (a second description that drifts from the picture).

## Bitmaps

- Chunky arcade sprites are small grids; an image file is not in the XML (cannot be read or diffed with the game).
- **`<bitmap>`** of `<row>`s, `.` clear and `*` solid, a whole `<scale>`, a `<color>`. Strict: an unnamed character or unequal rows stop the load. One element per row, since whitespace in text differs between the four XML libraries.
- **Inks:** more `<color char="w">`s, so a cat's eyes follow its body's looks. Rejected: two or three objects on top of each other.
- **Styles as palettes:** `<bitmap style="keeper">` takes the style's scale and inks, its own winning. About 150 lines repeated another bitmap's colours. Rejected: a separate `<palettes>` container, taking another sprite's colours by name.
- **Pictures at the bottom** (the author: bitmaps are visually noisy at the top of a file): `<pictures>` after the states holds each `<bitmap name>` and the sheets, and a sprite takes one with `<bitmap from>`, changing what it gives by the take rule.
  - Worked out on the XML before reading (`withPictures`), so nothing after it changed.
  - One picture shown by two sprites is written once.
  - The author offered `<video>` (and `<audio>`); `<pictures>` and the old `<sounds>` were proposed for being what the engine already calls them.
  - Maps stay in the objects: their rows are where things are.
- **Drawings at the bottom too** (the author: keep all the art together): a `<drawing name>` of `<line>`s or `<polygon>`s in `<pictures>`, taken whole by a sprite's `<drawing from>` (the author picked it over a whole `<sprite name>` in `<pictures>`, which would be a second way to take a bitmap). Void Drift's shards, ships and hunters, Touchdown's pod, the ladder and the card games' empty-place outlines moved; lines that are layout (Pinball's walls, Putt Park's holes, Touchdown's ground, Baseline's court) stay in their objects, like maps.
- **Palette swap:** `<become style="angry">` puts a style's colours on. Each palette an object can reach is drawn at load and shared by copies, so a swap only points at other pictures. Rejected: recolouring at run time (a pixel does not know its character). Not for an object with a heading.

## SVG parts

- A vector sprite sheet. `<image>` reads only picture files (PNG, JPEG and the like), not SVG.
- **`<svg>`**: a path, an optional part (all four of x, y, width, height, or none), `<scale>`, `<hide>` by id (a missing id is not an error).
- **lunasvg is not a backend:** no factory or choice, since a choice would only make a sprite differ. Only `picture/svg.cpp` includes it. It supports `<use>`; nanosvg does not.
- Cut the sheet close round what is drawn, since non-pixel touches use the whole box.
- Rejected: SDL_image in backends, PNG at build time, rasterizing at window size.

## Sheets

- Sprite animations and card sheets are the same idea (the author), so one neutral word for both, dead simple for a plain grid and able to say groups, margins, gaps, split runs and scattered pictures when needed.
- **Sheets named once, in the `<pictures>`:** a path, a grid (`<columns>`/`<rows>` or a `<cell>` size), `<margin>` and `<gap>` (0 when left out), `<hide>` for SVG.
  - Sprites take `<cell sheet>` by column and row or by x, y, width, height; animations take `<cell>`s and runs of `<cells>` (`<count>`, `<down />`).
  - One reader (`picture/image.cpp`, plutovg for PNG, JPEG, BMP; lunasvg for SVG), one cutter, area-average shrink.
- **Runs mirror group layout:** start, count, along or down. A run never wraps at the row's end; a split animation is two runs, as the author described it.
- **Animation cells need no sprites:** each is a sprite named `walk.N`, so `<become>`, looks and `from=` treat it like any other.
- A cell is a whole sprite: a member changing one replaces it. Open: a row or member changing only a cell's column or row (what Prism Fall 2's SVG parts do), which would let that game move onto a sheet.
- Rejected: a sheet per sprite (the path and grid said again and again); a list of cells in one string (the format's rule); wrapping runs (a hidden rule about where a row ends).

## Flip and turning

- `<flip>` is applied right after drawing, before turning, so the size is exact.
- **Turning by heading makes no pictures:** an object keeps the original (`Turnable`), the window turns it as it is shown, and a touch looks the turned pixel up in it ([the graphics card](75-the-graphics-card.md)). The square it turns in is the same at every heading, and is the object's size. Nearest sample keeps hard edges; lines are drawn turned. Only the [software ways](74-ways-to-draw.md) make a turned picture, once for each degree seen. Rejected: 72 pictures made at load; one for each degree, kept.
- **`<mirror>` makes none either:** the window shows the picture the other way round.
- Not done: smooth turned edges, fractions of a degree.

## Tethers

- A line between two things that move (a fishing line). **`<tether from to>`** is a sprite redrawn after each frame's move between the two middles; in play only while both ends are. Rejected: a `<line>` with live ends (a sprite is drawn once).
- It is drawn again only when an end has moved, and a thick line looks at the pixels near it, not at the whole box: Dockside's rope went from 152,000 hard sums a frame to 10,400.
- Open: other end points, a rope that limits distance, touches along the line.

## Holes

- Shields that shots wear away, craters. **`<hole>`** in a rule cuts a round hole (`<rough>` for a ragged edge) in the object's own picture, so the next shot goes deeper.
- Centred on the solid pixel nearest the striker's middle, not the touch point, which stays on the unchanging box edge.
- Copy on write; the whole picture is kept for a reset. Only for pictures that stay as they are (no heading, animation or second look).
- Open: decals, holes in SVG or images, a hole the shape of a bitmap (`<hole sprite>`: the arcade's shields were cut by a fixed pattern).

## Light and dark

- Dark Manor: walls seen only by a match. **`<light>`** is a radius; **`<dark>`** `unlit` draws only while lit, `unseen` from the first time lit. Only drawing changes, in one place (`drawObject`), so every library gets it.
- Rejected: darkening the screen and cutting a circle (a backend effect four times), clipping pixels to the circle, a map of seen tiles.
- **Line of sight:** `<past class>` in a `<light>` names what it does not shine through. A dark thing is lit when the line to its nearest part (a pixel in, so a touching neighbour does not count) crosses none in play; the test is `lineCrosses` (play/collision), shared with `<sees>`. Rejected: casting shadows as shapes (a backend effect), a map of seen tiles.
- Open: lights that fade at the edge, colored light and shadows ([block E](../plan.md#e-light)).
