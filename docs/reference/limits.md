# Known limitations

What the engine cannot do today. Why, and what might come, is in the [design files](../designs/00-designs.md); what is next is [the plan](../plan.md).

## Movement and collisions

- A `pixel` touch reads its slope from four pixels round the point, so stairs of one-pixel steps are a slope. It is exact to half a pixel; lines meant to touch should be at least 2 pixels thick. Text and images cannot be `pixel`.
- `unless=` names a class, not an object.
- `<ride />` lends velocity a frame at a time; it does not attach.
- Air, water and a gravity are boxes, whatever is drawn, and flow one way at one speed all through: no whirlpool, no wind that weakens. A thing in water does not push another, or the water, up.
- `<wrap />` assumes a lane spaced with its objects' size in mind.

## Jumping, steering and paths

- Jumps are an instant step (`<hop>`), a timed straight line with an optional drawn arc, or a fixed arc under a pull (`<jump>`). No air control.
- What blocks a sight or a noise blocks it whole: there is no half-heard noise, and the dark hides nothing from a `<sight>`.
- A `<chase>` goes round only what its `<avoid>` names, by tiles, so not by the very shortest way; an `<aim>` goes straight. In a `<flock>` each looks at every other, so hundreds are slow.
- A path's legs are straight or an arc, all at one speed. Enemies fire on timers from wherever they are (a shard behind others fires through them).
- Cell pieces jump a cell at a time; nothing glides. A `<go>` on cells keeps its speed until the next turn, and steps at most 256 cells a frame; a chain cannot wrap round the map.
- Cell checks cannot find touching groups of alike pieces, and a map has no hidden rows. `<random />` is a plain pick; a bag of seven is a holder (Quadfall's).
- `<undo />` takes back presses only (turn-by-turn games); there is no rewind of an action game.
- A spawn picks no number by weight: Doubles draws its 2 or 4 with a formula on `<random>`.
- `<facing>` is one of four ways (diagonals only from two held keys) and never turns the picture.

## Pictures and sound

- Engine-drawn pictures are fixed at load (an SVG at one scale); they can be turned, swapped for another look, recoloured, mirrored and holed.
- A run of cells from a sheet takes the animation's time, not one each. An object with a `<heading>` cannot take a palette swap.
- Turning keeps two pictures per object; a big drawing costs four bytes a pixel of its box. A picture (lines, polygons, a bitmap, a text, a cut from a sheet or an SVG) is at most 4096 pixels on a side; a larger one stops the load.
- Text is one glyph after another: no hinting, kerning or shaping (no ligatures, nothing right to left). A font with CFF outlines may not load.
- An object's own variable named `width` or `height` shadows its size.
- Written music is a chip's: one wave a part. A sound is made when the window opens, so notes cannot follow a variable.
- A recording is at most 60 seconds, and a WAV must be uncompressed.
- A state's looping music restarts after a pause and cannot be silenced while current.

## Values

- Values outside a command, a condition's test or an `update="live"` number are fixed at load; a velocity and a size cannot be live, and a text showing a live game variable shows it as it was at load. A class condition cannot compare each object with its own other variable.
- No "if" among the operations: a comparison is a 1 or 0 to multiply by.
- A `<divide>` by something not known at load gives 0; only positions and timer intervals are worked out again.
- A name in a value is only text to the schema, so a typo in one is found at load, not by validation. Without Xerces, the engine's own schema checker reads only the XSD constructs and built-in types the schemas use.
- The window's size and frame rate are read once.

## Writing a game out

- A target knows every word of the language, but not every use of one: what no shipped game does may be refused, listed with the reason ([generating a program](programs.md#generating-a-program)).
- A written game plays as the engine does, not to the last decimal: a recorded demo played in one drifts from the engine's.

## States, turns, demos

- Entering a scene draws no `<random>`s; a game-level `<random>` is drawn once.
- A state shown still is frozen whole, so a demo plays as a game of its own, not behind an attract screen. An object shown in two states runs in both.
- A state with scenes cannot be copied with `from=`, and a copied condition or timer can be replaced but not removed.
- Players taking turns see only their own game.
- A demo played on steps other than its own drifts from the recording (Prism Fall and Crumbs within seconds; card and board games not in thirty seconds).
- A demo records keys, not the mouse or a stick; game-level `<random>`s do not follow its seed; an old demo plays its keys into a changed game.
- A table of the best has no place numbers unless each member's text has its own. A save holds numbers and looks, not places.
