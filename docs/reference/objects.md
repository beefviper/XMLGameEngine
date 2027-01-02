# Objects

An object is anything drawn, moved or touched. `name` is required; `class` is optional (a kind that rules and conditions match); `from=` takes a [piece](#pieces-and-from).

```xml
<object name="ball" class="ball">
  <sprite><circle><radius>8</radius></circle></sprite>
  <position><x><centered /></x><y>100</y></position>
  <velocity><x>180</x><y>120</y></velocity>
  <collisions>
    <collision edge="vertical"><bounce /></collision>
  </collisions>
</object>
```

## Parts of an object

**What is left out is nothing:** no velocity stands still, no `<collisions>` touches nothing. Every part but the position is optional. In this order:

| Part | What it does |
|---|---|
| `<sprite>` | what it looks like: one [shape](pictures.md#sprites). Several named sprites are [looks](pictures.md#looks) or [animation](pictures.md#animation) frames |
| `<animation>` | which pictures show (its own or sprites by name), in what order, for how long |
| `<position>` | where it starts ([places](#places)). Required unless it has no sprite |
| `<velocity>` | pixels a second, `<x>` and `<y>`; a half left out is 0 |
| `<acceleration>` | pixels a second gained each second: gravity is a `<y>`. `<stop />` takes it away, a reset gives it back |
| `<heading>` | degrees clockwise from straight up. Lets `<turn>`, `<thrust>`, `<swing>` work, and turns the picture. `update="live"`: [follows](format.md#live-numbers-of-an-object) what it reads |
| `<sway>` | `<degrees>` and `<seconds>`: turns back and forth about its [pivot](pictures.md#turning-about-a-pivot) by itself, a rope or a lamp on a chain. Needs a `<heading>` |
| `<pivot>` | the point the picture turns about ([turning about a pivot](pictures.md#turning-about-a-pivot)); the position is then where that point sits |
| `<drag>` | a half-life: the seconds it takes to lose half its speed (`0.57` in Void Drift); 0 or more, 0 is at once |
| `<friction>` | 0 or more: how much a still surface holds it back, and what brings it to [rest](collisions.md#knocks) |
| `<mass>` | above 0: how hard it is to [knock](collisions.md#knocks), to blow along and to `<throw>`. None: nothing of that moves it |
| `<density>` | how heavy it is for its size, [water](#air-water-and-gravity) being 1: below that it floats |
| `<surface>` | this is ground: a `<drag>` and `<grip>` that a gripping thing over it takes, and a `<flow>` that carries what rides it ([surfaces](pictures.md#surfaces)) |
| `<air>`, `<water>`, `<gravity>` | something to be in, which moves what has a `<mass>` ([air, water and gravity](#air-water-and-gravity)) |
| `<pull object="sun">strength</pull>` | that much more speed, in pixels a second each second, toward the nearest of that name; several add up, [as the game's `<pulls>` say](format.md#sums) |
| `<seek object="ship">degrees</seek>` | a homing missile: its way turns toward the nearest of that name, at most that many degrees a second, keeping its speed |
| `<opacity>` | how much of it is there to see, 0 to 1 ([opacity](pictures.md#opacity)) |
| `<filled from="left">` | a bar: so much of its picture as one number is of another ([bars](pictures.md#bars)) |
| `<stream particle="smoke">30</stream>` | how many of those [particles](pictures.md#particles) it gives off a second; `<across />` from all over it, `<under />` beneath it |
| `<light>`, `<dark>` | how far it lights, and how; drawn only when lit ([light and dark](pictures.md#light-and-dark)) |
| `<altitude>`, `<shadow object>` | height off the ground; kept under another ([height and shadows](pictures.md#height-and-shadows)) |
| `<tall>`, `<lies />`, `<flat />` | how it stands on a map that is shown by a `<view>` ([what stands, what lies](maps.md#what-stands-what-lies)) |
| `<facing>` | `up`, `down`, `left`, `right`, without turning the picture: follows its last move; a `<fire>` leaves that way |
| `<sight>` | how wide and how far it sees, past what, and in what color that is drawn ([noticing](states.md#noticing)) |
| `<poses>`, `<mirror>`, `<grip>` | looks picked by how it moves, flipped pictures, how its speed follows the keys ([poses](pictures.md#poses-mirror-grip-and-blinking)) |
| `<maze map="maze">` | walks that map's tiles ([walking a map](maps.md#walking-a-map)) |
| `<field>`, `<rides object="field">` | a field claimed by drawing lines across it, and what keeps to its lines ([fields of lines](maps.md#fields-of-lines)) |
| `<waiting />` | starts out of play (not drawn, touching nothing, not counted) until a `<reveal>`. `<ready />` undoes it, in a take of a waiting piece or an inner group of a waiting one |
| `<hidden />` | in play but never drawn: an exit, a trigger zone |
| `<most>` | how many [copies](#spawn-and-despawn) may be out at once |
| `<words>` | `<word>`s it may hold, one drawn as it comes into play, for [typing](commands.md#typing) |
| `<entry>` | its word is entered by who plays, when `<ask>`ed for: how many letters, which, how, and what is done with it ([entering a word](input.md#entering-a-word)) |
| `<menu>`, with `<chosen>` and `<dial>` | on a group: its members are [choices](input.md#menus), one of them marked |
| `<things>` | on a group: its members show [what is carried](commands.md#showing-what-is-carried), or what lies here |
| `<room>` | the most things it [keeps](commands.md#showing-what-is-carried) |
| `<called>`, `<told deed="take">` | the words a typed order knows it by, and what happens when it is ordered ([orders](commands.md#orders)) |
| `<collisions>` | how and what it touches ([collisions](collisions.md)). Written, it is on unless it says `<off />`; `<collisions />` alone is something others touch |
| `<hears class="hero">` | what it does when a [noise](states.md#noises) reaches it |
| `<actions>` | named `<action>`s that a key or a rule runs |
| `<variables>` | its own numbers, read anywhere as `name.variable`; one written `update="live"` [follows](format.md#live-numbers-of-an-object) what it reads |
| `<timers>` | what it does every so often, or once after a while ([timers](timers.md)) |

A group's member, a map's piece and a piece of the top-level `<objects>` have the same parts (the schema's `objectParts`), so they cannot drift apart.

### Places

`<x>` and `<y>` are pixels from the window's top left to the object's. A half can also be said by what it is meant to be:

| In an `<x>` or `<y>` | Puts |
|---|---|
| `<centered />` | its middle on the window's |
| `<centered>value</centered>` | its middle on that value |
| `<centered><offset>-60</offset></centered>` | its middle that far from the window's, right or down (a negative number left or up) |
| `<left />`, `<right />`, `<top />`, `<bottom />` | that side of it on the window's |
| `<right><offset>12</offset></right>` | that side 12 in from the window's (a score at the top right) |
| any of these with `object="board"` | the same, measured from that object as it starts: `<centered object="board" />`, `<right object="board"><offset>8</offset></right>`. The board comes before it in the file |

A half written `update="live"` [follows](format.md#live-numbers-of-an-object) what it reads every frame.

### Air, water and gravity

An object may be a stretch of air or of water, or a place with a pull of its own. Its shape is its box, `<hidden />` if it is not to be seen, and it moves only what has a `<mass>`: shots, texts and scenery without one are left alone.

```xml
<object name="fan">                      <!-- a column of rising air -->
  ...
  <air><flow><x>-30</x><y>-420</y></flow></air>
</object>
<object name="pond">                     <!-- a slow stream -->
  ...
  <water><flow><x>8</x></flow></water>
</object>
<object name="hoist">                    <!-- everything falls up -->
  ...
  <gravity><y>-400</y></gravity>
</object>
```

- **`<air>` and `<water>` bring what is in them to their speed:** `<flow>`, in pixels a second, or to a stop with none. `<drag>` is a half-life: the seconds in which a thing of mass 1, wholly in it, closes half the gap (left out, 0.3 for air and 0.2 for water). A mass of 2 takes twice as long, and a thing half in it too. So Updraft's fan lifts a letter (mass 1) while a parcel (mass 4) falls through.
- **`<water>` also holds up** what says its `<density>`, water being 1: a cork of 0.3 comes to rest with three tenths of it under, and a banger of 1.6 sinks slowly. The lift is against the thing's own `<acceleration>`, so with none it neither rises nor sinks. With no `<density>` a thing is only slowed.
- **`<gravity>` takes the place of the `<acceleration>`** of each thing whose middle is in it, whatever its mass; a half left out is 0, and `<gravity />` is weightless. Of several, the last in the file counts.
- **One out of play does nothing,** so a `<reveal>` and a `<die />` switch a fan on and off.
- **`fan.flow.x` and `fan.flow.y`** are [live numbers](format.md#live-numbers-of-an-object).
- What climbs a ladder feels none of them.

### Numbers only

An object with no `<sprite>` only holds numbers or cards, and is never drawn. It must have `<variables>`, `<timers>` or `<holds>`; a `<position>` is needed only where a hand it holds spreads from. Keep score, lives and clock on one (Vine Run's `status`), so resetting the player does not touch them:

```xml
<object name="status">
  <variables>
    <variable name="score">0</variable>
    <variable name="lives">3</variable>
  </variables>
</object>
```

**A look that draws nothing** is an empty `<sprite name="dealing" />`.

- An object whose looks are all empty keeps only where something is up to (Hearts' `table`: playing, full, taking, done, dealing). Rules test it and `<become>` changes it. It needs no `<position>`, and `<hidden />` on it is an error.
- Beside looks with pictures, an empty one hides the object while it shows (a message's `none`).

### Bodies and ties

With a `<body />` an object stacks, topples and hangs with every other that has one; an object with a `<tie>` in place of a `<sprite>` holds two of them together, by a pin, a rod, a spring or a rope. [Bodies](bodies.md).

## Groups

A `<group>` is several objects written once. It gives what its members share, then lists them; **whatever a member leaves out it takes from its group**.

```xml
<group name="logrow3" class="logs">
  <sprite><rectangle><width><multiply><value>cell</value><value>3</value></multiply></width><height>body</height><color>brown</color></rectangle></sprite>
  <position><y><multiply><value>cell</value><value>3</value></multiply></y></position>   <!-- the row, once -->
  <velocity><x>-60</x></velocity>
  <collisions><collision edge="horizontal"><wrap /></collision></collisions>
  <member><position><x>20</x></position></member>      <!-- where each starts -->
  <member><position><x>272</x></position></member>
  <member name="last"><position><x>524</x></position></member>
</group>
```

- **Members are ordinary objects**, named after the group with a number from 1 (`logrow3.1`), or by their own `name`. Each moves and touches on its own.
- **The group's name means every member** wherever a name is taken: `<reset object="logrow3" />`, a rule's or condition's `object=`. Its `class` is every member's.
- **A member gives only** sprites, animations, position and velocity (or a half of one), its own starting `<variables>`, and for a player its `<owns>` and `<think>` ([players](states.md#players-as-a-group)). Rules, actions and timers are the group's; a member that acts differently is an object of its own.
- **A member's sprite changes the group's of that name.** Of the same shape it gives only what changes (`<rectangle><width>10</width></rectangle>`); of another shape it must be complete, as a cut of a sheet (`<cell sheet>`) always is. A new name adds a sprite.
- Members are drawn in the order written, where the group stands.

### Groups inside a group

A group can hold groups instead of members; **an inner group takes from the one around it** the same way. Lily Run writes `<wrap />` once for all ten lanes:

```xml
<group name="lanes">
  <rows>1</rows>
  <collisions><collision edge="horizontal"><wrap /></collision></collisions>
  <group name="river" class="logs">
    <sprite><bitmap> ... </bitmap></sprite>
    <group name="logrow2">
      <columns>3</columns>
      <padding><x> ... </x></padding>
      <position><x>20</x><y><add><value><multiply><value>cell</value><value>2</value></multiply></value><value>6</value></add></y></position>
      <velocity><x>84</x></velocity>
    </group>
    <group name="logrow4"> ... </group>
  </group>
  <group name="traffic" class="hazard"> ... </group>
</group>
```

- **A single thing is replaced** (a half of position, velocity or padding; columns, rows, animation, acceleration, heading, facing, `<waiting />` or `<ready />`, class). A sprite changes the outer's of its name.
- **A list adds:** inner rules run after the outer's; actions, variables and timers join (one of the same name replaces).
- **Names.** Members are named after their innermost group (`logrow4.2.1`), and every group around them names them too: `object="river"` is every log.
- A group holds members, cells or groups, never two of these.

### Columns and rows

Instead of members, a group can lay out a block: `<columns>` and `<rows>` make a cell per place, `<padding>` is the gap. Its `<position>` is the top left of the first cell.

```xml
<group name="bricks" class="bricks">
  <columns>14</columns>
  <rows>8</rows>
  <padding><x>4</x><y>4</y></padding>
  <sprite><rectangle><width>brick</width><height>12</height><color>red</color></rectangle></sprite>
  <position><x>margin</x><y>top</y></position>
  <row><number>3</number><number>4</number><sprite><rectangle><color>orange</color></rectangle></sprite></row>
  <row number="5"><sprite><rectangle><color>green</color></rectangle></sprite></row>
  <cell row="1" column="7" name="boss"> ... </cell>
</group>
```

- Each cell is an object named by group, column and row (`bricks.5.3`), made top row first, left to right.
- Each cell has its place as variables `column` and `row` (from 1). **`<columns name="rank">`** and **`<rows name="suit">`** give them a second name too, the same numbers (a pack's cards); a cell that has a variable of that name already stops the load.
- `<slope>N</slope>` after the padding puts each column N pixels lower than the last (Scaffold's planks).
- Three tags change the cells they pick, from general to particular:

| Tag | Picks | Can change |
|---|---|---|
| `<row number="2">` | one row; several by a `<number>` each; every other by `<odd />` or `<even />` | sprites, animation, velocity, padding (`<y>` the gap above, `<x>` between its cells), variables |
| `<column number="...">` | columns, the same way | the same; its `<x>` padding is the gap to its left |
| `<cell row column name>` | one cell, which it may name | sprites, animation, velocity, variables |

- A cell's slot is the size of its row's sprite; a cell of another size sits centred in its slot.
- A `<cell>` wins over its row and column, but a row and a column that change the same thing in one cell stop the load.

### Lines of text

`<rows>` alone is one column (and `<columns>` alone one row), its cells named by the one number (`help.2`). This is how a screen writes lines of words once: the group gives the style and the centring, each row its words.

```xml
<group name="help">
  <rows>3</rows>
  <padding><y>30</y></padding>
  <sprite><text style="help" /></sprite>
  <position><x><centered /></x><y><centered><offset>-90</offset></centered></y></position>
  <row number="1"><sprite><text><content>build the columns down in alternating colours,</content></text></sprite></row>
  <row number="2"><sprite><text><content>each suit up from ace to king on the foundations</content></text></sprite></row>
  <row number="3"><sprite><text><content>w a s d or the arrows move</content><color>lightgrey</color></text></sprite><padding><y>40</y></padding></row>
</group>
```

- Rows of text are their `<padding>` apart, top to top, whatever their size; a row's own padding is the step before it (a paragraph).
- Each line is centred on its own width.
- Only a group's text may leave out its words; a cell that ends up with none stops the load.

## Pieces and from=

The game's top-level `<objects>` holds objects, groups and maps written once, called **pieces**. A piece is never in play itself: it comes into play where a deeper `<objects>` takes it (of `<states>`, a state or a scene), or as copies a [spawn](#spawn-and-despawn) makes. An object is only a definition; where it is written says whether, and for how long, it is in play.

```xml
<objects>                                         <!-- pieces -->
  <object name="paddle" class="paddle"> ... </object>
  <object name="bomb" class="bomb"> ... <most>6</most> </object>   <!-- only ever spawned -->
</objects>
<states>
  <objects>                                       <!-- in play the whole game -->
    <object name="paddle1" from="paddle"><position><x>10</x></position></object>
    <object name="paddle2" from="paddle"><position><x>780</x></position></object>
  </objects>
  ...
</states>
```

- **Taking.** `from="piece"` takes a piece under the name written, changed by what is written. An object with no `from=` named like a piece takes it as it is (`<object name="topwall" />`).
- A named member of a group piece can be taken alone; it keeps the group's class, rules and picture.
- A piece can be `from=` an earlier piece (Void Drift's medium and small shards are `from="shard"`). A group `from=` an object piece is a group whose members all have what the object has (Cannon Hill's two barrels, `<group name="barrels" from="barrel">`).
- **Where it is taken says how long it lasts:** the game's, a state's or a scene's `<objects>`.
- **Only ever spawned.** A piece a `<spawn>` or `<fire>` names and nothing takes is put beside its spawner, so its copies belong where the spawner does and read that scene's variables.

### The one change rule

A take, a state `from=` another and a scene `from=` another all change what they start from the same way:

| What is written | Does |
|---|---|
| attributes (`class`) | replace |
| a `<sprite>` or `<animation>` | replaces the one of that name, whole, or is added |
| an `<x>` or `<y>` of position, velocity, acceleration or padding | replaces that half |
| a `<variable>`, `<action>`, `<timer>` | replaces the one of that name, or is added (an unnamed timer is added) |
| `<collision>` rules | are added after |
| `<solid>`s; `<hitbox>`es; `<member>`s, `<row>`s, `<column>`s, `<cell>`s | replace all of them |
| an inner group or map piece of the same name | is changed the same way, or added |
| anything else | replaces that tag |

These stop the load: a `from=` naming no piece, taking a name the list already has, a map `from=` an object (or the reverse), two pieces of one name, a piece `from=` a later one, a dotted name (`rocks.2`; name the member instead).

All of this is worked out on the XML before any object is read (`load/merge.cpp`), in a generated program too.

## Spawn and despawn

Objects can be made and taken away while the game runs, and **a copy is the same as an object the file wrote.**

```xml
<action name="fire">
  <fire object="shot" />                 <!-- a new copy of the shot piece -->
  <play sound="zap" />                   <!-- only if one left -->
</action>
...
<object name="shot" class="shot">        <!-- a piece: in the top-level <objects> -->
  <sprite> ... </sprite>
  <velocity><y>-480</y></velocity>
  <most>3</most>
  <collisions>
    <collision edge="all"><despawn /></collision>
    <collision class="rock"><despawn /></collision>
  </collisions>
</object>
```

- `<spawn>` and `<fire>` each make a copy named with the first free number (`shot.1`, `shot.2`, then `shot.1` again once that one is gone).
- A copy moves, touches, counts its own timers, holds its own variables and draws its own `<random>`s. In its rules, `self` is the copy.
- **The piece's name means every copy:** `<collision object="shot">`, a condition counting `object="shot"`, `<despawn object="shot" />`. A copy's own name works too (`<tether from="base" to="abm.1">`).
- **A group piece** spawns its members in turn, one at random with `<random />`, or the one of a number with `<member>` (counting from 1, refused past the last): `<spawn object="pieces" into="next"><member>bag.top.shape</member></spawn>`.
- **`<most>`** caps copies out at once; at the cap the spawn is [refused](commands.md#a-press-that-cannot-be-done).
- **`<despawn />`** takes a copy away at the frame's end (its name free again); one the file wrote stays out until a reset.
- A copy made during a frame joins when the frame ends, and first moves the frame after.
- A full reset takes every copy away; `<reset object>` and `<reset scene>` take away copies of what they reset.
- Any object can be spawned: `<spawn object="ball">` makes a second ball.

`<fire>` sends only copies of a piece. An object that starts `<waiting />` waits out of play for a `<reveal>`, and `<die />` puts it back out: that suits fixed things that come back where they were (Snow House's blocks, a door, a hunter).
