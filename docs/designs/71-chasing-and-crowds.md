# Chasing and crowds

**Status:** Built. Reference: [ways to chase](../reference/commands.md#ways-to-chase), [round what is in the way](../reference/commands.md#round-what-is-in-the-way), [a flock](../reference/commands.md#a-flock), [paths](../reference/timers.md#paths).

A `<chase>` went straight at where its quarry was, through walls, and a crowd of chasers ended up as one heap. A round was made by hand: Slyfoot's dog walks its corners with invisible posts, a place in mind and three commands. The well-known ways to do better now stand beside it, picked by name. All are optional, and a game that names none plays as it did.

## Four ways to chase

| `method=` | Known as |
|---|---|
| `straight` | pursuit |
| `meet` | interception, as `<aim><lead>` does for a shot |
| `eight` | the usual way on 8-bit machines: two comparisons |
| `four` | the same, for walkers with four pictures |

Each plays differently, so it belongs to the game's file.

A chaser at 175 pixels a second, asked ten times a second, was set after the same quarry at 120 from the same hundred places in a 720 by 540 window. Seconds until it has it, on average and at the worst:

| Quarry | `straight` | `meet` | `eight` | `four` |
|---|---|---|---|---|
| keeps going, and comes back off the edges | 2.66 · 6.2 | 2.18 · 5.5 | 1.93 · 5.6 | 3.48 · 15.4 |
| turns somewhere each second | 2.27 · 4.1 | 2.19 · 5.0 | 1.83 · 3.8 | 2.80 · 6.0 |
| runs straight away | 3.55 · 5.4 | 3.50 · 5.2 | 2.78 · 4.0 | 4.98 · 7.1 |
| pixels run after the first quarry | 451 | 384 | 419 | 587 |
| square roots for the way, each time | 1 | 2 | 0 | 0 |

- **Meeting it pays when the quarry keeps its way,** a fifth quicker and the shortest run. When it turns each second there is little in it, and the worst run is longer: it heads for a place the quarry never comes to.
- **`eight` is the quickest** because it cheats: on a slant it goes 1.4 times its speed. The cheapest sums make the hardest chaser.
- **`four` is the slowest** and can trail a quarry on a slant for long, which is what makes its maze of right angles easy to slip.
- **In the shipped games** every one that chases holds its own tests under `straight` and `meet`. Under `eight` three do not, and under `four` six: their tests look at which way a chaser faces or how soon it comes. Slyfoot's dog then looks only along slants.

## Round what is in the way

- **`field`** is one map of ways, spread from the quarry over the whole ground (a flow field). A chaser walks straight while nothing is between, and else to the best tile beside it that it can walk straight to, so it does not go in steps from tile to tile.
- **A step to a corner costs 7 to 5,** near enough to the root of two in whole numbers.
- **What is in the way is grown by half the chaser,** so chasers of other sizes have maps of their own. The last eight quarries' tiles are kept.

One map against a map for each chaser, in Cabbage Row's garden with tiles of 18 pixels, the quarry on the run and each chaser asking ten times a second:

| Chasers | Tiles a frame, one map | Tiles a frame, a map each |
|---|---|---|
| 1 | 113 | 113 |
| 10 | 131 | 951 |
| 50 | 150 | 5,707 |

A search of its own could stop when it comes to its chaser, and would look at fewer than a whole map. Even at a fifth of them, fifty searches cost more than seven times the one map. The worst frame is a whole map either way, 987 tiles.

## Round it with no tiles

- **`corners`** is a visibility graph: a point at each outward corner, a line between every two that see each other, and A* over the lines. Only lines that go on past a corner are kept, since the shortest way never turns away from one.
- **`mesh`** is a navigation mesh. Every obstacle is an upright box, so the open ground cuts into boxes too, and no triangles are needed. A* goes from box to box, and the way is pulled tight through the doorways between them (the funnel). It picks its doorways before it pulls, so it can choose the wrong side of something.

The same 60 chases in an 800 by 600 window by a chaser of 26 pixels, over tiles of 20, in millionths of a second:

| | `field` | `corners` | `mesh` |
|---|---|---|---|
| Way, against the shortest: 6, 20, 60 obstacles | 3, 4, 5% longer | the shortest | 0.5% longer |
| The worst of them | 14% longer | the shortest | 6% longer |
| Made ready: 6, 20, 60 | 2, 6, 7 | 7, 107, 1,555 | 4, 18, 68 |
| One look: 6, 20, 60 | 0.4, 0.7, 1.0 | 0.5, 2.4, 14.6 | 0.5, 1.2, 2.8 |
| Places looked at a frame, Moorings' demo | 23.5 | 1.5 | 4.4 |

- **`corners` is for a few obstacles that stay.** Joining them grows with the square and more, and comes again at every frame one moves. With Moorings' eight barges even that is nothing.
- **`mesh` is for many, or for those that move.**
- **`field` stays the usual way:** its one map serves a crowd, and it is the simplest to write out. On open ground its ways are only a little longer, because a chaser heads for the furthest tile beside it that it can walk straight to.

**The bend** is worked out from where the chaser is, with nothing kept. A circle lies in each corner, its edge on the corner itself, and a chaser whose straight line would cut it goes along the tangent. Cutting the corners off the way itself was tried first: as soon as the quarry came into sight the chaser turned at once.

## A flock

- **The three rules of [boids](https://en.wikipedia.org/wiki/Boids)** (apart, alike, together) and two more, to and from things. Each pull is at most 1 before its number, so the numbers can be weighed against each other, as in a computer's `<strategy>`.
- **With `<apart>` and `<toward>` alone** it is a crowd that chases and does not heap up.
- **Every member looks at every other.** Eighteen starlings are 306 looks each time they turn, a hundred would be 9,900. The [sorted list](65-two-physics.md#what-is-near) that finds touches could cut that; no game has flocks large enough to ask.
- **It acts once,** as a `<chase>` does, so the timer says how quickly they turn.

## Rounds from a table

Old games kept a guard's round as a few bytes: a way, and how long. A path was that already, but only in pixels across and down, and only once through. `direction=` with `<tiles>` or `<seconds>`, a step that stands, and `<again />` in place of `<home />` make it the table. A path keeps its one speed.

## The game that shows it

**Cabbage Row:** a gardener at dusk keeps the cabbages until dark. Starlings come as a flock and scatter from the gardener, geese find their way round the hedges by one field, a dog walks its round by a table, and a hare makes for the gap in the fence with the dog after it. A key on the title picks which of the four chases the dog uses. It needed no word beyond these.

**Moorings:** two patrol launches after a dinghy between moored barges, some of which swing when the tide turns. A key on the title picks which of the three ways round the launches take.

## Left out

- **Round and slanted obstacles** as they are drawn: their upright box serves, and keeps both searches to corners of boxes.

- **Slowing down on arrival:** `<near>` stops a chaser already, and a second timer can slow it.
- **Lanes, queues and formations that walk:** no game asks yet.
