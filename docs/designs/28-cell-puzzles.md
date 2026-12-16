# Cell puzzles

**Status:** Built (Crates, Doubles, Minefield; claiming area: Mowline). Open items at the end.

## What we looked for

Turn-by-turn puzzles on cells, where nothing moves until a key is pressed: box pushing (Sokoban), sliding numbers (2048) and mine finding (Minesweeper). The cell system from the [grid puzzles](06-groups.md#cells) already had steps, refused steps as touches, spawning into free cells and despawning. The question was how few words the three would add, and the games are original ones of each kind (Crates, Doubles, Minefield), not copies.

## What we chose

- **`<shove />`, a touch verb.** A worker walking into a crate is a refused step, so pushing is the worker's rule for that touch: the crate is stepped a cell on and the worker's step goes on. A crate that cannot go refuses the shove, so one crate is pushed, never two. Named `shove` because `<push>` is the state verb. Rejected: a "pushable" property on the crate, which would be a second way to say a rule.
- **Floors as layers.** The spots a crate goes on are a second map laid in the same place; a piece meets only pieces of its own map. Rejected: a non-solid piece on the same map, which would need a word for "steps over this".
- **`<here />` and `<around>` are places, not verbs.** `<count>` and `<trigger class>` take one: the cell itself, or the eight (`<straight />`: four) round it, with `<alike variable>` to count only equal neighbours. Counting mines, a crate on a spot and "is any move left" (Doubles' equal pairs) are all a count; a flood fill is a trigger to the squares around. Every layer is looked at, so a mine on its own map counts.
- **A flood runs once a piece a press.** A trigger about the cells around remembers whom it reached in the outermost trigger, so a square opening its neighbours, which open theirs, stops by itself. The load's circle check lets such a trigger through.
- **A `<condition>` in an action.** A piece picking its look from a count (a crate on a spot, a square showing 3) needed an "if" inside an action. It is the state condition's own test in a new place, its commands run where it stands in the list. Rejected: a look-by-number word (a table from values to looks), which would only cover looks. It may now hold conditions as a state's does ([conditions in more places](07-states-and-conditions.md#conditions)).
- **`<slide class>` and `<merge variable>`.** Doubles slides every number, the one nearest the wall first, so a row of 2 2 2 2 gives 4 4. Meeting an equal number is a refused step whose rule merges: the other goes, this one takes the sum, the step goes on. A piece merges once a slide. The slide is refused when nothing moved, so the new 2 written after it comes only after a real move.
- **`<undo />` a press at a time.** Before a press, the engine keeps every piece's place, look and numbers, and keeps the snapshot only if a cell piece moved; `<undo />` restores the last one. Kept only in games that have an undo key. A new scene starts with nothing to undo.
- **A new look keeps a piece centred.** A square that opens to show a number changes from a box filling its cell to a small number; the piece keeps its middle, not its corner, so the number sits where the box was. Found writing Minefield out.
- **A state's trigger reaches only the current scene.** Each room of Crates has its own worker; a key pressing `worker` must not walk those of rooms not shown. An action of an object away in another scene does nothing.

## Claiming area

The arcade game where a field is claimed by drawing lines across it (Qix and its kind) was the biggest genre version 1 still missed. Mowline is an original of the kind: a mower cuts lines through tall grass with snakes in it, and a closed line mows the patch it shuts off.

- **The field is a map of cells.** Claimed ground is pieces of one class; unclaimed is cells holding nothing. Cells make "the area on one side of the line" a plain flood over a grid. Pixels were looked at (a picture cut by the line, as `<hole>` cuts one) and set aside: the fill would be a polygon test with no grid to count by, and a share of the field claimed would be a pixel count.
- **`<trail object>`, a part of a piece.** Each cell the piece steps out of and leaves empty gets a copy of that piece, so the line drawn is pieces like any other, which the snakes touch by the ordinary refused-step rules. A cell left holding claimed ground gets nothing, so walking on claimed ground draws no line. Rejected: a `<chain>` that grows each step, which moves its links instead of leaving them, and has no way to stop growing on claimed ground.
- **`<fill object class>`, a self verb.** Run by the piece closing the line: the pieces of `class` and its own cell become `object`, then every area that they and `object`'s class shut in, four ways, is filled if it holds nothing. "Holds nothing" is the enemy test without naming an enemy: any piece other than the claimed ground and the line keeps its area open, which is the rule of the genre (the side without the Qix) said generally. Its own cell counts because the rule runs before the step onto claimed ground is made, while the closer still stands on the line's last cell.
- **The close is a touch.** Claimed ground refuses the step, its rule goes `<through />` and fills. On claimed ground every step runs the fill, which finds no line and no empty area: no "drawing" state is kept.
- **Safe on claimed ground** is the mower counting the claimed pieces in its own cell (`<count>` with `<here />`) when a snake meets it. No new word.
- **Spawning hundreds at once.** A fill of most of the field spawns some 600 pieces in a frame, which showed the spawn's naming walking every object for every number it tried. It now gathers the names taken once a spawn. The rest of a copy's cost (some 30 ms for 600 on a fast machine) stays: a fill that large is rare, and it is one frame.

## Open

What is open here is in [the plan's backlog](../plan.md#backlog).
