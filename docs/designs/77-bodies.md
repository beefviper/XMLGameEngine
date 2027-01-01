# Bodies

**Status:** Built. What each word does: [bodies](../reference/bodies.md).

`<knock>` meets things in pairs. They never turn from it, and one lying on another is held by special rules. A tower that topples, a bale on a rope and a bridge that sags need every touch and tie worked out together. That is all this adds: circles, boxes and convex polygons, their touches, and ties between them. It is optional, and a game without it plays as before.

## The words

- **`<body />` is the only word a pile needs.** Mass, friction, pull, wind and `<throw>` are those a thing has already, and its shape is its picture's.
- **A tie is an object,** not a part of one of its two. So it has a place in the drawing order, a mass and rules of its own, and it can be named: to be cut, reset, or asked how hard it is pulled.
- **Four kinds, by what they keep:** a point (`<pin />`), a distance (`<rod>`), a distance softly (`<spring>`), no more than a distance (`<rope>`). A hinge, a wheel, a chain and a tow bar are each one of them.
- **`<holds>` is said as weight is:** a mass times what it is pulled by. So a writer can work out what a rope must hold from what hangs on it.
- **`struck`, `resting`, `tied` and `pull` are live numbers,** so that what follows from them is an ordinary condition: an egg breaks above 200, a wagon leaves once its pile lies still.
- **To tie again is a `<reset>`,** of the tie or from its own place, and it ties what is nearest then. No verb was needed for a crane that takes the next load.
- **Two bodies do not `<knock>`, `<bounce>` or `<stop />` each other:** that would push twice, so it stops the load.
- **A walker needs no `<land />`.** It is upright, and its feet push off what it stands on and hold on to nothing else. Else it climbs each wall it walks against, as it does in Box2D.

## How it is worked out

All touches and ties are gone over again and again, each pushed right in turn, until they agree. The ways differ in what is pushed and how often:

| | `steps` | `rounds` | `places` |
|---|---|---|---|
| What is put right | speeds, softly, twice in each of 480 small steps a second | speeds, firmly, 20 times in each of 60 | places, 5 times in each of 480; a speed is how far each went |
| Who did so | [Box2D 3](https://box2d.org/posts/2024/02/solver2d/) | Box2D's first versions | [Hitman](https://gamedeveloper.com/programming/advanced-character-physics), for cloth, plants and falling men |

**`steps` is the usual one.** It alone stands every pile tried, and its steps are about as long however long a frame is, so a pile does the same on every machine. The others are there for the collection: a game whose first version played by one can be written out by it ([methods compared](68-methods-compared.md)).

What the two older ways needed beyond the textbook:

- **Rounds want more room.** With the tenth of a pixel that is enough for soft pushes, ten boxes crept and fell; with half a pixel they stand.
- **Places want several sweeps and a start from either end in turn.** Gone over once a step, ten boxes fell at every rate. And two that were moved apart must not fly apart for it.
- **A place put right at once is a huge pull.** A tie out by a tenth of a pixel broke every pin in Plank and Twine in its first frame, so a tie comes back by a tenth a sweep.

**What has come to rest sleeps** until something touches it, its tie or what it lies on. A game at rest then costs nothing.

## Our own, or a library

**Our own, with libraries beside it** (the author). Ours is the usual one, and the only one the generators write out: the description is the point, and how a pile stands is part of it. A library would need a port for the page, which plays differently, and a written-out game would be a call into it.

Two mature ones sit behind the same interface inside the engine, as Xerces does beside our own validator: [Box2D](https://github.com/erincatto/box2d) 3 and [Chipmunk2D](https://github.com/slembcke/Chipmunk2D) 7. They show what ours ought to do and to cost. Bullet is for three dimensions, so it is no measure here.

## Beside the libraries

`xgetest "[bodies-table]"`, at 60 frames a second, boxes of 24 pixels pulled by 600. The cost is of 200 boxes tipped into a bin:

| | Ten boxes lean, pixels | A swinging plank leaves its pin by, pixels | A rope as long as 1 is | 200 boxes, µs a frame |
|---|---|---|---|---|
| `steps` | 0.12 | 0.02 | 1.13 | 2300 |
| `rounds` | 1.10 | 0.57 | 1.87 | 900 |
| `places` | 2.49 | 0.01 | 1.25 | 3900 |
| Box2D | 0.54 | 0.03 | 1.14 | 170 |
| Chipmunk2D | 0.87 | 0.47 | 1.21 | 490 |

- **Ours does what they do.** Hay Hoist's bale on its rope, over five seconds of swinging, is within a tenth of a pixel of Box2D's, and within two of Chipmunk's.
- **Ours costs more.** Box2D looks for touches once a frame and ours in each small step, which is most of it. No game here has more than some forty bodies, so it is left at that; one with hundreds should look less often first.
- **The games' own tests, 30 in all:** ours hold them all by each of its three ways. Box2D holds 24 and Chipmunk2D 25.
- **Where they part,** and it is left so:
  - a bale put elsewhere by a test, its rope still tied: theirs is flung about by it, ours is drawn back no faster than a limit;
  - a walker climbs a wall in Box2D, which has no say in friction by which side is touched;
  - a pin under a goat is pulled a third less hard in Box2D, so the bridge that ought to break holds.

## Beside what is there

- **Bodies meet bodies.** With anything else, a body touches as any object does, by its rules. So a shot or a coin needs no change.
- **`<knock>`, `<land />` and `<ride />` stay.** Cue Ball, the pinball table and the platform games play well with them and cost less. None is rewritten.
- **The three physics:** bodies go by their own small steps in each. `whole` keeps its whole numbers for the rest, and bodies use fractions.

## Left out

- Shapes that are not convex, and one body of several shapes: pin two together.
- Motors: a wheel is turned by `<turn>`.
- Soft things and water made of bodies.
