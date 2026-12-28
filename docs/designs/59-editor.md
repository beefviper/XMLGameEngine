# The editor

**Status:** Proposed. Today's program: [gui](53-gui.md). Work: [plan, block D](../plan.md#d-an-editor-in-xgegui).

## What was wanted

`xgegui` shows a game beside two trees, File and Live. The author finds that neither works as a way to edit: one is the XML in rows, the other changes what is forgotten at the next reset. Wanted: an edit mode with toolbars and a toolbox, the tree for live data only, the file behind a button, and everything changeable in the easiest way there is.

## What others do

| Program | Taken from it |
|---|---|
| Unity | a tree of what is in the scene, an inspector that shows whatever is selected, play controls along the top |
| Unreal | the tree above the details of what is selected, a drawer of content along the bottom, and what is changed while playing is thrown away at the end |
| Photoshop, paint programs | tools down the left, and one bar along the top that changes with the tool |
| CAD | handles to drag, snapping, and the exact number always there to type |

They agree on nearly all of it: the work in the middle, tools left, what is selected right, things to use below, one accent color on dark grey. Someone who has used any of them should know where to look.

## The shape

Two windows, each with one job (the author):

**The game's window: what is happening now.** The game in the middle, play controls along the top, and on the right the live tree with everything about the one thing selected under it. A click in the game selects in the tree, and the other way. Things can be dragged and numbers changed while the game plays. All of it is to try things out: none of it reaches the file, and a reset puts it back.

**The editor: the game file.** Opened by a button, at what is selected in the game. Everything that is to last is done here.

- **Middle:** what is selected, in the way that suits it: a picture or a map as a grid to paint, a hitbox over its picture, a path as points, a sound to hear, rules as sentences whose words can be changed. Text and today's tree of the whole file are always there as well.
- **Left:** the toolbox, with a bar along the top for the chosen tool's options.
- **Right:** the fields of the selected element.
- **Below:** the game's pieces, pictures, sounds and numbers, and what is wrong with the file.

An edit is played at once in the other window, as [today](53-gui.md#the-inspector), and changes only its own characters. Every panel can be moved, closed and put back.

## Why two

A live thing is not a line in the file. A ball at 315, 355 is `<centered />` there; a brick is one of 112 made by a group; a piece may be taken by several states. An edit made to the live thing would have to find its way back and ask which was meant. In the editor there is nothing to ask: what is changed is the element itself, and the rule stays a rule.

If a good way back is found, it can be added later.

## Rejected

- **One window with an Edit and a Play mode,** a live change written to the file by a Keep button. For the reasons above, and left open.
- **Nodes and wires for rules.** They hide what the XML says plainly, and a large game becomes a web.
- **A project format of its own.** The game file stays the only thing saved, and stays as its author wrote it.
