# The game file

The shape of a game file, how numbers and names are written, and the game-wide parts: window, variables, styles, colours.

## Layout

One `<game>` root, its children in this order (the schema enforces it):

```xml
<game xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
      xsi:noNamespaceSchemaLocation="../xgedef.xsd">
  <window name="Volley"> ... </window>   <!-- size, scale, background, frame rate -->
  <time method="ticks" />              <!-- optional: when the game moves -->
  <screen method="whole" />            <!-- optional: how a frame is drawn -->
  <physics method="stepped" />         <!-- optional: how things are moved -->
  <sums> ... </sums>                   <!-- optional: how angles, distances and pulls are worked out -->
  <random method="register" />         <!-- optional, one or more: how random numbers are made -->
  <variables> ... </variables>         <!-- numbers the whole game uses -->
  <lists> ... </lists>                 <!-- optional: words, by the list -->
  <deeds> ... </deeds>                 <!-- optional: what a typed order can ask for -->
  <paths> ... </paths>                 <!-- optional: routes objects fly -->
  <styles> ... </styles>               <!-- optional: named text and bitmap looks -->
  <patterns> ... </patterns>           <!-- optional: what cards may make -->
  <computers> ... </computers>         <!-- optional: computer players, by name -->
  <objects> ... </objects>             <!-- optional: pieces, written once, never in play themselves -->
  <keeps> ... </keeps>                 <!-- optional: what a new game passes over -->
  <states>                             <!-- title, playing, paused, game over ... -->
    <objects> ... </objects>           <!-- optional: what every state shares -->
    <inputs> ... </inputs>             <!-- optional: keys every state answers -->
    <state> ... </state>
  </states>
  <sounds> ... </sounds>               <!-- optional: notes and music -->
  <pictures> ... </pictures>           <!-- optional: bitmaps and drawings sprites take, sheets -->
  <particles> ... </particles>         <!-- optional: sparks, smoke and rain -->
  <demo> ... </demo>                   <!-- optional: a recorded game -->
</game>
```

