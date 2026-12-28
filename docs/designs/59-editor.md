# The editor

**Status:** Proposed. Today's program: [gui](53-gui.md). Work: [plan, block D](../plan.md#d-an-editor-in-xgegui).

## What was wanted

`xgegui` shows a game beside two trees, File and Live. The author finds that neither works as a way to edit: one is the XML in rows, the other changes what is forgotten at the next reset. Wanted: an edit mode with toolbars and a toolbox, the tree for live data only, the file behind a button, and everything changeable in the easiest way there is.

## What others do

| Program | Taken from it |
|---|---|
| Unity | a tree of what is in the scene, an inspector that shows whatever is selected, play controls along the top |
| Unreal | the tree above the details of what is selected, a drawer of content along the bottom, and *Keep Simulation Changes*: what was changed while playing is thrown away unless kept |
| Photoshop, paint programs | tools down the left, and one bar along the top that changes with the tool |
| CAD | handles to drag, snapping, and the exact number always there to type |

They agree on nearly all of it: the work in the middle, tools left, what is selected right, things to use below, one accent color on dark grey. Someone who has used any of them should know where to look.

## The shape

- **Middle:** the game, with handles, hitboxes, speeds and paths drawn over it.
- **Left:** the toolbox: select, add, picture, map, hitbox, path, text. A bar above the game holds the chosen tool's options.
- **Right:** the live tree above, and below it everything about the one thing selected. A click in the game selects in the tree, and the other way.
- **Below:** the pieces, pictures, sounds and numbers of the game, to drag in or open; also what is wrong with the file, and the log.
- **The game file** opens in a window of its own, as text or as today's tree, at what is selected.
- Every panel can be moved, closed and put back.

## Where an edit goes

The live tree shows the running game, and a saved change has to reach the file. So there are two modes:

- **Edit:** the game stands still as a state begins. A change is written to the file at once, by [the same text model](53-gui.md#the-inspector) as today, so only its own characters change.
- **Play:** a change is to the running game alone, is marked as such, and goes at a reset unless **Keep** writes it to the file.

This needs one thing the engine lacks: for each live value, the place in the file it came from.

## What makes it hard

- **A value is often not a number.** A ball is `<centered />`, a wall's place is a sum. Dragging must not quietly put a number where a rule was: the field says how the place is said, and a drag offers to change its offset, or to replace it.
- **One element is many things.** A brick is one of 112 made by a group, and a piece may be taken by several states. An edit asks which: this one, or all that share it. The language already says both, by a row, a column or `from=`.
- **Rules are not places.** They read as sentences, each word that can change a field, made from the schema so that a new verb needs nothing here.

## Rejected

- **Nodes and wires for rules.** They hide what the XML says plainly, and a large game becomes a web.
- **A project format of its own.** The game file stays the only thing saved, and stays as its author wrote it.
