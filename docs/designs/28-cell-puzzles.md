# Cell puzzles

**Status:** Built (Crates, Doubles, Minefield, Bramble, Geode). Open items at the end.

## What we looked for

Turn-by-turn puzzles on cells, where nothing moves until a key is pressed: box pushing (Sokoban), sliding numbers (2048) and mine finding (Minesweeper). The cell system from the [grid puzzles](06-groups.md#cells) already had steps, refused steps as touches, spawning into free cells and despawning. The question was how few words the three would add, and the games are original ones of each kind (Crates, Doubles, Minefield), not copies.

## What we chose

- **`<shove />`, a touch verb.** A worker walking into a crate is a refused step, so pushing is the worker's rule for that touch: the crate is stepped a cell on and the worker's step goes on. A crate that cannot go refuses the shove, so one crate is pushed, never two. Named `shove` because `<push>` is the state verb. Rejected: a "pushable" property on the crate, which would be a second way to say a rule.
- **Floors as layers.** The spots a crate goes on are a second map laid in the same place; a piece meets only pieces of its own map. Rejected: a non-solid piece on the same map, which would need a word for "steps over this".
- **`<here />` and `<around>` are places, not verbs.** `<count>` and `<trigger class>` take one: the cell itself, or the eight (`<straight />`: four) round it, with `<alike variable>` to count only equal neighbours. Counting mines, a crate on a spot and "is any move left" (Doubles' equal pairs) are all a count; a flood fill is a trigger to the squares around. Every layer is looked at, so a mine on its own map counts.
- **`<beside direction>` is a third place,** one cell of the eight. A rock looks at the cell under it, and at one side and the one under that; mahjong solitaire's tiles would look left and right. Rejected: ways inside `<around>` (`<around><left /></around>`), which would make a word for eight cells mean one.
- **A `<count>` of a place needs no `class=`.** What a rock asks is whether a cell is empty, and naming a class would mean a class for everything the cave holds.
- **`<slide class><columns /></slide>` closes up bare columns.** A slide of the pieces one by one would let a berry over a gap leave its column, so the column goes whole. It is a slide rather than a verb of its own because it is the same thing asked of a bigger piece: that way until something stops it.
- **A flood runs once a piece a press.** A trigger about the cells around remembers whom it reached in the outermost trigger, so a square opening its neighbours, which open theirs, stops by itself. The load's circle check lets such a trigger through.
- **A `<condition>` in an action.** A piece picking its look from a count (a crate on a spot, a square showing 3) needed an "if" inside an action. It is the state condition's own test in a new place, its commands run where it stands in the list. Rejected: a look-by-number word (a table from values to looks), which would only cover looks. It may now hold conditions as a state's does ([conditions in more places](07-states-and-conditions.md#conditions)).
- **`<slide class>` and `<merge variable>`.** Doubles slides every number, the one nearest the wall first, so a row of 2 2 2 2 gives 4 4. Meeting an equal number is a refused step whose rule merges: the other goes, this one takes the sum, the step goes on. A piece merges once a slide. The slide is refused when nothing moved, so the new number written after it comes only after a real move. That number is a 2, one time in ten a 4: its value a `<compare>` of a `<random>`, drawn for each copy, so no weighted spawn was needed.
- **`<undo />` a press at a time.** Before a press, the engine keeps every object's place, look, numbers and cards, and after it keeps only what changed, a step for each press that changed anything; `<undo />` restores the last step. A copy taken out since is kept whole and made again from what it copies, under its own name, so a merge undoes as a push does. Keeping the changes, not the whole game, holds a Klondike game's moves to a few kilobytes each. A card held between presses makes the pick and the lay one step. Kept only in games that have an undo key. A new scene starts with nothing to undo.
- **A safe first square takes no new word.** Minefield lays its mines on the first press: a guard is spawned into the cursor's cell of the mines' map, the ten mines go into `<free />` cells (so never there), the guard is taken away and the square opens.
- **A new look keeps a piece centred.** A square that opens to show a number changes from a box filling its cell to a small number; the piece keeps its middle, not its corner, so the number sits where the box was. Found writing Minefield out.
- **A best per room takes no new word.** Crates keeps a `bests` object (`<keeps>`), and each room's own done condition sets its number to the smaller of the moves and the best, 0 counting as none by `<compare>`. Each room was checked solvable by a search before it went in.
- **A state's trigger reaches only the current scene.** Each room of Crates has its own worker; a key pressing `worker` must not walk those of rooms not shown. An action of an object away in another scene does nothing.

## Claiming area

Mowline claims area on cells; why, and the same genre on true lines, is in [claiming area](19-claiming-area.md).

## Open

What is open here is in [the plan's backlog](../plan.md#backlog).
