# Bodies

**Status:** Agreed, and being built. The steps are in [the plan](../plan.md#b-bodies).

`<knock>` meets things in pairs. They never turn from it, and one lying on another is held by special rules. A tower that topples, a bale on a rope and a bridge that sags need every touch and tie worked out together. That is all this adds: circles, boxes and convex polygons, their touches, and ties between them. It is optional, and a game without it plays as before.

## The words

### A body

```xml
<object name="bale" class="bale">
  ...
  <acceleration><y>600</y></acceleration>
  <mass>6</mass>
  <friction>0.6</friction>
  <body />
</object>
<object name="floor"> ... <body /></object>      <!-- no mass: never moved -->
```

- **`<body />` is the only new word a pile needs.** Mass, friction, pull, wind, water and `<throw>` are those a thing has already.
- **Its shape is its picture's:** a circle, a rectangle, or a convex polygon. Anything else is its box. A polygon that is not convex stops the load.
- **With no `<mass>` it is not moved,** as with a knock. It may still go by its own velocity or path and push others: a lift, a hand, a belt's `<flow>`.
- **It turns,** so it has a `<heading>` whether it says so or not. `<body><upright /></body>` never turns: a walker who pushes crates.
- **How bouncy** is a `<bounce>` in the body, 0 to 1, 0 when left out. Of two, the bouncier counts.
- **Rules still run** when two bodies meet: a sound, points, a look. `<knock>`, `<bounce>` and `<stop />` between two bodies stop the load, since both would push.
- **`struck` is a new live number:** how hard it was last hit, in pixels a second. An egg breaks above 200.

### A tie

```xml
<object name="rope">
  <tie from="trolley" to="bale">
    <rope><links>12</links><thickness>3</thickness><color>brown</color></rope>
    <holds>9000</holds>
  </tie>
</object>
```

| Kind | Keeps |
|---|---|
| `<pin />` | the two together at a point, free to turn: a hinge, a wheel |
| `<rod />` | their distance, both ways |
| `<spring>` | their distance, softly: so many `<bounces>` a second, dying out in a `<fade>` of seconds |
| `<rope>` | them no further apart than its length, and it hangs: a row of small links that other bodies may touch |

- **Where it is tied** is the middle of each, or a place on it: `<from><x>20</x><y>0</y></from>`.
- **`<holds>`** is the pull it takes before it breaks: a mass times its `<acceleration>`. A bale of 6 pulled by 600 hangs with 3600, and pulls more as it swings. Left out, it never breaks. `pull` is its live number.
- **`<cut object="rope" />`** parts it: a rope where it was touched, else in the middle, and both ends hang. A reset ties it again.

## How it is worked out

All touches and ties are gone over again and again, each pushed right in turn, until they agree. The ways differ in what is pushed and how often. A trial of our own, a page of C++, with boxes of 24 pixels pulled by 600:

| | Speeds, 40 rounds a frame | Speeds, softly, 480 small steps a second | Places, 480 small steps a second |
|---|---|---|---|
| who did so | Box2D's first versions | [Box2D 3](https://box2d.org/posts/2024/02/solver2d/) | [Hitman](https://gamedeveloper.com/programming/advanced-character-physics) for cloth, plants and falling men |
| ten boxes stand a minute at 15, 30, 60 and 144 frames | not at 15 | yes: 0.3 pixels off, alike at all four | no, they fell at all four |
| a rope of 20 links, its load 50 times a link, is stretched | to 27 times its length at 15 frames, 1.05 at 144 | 1.13 | 1.06 as bare points |
| a box dropped on a corner | flat | flat | flat |

**The middle one is the usual way.** It is the only one that passed each check, and its small steps are of one length, so a pile does the same on every machine. Its cost here was 0.1 ms a frame for ten boxes and 0.8 for 55; a frame has 16.

- **The third may do better with more care** than a page of trial gave it. It is simple, and it is what suits a small machine: points and sticks.
- **Later, for the collection:** `<physics><bodies method="rounds|points">`, as with the other methods, and a `<rate>` of steps. They come last, and change nothing for who does not ask.
- **What has come to rest sleeps** until something touches it, its tie or what it lies on. A game at rest then costs nothing.

## Our own, or a library

| | For | Against |
|---|---|---|
| Our own, perhaps 600 lines | written out in C++ and in JavaScript as code to read; the same play in all three | ours to get right |
| [Box2D](https://github.com/erincatto/box2d) | proven, MIT licence, fast with thousands | a page needs a port of it, which plays differently; a written-out game would be a call into a library |

**Our own, with the libraries beside it** (the author). Ours is the usual one, and the only one the generators write out: the description is the point, and how a pile stands is part of it. Its steps are Box2D 3's, which are published.

A library sits behind the same interface inside the engine, as Xerces does beside our own validator, and is picked for testing. A mature one shows what ours ought to do, and what it ought to cost. Box2D comes first, then [Chipmunk2D](https://github.com/slembcke/Chipmunk2D). Bullet is for three dimensions, so it is no measure here.

## Beside what is there

- **Bodies meet bodies.** With anything else, a body touches as any object does, by its rules. So a shot or a coin needs no change.
- **`<knock>`, `<land />` and `<ride />` stay.** Cue Ball, the pinball table and the platform games play well with them and cost less. None is rewritten.
- **A walker who is a body** uses `<land />` in its rule as now, to know that it stands; the solver does the holding.
- **`<carry />`** by a body pins what it picked up, which then swings; `<drop />` lets it go.
- **The three physics:** bodies go by their own small steps in each, so they are the same in `swept` and `stepped`. `whole` keeps its whole numbers for the rest, and bodies use fractions.

## The games

1. **Hay Hoist** first, as it needs all of it. A trolley runs along a barn's beam with a bale on a rope. The player moves it, lets it swing, and cuts. The bales pile up on a wagon; it leaves when the pile reaches the mark, and what falls off on the way is lost.
2. **Kettle Alley:** old pots stand in towers on shelves, and a ball on a rod swings at them. Few blows, many pots.
3. **Plank and Twine:** planks are pinned across a stream, so many a level, and a goat walks over. What holds too much breaks.

## Left out

- Shapes that are not convex, and one body of several shapes: pin two together.
- Motors: a wheel is turned by `<turn>`.
- Soft things and water made of bodies.