- **How it plays comes first; what it sounds and looks like last.** Sounds and pictures are long and say little about the rules, so they sit under the states, and a sprite takes a picture by name: `<bitmap from="ship" />` ([bitmaps](pictures.md#bitmaps)).
- **Numbers are a second:** speeds are pixels a second, pulls pixels a second each second, turns degrees a second, held counts added each second, and `<drag>` and `<grip>` half-lives in seconds ([units](../designs/29-time.md#units)).
- **It is checked twice.** The schema checks shape and where each command may go; the loader checks names and meaning once everything is read. A game naming no schema, or plain `xgedef.xsd`, is checked against the nearest `xgedef.xsd`: beside it, in a folder above it, else in the games folder.
- **A file a game names** (a `<path>`, a `<font>`) is looked for beside the game, then in the games folder. A game and its files can be [packed](programs.md#packed-games) into one `.xge`.
- **A load error says where:** the path to the tag, then the line it is on: `object 'duckling' > <sprite> > <polygon>: unknown <corner>; ... (line 8)`. A misspelt name gives the line of what holds it (the rule, condition, object or state); a member of a group, its group's.

## How long an object is in play

Where an object is written says how long it lasts, and the deeper it is written, the shorter:

| Written in the `<objects>` of | In play |
|---|---|
| the game | never: they are [pieces](objects.md#pieces-and-from), taken below or only spawned |
| `<states>` | the whole game |
| a [state](states.md#states) | while that state is current |
| a [scene](states.md#scenes) | while that scene is current |

## The format's one rule

**An attribute names or picks something; everything else is element content.**

```xml
<inc variable="paddle1.score" />                          <!-- names -->
<collision edge="left"> ... </collision>                  <!-- picks -->
<radius>10</radius>                                       <!-- a number: content -->
<chase object="hero">90</chase>                           <!-- a verb's one number: content -->
<hop direction="up">rowgap<seconds>hoptime</seconds></hop> <!-- more numbers: named tags -->
```

- Attributes are labels that cannot be computed: `name`, `class`, `object`, `variable`, `state`, `action`, `button`, `edge`, `direction`, `unless`, `sound`, `wave`, `pitch`, `to`.
- What something *does* is a list of command tags, run in the order written. No `;`-separated strings.
- An attribute holds one name. Several are an element each, written first: `<button>a</button><button>left</button>`, a row's `<number>`. A note's `pitch="F#4"` is one standard name, like a colour's.
- The schema holds such a name as `xs:NMTOKEN`: letters, digits and `.` `-` `_`, no spaces, so `class="left paddle"` is refused. The window's `name` (its title) and a note's `pitch` and `to` are the exceptions.
- Every tag is documented in the schema itself (`xs:documentation`), so an editor with an XML extension shows what a tag does on hover and in completion lists.

## Values

Every number in a game (a position, a speed, a size, a threshold) is a **value**, written one of four ways. A value holds text or one tag, never both.

| Form | Example |
|---|---|
| a number or a name | `-7`, `paddle.width` |
| a window measure | `<window><right /></window>` ([below](#the-windows-numbers)) |
| `<random>` | `<random><min>-7</min><max>7</max></random>` |
| an operation | arithmetic as tags: `<subtract><value><window><right /></window></value><value>4</value></subtract>` ([below](#arithmetic-as-tags)) |

- **Text** is one number (a sign in front allowed) or one name, nothing more. Arithmetic in text (`paddle.x - 4`) stops the load and shows the operation to write instead (`<subtract><value>paddle.x</value><value>4</value></subtract>`); so does a function call (`max(6, x)`).
- **Sides:** in an `<x>`, `<left>` and `<right>` put that side of the object on the window's side, `<top>` and `<bottom>` likewise in a `<y>`, with an optional `<offset>` measured in from the side: `<right><offset>12</offset></right>`.
- **`<random>`** draws from min to max (either order; each end a number, a name, a window measure or an operation). `<random from="fen">` draws from [one of the game's own](#random-numbers).

### When a value is worked out

Once, at load, except:

- a timer's `<every>` and `<after>`, worked out again each time it starts over;
- a position naming a text's size, worked out again whenever that text's words change its size;
- a command's values and a condition's test, read as they run ([below](#values-read-when-used));
- an object's number written `update="live"` ([below](#live-numbers-of-an-object)), and a game `<variable>` written so ([variables](#variables)).

A `<random>` is drawn at load and again whenever its object comes back into play: a reset (of it, its scene or the game), a `<reveal>`, or a new copy. So each Volley serve is new. A game-level `<random>` is drawn once; entering a scene draws nothing.

### Names a value can use

| Name | Value |
|---|---|
| a game `<variable>` | its value (worked out in the order written) |
| `object.variable` | that object's variable, wherever the object is written |
| `object.width`, `object.height` | its size (its sprite's footprint); meant for `<position>` |
| `object.timer` | a named object timer's [time left](timers.md#time-left) |
| `object.x`, `.y`, `.velocity.x`, `.velocity.y`, `.heading`, `.altitude`, `.rise`, `.light`, `.opacity`, `.blink`, `.speed`, `.length` | **live numbers**: its top left, how it goes (`speed` how fast, read only; in a touch rule, as the touch happened), its [height](pictures.md#height-and-shadows), [light](pictures.md#light-and-dark), [opacity](pictures.md#opacity), [blinking](pictures.md#poses-mirror-grip-and-blinking) |
| `gauge.filled` | how full a [bar](pictures.md#bars) is, 0 to 1 (read only) |
| `places.2.count` | how many [things](commands.md#showing-what-is-carried) lie in that member (read only) |
| `choices.marked` | which choice of a [menu](input.md#menus) is marked, from 1 |
| `story.page`, `story.pages`, `story.unread` | the [page](pictures.md#pages) of a text that is shown, how many there are (read only) and the letters of it still to come (read only) |
| `box.talking` | 1 while a [talk](states.md#talk) is on in that text, else 0 (read only) |
| `belt.flow.x`, `belt.flow.y` | how fast its [ground](pictures.md#surfaces), [air or water](objects.md#air-water-and-gravity) goes |

An object's own `<variable>` named like a size or live number (`width`, `x`) wins over it.

### The window's numbers

The window's numbers are a tag, `<window>`, anywhere a value or an operand goes, holding which one:

| `<window>` holds | Value |
|---|---|
| `<right />`, `<bottom />` | its width, its height (its right and bottom edges) |
| `<width />`, `<height />` | the same numbers, for a size |
| `<x><center /></x>`, `<y><center /></y>` | half the width, half the height (its middle) |

```xml
<x><subtract><value><window><right /></window></value><value>4</value></subtract></x>
```

### Counts and distances

How many things there are, or how far one is, are numbers too, anywhere a value or an operand goes:

```xml
<inc variable="status.score"><multiply><value>50</value><value><count class="lamp" /></value></multiply></inc>
<set who="self" variable="fear"><subtract><value>100</value><value><distance object="hero" /></value></subtract></set>
```

- `<count class="lamp" />` is how many are in play, `<distance object="hero" />` how far the nearest is, middle to middle, from the object whose action, timer or rule it is. Both take `class=` or `object=`, and `<distance>` also `who="other"`.
- Either may hold [places](states.md#which-things), which say which: `<count class="moth"><distance object="keeper"><below>100</below></distance></count>`.
- A `<nearest object="hero" />` in a `<distance>` says what it is measured from.
- With nothing there to measure to, a distance is 0.

### How many people play

**`<people />`** is a value too: how many people play, as the last [`<people>N</people>`](input.md#seats) said (1 at first). A text's `<by>` reads a name, so a win screen keeps it in a live variable and picks its words by that:

```xml
<object name="winner">
  <sprite name="you"><text><choose><by>winner.versus</by><word>YOU WIN</word><word>PLAYER 1 WINS</word></choose></text></sprite>
  <variables><variable name="versus" update="live"><subtract><value><people /></value><value>1</value></subtract></variable></variables>
</object>
```

**`<scene />`** is the current [scene's place](states.md#one-after-another) among those of its state, from 1.

### Pronouns

What the engine provides is a tag; text is only the game's own names and numbers. So the object running a rule, action, timer or number is `<self>`, a value tag holding one of its variables or live numbers; `<other>` is the one a rule touched ([collisions](collisions.md#rules)) and `<others>` the rest a condition matched ([states](states.md#conditions-in-conditions)):

```xml
<inc variable="ship.score"><self>worth</self></inc>
<inc who="other" variable="score">800</inc>
<become object="over.winner" as="self" />
```

- **`who=`** on a command or condition says whose its `variable=` and `into=` are, or, naming neither, which object it is about (`<reset who="other" />`). It takes only `self`, `other`, `others` or `group`.
- **`who="group"`** is the group the object running it is a member of (its innermost), every member, as the group's name would be: Short Order's layer drops, all four pieces, when the last is stepped on. It is made the group's name at load, so in an object in no group it stops the load.

```xml
<action name="press">
  <become sprite="pressed" />
  <condition who="group" sprite="up"><remaining>0</remaining>
    <trigger who="group" action="drop" />
  </condition>
</action>
```
- **`as=`** on a `<become>` takes the look named after that object.
- `self.score` in text is the object called `self`: every name is the game's.

### Values read when used

A command whose numbers name something that changes is worked out each time it runs:

```xml
<inc variable="player.score"><self>worth</self></inc>                     <!-- the worth of the fish just landed -->
<set variable="shark.velocity.x"><multiply><value>shark.velocity.x</value><value>1.1</value></multiply></set>     <!-- speed the shark up -->
<above>gun2.score</above>                                         <!-- a test following gun 2's score -->
```

Every other value is fixed at load, and one that is not a command's (a position, a size) naming a live number stops the load, since nothing is anywhere yet, unless it is `update="live"`.

### Live numbers of an object

`update="live"` on an object's `<variable>`, a half of its `<position>`, its `<heading>` or an animation's `<seconds>` ([animation](pictures.md#animation)) works it out again every frame from what it reads, after the move and before the conditions, and as the game starts. Left out (or `update="once"`), it is worked out once, as ever.

```xml
<position><x update="live"><add><value>player.x</value><value>18</value></add></x><y>0</y></position>      <!-- Night Wings' beam, steered by the lantern -->
<heading update="live"><subtract><value><self>level</self></value><value><multiply><value><self>side</self></value><value><self>elevation</self></value></multiply></value></subtract></heading>  <!-- Cannon Hill's barrel follows its elevation -->
<variable name="tipx" update="live"><add>...<sine><value><self>heading</self></value></sine>...</add></variable>
```

- It may read anything a command can: live numbers, other variables, `self`, an operation. A group's live half is worked out for each member, its place in the group added.
- No command can change it: a `<set>`, `<inc>`, `<dec>` or `<copy into>` naming it stops the load. Change what it reads instead. A live half is put back each frame whatever moved it; the other half moves as ever.
- Its heading and position are worked out before its variables, so a variable can read them. One reading another live number of its own object is worked out after it, whatever the order in the file. Of two that read each other, or one of an object made later, it gets last frame's.
- Use it for what follows something (a steered shot, a part riding a turret, a number made from others). A snapshot (what the bet was, the power just fired) or a start that then changes (fuel that burns) stays once.

### Arithmetic as tags

An operation is written straight in a value. Its operands are `<value>`s, each a name, a number, a `<random>` or another operation. Precedence is the nesting, so nothing is parsed, and a game turned into another language keeps its order.

```xml
<x>
  <subtract>
    <value><window><x><center /></x></window></value>
    <value><divide><value>title.width</value><value>2</value></divide></value>
  </subtract>
</x>
```

| Operation | Operands | Gives |
|---|---|---|
| `<add>`, `<subtract>`, `<multiply>`, `<divide>` | two or more `<value>`s | sum, difference, product, quotient |
| `<remainder>` | two `<value>`s | what is left of the first, from 0 up to the second (-1 of 4 is 3) |
| `<smallest>`, `<largest>` | two or more `<value>`s | the smallest, the largest |
| `<absolute>`, `<negate>`, `<sign>` | one `<value>` | without its sign; turned over; -1, 0 or 1 |
| `<floor>`, `<ceiling>`, `<round>` | one `<value>` | down, up, nearest (a half away from 0) |
| `<sine>`, `<cosine>`, `<tangent>` | one `<value>` | of an angle in degrees |
| `<squareroot>` | one `<value>` | the number that, times itself, gives it |
| `<power>` | two `<value>`s | the first to the power of the second |
| `<clamp>` | `<value>`, `<atleast>`, `<atmost>` | the value kept between the two |
| `<bits>` | `<value>`, then a `<bit>` each | [those bits](#random-numbers) of a whole number, as a number |
| `<compare>` | `<value>`, then one of `<above>`, `<below>`, `<atleast>`, `<atmost>`, `<equal>` | 1 if it passes, else 0 |

- An operand's text is **one name or one number**; anything more is another operation, nested.
- The first value is combined with each of the others in turn: `a - b - c` is one `<subtract>` of three `<value>`s.
- `<compare>` uses a [condition's test words](states.md#conditions). Crumbs' cats chase for ever from wave four: `20 + 100000 ×` a `<compare><value>mode.waves</value><atleast>4</atleast></compare>`.
- **Dividing by 0** in a `<divide>`. A divisor certainly 0 at load stops the load, naming the `<divide>`. One that is 0 only because it is not known yet (another object's variable) gives 0, and a position or interval made from it is worked out again later. While running, it gives 0 and one warning per place.
- **A square root of a number below 0** stops the load when the number is known then, and otherwise gives 0 and one warning per place, like a divisor of 0.
- **A whole number at random** is a `<floor>` of a `<random>` one past the top: `<floor><value><random><min>1</min><max>7</max></random></value></floor>` is a die. Something one time in ten is a `<compare>` of a `<random>` from 0 to 10 `<below>` 1 (Doubles' 4).
- **Too big a number.** A value that comes out as infinity or not a number at load (`1e30 * 1e30`) stops the load.

## Names

Names are dotted, and every dot means "inside":

| Name | Is |
|---|---|
| `ball.radius` | the ball's variable `radius` |
| `logrow3.2`, `aliens.3.2`, `maze.dots.17` | a [group](objects.md#groups)'s member, a cell (column 3, row 2), a [map](maps.md)'s piece |
| `playing.hero` | the state `playing`'s own object |
| `playing.room2.robots.3` | a member of a scene's group |
| `playing.room2.pace` | a scene's variable |
| `shot.1` | a [copy](objects.md#spawn-and-despawn) made while the game runs |

- **Inside out.** A name is looked for from where it is written: the scene's own, the state's, the game's, then as the end of exactly one path. So inside a scene `robots` means its own, and `hero` means `playing.hero` anywhere.
- **Every scene's.** A scene's object also answers to `state.name` (`playing.robots`), the robots of whichever scene is met. Where a short name could mean two things the shortest path wins; two as short stop the load.
- A name given twice where both can be seen stops the load: two objects, groups or maps of one name in one `<objects>` (changing one is for what a `from=` state or scene, or a piece, gave), two states of one name, or two scenes of one name in a state.
- A reference splits at its **last** dot into owner and variable.
- `class="..."` puts an object in a kind that rules and conditions match, as in CSS: a name picks one object, a class all of its kind.

## Window

`<window name="Volley">` (the title), then in this order:

| Element | Default | Meaning |
|---|---|---|
| `<width>`, `<height>` | required | the game's size in pixels, plain whole numbers, 1 or more |
| `<scale>` | 1 | each game pixel drawn this many window pixels across. Cellar Pests is 256 by 224 at `<scale>3</scale>`. The mouse is read back in game pixels |
| `<background>` | `black` | a [colour](#colours) |
| `<fullscreen />` | a window | starts on the whole screen; the [`<fullscreen />` command](commands.md#flow) goes to it and back |
| `<framerate>` | 60 | the most frames a second, 1 or more. Each frame plays the time that passed, so the game's speed does not change with it; a slow game keeps 60 and steps on a timer |

## Time

When the game moves. Optional, right after the window; a game without it plays, each frame, the time that passed since the one before.

```xml
<time method="ticks">
  <rate>50</rate>      <!-- ticks a second, 60 when left out -->
  <between />          <!-- drawn on the way from one tick to the next -->
</time>
```

| `method=` | How |
|---|---|
| `passed`, the same as no `<time>` | each frame plays the time that passed |
| `ticks` | in ticks of one length, as many as the time that passed holds: none in some frames, several in a slow one |
| `frames` | the same, but one a frame at most, so a machine too slow for the rate slows the game |

- A tick is a whole step of the game: keys, timers, moves, touches and rules. Every number in the game stays one a second.
- `<rate>` is 4 to 1000, or the name of a number (`options.ticks`), which may change in play.
- With `<between />` what moves is drawn part way from where the last tick left it to where it is: smooth on any screen, and up to a tick late. Only the drawing changes.

`xgecli --time` and `--time-rate` play any game another way. Brass Orrery (`brassorrery.xml`) has a key for its ticks. Why: [moving in time](../designs/76-moving-in-time.md).

## Screen

How a frame is drawn. Optional, after the window; a game without it is drawn by the window's library, as most are:

```xml
<screen method="lines">
  <most class="lantern">8</most>   <!-- of these, on any one line of the screen -->
  <flicker />                      <!-- those left out take turns -->
</screen>
```

| `method=` | How |
|---|---|
| `hardware`, the same as no `<screen>` | the window's library shows each thing's picture, and the graphics card turns, mirrors and stretches it |
| `whole` | the engine draws the background and then everything, into a picture it keeps |
| `changed` | the same picture, kept from the frame before: where something came, went, moved or looks different, that patch is drawn again |
| `lines` | the engine draws a line of the screen at a time, from the top |

With the last three the window's library is given one finished picture, in the game's own pixels. So with a `<scale>`, or in a larger window, texts and circles are as coarse as bitmaps. All three show the same, pixel for pixel.

**So many to a line.** `<most>`, for any of those three, is how many things are drawn on one line of pixels:

- One past that is left off the line, and is back on the next with room, so a thing can lose a slice. Those written first in the game are kept.
- `class=` says which things count; several `<most>`s count apart. Without `class=` it is everything no other `<most>` names, but for texts and what stands on a map.
- The number may be a variable (`options.most`), and change in play.
- With `<flicker />` they take turns: the one longest without all its lines is first to have them.
- **Only the drawing changes.** What is left out still moves and touches.

Some players cannot bear a flicker, or are harmed by it, so a game that has one should let them turn it off. Lantern Bay (`lanternbay.xml`) does, with a key on its title. `xgecli --screen <name>` draws any game another way; `hardware` leaves out the limits with it. Why, and what each costs: [ways to draw a frame](../designs/74-ways-to-draw.md).

## Physics

How everything is moved and its touches found. Optional, after the window:

```xml
<physics method="stepped"><rate>400</rate></physics>
```

| `method=` | How |
|---|---|
| `swept`, the same as no `<physics>` | each touch found at its moment, however fast a thing goes |
| `stepped` | many small steps, after each of which what overlaps has touched |
| `whole` | the same in whole numbers, as an old machine would |

`<rate>`, for the last two, is at least how many small steps a second (200 when left out). Rules mean the same under each; what differs is in [two physics](engine.md#two-physics). `xgecli --physics` plays any game by another.

**Fewer places to a pixel.** A `<fraction>` in a `whole` physics, after any `<rate>`, is how many bits of a place are its part of a pixel, 0 to 16 (16 when left out). With 8, as on many an old machine, a thing is at one of 256 places in each pixel; with 0, on whole pixels. The rest of a move is kept beside the place, so nothing goes slower for it:

```xml
<physics method="whole"><fraction>8</fraction></physics>
```

**A crowd.** Before two things are looked at closely, those near enough to meet are found. A game may say how, in its `<physics>` (whose `method=` may be left out):

```xml
<physics><nearby method="grid"><cell>32</cell></nearby></physics>
```

| `method=` | How | For |
|---|---|---|
| `grid` | the window is cut into cells, and those that share one are compared | many things of about one size |
| `sorted`, the same as no `<nearby>` | all are listed from left to right, and those that overlap in the list are compared | anything; best with few in a column |
| `tiles` | what stands still is put on tiles once; what moves is compared with what is on the tiles under it, and with all else that moves | a few that move among many that stand |
| `rows` | the window is cut into rows, and those that share one are compared | things spread up and down |
| `pairs` | each two that could touch are compared | the simplest there is, for up to a hundred things or so |

`<cell>` is how wide and high a cell is, in pixels; left out, twice the size of what is there, on average. `<row>` is how high a row is, left out the same. A tile is as big as the commonest size there. The game plays the same by any of them: only [what a frame takes](engine.md#what-is-near) differs. `xgecli --nearby` plays any game by another.

**What stacks and hangs.** How the [bodies](bodies.md#how-it-is-worked-out) of a game are made to agree, `steps`, `rounds` or `places`, is picked in the same place: `<physics><bodies method="rounds" /></physics>`.

## Sums

How a few sums are done: two hard ones as an old machine would, how a pull is added up, and how far a speed goes. Optional, after the physics:

```xml
<sums>
  <angles method="table"><directions>32</directions></angles>
  <distances method="rough" />
  <pulls method="euler" />
  <pulls class="moon" method="verlet" />
  <speeds method="pixels" />
</sums>
```

| | `method=` | How |
|---|---|---|
| `<angles>` | `exact`, the same as none | any way at all can be faced |
| | `table` | there are so many `<directions>`, 32 when left out, and the sine of each is looked up. A heading, an aim, a chase and a bounce off a paddle take the nearest one, found by comparing |
| `<distances>` | `exact`, the same as none | the square root |
| | `rough` | the longer side and half the shorter: right along a side, up to an eighth too far between |
| `<pulls>` | `verlet`, the same as none | a step goes by the mean of the speed before and after, and a pull toward a thing is the mean of what it is where the step begins and ends. What goes round a sun keeps to its way |
| | `exact` | the same, with every pull as it was at the start: what goes round drifts outward |
| | `euler` | moved, then pulled: a jump goes a little higher, and what goes round drifts out twice as fast |
| | `symplectic` | pulled, then moved: a jump goes a little lower, and what goes round wobbles and stays |
| `<speeds>` | `exact`, the same as none | any part of a pixel |
| | `pixels` | whole pixels a tick, rounded, a slower thing one every so many ticks. Needs a [`<time>`](#time) of ticks |

- `<directions>` is a multiple of 4, from 4 to 256.
- What swings, turns about a pivot or hangs goes through every angle, by either.
- `<pulls>` are `<pull>`, `<acceleration>`, `<thrust>`, `<gravity>` and the `<fall>` of a thing with an altitude. With a `class=` they are for that class only; there may be several, and one without.
- By `pixels` a speed is what it rounds to: at 60 ticks a second 150 is 2.5 pixels a tick and goes 3, so pick speeds that come out whole.
- These change how a game plays: a shot goes a little beside its mark, and what chases slantwise is slower. `xgecli --directions`, `--distances`, `--pulls` and `--speeds` play any game by another.

## Random numbers

How random numbers are made, for a game that cares. Optional, after the sums. With a `name=` they are drawn only by name; with none (one at most), they are the game's usual ones, which every plain `<random>`, spawn, shuffle and wandering cat draws from.

```xml
<random name="fen" method="register">
  <bits>8</bits>
  <tap>4</tap><tap>5</tap><tap>6</tap><tap>8</tap>
  <seed>146</seed>
</random>
<random name="tiles" method="bag"><min>1</min><max>7</max></random>
```

| `method=` | How it goes on | Holds | Memory |
|---|---|---|---|
| `twister` | a Mersenne Twister, as when a game has no `<random>` here | | 2.5 KB |
| `register` | a shift register: all bits move up by one, and whether an odd number of the taps was 1 goes in at the bottom | `<bits>`, 2 to 24, and `<tap>`s, counted from 1, the lowest; the last bit is always one | its bits |
| `congruential` | the last times `<multiply>`, plus `<add>`, and what is left over of `<modulo>` | those three; `<add>` may be left out | one number |
| `table` | the next of a list, and after the last the first | a `<number>` each | the list and a place in it |
| `bag` | one drawn from what is left; empty, all are put back | `<min>` and `<max>`, whole numbers, both in it | what is left |

- **`<seed>`**, last, starts it the same in every new game: a register's or a congruential's first number, a table's place from 1. Without one, each game's are new.
- **A register is never 0,** and with the right taps goes through every other number before one comes again: 255 of 8 bits.

| In a game | Is |
|---|---|
| `<random from="fen"><min>0</min><max>9</max></random>` | the next one, as a number from 0 to 9 |
| `<random from="fen" />` | the next one itself |
| `fen` | the number it is at, nothing drawn; a bag's is 0 until the first is dealt. No variable has the same name |
| [`<draw random="fen"><previous /></draw>`](commands.md#numbers) | on to the next, or back to the one before |
| `<bits><value>fen</value><bit>1</bit><bit>4</bit></bits>` | the number that bits 1 and 4 of it make: the first written is worth 1, the next 2, then 4. So 0 to 3 |

- A twister, and a congruential whose `<modulo>` is above 16,777,216, have no number a game can hold: draw from them between a `<min>` and a `<max>`.
- **A register's neighbors share bits,** moved up by one. Read bits that lie apart, or what comes next is half known.

[Fenlight](games.md) is made of one such byte. Design: [random numbers](../designs/67-random-numbers.md).

## Lists of words

`<lists>` holds words by the list, for objects to [draw from](commands.md#typing) and conditions to [look in](states.md#about-a-word).

```xml
<lists>
  <list name="safe"><word>BRASS</word><word>HINGE</word></list>
  <list name="english"><path>assets/words/five.txt</path></list>
</lists>
```

- A `<path>` is a file of plain text from the games folder, its words parted by spaces or line ends. Its licence lies beside it, named after it: `five-licence.txt`.
- Each word is of the letters A to Z, capitals or not; anything else in one stops the load. One written twice counts once.
- `five.txt` is the 6,448 English words of five letters, from [SCOWL](http://wordlist.aspell.net/), less those no game should show.

## Variables

```xml
<variables>
  <variable name="margin">30</variable>
  <variable name="paddle"><multiply><value>margin</value><value>4</value></multiply></variable>
  <variable name="start"><random><min>1</min><max>3</max></random></variable>
</variables>
```

Game-level variables are **named constants** unless [live](#live-numbers-of-an-object), worked out in the order written. Declaring one twice keeps the later. Numbers that change belong to objects (`paddle1.score`); an object with no picture can hold them ([numbers only](objects.md#numbers-only)).

**`update="live"`** makes a game variable a formula worked out again every frame, before the objects' live numbers, so a sum written once is read everywhere. It names objects by their state's path, since it stands above the states. A condition's test and a command read it as it is; a start value cannot, since it has no value until the game runs, and no command sets it.

```xml
<!-- Hold'em: what a call costs out of the pot, in hundredths; the computer calls when its odds are at least that -->
<variable name="potodds" update="live">
  <divide>
    <value><multiply><value>playing.table.owed</value><value>100</value></multiply></value>
    <value><largest><value>1</value><value><add><value>playing.table.pot</value><value>playing.table.owed</value></add></value></largest></value>
  </divide>
</variable>
```

## Styles

A style is a named look taken by `<text style="...">` or `<bitmap style="...">`. What a text or bitmap gives itself wins.

```xml
<styles>
  <style name="banner"><size>64</size><color>red</color><font><pixel /></font></style>
  <style name="keeper">
    <scale>3</scale>
    <color>red</color>              <!-- the * pixels -->
    <color char="b">blue</color>    <!-- each b pixel -->
  </style>
</styles>
```

| Part | For | Meaning |
|---|---|---|
| `<size>` | text | a value, worked out with the game's names |
| `<scale>` | bitmap | pixels per character |
| `<color>`, `<color char="x">` | text takes the plain one; a bitmap all | colours |
| `<font>` | text | `<pixel />` or `<smooth />`, or a font file; left out, smooth ([fonts](pictures.md#fonts)) |

A `style=` naming no style, or a text left with no size, stops the load. The games name styles by role: `banner`, `prompt`, `help`, `keys`, `hud`.

### Palette swap

`<become style="angry" />` puts another style's colours on an object's bitmaps.

- Each bitmap that takes a style takes that one instead, for the colours it took from its style. Colours it gives itself stay, and so does a colour the new style leaves out, so a swap style names only what changes.
- The look stays (with `sprite=` too, both change); a reset puts the first colours back.
- Every palette a `<become>` can give is drawn at load, so a swap costs nothing in play.
- A style naming nothing, an object with no styled bitmap, or one with a `<heading>`, stops the load.

Cellar Pests' pests are drawn once per kind; one that gets up by itself does `<become style="angry" />`, and one `angry` style recolours every kind.

## Colours

A colour slot (`<color>`, `<background>`) holds a colour's name, nothing before it: `black`, `white`, `red`, `green`, `blue`, `yellow`, `magenta`, `cyan`, and the muted `grey`, `darkgrey`, `lightgrey`, `brown`, `orange`, `purple`, `darkblue`, `darkgreen`, `forestgreen`, `gold`, `peach` (`picture/color.cpp`). Any other name stops the load.
