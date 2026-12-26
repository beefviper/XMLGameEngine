# Board games

**Status:** Built: Checkers with a computer, marks, put back and the mouse; Reversi, Four in a Row, Tic-Tac-Toe, Dots and Boxes; Backgammon; sliding pieces; hexagons, chains and leaps; boards of points and lines; a computer for each. Reference: [board games](../reference/boards.md), [thinking](../reference/states.md#thinking).

## What we looked for

Turn games on cells. Maps of cells already knew which piece is where; missing were a way to say **how a piece may move**, and for a player to **choose a piece and where it goes** rather than steer it.

## Moves

- **`<moves>` on a piece:** `<step>`s and `<jump class>`es as cell offsets, `<forced />`, `<promote sprite><row>`. A move is data about the piece, like `<poses>`, not a verb; the engine works out what is legal. A set per look (`<moves sprite="king">`), so a king is a look.
- **A jump is over one piece into the cell beyond**, taking it: checkers' capture, and in the same words a halma hop.
- **Forced capture and runs of jumps are built in,** since legality must be known before a press can be refused.
- **Promotion ends the move** (American checkers). `<promote>` names a row, so each side writes its own.
- **Live number `moves`**, so "no move on your turn loses" is an ordinary condition.
- **Draws are live numbers too,** on every players member: `repeats` (the board as it stands, the same side to move, counted each time the turn passes) and `quiet` (turns since a piece left the board). Looked at: a draw word with the rule built in; but threefold and forty moves are checkers' and chess's numbers, and other games count otherwise, so the game says the number in a condition. Games that cannot loop (Foxfold's hens never step back, Reversi and Four in a Row fill up) need none.
- **Sliding pieces** (Crownfall, chess-like): `<slide>` is a step again and again until a piece or the edge stops it, the same meaning `<slide>` has as a cells command. Taking by landing, not by going over, is `class=` on a `<step>` or `<slide>`: it may end on a piece of that class. A pawn's "straight only onto empty, slanted only to take" is not said; Crownfall's footmen step either way and take on the slant, which needs no further word.
- **No check.** A crown can be taken, and taking it wins: chess's check and its "no move into check" would need every move tried against every answer, and the game is as clear without. "Stuck loses" stays, as in Checkers, so the computer's search and the rules agree.

## The picker

- **A picker, not a selected piece.** `<pick />` and `<place />` are self verbs of a cursor using its cell.
  - A refused verb ends its list, so `<place /><pass object="players" />` passes the turn only when a move is made.
  - Whose turn it is is a [players group](07-states-and-conditions.md#players-as-a-group): each member `<owns class>` its pieces, and the cursor plays the class of the member on its turn (it was a `turn` variable and a cursor look per player).
- The cursor sits on **a map of its own** over the board, so it walks over pieces without touching them.
- Rejected: an `<alternate>`-style word (that swaps whole games), crowning by a condition (conditions have no `self`), marking the held piece by its look (every piece would need held looks).

## Easier play

- **Put back is `<drop />`,** as on a carrier; refused once a run of jumps has begun.
- **`<marks>` on the picker** (held, moves, movable, last), worked out by the engine and drawn as copies on their own map; gated by look and by a variable, so an option on the title is a kept variable. The moves marked are the ones a placing takes (`movesOfPicked` serves both), so a mark never promises a refused cell.
- **Auto-pick is `<pick><only />`** run by a condition.
- **The mouse is `<track />` on cells**; an axis trigger keeps its `from=`, so the mouse moves only the player's cursor.
- **A key's `from=` is judged by the look when pressed**, not as each trigger runs: one press could otherwise drop both sides' discs.

## Pieces put, not moved

- **`<put />`** (or `<put class>`) puts a copy of the first piece of the class written, so the board in the file is the start and the pieces are the supply.
- What the piece's `<moves>` say decides where: `<flank class>` (Reversi: a line of the other class ended by one's own), `<fall />` (down a column), nothing (anywhere free), `<on class>` (in place of a piece of that class).
- **Trapped pieces turn by replacement,** so sides stay classes (what `<jump>`, `total=` and `<think>` go by).
- **Passing and the end are conditions** on `moves`. **`<count class into>`** gives a score.
- **Wins by line use the map's `<line>` check.** Checks may not push a state, so a check sets a variable and a condition ends the game.
- **Dots and Boxes** needed `<on class>` (a line only on its place) and `<close class object>` (claims the boxes walled in; the put counts as refused so the turn does not pass). Each side's lines are its own class. `<close>` sits in the line's `<moves>`, not in the put, so one class-less put serves both players and the box claimed follows the line.
- **`<onto class>` on a hop or a track** moves only between places of those classes, reading the map as rows like a text cursor. No rule of cell distances alone fits both across and down lines.

## Racing along a route

- **The ask** (the author): extend what is there rather than add verbs; a cell holding more than one piece is a generic thing to allow.
- **A point is a tall cell**, `<cells><height>6</height></cells>`, not a holder: the board keeps its cells, the picker, marks and `moves`, and the ASCII rows show the starting checkers one character each. The stack is laid from the board's nearer edge each frame; more than fit close up.
- **A route is runs**, a row or column from one cell to another, so backgammon writes four runs, not 24 cells. Each side writes its own, so direction needs no word, and its first and last cells are its bar and tray.
- **Dice are items** ([cards](27-cards.md)): `<steps holder into>` reads their worths and plays one per move, so doubles are simply four dice in the holder.
- **Rules built in, as forced jumps are:** a piece at the start comes in first; bearing off waits for `<home>`; a turn uses as many dice as it can (the biggest when only one fits), found by searching the orders of the dice; a lone piece of a `<hit>` class is sent to its start, two close the point. Each is a rule the engine must know before it refuses a press, so it cannot be a condition.
- **Live `along`** gives the win, the gammon and the backgammon as ordinary class conditions, with no counting word.
- **The cube is the file's, by live `pips`** on each side's member (what its checkers have still to go). Looked at: doubling as a measure in the route plan; but when to double is a rule of thumb a player says, not a search, so the file says it with live variables, as the dice and cards computers do: ahead by a tenth doubles, behind by a sixth drops.
- Left as the game's own: whose turn, rolling (a `<set>` of `<random>`), passing when stuck, the cube (variables and a state).

## Hexagons and chains

- **Wanted:** connection games on hexagons, Hex's kind: stones put anywhere, a chain from one edge to the other wins, and no draw is possible (Crosswise).
- **Looked at:** a map that says each tile's six sides; rows offset every other one (odd rows half a tile on), as many hex boards are drawn; and every row half a tile further than the one above.
- **Chosen:** `<cells><hex />`, every row half a tile further. A diamond, Hex's own board, is then a plain rectangle of columns and rows, and each cell's six are the same steps everywhere (no odd and even rows), so moves, lines and searches need only a table of offsets. Other shapes leave cells out of the rows.
- **`<connects class from to>`** is a check, asked after each put as `<line>` is, rather than a condition: it answers "is it made", which every connection game needs, and names the edges by attribute because it picks them.
- **The computer:** shortest ways alone tie almost everywhere (a stone shortens any way by one, and the answer restores it), and an electric resistance score preferred corners; both were tried. Two-distance (the other side taking the better of a cell's two nearest) with the number of cells that give it and a pull toward the middle plays sensibly one move ahead, and looking two ahead made it play worse, so Crosswise's computer looks one ahead.

## Stars and leaps

- **Wanted:** Chinese checkers' kind: a six-pointed star of holes, marbles that step or hop over any marble in chains, and a race to the opposite point.
- **The star** is a hexagon map whose unused tiles are `<gap>`s. Looked at: a mask map laid over the board, and leaving the cells and hiding them with pictures. A gap names a character, as pieces do, so the rows still draw the board, and every move, search and the mouse ask one question, `isCell`.
- **`<leap>` beside `<jump>`:** a jump takes and must go on; a leap takes nothing and may go on. Ending a run by placing the piece where it stands uses the press a player already makes, so no new key or verb is needed; a run never ending at its start keeps a turn from being passed with no move.
- **`<toward class>`** names the goal by the class of the holes there, not by rows: other boards (halma's corners) say theirs the same way. Live `arrived` makes the win an ordinary class condition, as `along` does for routes. A side could stop the other winning by leaving a marble in its own point, so, as in the game this is of the kind of, a point is full when every hole holds a marble: the holes' live `covered` counts what stands on each, a number of the cell rather than a rule of the goal, so any board can ask it.
- **The computer** sums each side's steps to its furthest goal cell. Summing alone left one marble at home, shut in by the other side's arrivals; counting the hindmost six times more plays every test game to a finish.
- **Halma's kind took no new word** (Cornerhop): the same steps, leaps and `<toward>` eight ways on a square board, the corners named by class as `<toward>` expected.

## Boards of points and lines

- **Wanted:** the boards drawn as points joined by lines, whose moves follow the lines: Nine Men's Morris, Alquerque, fox and geese. The author asked whether boards should become a general graph of nodes and edges; with squares and hexagons the only common tilings, that was judged too much, and these games were built to see what they need.
- **Looked at:** a list of points and the pairs they join, written out; masking cells and adding gap-skipping moves (the middle of a mill board must not join across, so gaps alone fail); and drawing the lines in the map's rows.
- **Chosen:** `<edge char>` tiles drawn in the rows, each naming the ways it runs. The board is a picture in the file, any char any piece as for mazes, and a move or line asks one question, the cell that way (`cellThatWay`): next door on other maps, the far end of the edge on these. So steps, jumps, leaps, slides, lines and the computer's search work unchanged on them; only the meaning of one step changed.
- **Mills:** `<line><moved />` finds only a line through the cell just put on or moved to, since a mill counts when closed, not while it stands. The checks are asked after a move as after a put.
- **The take is a rule:** first the take was the game's own (a number the check set, cursor looks, a `<count><here />`), which the computer could not read, so Millward had none. The author chose to make it a rule word: `<take />` on the line, a `<take />` verb on the picker, and no pass while one is owed. With the hand as a rule too (`<supply>` on the pieces, the owner's live `supply`), the search plans the putting, the mill and which stone to take from the rules alone.
- **Flying and sparing:** both are rule words, so the search knows them too. `<fly>` is a move kind beside `<step>` and `<leap>`, any empty cell, gated by `<atmost>` on how many of the class are left rather than by a look a condition would have to switch. `<spare />` sits in the line's `<take>`: the take refuses a piece standing in such a line while one of its side stands in none.

## The computer

Everything it decides, beside the other kinds of computer player, is listed in [computer players](18-computer-players.md).

- The ask: a generic player that knows the rules and goals, not a strong one. The rules are already data, so the computer need only play them forward.
- **`<think>`** copies the board into a small table and searches with negamax and alpha-beta, depth 4 by default, by the pieces' own `<moves>`. In a game of claims, the last board looked at is first played out by closings alone (closing keeps the turn), the way a chess search plays out captures: without it a box left ready at the edge of the search looked safe, so Dots and Boxes gave away whichever chain came first. Reversi weighs `corners` and `mobility` besides discs, the usual rules of thumb. It presses keys as a person would, walking the picker, so the game's own actions do the move. While its condition holds, people's keys do not reach the picker it walks, so it shares the player's key and cursor. It pauses as a person would, so its move can be followed: a moment before starting, from which the time it spent thinking is taken (a long think needs no extra wait), then steady steps and a beat on the cell before each press.
- **Goals are inferred:** pieces count 1 (or a `<worth sprite>` hint); a side with no move loses (or passes in games of puts); a `<line>` check is a win, and short of that each open run is worth its pieces squared; a `<connects>` check is a win, and short of that weighed as [above](#hexagons-and-chains); a closing put keeps the turn.
- **Made cheaper:** boards seen are remembered by a key of their pieces; a move is dropped once plainly worse than the best; closing moves first; the free-place counts read one snapshot (`CellsStill`). In games of claims, a **quiet** put (touching nothing) is searched once and its fellows count as equal; used only for claims, not for lines, where corners and edges differ. Boxes ready to close at the edge of the search are closed in one order: one closing never spoils another, so every order comes to the same boxes, and trying them all took longer than a person would wait once ten or so were ready. A move holds its few cells in itself (`game/few.h`), so the search asks for little memory.
- **It thinks beside the game:** in a window the search runs on a thread on a copied board, so the player's move is drawn first. With no window it runs in the frame, so tests replay the same.
- A piece put in the same frame was once missed from the copied board, and Tic-Tac-Toe's smart level could lose; fixed.
- **Along a route** (backgammon) the search is of the turn, not of moves ahead: every way to play the dice that uses as many as the rules want, each final board weighed for the race (pips still to go, the other's counted again for a hit), points held (more in the home six), and each lone piece by how many of the other's 36 rolls hit it times what it would lose. The other's rolls are averaged by a table of how many rolls reach each distance, not by searching its moves: cheap, and enough to play sensibly. Asked for no move (dice not rolled, or none fits) it presses the button where it is, which rolls or passes.
- Volley's levels are plain `<computer>` conditions with no search; a paddle at the top must not reach a corner-to-corner ball.
- **Watching** is `<people>0</people>` on the title's 0: no seat is a person's, and the first side gets its own computer condition, `<condition object="reds" variable="turn"><above>reds.person</above>`, which holds only on its turn with no one in its seat. No new word: a think with no class plays the side on its turn.

## Open

What is open here is in [the plan's backlog](../plan.md#backlog).
