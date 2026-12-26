# Board games

A board game's pieces sit on a [map of cells](maps.md#cells) and move a move at a time, by rules of how each piece may go. A **picker** (a cursor) chooses the piece and where it goes. The players are a [players group](states.md#players-as-a-group) whose members each `<owns class>` their pieces; the computer opponent is a [`<think>`](states.md#thinking).

## Moves

Checkers' red pieces:

```xml
<group name="red" class="red" char="r">
  <sprite name="man"> ... </sprite>
  <sprite name="king"> ... </sprite>
  <moves>
    <forced />
    <step><x>-1</x><y>-1</y></step>
    <step><x>1</x><y>-1</y></step>
    <jump class="white"><x>-1</x><y>-1</y></jump>
    <jump class="white"><x>1</x><y>-1</y></jump>
    <promote sprite="king"><row>1</row></promote>
  </moves>
  <moves sprite="king"> ... all four ways ... </moves>
</group>
```

- **`<moves>`** come after `<joins>`. A `<step>` goes to the empty cell that many cells across and down (`<y>` grows down the board). A `<jump class="white">` goes over a piece of that class into the empty cell beyond, and takes it.
- **`<slide>`** steps that way again and again: to any empty cell before a piece or the edge stops it (Crownfall's towers, lances and sage). **`class=` on a `<step>` or `<slide>`** lets it end on a piece of that class too, taking it: `<slide class="silver"><x>0</x><y>-1</y></slide>`.
- **`<leap>`** goes over any piece, of either side, into the empty cell beyond, and takes nothing. A piece that has leapt may leap on, as far as the player likes: the run ends when the picker places it on the cell it stands on, and never ends back where it began (Starleap's marbles), which `<marks>` leave out too. Steps and leaps share a set; a step ends the move at once.
- **`<fly>`** goes to any empty cell of the map. With `<atmost>3</atmost>` it does only while its class has at most that many pieces on the map, and the steps go on as before: `<fly><atmost>3</atmost></fly>` is a mill game's side down to its last three stones.
- **`<toward class="bottom" />`**, after the moves, says where the pieces are going: the cells holding a piece of that class on a map laid where the board is. **Live number `arrived`** is 1 for a piece on such a cell, so `class="red" variable="arrived" total="sum"` reaching 10 is a side that has crossed. **Live number `covered`**, on anything in a cell, counts the pieces (what has `<moves>`) standing on its cell on a map laid where its own is: Starleap's far point is full when its holes' `covered` sum to 10, and won when one of them is the side's own `arrived`, so a marble the other side leaves there counts as the side's.
- **On a board of [edges](maps.md#edges)** each move goes along the line drawn that way: Foxfold's hens step and its fox jumps only where a line is drawn, Millward's stones step to the next point of their square or spoke.
- **`<supply>9</supply>`**, after the moves (and `<toward>`): each side [puts](#the-picker) that many of these before any of them moves. The member that `<owns>` the class counts them down in its **live number `supply`**; while it is above 0 its pieces cannot be picked up, and at 0 no more are put (Millward's stones).
- **One set per look**: `<moves sprite="king">` while it shows that look, the plain `<moves>` otherwise.
- **`<forced />`** first: while any piece of its class can jump, it may only jump.
- **A run of jumps**: a piece that has jumped and can jump again must.
- **`<promote sprite="king"><row>1</row></promote>`** last: a piece moved onto that row takes that look, and its move ends.
- **Live number `moves`**: how many moves a piece can make now, counted each frame before the conditions. `class="white" variable="moves" total="sum"` at 0 is a side that is stuck.

## The picker

Any object on a map of cells, usually a cursor on a map of its own laid over the board (same tile and place), so it walks over the pieces without blocking them.

| Verb | Does | Refused when |
|---|---|---|
| `<pick />` | takes up the piece in its cell of the player on its turn (`class="red"`: of that class) (picking again takes another) | that piece has no move, or a run of jumps is under way |
| `<pick><only /></pick>` | takes up the one piece with a move, wherever it is, and goes to it | none or several can move, or one is held |
| `<place />` | makes the held piece's move that ends in the picker's cell | no move ends there, or the piece must jump on |
| `<drop />` | puts the held piece back | nothing held, or a run of jumps has begun |
| `<put />` | puts a new piece of the player on its turn (a copy of the first one written; `class="black"`: of that class) in its cell | the cell is taken or the rules forbid it ([below](#pieces-put-not-moved)), or its `<supply>` is spent |
| `<take />` | after a [`<line>` with `<take />`](maps.md#checks) made by its last put or move, takes the other side's piece in its cell | no take is owed, or no piece of the other side is there |

**Taking after a line.** A put or move that makes a line whose check holds `<take />` owes a take: the picker's **live number `taking`** is 1, its `<put />`, `<pick />` and `<place />` are refused, and no `<pass>` hands the turn on until its `<take />` has taken. So `<put /><play sound="move" /><pass object="players" />` passes only when no mill was made, and a look changed by a condition on `cursor.taking` shows the player what to do.

All are self verbs. Since a refused verb ends its list, what is written after `<place />` (passing the turn) runs only when the move is over. So `<place /><pass object="players" />` hands the turn on only once the move is made:

```xml
<group name="players">
  <sprite name="moving"> ... </sprite>
  <sprite name="waiting"> ... </sprite>
  <turns sprite="waiting" />
  <member name="reds"><sprite name="moving"> red to move </sprite><owns class="red" /></member>
  <member name="whites"><sprite name="moving"> white to move </sprite><owns class="white" /></member>
</group>
...
<action name="place"><place /><play sound="move" /><become sprite="free" /><pass object="players" /></action>
```
The members here are the words saying whose move it is; the one cursor plays for whoever's turn it is.

**The mouse.** A [`<track />`](input.md#pointing-controls) on a map of cells puts the object in the cell under the pointer. `<onto>` narrows it to useful cells:

```xml
<hop direction="right"><onto class="hslot" /><onto class="vslot" /></hop>
<track><onto class="hslot" /></track>
```

A hop with `<onto>` goes to the nearest cell holding one of those classes: left and right along its row; up and down to the nearest row ahead that has one, nearest the column kept (as a text cursor keeps its column). Refused when there is none. A track with `<onto>` takes the one nearest the pointer.

## Marks

`<marks>` on the picker (after its `<moves>`) show the play with objects of their own, copies made and taken away as the play changes:

```xml
<marks sprite="held">
  <held object="heldmark" />                       <!-- the cell of the piece held -->
  <moves object="movemark" variable="options.moves" />  <!-- each cell it can go to -->
  <movable object="movablemark" />                 <!-- each piece with a move (class= or the player's) -->
  <put object="putmark" />                         <!-- each cell a piece can be put -->
  <last object="lastmark" />                       <!-- where the last move began and ended -->
</marks>
```

A `<landing>` mark needs no picker or board: on any object, it marks the cells each shape of `class=` would fill if it fell as far as it can, Quadfall's drop shadow:

```xml
<marks><landing object="ghost" class="falling" /></marks>
```

- `sprite=` shows them only while the picker has that look; none, always.
- `variable=` on a mark shows it only while that variable is not 0, so a title screen can toggle it.
- Put the marks on a map of their own so they block nothing.

## Pieces put, not moved

What a piece's `<moves>` say decides where `<put>` may go:

| In `<moves>` | A put goes | Game |
|---|---|---|
| `<flank class="white" />` | only where a line of white pieces is trapped against one of its own; the trapped pieces turn (`<straight />`: no slants) | Reversi |
| `<fall />` | to the lowest free cell of the picker's column | Four in a Row |
| nothing (`<moves />`) | any free cell | Tic-Tac-Toe |
| `<on class="hslot" />` | only on a piece of that class, taking its place | Dots and Boxes |
| `<close class="box" object="redbox" />` | as the rest say; then each `box` beside it with no free place left on its four sides becomes a copy of `redbox`, and the put counts as refused, so the turn does not pass | Dots and Boxes |

- A put takes whichever group of the class fits the cell (`across` on an `hslot`, `down` on a `vslot`), so each player's lines are one class with a `<close>` naming its own box.
- Live `moves` of a putting piece counts the cells it could go, so a side whose `moves` add up to 0 must pass.
- The map's `<checks>` are asked after each put, so `<line class="red"><atleast>4</atleast>` finds four in a row, and `<connects class="red" from="top" to="bottom">` a chain across the board (Crosswise, on a map of [hexagons](maps.md#hexagons)).
- `<count class="black" into="score.black" />` sets the variable to how many of that class are in play, those put this frame included.

## Along a route

Backgammon's checkers race round the board by the dice rather than step by offsets. A red checker:

```xml
<moves>
  <route>
    <start><column>7</column><row>2</row></start>          <!-- its bar -->
    <row number="2"><from>13</from><to>8</to></row>        <!-- the points, in order -->
    <row number="2"><from>6</from><to>1</to></row>
    <row number="1"><from>1</from><to>6</to></row>
    <row number="1"><from>8</from><to>13</to></row>
    <end><column>14</column><row>1</row><home>6</home></end>  <!-- its tray -->
  </route>
  <steps holder="rolled" into="used" />
  <hit class="white" />
</moves>
```

- **`<route>`** is the cells it goes along, in order: runs of a `<row number>` or `<column number>` from one cell `<to>` another, either way round.
- **`<steps holder into>`**: a move goes as many cells along as the `worth` of an item that holder holds (a [die](cards.md#holders)), which is then sent into the other. A turn uses as many as it can; when only one fits, the biggest that does.
- **`<hit class>`**: landing on a lone piece of that class sends it to the start of its own route. Two or more of them close the cell. Any other piece closes it too.
- **`<start>`** is the first cell: a piece hit waits there, and one waiting moves before any other of its class.
- **`<end>`** is the last: a piece goes there (borne off) only once every piece of its class is within `<home>` cells of it, and further than it needs only from the furthest back.
- **Live number `pips`** on a [players](states.md#players-as-a-group) member that `<owns>` the class: the cells its pieces have still to go to their route's end, added up (167 at backgammon's start), counted as the turn passes. Backgammon's computer doubles ahead by a tenth and drops behind by a sixth.
- **Live number `along`**: how far a piece is along its route, 0 at the start, -1 off it. `class="red" variable="along" total="lowest"` reaching the end is a side all borne off.
- `<place />` makes the move ending in the picker's cell; the end cell takes any die that may bear the piece off there, the smallest first.

Pieces sharing a cell stack in it when its map's [cells are several tiles](maps.md#tall-cells).
