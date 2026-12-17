# Claiming area

**Status:** Built: on cells (Mowline) and on true lines (Fenceline). Reference: [trails and claiming area](../reference/maps.md#trails-and-claiming-area), [fields of lines](../reference/maps.md#fields-of-lines).

## What we looked for

The arcade game where a field is claimed by drawing lines across it (Qix and its kind) was the biggest genre version 1 still missed. Two originals of the kind came of it: Mowline, a mower cutting lines through tall grass on a grid, and Fenceline, which the author asked for after Mowline as "a real version, where the player leaves lines": a marker on thin fences, a tangle of lines drifting in the open, and sparks that ride the fences to force the marker off them.

## On cells: Mowline

- **The field is a map of cells.** Claimed ground is pieces of one class; unclaimed is cells holding nothing. Cells make "the area on one side of the line" a plain flood over a grid. Pixels were looked at (a picture cut by the line, as `<hole>` cuts one) and set aside: the fill would be a polygon test with no grid to count by, and a share of the field claimed would be a pixel count.
- **`<trail object>`, a part of a piece.** Each cell the piece steps out of and leaves empty gets a copy of that piece, so the line drawn is pieces like any other, which the snakes touch by the ordinary refused-step rules. A cell left holding claimed ground gets nothing, so walking on claimed ground draws no line. Rejected: a `<chain>` that grows each step, which moves its links instead of leaving them, and has no way to stop growing on claimed ground.
- **`<fill object class>`, a self verb.** Run by the piece closing the line: the pieces of `class` and its own cell become `object`, then every area that they and `object`'s class shut in, four ways, is filled if it holds nothing. "Holds nothing" is the enemy test without naming an enemy: any piece other than the claimed ground and the line keeps its area open, which is the rule of the genre (the side without the Qix) said generally. Its own cell counts because the rule runs before the step onto claimed ground is made, while the closer still stands on the line's last cell.
- **The close is a touch.** Claimed ground refuses the step, its rule goes `<through />` and fills. On claimed ground every step runs the fill, which finds no line and no empty area: no "drawing" state is kept.
- **Safe on claimed ground** is the mower counting the claimed pieces in its own cell (`<count>` with `<here />`) when a snake meets it. No new word.
- **Spawning hundreds at once.** A fill of most of the field spawns some 600 pieces in a frame, which showed the spawn's naming walking every object for every number it tried. It now gathers the names taken once a spawn. The rest of a copy's cost (some 30 ms for 600 on a fast machine) stays: a fill that large is rare, and it is one frame.

## On true lines: Fenceline

- **Polygons, not painted ground.** The author picked true lines and polygons over a picture the line paints. What is open is one polygon of lines across and down; a closed line cuts it in two along the line and the corners between its ends. Areas, "which side holds the wisp" and the share claimed are polygon sums, exact at any size, and the field's picture is drawn from the polygons only when they change. Lines across and down only keep every point on whole pixels, so meeting a line is an equal test, not a tolerance.
- **One part, `<field>`, on an object with a rectangle.** The rectangle already says the size and the open colour; the field adds the claimed colour, the lines' and the drawing's. Its live number `claimed` is the share in hundredths, read like any other, so the 75% goal is a plain condition and the score a plain `<inc>`. A rider's live `drawing` (1 out drawing) makes the genre's rule that the drifting enemy catches the marker only off the lines a plain condition on the touch, not a built-in safety.
- **Riding is a part, `<rides object>`, steered by the maze verbs.** The author saw the sparks as "a lot like the maze stuff", except that a maze is the space between walls and here the way is the line itself. Every line is ridden, buried ones inside claimed ground too: the author found it wrong that a line covered by a claimed part could not be walked again. So the lines are a network with junctions, and a rider chooses where lines meet or turn as a maze walker does at a tile: `<hunt>` the way fewest pixels along the lines from its target, `<wander>` at random, `<go>` its wish where it can. Tried first and dropped: only the open part's edge, as in the genre, which is one loop with no junctions and left the buried lines out of reach.
- **The player rides by held `<move>` keys.** A rider with no steering verb reads the keys held, goes along a line that way, straight on where lines cross, and stops where that way ends. `<draws />` lets a key pointing into the open take it out drawing, from any line beside the open part. No draw button: a key that brought it into a corner along the edge must be pressed again to go on into the open, so running along a fence never launches a line by surprise.
- **Which side stays open is "more of what meets the field".** The objects with a rule for the field are what lives in it (the wisp); the side holding more of their middles stays, the larger on a tie. This is the genre's "the side without the Qix" said without naming the enemy, as Mowline's fill says it with "holds nothing".
- **The close is a touch of the rider and its field**, so the rider's own rule for the field scores it. A free object touching the edge is a touch too, and is put back off the line, so `<bounce />` keeps the wisp inside with no new verb; touching a line still being drawn is meeting whoever draws it.
- **The engine moves riders by their sweep.** A rider's step along the edge is worked out before the move, and its velocity is set to carry it along its last straight piece, so the ordinary sweep finds it meeting the sparks and the wisp.
- **Not written out yet** by `windows-cpp` or `web-js`, nor is Mowline.

## Open

What is open here is in [the plan's backlog](../plan.md#backlog).
