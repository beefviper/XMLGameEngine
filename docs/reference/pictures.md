# Pictures

What an object looks like: its sprites, looks, animation and poses, and how light and height change the drawing.

## Sprites

A `<sprite>` holds one shape. A `name` is needed only when an object has several (as [looks](#looks) or [animation](#animation) frames). A `<color>` left out is `white`.

| Shape | Contents | Draws |
|---|---|---|
| `<circle>` | `<radius>`, `<color>` | a filled circle |
| `<rectangle>` | `<width>`, `<height>`, `<color>` | a filled rectangle |
| `<text>` | pieces, then `<size>`, `<color>`, `<font>`; `style=` | [text](#text) |
| `<image>` | `<path>`, `<flip>` | an image file: PNG, JPEG, BMP, GIF (first frame) or TGA |
| `<line>`s | each `<from>`, `<to>`, `<color>`, `<thickness>` | [straight lines](#lines) |
| `<drawing from="rock" />` | | lines or polygons of the `<pictures>` ([drawings](#drawings)) |
| `<polygon>`s | each three or more `<point>`s, `<color>` | [filled shapes](#polygons) |
| `<bitmap>` | `<row>`s, `<scale>`, `<color>`s, `<flip>`; `style=`; or `from=` a picture of the `<pictures>` | a [picture written as text](#bitmaps) |
| `<outline>` | `<margin>`, `<radius>`, `<band>`s; `class=`; or `from=` one of the `<pictures>` | a [wall of a map](#outlines), its corners, ends and Ts worked out by the engine |
| `<svg>` | `<path>`, a part, `<scale>`, `<hide>`s, `<flip>` | part of an [SVG file](#svg-pictures) |
| `<tether from="a" to="b">` | `<thickness>`, `<color>` | a line between two objects' middles, redrawn every frame; in play while both are (a fishing line, a missile's trail) |

A `<sprite view="corner">` is what it looks like [in one view of its map](maps.md#what-stands-what-lies).

A `<radius>`, `<width>` or `<height>` below 0, or a text `<size>` of 0 or less, stops the load; a rectangle 0 by 0 is fine, and so is an empty `<sprite name="x" />`, a look that draws nothing (see [numbers only](objects.md#numbers-only)).

**The engine draws every picture itself,** so every window library shows the same pixels, and an object's size is known when the game loads, with no window.

- A `pixel` [collision](collisions.md#how-a-touch-is-found) tests exactly what is drawn. Text and image files cannot be `pixel`.
- In a window bigger than the game, text, circles and rectangles are drawn again at the window's size once it stops changing, so they stay sharp ([engine](engine.md#what-a-window-must-do)).

**Turning.** An object with a `<heading>` shows its picture turned, to the nearest whole degree. The graphics card turns it, so no more pictures are made however it turns. Lines are drawn as lines, so they stay sharp; a bitmap's pixels are turned one for one, so chunky pixels stay chunky. Every heading gives the same square, which is the object's size.

### Lines

```xml
<sprite>
  <line><from><x>10</x><y>2</y></from><to><x>20</x><y>2</y></to></line>
  <line><from><x>20</x><y>2</y></from><to><x>25</x><y>7</y></to><color>red</color><thickness>2</thickness></line>
</sprite>
```

- Points are pixels from the sprite's top left, never negative. `<thickness>` is at least 1 (default 1).
- A thick line is a round-ended bar of that width at any angle, so turned it is the same shape turned (what a flipper touches with).
- No fill, and no mixing with another shape. Touchdown's ground is one object of nineteen lines.

### Polygons

```xml
<sprite>
  <polygon>
    <point><x>0</x><y>600</y></point>
    <point><x>0</x><y>450</y></point>
    <point><x>390</x><y>270</y></point>
    <point><x>800</x><y>445</y></point>
    <point><x>800</x><y>600</y></point>
    <color>forestgreen</color>
  </polygon>
</sprite>
```

- Corners in order, the last joined to the first. Several are drawn in order, a later over an earlier. A pixel is filled when its middle is inside.
- Drawn once like lines, so `pixel` collisions test it and a [`<hole>`](commands.md#touching) cuts it (Cannon Hill's craters). Not mixed with lines or other shapes.

### Drawings

Lines or polygons that draw a thing (a ship, a rock) are written once, by name, in the game's `<pictures>` at the bottom, and a sprite takes them with `<drawing from>`:

```xml
<sprite><drawing from="pod" /></sprite>
...
<pictures>
  <drawing name="pod">
    <line><from><x>4</x><y>0</y></from><to><x>12</x><y>0</y></to></line>
    ...
  </drawing>
</pictures>
```

- A drawing holds `<line>`s or `<polygon>`s, and is taken as it is: the sprite holds only the `<drawing from>`. A member that draws another rock takes another drawing.
- Lines that are where things are (a table's walls, a course, a planet's ground) stay in their objects, as a map's rows do.

### Bitmaps

A bitmap is written once, by name, in the game's `<pictures>` at the bottom of the file, and a sprite takes it with `from=`:

```xml
<sprite><bitmap from="shard" /></sprite>
...
<pictures>
  <bitmap name="shard">
    <row>....*....</row>
    <row>..**w**..</row>
    <row>.**www**.</row>
    <row>*********</row>
    <scale>5</scale>
    <color>green</color>             <!-- the * pixels -->
    <color char="w">white</color>    <!-- the w pixels -->
  </bitmap>
</pictures>
```

- **A take changes what it gives**: its own `<row>`s replace all the picture's, a `<scale>` or `<flip>` the picture's, a `<color>` the one of the same `char=` (or the plain one), and `style=` the picture's. `<bitmap from="shard"><color>red</color></bitmap>` is the same shard in red. Two sprites showing one picture take the same name. A name the pictures have not got stops the load.
- A bitmap can also be written whole inside a sprite; the games keep theirs in `<pictures>`.
- `.` is clear, `*` the plain `<color>`, and each `<color char="x">` names one more character.
- Each character is a `<scale>` by `<scale>` block (whole, default 1): the picture above is 45 by 20.
- Rows must be equally long and hold only named characters; anything else stops the load (`row 3 of a bitmap has 'o' as character 2`).
- Scale and colours can come from a [style](format.md#styles); `<flip>horizontal</flip>` or `vertical` mirrors it.

### Outlines

A map says only where a wall is, `#` on every tile, and an `<outline>` says how it looks, from the wall's edge inward. The engine joins each tile to those beside it and draws the bends, ends and Ts.

```xml
<group name="cupboards" char="#" class="wall">
  <sprite>
    <outline>
      <margin>5</margin>
      <radius>19</radius>
      <band><thickness>2</thickness><color>gold</color></band>
      <band><thickness>2</thickness><color>orange</color></band>
      <band><color>brown</color></band>
    </outline>
  </sprite>
</group>
```

| Tag | Says | Left out |
|---|---|---|
| `<margin>` | how far the wall keeps in from the edge of its tiles | 0 |
| `<radius>` | how round its corners are | 0, square |
| `<band>` | a line along the whole edge, of a `<thickness>` and a `<color>` | white |
| `<band>` with no `<thickness>` | everything still inside; it comes last | the inside is clear |
| `<gap>` | so many pixels left clear before the next band | |
| `<bitmap>` | a pattern in place of a band: its first row lies along the edge, and it repeats along it | |

- **The bands keep their distances** round every corner. So a corner that is round at all is at least as round as its bands are deep, or the inner ones would come to a point; and it is never rounder than its tile has room for.
- **Where two walls meet,** the corner is as round as the margin: a wall with no margin meets in a sharp one.
- **A wall goes on into** its own group, or with `<outline class="wall">` into anything of that class. The edge of the map ends it. One taken away (`<die />`, `<despawn />`) is drawn round at once.
- **It stands only on a map,** and fills its tile: that is its size and its touch, whatever its margin. It does not turn, so its object has no `<heading>`.
- **As looks,** several outlines of one wall are joined alike: a maze that flashes when it is cleared is a second one and a `<become>`.
- **From the pictures,** `<outline name="hedge">` there is taken by `<outline from="hedge" />`. What the take gives replaces that part; any band it gives replaces them all.
- A pattern's length should divide its tile, or it does not meet itself.

**A picture for one shape** comes after the bands, and holds what a sprite may. Tiles of that shape show it, and the rest keep the bands:

```xml
<outline>
  <band><thickness>4</thickness><color>grey</color></band>
  <bend><bitmap from="elbow" /></bend>
</outline>
```

| Shape | Its wall goes on | Drawn going on |
|---|---|---|
| `<alone>` | nowhere | |
| `<end>` | one way | to the right |
| `<straight>` | two ways, opposite | left and right |
| `<bend>` | two ways, round a corner | right and down |
| `<tee>` | three ways | left, right and down |
| `<cross>` | four ways | |
| `<corner>`, `<side>`, `<middle>` | as a bend, a tee and a cross, in a block two or more tiles thick | as those |

- **Each is drawn once** and turned by quarters to fit, never mirrored, its middle on the middle of the tile.
- **A thick shape left out** takes the thin one's picture, if there is one: six pictures cover every wall. A tile thick on one side and thin on another counts as thin.

Snake's pipe has one picture, its elbow; Crates' planks are all pictures; Wicket's hedge is a pattern of leaves, with pictures for its blocks.

### SVG pictures

```xml
<sprite>
  <svg>
    <path>assets/images/prismsheet.svg</path>
    <x>96</x> <y>64</y> <width>32</width> <height>32</height>
    <scale>2</scale>
    <hide>backdrop</hide>
  </svg>
</sprite>
```

- `<x>`, `<y>`, `<width>`, `<height>` (all four or none) pick a part of the drawing, so one sheet serves many objects. `<scale>` is pixels per unit (need not be whole). Each `<hide>` is an element id to leave out.
- The drawing keeps its own colours; a pixel with anything drawn counts as solid.
- Drawn by the engine with lunasvg (`picture/svg.cpp`). A missing file, a part outside the drawing or a scale of 0 or less stops the load.

### Sheets

One picture holding many: sprites, animation frames and a pack's cards are cut from it by place. The game names its sheets once, in its `<pictures>`:

```xml
<pictures>
  <sheet name="cards"><path>assets/images/cards.png</path><columns>13</columns><rows>5</rows></sheet>
  <sheet name="hero">
    <path>assets/images/hero.png</path>
    <cell><width>32</width><height>32</height></cell>
    <margin>2</margin><gap>4</gap>                           <!-- 0 when left out -->
  </sheet>
</pictures>
```

- **The grid** is `<columns>` and `<rows>` (the picture split evenly), or a `<cell>` size; `<margin>` is the empty border round the picture, `<gap>` the space between cells, both in the picture's pixels and 0 when left out. A sheet need not have a grid if every cut gives its own part.
- **A file** is a PNG, JPEG or BMP, read by the engine itself (plutovg, inside lunasvg), or an SVG (drawn by lunasvg, with `<hide>` ids left out). It is opened once while the game loads and let go after.
- **A sprite** is a `<cell sheet>`: by `<column>` and `<row>` (from 1, each 1 when left out), or anywhere by all four of `<x>`, `<y>`, `<width>` and `<height>`, for pictures scattered over the sheet. `<scale>` sizes it (1 when left out: the sheet's own pixels) and `<flip>` flips it:

  ```xml
  <sprite><cell sheet="hero"><column>3</column><row>2</row><scale>2</scale></cell></sprite>
  <sprite><cell sheet="hero"><x>140</x><y>2</y><width>7</width><height>27</height></cell></sprite>
  ```

- In a group laid out in `<columns>` and `<rows>`, a `<cell>` that leaves out its column or row takes the group cell's own, so one sprite gives every cell its own picture (a pack of cards).
- Shrunk pictures are averaged, so a sheet can be far bigger than it is shown; a whole-number shrink gives pixel art back exactly. A sheet that is not there, a cell off it or a file that will not open stops the load.
- A [pack](cards.md#holders) takes its faces and back from a sheet this way.

## Text

A `<text>` is pieces, in any order, then `<size>`, `<color>` and `<font>` (or a `style=` for those it leaves out):

```xml
<text style="hud"><content>SCORE</content><number>ship.score</number></text>   <!-- SCORE 120 -->
```

| Piece | Shows |
|---|---|
| `<content>VOLLEY</content>` | the words as written |
| `<number>paddle1.score</number>` | a number; one `owner.variable` is live and redraws when it changes (`<self>score</self>` is the object's own, also in a group's piece taken by `from=`), anything else is worked out once |
| `<choose><by>value</by><word>LOVE</word><word>15</word>...</choose>` | one of its words, the first for 0 (past either end, the end word), live like a number |
| `<word />` | the object's own word: one of its [`<words>`](commands.md#typing), only the letters still to type, or what was entered in its [`<entry>`](input.md#entering-a-word) |
| `<place />` | in a group, which of its members it is, 1 the first: the places of a [table of the best](states.md#a-table-of-the-best) |
| `<speaker />` | what the one who speaks in the [talk](states.md#talk) that is on is `<called>`; nothing when nobody does |
| `<names class="thing"><here /><none>nothing</none></names>` | the things that are [`<called>`](commands.md#orders) something, with commas between: those the scene played shows (`<here />`), or those `holder="bag"` keeps. `class=` leaves out the others, `<none>` is what it says when there is none |

- Pieces are joined with a space.
- Several lines on a screen are a [group in rows](objects.md#lines-of-text), one text style for all.
- In a group, a piece naming the group's own variable (`table.score` in the group `table`) shows each member's own.
- A text whose look or width changes is measured again, so a centred one stays centred.
- Drawn by the engine, the same in every window: `<size>` is pixels to the em, edges are smoothed, and a text's size is the box its ink covers (spaces at the ends counted).

### Pages

With a `<page>` in front of its pieces a text is wrapped:

```xml
<text style="story">
  <page align="both" method="best">
    <width>280</width>
    <height>70</height>
    <rate sound="tick">40</rate>
  </page>
  <paragraph><content>On day</content><number>day.count</number><content>, the keeper takes the</content><content style="loud">lamp</content><content>.</content></paragraph>
  <paragraph><content>Tonight the log is gone.</content></paragraph>
</text>
```

| In a `<page>` | |
|---|---|
| `align="left"` | which edge is straight: `left` (left out), `right`, `center`, or `both`, the spaces stretched to fill every line but a paragraph's last |
| `method="first"` | where lines end: `first` (left out), each takes the words it has room for; `best`, where the least room is left over in the whole paragraph |
| `<width>` | as wide as that; left out, as its longest line, and nothing is wrapped |
| `<height>` | no higher than that: the lines that do not fit go on a next page; left out, as high as it needs |
| `<gap>` | more room between two lines, 0 left out |
| `<apart>` | and between two paragraphs; left out, half the text's size |
| `<rate>` | its letters come one by one, so many a second, while it is shown; `sound=` is played at them. Left out, all at once |

- **`<paragraph>`** holds the pieces a text does, and a text that has one holds nothing but paragraphs. A text of one needs none; an empty one is an empty line.
- **`<content style="loud">`** is in another of the game's [styles](format.md#styles): its color, size and font. It needs no page.
- In a page a piece that begins with `. , ; : ! ?` or `)` stands against the one before.
- A word too wide for the page is cut. Words are never hyphenated.
- The object's live numbers are `page`, the one shown, from 1, which can be set; `pages`, how many there are; and `unread`, the letters of this page still to come.
- [`<read object="story" />`](commands.md#in-and-out-of-play) on a key shows the rest of the letters, else the next page. A reset goes back to the first letter of the first page.
- When a number in it changes, what has been read and is still the same stays shown.
- A text may be a `<page>` and nothing else: an empty one, for what is said, [to an order](commands.md#orders) or [in a talk](states.md#talk).

### Fonts

The engine has two fonts in it, so most games need no font file:

| `<font>` | Letters |
|---|---|
| left out, or `<smooth />` | smooth ones, Tuffy. `<smooth />` is only needed to say otherwise than a style |
| `<pixel />` | square pixels, Press Start 2P: 8 by 8 at size 8, sharp at multiples of 8 |
| `assets/fonts/mine.ttf` | a font file of the game's own, looked for beside the game, then in the games folder |

```xml
<style name="banner"><size>32</size><font><pixel /></font></style>
```

If a font file is missing, the engine says so once and uses the smooth font.

## Animation

```xml
<object name="crab">
  <sprite name="open"> <bitmap> ... </bitmap> </sprite>
  <sprite name="closed"> <bitmap> ... </bitmap> </sprite>
  <animation>
    <seconds>1</seconds>
    <frame sprite="open" />
    <frame sprite="closed" />
  </animation>
</object>
```

- `<seconds>` is how long each picture shows (above 0); each `<frame>` picks a sprite by `sprite=`, or holds its own picture as a sprite does. At least two frames (one with `<once />`), all pictures of one size.

### What a frame may hold

- **Its own picture:** a picture that only the animation shows needs no sprite named for it.

  ```xml
  <animation>
    <seconds>0.08</seconds>
    <frame><drawing from="wisp1" /></frame>
    <frame><drawing from="wisp2" /></frame>
  </animation>
  ```

  It comes first in the frame, before its `<seconds>`; a frame names a sprite or holds a picture, not both.
- **Its own time:** `<frame sprite="closed"><seconds>0.5</seconds></frame>` shows that picture that long; the others keep the animation's `<seconds>`. Cells cut from a sheet take the animation's.
- **Its own [hitboxes](collisions.md#hitboxes):** `<hitbox>`es after its `<seconds>` touch only while it shows, as well as the object's own: a jab's fist.

  ```xml
  <animation name="jab">
    <seconds>0.08</seconds>
    <once />
    <frame sprite="guard" />
    <frame sprite="reach">
      <hitbox name="fist"><rectangle><width>8</width><height>6</height></rectangle><position><x>24</x><y>10</y></position></hitbox>
    </frame>
    <frame sprite="guard" />
  </animation>
  ```
- **Commands:** commands after a frame's `<seconds>` and `<hitbox>`es run each time the animation moves on to that picture, as an object's timer's do (not when it first shows, at the start or a `<become>`): a march's note on each step, a footstep. A long step that passes several pictures runs each one's commands in turn, and a once animation's `<then>` once.

  ```xml
  <frame sprite="a"><play sound="march1" /></frame>
  <frame sprite="b"><play sound="march2" /></frame>
  ```

### How it plays

- It moves on only while its object is in play, so a pause holds it; a reset starts it again. A group's cells start together, so a block of aliens flaps as one.
- In a group, a member, row, column or cell giving sprites changes the group's of those names.
- **A live time:** `<seconds update="live">fleet.pace</seconds>` (the animation's or a frame's) is worked out every frame from what it reads, as a [live number](format.md#live-numbers-of-an-object) is, so the pictures change faster as the number falls. A picture already showing keeps the time it has counted; one that reads 0 or less shows for one step.
- **Stepped:** `<stepped />` after `<seconds>` moves the object only as its picture changes, by all its velocity would have taken it since the last change, so it goes in steps, as an arcade fleet or a snake does. Its edges and touches are met where each step leaves it, the frame after; a `<bounce>` off an edge takes a [lockstep](collisions.md#lockstep) block back by the whole step.

  ```xml
  <animation>
    <seconds>0.5</seconds>
    <stepped />
    <frame sprite="a" />
    <frame sprite="b" />
  </animation>
  ```
- **Once:** `<once />` after `<seconds>` plays the frames through one time instead of round and round (one frame is enough: a look held for a while). A look that moves then goes back to the look shown before it; an object's one animation stays on its last picture. A reset starts it again, and so does `<become>` with its look, from a key, a timer or a touch, even while it is showing.
- **Then:** a `<then>` after the frames says what comes when a once animation ends. `<then sprite="dead" />` goes to that look instead of the one before; commands in it run as an object's timer's do, the same frame:

  ```xml
  <animation>
    <seconds>0.1</seconds>
    <once />
    <cells sheet="blast"><row>1</row><count>4</count></cells>
    <then><despawn /></then>
  </animation>
  ```

### Frames from the pictures or a sheet

- **A whole animation from the `<pictures>`:** a picture that only makes sense with its other frames (a flicker, a tangle of lines) is written once there, by name, and an object takes it whole with `<animation from>`, as a sprite takes a drawing. A `name=` of the object's own makes it a look; it holds nothing else.

  ```xml
  <object name="wisp">
    <animation from="wisp" />
  </object>
  ...
  <pictures>
    <animation name="wisp">
      <seconds>0.08</seconds>
      <frame> <line> ... </line> <line> ... </line> </frame>
      <frame> <line> ... </line> <line> ... </line> </frame>
    </animation>
  </pictures>
  ```
- **Frames from a [sheet](#sheets)** need no sprites: a `<cell sheet>` is one frame, and a run of `<cells sheet>` is `<count>` frames from its `<column>` and `<row>` along the row (or down the column with `<down />`). Frames, cells and runs mix in any order, so a long animation split over two rows is two runs:

  ```xml
  <animation name="walk">
    <seconds>0.08</seconds>
    <cells sheet="hero"><row>3</row><count>8</count></cells>
    <cells sheet="hero"><row>4</row><count>7</count></cells>
  </animation>
  ```

  Each cut frame is a sprite named for its animation and numbered, `walk.1` to `walk.15` (`frame.1` ... for an unnamed one).

## Looks

An object with several named sprites and no unnamed animation has **looks**. It starts as the first; `<become sprite="name" />` shows another; a reset brings back the first.

```xml
<collision object="pim" sprite="white">     <!-- only while this floe is white -->
  <become object="row1" sprite="blue" />
  <inc variable="pim.score">10</inc>
</collision>
```

- **A look is a state the player can see.** A rule with `sprite=` runs only while its object shows that look, as it was when the touch happened (so rule order does not matter, and one touch can turn a look back and forth).
- **A look can count hits**: a brick `whole` then `cracked`, the second hit `<die />`.
- **A look tells the next state something**: an end state's `winner` gets `<become object="winner" sprite="player2" />` before it is pushed.
- `<become object="cats" sprite="scared" from="normal" />` changes only those showing `normal`.
- With a `<heading>` every look is kept to turn.
- **A look can show live numbers**, each look its own, so a number changes color with its state: a box shows the roll's offer in yellow while open, its score in white once written, and nothing while it waits.

```xml
<sprite name="waiting" />
<sprite name="open"><text style="offer"><number><self>offer</self></number></text></sprite>
<sprite name="written"><text style="points"><number><self>score</self></number></text></sprite>
```

- **Looks that move.** A named `<animation name="walking">` is a look, picked by name like a sprite. The looks are the named animations in order, then the sprites, then the animations played `<once />`, so an object never starts as one of those. Animations are all named or none.

## Poses, mirror, grip and blinking

Three parts, after `<facing>`, give a walking, jumping thing its look and feel without a rule for each:

```xml
<poses>
  <standing sprite="stand" />
  <walking sprite="walking" />
  <skidding sprite="skid" />
  <rising sprite="rising" />
  <falling sprite="falling" />
  <thrusting sprite="burning" />
</poses>
<mirror>left</mirror>
<grip>0.07</grip>
```

- **`<poses>`**: the engine picks the look each frame. `standing` is needed; the rest fall back (walking to standing, skidding to walking, falling to standing, rising to falling, thrusting to standing). Thrusting while a `<thrust>` is held; rising then falling in the air; skidding when its grip slides it against its keys. Poses are picked only while a pose look shows, so a `<become>` to another look (a keeper's `dead`) holds.
- **`<mirror>left</mirror>`** (or `right`): the way its pictures do not face; going that way they are drawn flipped. The way is the move key held, else a jump's way, else its velocity. Not with a `<heading>` or a `<hole>`.
- **`<grip>`** (a half-life in seconds, 0 or more; none or 0 is at once): how quickly its speed follows its keys, the seconds to close half the gap, so `0.2` gets going slowly and slides. It also brakes an object with no keys held, so give it only to something a player steers.
- **With a `<heading>`, `<grip>` is a wheel's**: its sideways speed halves in that many seconds, so a car goes where it points and slides when the grip is long.
- **Blinking.** `<set variable="tam.blink">2</set>` blinks it for two seconds, counting down by itself. It is a live number, so a rule can leave a blinking player alone. A reset ends it.

### Surfaces

A piece with a `<surface>` is ground that changes how a gripping thing goes:

```xml
<group name="grass" char="g">
  <sprite><rectangle><width>40</width><height>40</height><color>forestgreen</color></rectangle></sprite>
  <surface><drag>0.14</drag><grip>0.032</grip></surface>
</group>
```

While its middle is over a surface (in play, drawn or not), a thing with a `<grip>` has that surface's `<drag>` and `<grip>` instead of its own; over several, the last in the file. Things without a `<grip>` (a shot, a path follower) feel nothing of these two.

**Ground that goes** has a `<flow>`, in pixels a second: a belt, a river, a moving stair. It carries each thing whose rule about it is a [`<ride />`](commands.md#touching), grip or none:

```xml
<group name="belts" class="belt">
  ...
  <surface><flow><x>110</x></flow></surface>
</group>
...
<collision class="belt"><land /><ride /></collision>      <!-- on a letter -->
```

The speed is lent, so a thing stops where the belt ends, and a walker against it is slowed by just that much. Of several belts touched, the one nearest its middle has it. `belts.1.flow.x` is a [live number](format.md#live-numbers-of-an-object): Updraft's keys turn its belt round.

### Turning about a pivot

A `<pivot>` is the point of the drawing the object turns about; its `<position>` is where that point sits on the table.

```xml
<object name="leftflipper" from="flipper">
  <position><x>141</x><y>541</y></position>
  <heading>30</heading>
  <pivot><x>0</x><y>0</y></pivot>
  <actions>
    <action name="flip"><swing direction="counterclockwise"><degrees>60</degrees><seconds>0.1</seconds></swing></action>
  </actions>
</object>
```

- **`<swing>`** (held) turns the heading `<degrees>` its way in one stroke `<seconds>` long; let go, it comes back to where it started. Pressed again on the way back, it turns round where it is.
- **The stroke is eased**, as half a wave: from still, fastest half way, still at the end. Pinball's 60 degrees in six frames turns 4, 11, 15, 15, 11, 4.
- **The turn is swept** through the frame with every other move, so a touch is found where the flipper first meets the ball, however fast. Only a swing is swept; a `<turn>` or `<set>` of the heading jumps.
- **A turning thing lends the speed of the point that touches**: a [`<knock>`](collisions.md#knocks) off the tip goes faster than off the hinge.
- **`<sway>`** turns it back and forth by itself, `<degrees>` either side of its starting heading, there and back every `<seconds>`: still at the ends, fastest through the middle, as Ravine's ropes. A reset starts it again.

```xml
<heading>0</heading>
<pivot><x>6</x><y>0</y></pivot>                       <!-- the top of the rope -->
<sway><degrees>35</degrees><seconds>2.4</seconds></sway>
```

## Light and dark

What is `<dark>` is drawn only where there is light. Something in play with a `<light>` lights everything else in play within that many pixels of its middle: nothing in another scene.

```xml
<action name="strike"><set variable="player.light">match</set></action>
```

- `<dark>unlit</dark>`: drawn only while lit; `<dark>unseen</dark>`: from the first time it is lit until a reset, so a map fills in as it is explored.
- Darkness changes only drawing: a dark thing moves and touches as ever.
- The light is a live number, so a `<set>` strikes a match and a timer burns it down.
- **`<past class="wall" />`** after the reach: the light does not shine through that class. A dark thing is lit only if the line from the light to its nearest part crosses none in play; the wall itself is lit on the light's side (Dark Manor: `<light>near<past class="wall" /></light>`).
- **`method=`** on a light with a `<past>` picks how it looks past that class, and `<tile>` how large its tiles are, as for a [sight](states.md#ways-to-see): `<light method="shadows">96<past class="wall" /><tile>16</tile></light>`.
- **`<angle>`**, before the `<past>`, makes it a beam that many degrees wide, half to each side of the way the thing faces (its `<heading>`, else its `<facing>`).

### Darkness

A `<darkness>` in a [state or a scene](states.md#darkness) makes all that is drawn darker, and every `<light>` in it brightens what is around it: full in the middle, fading to its reach.

```xml
<darkness>night.dark<color>darkblue</color><bright class="label" /></darkness>

<light>220<angle>50</angle><color>orange</color><flicker>0.1</flicker><past class="wall" /></light>
```

| In a `<darkness>` | |
|---|---|
| its number | 0 is day, 1 the whole dark. The name of a number that changes makes dusk and dawn |
| `<color>` | what the dark is tinted with; left out, black |
| `<bright class="label" />` | a class the dark leaves as it is, drawn over it: a score, a pair of eyes. As many as needed |

| In a `<light>`, in this order | |
|---|---|
| its number | how far it reaches |
| `<angle>` | how wide its beam is; left out, all round |
| `<color>` | the light's color; left out, white |
| `<flicker>` | how much of its reach comes and goes, 0 to 1. Only what is seen of it: what it lights is the same |
| `<past>`, `<tile>` | as above. The glow is cut off too, so walls throw shadows, and the wall itself is lit |

- **A light shows what is there in its own color.** An orange lamp on a blue floor shows next to nothing, so give floors and walls greys and browns.
- **Lights add up,** to full day and no further.
- **Only the drawing changes.** Rules do not know of it. Whether something is in the beam is asked of a [`<sight>`](states.md#sight) as wide as it, as Still Life does.
- **`<dark>` is something else:** what is not to be seen at all without a light, in a `<darkness>` or not.
- **The glow falls on the screen:** in a map shown by a [`<view>`](maps.md#ways-to-show-a-map) it lies on the ground, as that view shows it.

**`method=`** picks the look, each with a number of its own:

| `method=` | Looks | Its number |
|---|---|---|
| `smooth`, the same as none | fades evenly | |
| `bands` | a few steps of brightness, as machines with few colors had | `<bands>4</bands>`, how many steps, to 64 |
| `dither` | dots, more of them where it is light, as on a screen of two colors | `<dot>1</dot>`, how many pixels each is across |
| `tiles` | one brightness to a square, as machines that color by the tile | `<tile>20</tile>`, how many pixels each is across |

The number is last in the `<darkness>`, and left out it is the one shown here. `xgecli --darkness <name>` picks one for every game, to compare. Why it is so, and what each costs: [light](../designs/78-light.md).

### Opacity

`<opacity>0.4</opacity>` on an object lets what is behind it through: 0 is clear, 1 (none written) hides it. It is a live number, so a ghost fades by a `<set>`, and a reset puts it back. What is clear is still there, and touches as ever.

## Bars

`<filled>` draws only a share of an object's picture, as full as one number is of another:

```xml
<object name="gauge">
  <sprite><rectangle><width>360</width><height>12</height><color>green</color></rectangle></sprite>
  <position><x>140</x><y>568</y></position>
  <filled from="left">
    <value>fuel.level</value>
    <most>full</most>
    <when><below>10</below><color>red</color></when>
    <rest><color>darkgrey</color></rest>
  </filled>
</object>
```

| Word | Means |
|---|---|
| `from=` | the side it is filled from: `left` (none written), `right`, `top` or `bottom` |
| `<value>`, `<most>` | the number it follows, and the number that fills it |
| `method="steps"` with `<steps>5</steps>` | filled in so many equal parts, the last of them full until nothing is left of it. `smooth`, the same as none, is filled to the pixel |
| `<when>` | how the filled part looks while the value passes a [test](states.md#conditions); the first that holds wins |
| `<rest>` | how the part that is not filled looks. None: it is not drawn |

A `<when>` or a `<rest>` holds a `<color>`, which is the picture's own shape in that color, or a `<bitmap>`, which is another picture over the same place. The sprite may be any picture or shape, a bottle as well as a strip.

On a group its members are filled one after another, so this shows two and a half hearts of three:

```xml
<group name="hearts">
  <columns>3</columns>
  <rows>1</rows>
  <sprite><bitmap from="heart" /></sprite>
  <filled><value>hero.lives</value><most>3</most><rest><color>darkgrey</color></rest></filled>
</group>
```

`gauge.filled` is a live number from 0 to 1, read only, worked out at the end of each frame. Only the picture changes: what is not filled still touches. A bar has no `<heading>`, `<mirror>`, tether or outline.

## Particles

Sparks, smoke, rain and dust: small things by the hundred that touch nothing. They are no objects, no rule can read them, and a game goes the same with them or without. A kind is said once, at the top of the game, and then thrown by a command or given off by a thing:

```xml
<particles>
  <particle name="spark">
    <count>40</count>
    <life><random><min>0.4</min><max>0.9</max></random></life>
    <speed><random><min>30</min><max>150</max></random></speed>
    <acceleration><x>0</x><y>200</y></acceleration>
    <color>white</color>
    <color>orange</color>
    <size>4</size>
    <size>1</size>
  </particle>
</particles>
...
<burst particle="spark" />                      <!-- a command: from the middle of what runs it -->
<burst particle="spark" object="wall" />        <!-- from the middle of each of those -->
...
<object name="chimney">
  <stream particle="smoke">30</stream>          <!-- a part of an object: so many a second -->
```

In a `<particle>`, in this order, only `<life>` required:

| Word | Means | Left out |
|---|---|---|
| `<count>` | how many a burst throws | 1 |
| `<life>` | the seconds each is there | |
| `<speed>` | pixels a second as they leave | still |
| `<spread>` | the degrees they leave over, half to each side of the way the thing faces | all round |
| `<acceleration>`, `<drag>` | [as on an object](objects.md#parts-of-an-object) | none |
| `<color>`, any number | one after another over its life | white |
| `<size>`, any number | how wide, gliding from one to the next | 3, or its picture's own |
| `<opacity>`, any number | 0 to 1, gliding too | 1 |
| `<sprite>` | a [picture](#sprites) in place of a square | |
| `<pieces>4</pieces>` | squares of 4 pixels cut from the picture of the thing that bursts, flying out from its middle: the thing itself comes apart. It needs no `<count>` or `<color>` | |
| `<most>` | how many of the kind at once; past it the oldest go | 500 |

- **A `<random>`** in a `<life>` or a `<speed>` is drawn by each for itself, and in a `<count>` by each burst. They draw numbers of their own, never the game's.
- **`<across />`** in a burst or a stream starts them anywhere on the thing in place of its middle: rain from the whole width of a cloud.
- **`<under />`** puts them under the thing; else they are just over it.
- **A `<stream>`** is given off while its thing is in play and shown. Its number is a live one, `chimney.stream`: a `<set>` to 0 stops it, and a reset puts it back.
- **They move while the game moves** and wait under a pause. A change of scene or a new game clears them. What a thing gave off goes on without it.
- **In the [dark](#darkness)** they are as dark as the rest, unless the `<particle>` has a `class=` that is `<bright>`.

`<particles method="table">` makes them as an 8-bit machine would: sixteen ways to fly from a small table, every particle of a burst of one age, on whole pixels. A burst is then a few bytes, and a ring or a star and no cloud. `free` is the usual way. `--particles` [compares them](programs.md) ([why, and what each costs](../designs/79-particles.md)).

## Height and shadows

An object with an `<altitude>` is in the air over its position: it touches at the point on the ground, and is drawn raised.

```xml
<object name="shadow"> ... <shadow object="ball" /></object>      <!-- written first, drawn under -->
<object name="ball">
  ...
  <altitude><start>80</start><fall>0.25</fall><bounce>0.7</bounce></altitude>
  <collisions>
    <collision object="player">
      <condition variable="altitude"><below>reach</below></condition>
      <set variable="ball.rise">loft</set>
    </collision>
  </collisions>
</object>
```

- `<start>`, `<rise>` (speed up, pixels a second), `<fall>` (how much the rise drops each second) and `<bounce>` (0 to 1) are each optional, 0 by default. It comes to rest once a bounce would be less than a frame's fall.
- `altitude` and `rise` are live numbers.
- On a map with a [`<view>`](maps.md#ways-to-show-a-map) it is raised the way that view shows height.
- `<shadow object="ball" />` keeps an object under another, middle to middle, in play while it is.
