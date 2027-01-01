# Bodies

What stacks, topples and hangs: crates in a pile, a pot knocked off a shelf, a bale on a rope. Every thing with a `<body />` is pushed, turned and held by all it touches at once, where a [`<knock />`](collisions.md#knocks) meets two things at a time. Why it is this way: [the design](../designs/77-bodies.md).

- [A body](#a-body)
- [Ties](#ties)
- [Cutting and tying again](#cutting-and-tying-again)
- [Live numbers](#live-numbers)
- [How it is worked out](#how-it-is-worked-out)

## A body

```xml
<object name="bale" class="bale">
  ...
  <acceleration><x>0</x><y>600</y></acceleration>
  <mass>6</mass>
  <friction>0.6</friction>
  <body />
</object>
<object name="floor"> ... <body /></object>      <!-- no mass: what the others lie on -->
```

- **Its shape is its picture's:** a circle, a rectangle or a polygon that bulges at every corner; a polygon that does not stops the load. Anything else is its box.
- **With no `<mass>` nothing moves it.** It may go by its own velocity or path, and takes along what lies on it: a wagon, a lift. Nor does a body's own mass matter to how fast it falls: that is its `<acceleration>`.
- **It turns**, so it has a `<heading>` whether it says so or not. `<body><upright /></body>` never does.
- **`<friction>`**, 0 or more, is how well it holds along what it touches. Of two that say one, the smaller counts; if one does, that one; if neither, 0.5.
- **`<body><bounce>0.4</bounce></body>`** is how much of its speed it keeps as it strikes, 0 (left out) to 1. Of two, the bouncier counts.
- **A walker** is an `<upright />` body with a `<move>`: it walks on whatever it stands on, a plank that sags too, and pushes what stands in its way. It needs no `<land />`, which would stop what it landed on.
- **What picks up** a body with `<carry />` has it pinned where it touched, so it swings; `<drop />` lets it go.
- **Rules still run** when two bodies meet: a sound, points, a look. `<knock>`, `<bounce>`, `<stick />` and `<stop />` between two of them stop the load, since both would push. With anything that is no body, a body touches as any object does, and wind, water, `<throw>` and `<drag>` work on it by its mass.

**Its place is that of its picture's square.** A picture that turns needs room to, so it is drawn in a square, and `x` and `y` are that square's top left. A pot of 26 by 28 reads a few pixels further up and left than it was put. A circle has no such square. `<position>` in the file is the picture's own, upright.

## Ties

A tie is an object that holds two bodies together, in place of a `<sprite>`:

```xml
<object name="rope">
  <tie from="trolley" to="bale">
    <rope><links>12</links><thickness>3</thickness><color>brown</color></rope>
    <from><x>0</x><y>8</y></from>
    <to><x>0</x><y>-14</y></to>
    <holds>9000</holds>
  </tie>
</object>
```

| Kind | Keeps |
|---|---|
| `<pin />` | the two together at a point, free to turn: a hinge, a wheel. Not drawn |
| `<rod>` | their distance, both ways |
| `<spring>` | their distance, softly: it swings back and forth so many `<bounces>` a second, and that dies out in a `<fade>` of seconds |
| `<rope>` | them no further apart than its length. It hangs as a row of small `<links>`, which other bodies may touch |

- **`from=` and `to=`** name an object, a group or a class. Of several, the nearest is tied. A `<from>` or `<to>` inside is where on it, from its middle as it lies unturned; left out, the middle.
- **`<length>`** of a rod, spring or rope is in pixels; left out, as far apart as the two are when they are tied.
- **`<thickness>` and `<color>`** are how it is drawn. It is drawn where the tie's object stands in the file.
- **`<holds>`** is the pull it takes before it parts: a mass times the speed it gains a second. A bale of 6 pulled by 600 hangs with 3600, and pulls harder as it swings. Left out, nothing parts it.
- **Pinned bodies do not touch each other**, nor does a rope the two it ties.
- **A rope's own weight** is a fiftieth of the heavier of its two, unless its object says a `<mass>`.
- **A tie is taken from a piece** as any part is: `<object from="pin"><tie from="plank2" to="plank3" /></object>` keeps the piece's kind and says which two.

## Cutting and tying again

`<cut object="rope" />` parts a tie: a rope where it was touched, if a touch's rule did it, or else in the middle, and both ends hang on. `<cut />` in the tie's own place is the same.

`<reset object="rope" />`, or `<reset />` in its own place, ties it again between what is nearest then. So Hay Hoist's trolley takes the next bale with the rope it has just cut, and Plank and Twine's hooks tie a twine and take it off.

## Live numbers

| Number | Is |
|---|---|
| `pot.struck` | how hard it was last hit, in pixels a second: an egg breaks above 200 |
| `bale.resting` | 1 once it has come to rest with all it touches, else 0 |
| `rope.tied` | 1 while it holds the two together, 0 when it is cut, has parted or found nothing to tie |
| `rope.pull` | how hard it is pulled, as in `<holds>` |

`velocity.x`, `velocity.y`, `heading` and `speed` are as for any object, and may be set: a body that is set down somewhere else or given a speed goes on from there.

## How it is worked out

All touches and ties are gone over again and again until they agree. A game may say how, in its [`<physics>`](format.md#physics):

```xml
<physics><bodies method="rounds"><rate>120</rate></bodies></physics>
```

| `method=` | How | For |
|---|---|---|
| `steps`, the same as none | many small steps a second, each gone over twice; what overlaps is brought apart softly | anything; it plays alike however long a frame is |
| `rounds` | one larger step, gone over twenty times, firmly | low piles and light loads, at half the cost or less; a pile of fifteen falls |
| `places` | many small steps that move things apart, and the speed is how far each went | how early games with falling bodies did it: a pile of ten just stands, and a `pull` jumps about. It costs over half as much again as `steps` |

- **`<rate>`** is at least how many steps a second: 480 when left out, or 60 by rounds.
- **What has come to rest sleeps** until something touches it, its tie or what it lies on, and then costs next to nothing.
- **Bodies go the same in each `<physics method=>`.** They have steps of their own, in fractions of a pixel.
- `xgecli --bodies` plays any game by another, and by [two libraries](engine.md#bodies-by-a-library) to measure ours by.

**What is written out** ([generators](programs.md#generating-a-program)) plays by the same three ways in C++ and as a page. Not written yet: a body in a map, on a `<pivot>`, one that carries others, and one in air, water or a `<gravity>`.
