# Maps

A `<map>` is level data drawn as text: each `<row>` is a row of tiles, one character a tile, so the file shows the level as it looks. It stands in any `<objects>`, the top-level one making it a piece. With `<cells />` it is a playfield of cells for grid puzzles and [board games](boards.md).

## Drawing a map

```xml
<map name="maze">
  <tile><width>tile</width><height>tile</height></tile>
  <position><x>0</x><y>top</y></position>
  <row>####################</row>
  <row>#..................#</row>
  <row>#.###.########.###.#</row>
  ...
  <group name="walls" char="#" class="wall">
    <sprite><outline> ... </outline></sprite>
  </group>
  <group name="dots" char="." class="food"> ... </group>
  <object name="mouse" char="@"> ... </object>
</map>
```

- `<tile>` is a tile's size, `<position>` the map's top left. Rows must be equally wide.
- **How walls join** is not in the rows: an [`<outline>`](pictures.md#outlines) draws a wall's corners, ends and Ts.
- **A group** with `char="x"` has a member in the middle of every tile of that character, named under the map in reading order (`maze.dots.1`). It has no position or members of its own, but everything else a group has, inner groups too.
- **An object** picks a character found on exactly one tile, where it starts, in the middle by its first look (its largest, when the first is empty).
- **`between="right"`** or `between="down"` starts it half a tile on, between that tile and the next, and each member of a group: Crumbs' mouse, `<object name="mouse" char="@" between="right">`. Not on a cell map, where a piece is always on a cell.
- A character nothing picks is an empty tile; two pieces may not pick one character. Rows are trimmed, so an empty tile at an end is a character nobody picks (a `,`, say), not a space.
- The map's name means everything on it (`<reset object="maze" />`).
- **A map piece.** Maps that share their tile, place and pieces (Robot Halls' rooms) take one map piece and give only what differs, usually the rows: `<map name="maze"><row>+-+x+-+</row> ... </map>`.

## Ways to show a map

A `<view>` in a map says how it is shown: with the fronts of its walls, leaning, turned to a diamond. Only the drawing changes. Walls, walkers, touches, positions and tests stay on the flat map, and so the game plays the same in every view.

```xml
<map name="court">
  <tile><width>32</width><height>32</height></tile>
  <position><x>104</x><y>76</y></position>
  <view name="front" method="fronts" />      <!-- the first is how it starts -->
  <view name="corner" method="isometric" />
  <view name="far">                          <!-- or by its own numbers -->
    <across><x>24</x><y>-12</y></across>
    <down><x>24</x><y>12</y></down>
    <up><x>0</x><y>-1</y></up>
  </view>
  <row>################</row>
  ...
  <group name="hedges" char="#"> ... <tall>30</tall> </group>
  <group name="cobbles" char=","> ... <lies /> </group>
</map>
```

- **Three steps** make a view: where on the screen one tile across goes (`<across>`), one tile down (`<down>`) and one pixel of height (`<up>`). For a tile of 32 by 32:

  | `method=` | `<across>` | `<down>` | `<up>` |
  |---|---|---|---|
  | `above` | 32, 0 | 0, 32 | 0, 0: no side is seen |
  | `fronts` | 32, 0 | 0, 32 | 0, -1 |
  | `leaning` | 32, 0 | 0, 32 | 0.5, -0.5 |
  | `isometric` | 24, 12 | -24, 12 | 0, -1 |
  | `slanted` | 30, 8 | -16, 20 | 0, -1 |

  A tile of another size goes as far in proportion, to a whole pixel. Take a row as a start for numbers of your own.
- **Its place.** The map's middle stays where it is on the flat map, unless the view has a `<position>`: the top left of all its ground.
- **One map** of those in play is shown so, the first with a view. A game without one is drawn as it always was.
- To see any game on a map in a view it does not have: [`xgecli crumbs --view isometric`](programs.md#xgecli).

### What stands, what lies

| On an object or a group | Under a view |
|---|---|
| nothing | its picture stands upright, its foot where the view puts its place |
| `<tall>30</tall>` | it stands up that many pixels: its picture is the top, and the engine draws the sides a view shows, darker. Read at load |
| `<lies />` | it is flat on the ground, its picture turned and slanted as the ground is: a yard, a rug. An [`<outline>`](pictures.md#outlines) lies without saying so, unless it is `<tall>` |
| `<flat />` | the view leaves it alone: a button or a cursor, drawn where its position says |
| `<sprite view="corner">` | that picture in place of its own in that view, after its own sprite. It changes no size and no touch |

- **Who covers whom.** What lies is drawn first, then all that stands, the nearer over the further. Between two at one place the order in the file counts, and texts come last.
- **A backdrop.** What is written before the map, up to the first thing that lies or is tall, is drawn where it is, behind it all. So a yard under the whole court comes before the map, with a `<lies />`.
- `<altitude>` raises a thing by its height, the way `<up>` goes: a ball thrown over a `<tall>` wall, or a walker on a step. Its own touches know nothing of it.

### Changing the view

```xml
<switch view="corner"><seconds>0.5</seconds></switch>   <!-- glides there in half a second -->
<switch><next /></switch>                               <!-- at once; after the last, the first -->
<switch><previous /></switch>
```

A `<switch>` goes wherever a [command that changes something](commands.md#where-a-command-can-go) does. The game goes on while it glides. A new game starts in the first view again.

### Keys and the mouse under a view

- **Keys go along the grid:** up is the way that is up on the flat map, whichever way that runs on the screen. `<keys method="screen" />` in a view makes it straight up the screen instead. That is between two of the grid's ways when the grid is turned, so a map of cells or one that something walks by a `<maze>` cannot have it.
- **The mouse** points at the ground: a [`<track />`](input.md#pointing-controls) goes to the place on the map that is seen there, and a `<flat />` thing to the place on the screen.

## Walking a map

An object with `<maze map="maze">` walks that map's tiles: it keeps to the middle of its lane, chooses its way only in the middle of a tile (at every middle a long step passes), and never steps onto a tile that is a wall to it.

```xml
<maze map="maze">
  <wall class="wall" />
  <wall class="door" sprite="normal" />    <!-- a wall only while it shows "normal" -->
  <slow class="tunnel">0.5</slow>          <!-- half speed on those tiles -->
</maze>
```

- **Walls** are the `<wall>`s: every object of that class on the map in play unless its touches are off by [`<untouchable />`](commands.md#in-and-out-of-play) or [`<off />`](collisions.md#collisions) (then it is open; one with no `<collisions>` at all is a wall all the same), optionally only while the walker shows a [look](pictures.md#looks). So a cat's eyes go in through a flap that stops cats.
- **Slow ground**: on a tile holding an object of that class (drawn or not), it goes at that share of its speed.
- **How it chooses** is the last [steering verb](commands.md#steering) it was given: `<go>` (a player's stick), `<hunt>` (arcade targeting, or with `<search />` the shortest way round the walls), `<wander>` (at random).
- Off the map (a tunnel) it goes straight on; an edge's `<wrap />` brings it round.
- It faces the way it goes. `<reverse />` turns it round; `<stop />` or a reset stops it until told again.
- Standing still, it sets off from the middle of its tile; one between two tiles along the way it sets off (the mouse at the start) sets off from where it is.
- A tile is found from the walker's middle, so any size works; keep it under half a tile a frame.

### Upright mazes

A maze with a `<ladder>` is seen from the side, as Sapper's fort:

```xml
<maze map="floors">
  <wall class="earth" />
  <wall class="stone" />
  <ladder class="ladder" />     <!-- up only on these, down only on or over them -->
  <stand class="guard" />       <!-- one in a hole holds a walker up -->
  <falling>160</falling>        <!-- pixels a second; needed with a ladder -->
</maze>
```

- **Held up** is on a ladder, or over a wall, a ladder, a `<stand>` or the bottom of the map. A walker held up by nothing falls, at its `<falling>` speed, whatever it was told, and a stopped one as well.
- It goes **up** only from a ladder's tile, and **down** only on or over a ladder; across anywhere it is held up. It may turn straight back, and never leaves the map.
- **`<stand class>`** is looked for where those objects are now, so a guard stuck in a hole is a step to walk over.
- **Holes.** A wall made `<untouchable />` is open, so a walker over it falls in. `<hunt>` with `<search />` plans over walls as they were built, untouchable ones too, so a hunter walks into a hole rather than round it; it is worked out afresh at each choice.

## Cells

A map with `<cells />` is a playfield such as Quadfall's well: pieces move a whole cell at a time, it knows which cell holds what, and it can be asked about its rows.

```xml
<map name="board">
  <tile><width>cell</width><height>cell</height></tile>
  <position><x>left</x><y>top</y></position>
  <columns>10</columns>                       <!-- in place of rows: an empty map -->
  <rows>20</rows>
  <cells />
  <group name="blocks" class="block">
    <group name="cyan" char="i"> ... </group> <!-- on no tile: waits to be spawned -->
  </group>
  <group name="pieces" class="falling">
    <timers><timer><every>status.gravity</every><hop direction="down" /></timer></timers>
    <collisions><collision edge="bottom"><settle /></collision></collisions>
    <group name="t">
      <shape>
        <row>.t.</row>
        <row>ttt</row>
        <row>...</row>
      </shape>
    </group>
  </group>
  <checks>
    <full class="block"><clear /><collapse /><inc variable="status.lines" /></full>
  </checks>
</map>
```

### Pieces

- **Size**: its `<row>`s, or `<columns>` and `<rows>` for one that starts empty (not both).
- **In the middle of its cell.** A piece sits centred in its cell, and stays centred when `<become>` gives it a look of another size (a square that opens to show a number).
- **A piece waiting.** A group or object that picks no character, or one on no tile, is a piece out of play (`board.cyan`) until spawned into a cell.
- **Spawning into a cell**: `<spawn object="pieces"><random /><column>4</column><row>1</row></spawn>`. Column and row count from 1; left out, they are the spawner's cell. `<free />` is a free cell at random (`<free><below>6</below></free>`: under row 6). `<random />` picks one member of a group. A spawn into a taken cell or off the map is refused.
- **A `<shape>`** is a piece of several cells drawn as rows; each character is the map's piece that picks it, `.` is no cell. A group of groups may pick one character for all of them: a shape's cell of that character is any one at random (Bead Drop's beads). Live numbers `column` and `row` are a piece's cell.

### Tall cells

`<cells><height>6</height></cells>` makes each cell six tiles tall (`<width>`: wide), so a map of 12 rows has 2 rows of cells. A piece's character picks the cell its tile is in, and the pieces in a cell stack in its tiles from the end at the board's nearer edge, closer together when there are more than its tiles: a backgammon point drawn with its checkers.

### Hexagons

`<cells><hex /></cells>` makes the cells hexagons: each row sits half a tile further right than the one above, so a map of 11 by 11 is a diamond (Crosswise's board).

```xml
<map name="board">
  <tile><width>32</width><height>28</height></tile>  <!-- a row 28 below the last, the pictures 37 tall overlap -->
  <position><x>144</x><y>148</y></position>
  <columns>11</columns>
  <rows>11</rows>
  <cells><hex /></cells>
  ...
</map>
```

- **Six cells beside each:** two in its row, its own column and the next in the row above, its own column and the one before in the row below. `<around>` finds those six, a `<line>` runs three ways (across, down to the right, down to the left), and [`<connects>`](#checks) steps by them.
- Moves and hops count columns and rows as written: `<hop direction="up" />` goes to the row above in the same column, up and to the left.
- The mouse puts a [`<track />`](input.md#pointing-controls) on the hexagon nearest the pointer.
- Not with a `<width>` or `<height>`: the pieces of a hexagon do not stack.

### Gaps

`<cells><gap char="-" /></cells>` makes the tiles of that character no cell at all, so a board of another shape is still a rectangle of rows: Starleap's six-pointed star.

```xml
<cells><hex /><gap char="-" /></cells>
<row>-------------r---</row>
<row>------------rr---</row>
```

- Nothing steps, hops, slides, leaps, spawns or is put onto a gap, a `<line>` or chain does not run through one, and the mouse over one moves nothing.
- The character is taken: no piece may pick it. Not with a `<width>` or `<height>`.
- A [`<hop>`](#moving-on-cells) of a lone piece goes on over gaps to the next cell that way, so a cursor crosses a star or a drawn board point to point.

### Edges

`<cells><edge char="-"><across /></edge></cells>` makes the tiles of that character a drawn line, no cell, joining the cells at its ends. A board of points and lines is then drawn in its rows (Millward's three squares, Foxfold's cross):

```xml
<cells>
  <gap char="_" />
  <edge char="-"><across /></edge>
  <edge char="|"><down /></edge>
  <edge char="\"><falling /></edge>   <!-- down to the right -->
  <edge char="/"><rising /></edge>    <!-- up to the right -->
</cells>
<row>.-.-.</row>
<row>|\|/|</row>
<row>.-.-.</row>
```

- An edge names the ways it runs; one tile may run several (`<across /><down />` where two lines cross).
- **On a map with edges, cells join only by edges.** A move one cell that way (a `<step>`, `<slide>`, `<jump>`, `<leap>`) goes along the edge drawn that way to the cell at its far end, so a point with no slant drawn from it has no slanting move, and a jump goes over the next point along the line to the one after. A `<line>` check runs along edges too. Moves are one way of the eight; a knight's offset has no edge.
- The edges draw nothing: a map without `<cells>` of the same rows draws the lines.
- Not with a `<width>`, `<height>` or `<hex />`.

### Moving on cells

| Verb | Does |
|---|---|
| `<hop direction="down" />` | one cell (its content: that many); on a slant (`up-left` ... `down-right`) one across and one along |
| `<move direction="left">12<wait>0.2</wait></move>` | held: one step, waits, then 12 cells a second |
| `<slide direction="down" />` | cell by cell at once until refused (Quadfall's hard drop). `class="tile"`: every piece of that class, the one nearest that way first; refused if none moved (Doubles). [`<columns />`](#closing-up) in it: whole columns |
| `<turn direction="clockwise" />` | a quarter turn of a shape, once a press |
| `<cycle />` | each cell of a shape moves on along its outline (Bead Drop); `direction="backward"` the other way |
| `<go direction="up">8</go>` | keeps going 8 cells a second until another `<go>` |

- **A refused move is a touch.** A step into a taken cell or off the map is not made, and runs both sides' rules: `<collision class="block" side="bottom">`, `<collision edge="bottom">`. If the rules take away what was in the way (`<despawn />`), the step goes on: that is how Snake eats. A [`<through />`](commands.md#touching) makes the step into the taken cell anyway, the two sharing it.
- Cell pieces touch only this way, never by pixels, and the window's edges do not apply.
- A step whose touch rules moved the piece (Mossworm: reverse and hop down) is not also made.
- **Turning** is the standard rule (SRS): a shape turns about the middle of its square (3x3 for T S Z J L, 4x4 for I) and tries the standard kicks. A two-cell shape turns about its bottom left cell.

### Chains

`<chain object="body" />` on a piece: the pieces of that name behind it, drawn beside one another in the rows (`ooo@`), are its links; each step every link takes the cell of the one ahead. The tail is no blocker.

- `<grow />`: one link longer after the next step.
- `<split />` on a link (the one shot) cuts the chain: the link behind becomes a head with the rest, the old head's way and look.
- `<reverse />` turns a `<go>` round; a go straight back into the first link is refused.

### Trails and claiming area

A piece with `<trail object="cut" />` leaves a copy of that piece in each cell it steps out of and leaves empty: the line it draws. A cell it leaves holding something (claimed ground) gets nothing.

`<fill object="mown" class="cut" />`, run by a piece on cells (Mowline's mower, in its rule for a step onto mown grass), claims what a closed line shuts off:

- the pieces of `class` and the cell the piece stands in become copies of `object`;
- then every area shut in, four ways, by pieces of `object`'s class and the map's edges is filled with them too, if nothing is in it. An area holding any other piece (a snake) stays as it is.

```xml
<object name="mower" char="@">
  <trail object="cut" />
  <collisions>
    <collision class="mown"><through /><fill object="mown" class="cut" /></collision>
  </collisions>
</object>
```

Without `class=` it fills only its own cell and the empty areas (Mowline's mower on its start cell).

The same genre on true lines, with no cells, is a [field of lines](#fields-of-lines).

### Settling and joining

- **`<settle />`** ends a shape: it is despawned and its cells stay, loose. Then the map asks its checks.
- **`<settle><fall /></settle>`** lets the loose pieces drop as far as they can before the checks are asked, so a pair laid over a step comes apart (Tidepool). `<fall class="pill" />`: only that class.
- **`<joins>`** (after `<grip>`) names a look per way the joined piece lies: `<alone sprite="pill" /><left sprite="openleft" /><right .../><up .../><down .../>`. Settled cells with `<joins>` stay joined, and `<fall />` moves them together (Capsules).

### Checks

Asked after each settle, put, or [move of a piece](boards.md#moves) once it is over:

| Check | Finds | Then |
|---|---|---|
| `<full class="block">` | each row whose every cell holds that class | its commands run once a row, bottom up; `<clear />` takes the row away, `<collapse />` brings everything above down a row |
| `<line class="bead"><atleast>3</atleast>` | every line of that many alike, across, down or slanting ([what else it may ask](#lines)) | its commands run once for all; asked again until nothing is taken (chains) |
| `<connects class="red" from="top" to="bottom">` | a chain of that class's pieces, each beside the next (four ways on squares, six on [hexagons](#hexagons)), from one edge of the map to another | its commands run once, for the first chain found |
| `<connects class="bead"><atleast>4</atleast>` | every patch of that many alike that touch, round any corner: each beside the next (four ways on squares, six on hexagons) | as a `<line>`: once for all, and asked again until nothing is taken |

- A `<connects>` has either its edges or its `<atleast>` (2 or more), not both.
- Alike is the same group (a copy is of its piece's group), or with `<alike variable="hue" />` the same value of that variable.
- `<fall />` drops every loose piece down its column; `<fall class="pill" />` only that class, the rest holding things up.
- A check runs no `<push>`: set a variable and let a condition answer.

#### Lines

What stands in a `<line>` after its `<atleast>`:

| Inside | Means |
|---|---|
| `<straight />` | no slants |
| `<moved />` | only a line through the cell a piece was just put in or moved to: a mill closed |
| `<take />` | whoever made it [takes](boards.md#the-picker) one of the other's pieces |
| `<take><spare /></take>` | the same, but not a piece standing in such a line, unless every piece of its side does |

### Pushing, merging and counting

Turn-by-turn puzzles (Crates, Doubles, Minefield) are cell pieces moved by keys and touches:

- **`<shove />`** in a rule for a refused step: the piece in the way is pushed one cell on (its whole shape if it is part of one), and the step goes on. A shove that is itself refused (a crate against a wall) leaves both where they were, so a worker pushes one crate, never two.
- **`<merge variable="value" />`** in a rule: if the other piece's variable is equal, the other is despawned, this one's variable becomes the sum and the step goes on. A piece merges once a slide.
- **Maps laid in the same place** (same tile and position) are layers: a piece meets only pieces of its own map, so the worker walks over the floor's spots.
- **`<here />`, `<around>` and `<beside>`** are [places](states.md#which-things), most used in a `<count>` or a `<trigger class>`, that name cells: `<here />` this piece's cell, `<around>` the eight round it (`<straight />`: the four beside it; `<alike variable="value" />`: only pieces whose variable equals this one's), `<beside direction="down-left" />` the one cell that way, of eight. Every layer is looked at.

```xml
<count who="self" class="spot" into="home"><here /></count>
<count who="self" class="mine" into="near"><here /><!-- or --><around /></count>
<count who="self" into="under"><beside direction="down" /></count>
<trigger class="square" action="open"><around /></trigger>
```

- **With no `class=`,** a `<count>` of a place counts any piece there. So a rock with `under` 0 has nothing below it and falls, and one on another rolls off where both the cell to its side and the one under that are empty (Geode).

- A trigger about the cells around runs each piece once a press, however often it is reached, so a square with no mines near opening those round it floods (Minefield).

**`<undo />`** in a key's input puts every piece, look, number and card back as before the last press that changed any of them, as many times as there were such presses.

- A copy despawned since is made again under its own name (Doubles' merged numbers), and one spawned since is taken out.
- A press that lays a held card counts with the one that picked it up, so undo takes back the whole move.
- A new scene or a new game starts with nothing to undo.

#### Closing up

`<slide class="berry" direction="left"><columns /></slide>` moves whole columns to the left (or right) over bare ones, so the pieces keep their column and their rows (Bramble).

- A column goes only when all it holds is of that class. One that holds anything else stays, and those behind it close up to it.
- Refused if no column moved.

### A second map: the next-piece box

A cell map may hold nothing: `<map name="next">` with its tile, position, `<columns>4</columns><rows>2</rows><cells />`.

- `<spawn object="pieces" into="next"><random /></spawn>` makes a piece there.
- `<send object="pieces" from="next" into="board"><column>4</column><row>1</row></send>` moves it (refused if there is none or no room).
- **A piece away from its own map is only shown**: its timers and actions do nothing until it is sent home.

## Fields of lines

An object with `<field>` is a field claimed by drawing lines across it (Fenceline). Its `<rectangle>` gives the size and the colour of the part still open; the field draws itself.

```xml
<object name="field">
  <sprite><rectangle><width>480</width><height>384</height><color>black</color></rectangle></sprite>
  <field><claimed>darkblue</claimed><lines>white</lines><drawing>red</drawing></field>
</object>
<object name="marker">
  <rides object="field"><draws /></rides>
  <collisions><collision object="field"><trigger action="claimed" /></collision></collisions>
</object>
<object name="spark">
  <rides object="field" />
  <actions><action name="start"><hunt object="marker">80</hunt></action></actions>
</object>
```

- **What is open is one polygon** of lines across and down, the whole rectangle at the start; each part claimed is another. Every line of them is ridden, those buried inside claimed ground too. The parts claimed are drawn in `<claimed>`, every line in `<lines>`, and a line being drawn in `<drawing>` (that of `<lines>` if left out).
- **`<rides object="field">`** keeps an object's middle on the field's lines.
  - Steered by [`<go>`, `<hunt>` or `<wander>`](commands.md#steering), it chooses where lines meet or turn, as a [maze walker](#walking-a-map) does at a tile: never straight back but at a dead end. `<hunt>` takes the way fewest pixels along the lines from its target.
  - Moved by held [`<move>`](commands.md#moving) keys, it goes along a line the way held, straight on where lines cross, and stops where that way ends.
- **`<draws />`:** a held key pointing into the open part takes it out across it, drawing, a pixel at a time at the move's speed. It turns as keys are held, never straight back, never onto its own line, and stands still with no key held. It may leave from any line with the open part beside it, a claimed part's edge included. A key that brought it along a line into a corner must be pressed again to go on into the open.
- **Meeting the open part's edge closes the line.** The open part is cut in two along it: the side holding the middles of more of the objects that have a rule for the field stays open (the larger side, on a tie), and the other is claimed. The close is a touch of the rider and the field, so the rider's rule for the field runs (score it there).
- **`claimed`** is the field's live number: the share claimed, in whole hundredths (`field.claimed`, in a condition, a text or a value).
- **`drawing`** is a rider's live number: 1 while it is out drawing a line, 0 on its lines. Fenceline's wisp catches the marker only out drawing: `<collision class="wisp"><condition variable="drawing"><equal>1</equal></condition> ...`.
- **`<fuse>`** in `<rides>` (pixels a second, after `<draws />`): standing still out drawing, a fuse burns along the line from where it left the edge, drawn in the field's `<fuse>` colour (that of `<drawing>` if left out). Moving again puts it out. Once it reaches the rider, the rider's live number `fused` is 1 until it is reset: `<condition object="marker" variable="fused"><equal>1</equal> ...`.
- **Free objects with a rule for the field** (Fenceline's wisp) meet its edge where they touch it, and are put back off it: `<collision object="field"><bounce /></collision>` keeps them inside. One touching a line being drawn meets the object drawing it.
- A reset of the field lays it out again, whole; a reset of a rider stops it and clears what it was drawing. A rider put somewhere else (a reset) goes to the nearest point on a line.
