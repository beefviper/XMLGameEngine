# Four ways to see

**Status:** Built, in the engine and both generators. Use: [ways to see](../reference/states.md#ways-to-see).

Whether one thing sees another was a straight line between their middles, tried against everything that blocks it. A `<light>` with a `<past>` did the same. The other well-known ways stand beside it, picked by name. All are optional, and a game that names none plays as it did.

![The same room seen from the red dot, by each way](mockups/sight.png)

## The words

```xml
<sight method="shadows">
  <angle>70</angle>
  <reach>160</reach>
  <past class="wall" />
  <tile>16</tile>
  <color>yellow</color>
</sight>

<light method="tiles">96<past class="wall" /><tile>16</tile></light>
```

| `method=` | How it looks | Known as |
|---|---|---|
| `line` | a straight line to each thing, tried against every blocker; the one used when none is named | line of sight |
| `tiles` | a line walked from tile to tile, adds and compares only | [Bresenham's line](https://en.wikipedia.org/wiki/Bresenham%27s_line_algorithm), as old computers drew lines |
| `shadows` | all the tiles it sees at once, row by row outward, each wall leaving a shadow behind it | [shadow casting](https://journal.stuffwithstuff.com/2015/09/07/what-the-hero-sees), from games of dungeons |
| `steps` | along the line in jumps, each as long as the nearest wall is far | [ray marching](https://iquilezles.org/articles/rmshadows) |

- **`<tile>`** is how finely the ground is cut. `steps` keeps how far the nearest wall is for each tile, and takes one too. Left out, it is the tile of the map the watcher walks, else the watcher's size, as in an [`<avoid>`](71-chasing-and-crowds.md#round-what-is-in-the-way).
- **A thing is seen when the tile its middle is on is seen.** A tile is a wall when the middle of it is inside a blocker. So a thing smaller than a tile may hide nothing: a bale of Slyfoot's, 24 pixels thick, lets its dog of 32 see through by tiles.
- **`<color>` draws what is really seen:** whole tiles for `tiles` and `shadows`, the smooth cone for the other two.
- **`<sees>` and `<seen>` do not change.** They ask the watcher's `<sight>`. One with no `<sight>` uses `line`.
- **`xgecli --sight shadows`** picks one for every sight and light, to compare.

## Which change the game

`tiles` and `shadows` do: a middle just past a corner can be seen by one and not by the other. So the method belongs in the file. `steps` gives the answers of `line`, but for lines that pass within half a pixel of a wall, which it stops. In Dark Manor it lights 9 walls by a match where `line` lights 10, the tenth seen along the face of its neighbours.

Of a thousand pairs of places in each of three shipped rooms, how many are answered otherwise than by `line`:

| | `tiles` | `shadows` | `steps` |
|---|---|---|---|
| Slyfoot's yard, tiles of 16 | 56 | 57 | 6 |
| Owl Loft, tiles of 18 | 101 | 104 | 9 |
| Dark Manor's first floor, tiles of 20 | 17 | 21 | 0 |

`tiles` and `shadows` differ from each other in 4 or fewer. Most of what differs is how coarse a tile is, not which way is used.

A line walked over tiles can also differ by which end it starts from: the guard sees the fox and the fox does not see the guard. Ours always starts from the same one of the two, so both see or neither does. The shadows are the [even kind](https://lib.rs/crates/symmetric-shadowcasting), with slopes kept as whole numbers, for the same reason.

## What each costs

A room of 480 by 360 with 24 walls and tiles of 16, one hero walking through it, as `xgecli --measure` counts it. A look is one wall tried, or one tile passed.

| Looks a frame | `line` | `tiles` | `shadows` | `steps` |
|---|---|---|---|---|
| 1 watcher, standing | 20 | 17 | 0 | 175 |
| 10 watchers | 234 | 106 | 0 | 1,580 |
| 50 watchers | 1,095 | 447 | 0 | 7,994 |
| a lamp walking, 660 dark tiles | 15,840 | 3,848 | 17 | 63,089 |

- **`shadows`** are cast once for where a watcher stands, and kept until it changes tile or a wall moves. So a standing guard costs nothing, and a whole floor lit by one lamp costs next to nothing. The price is a byte a tile for each that looks.
- **`tiles`** keeps only which tiles are shut, and adds and compares: the one for a small machine with moving watchers.
- **`steps`** is the dearest here. Near a wall it must ask each of them how far off it is. What it has that the others have not is how nearly a line missed, which [Light](../plan.md#e-light) can use.
- **`line`** needs no ground at all, and is never coarse. With a few walls it is cheap enough, so it stays the one used when none is named.

## The game that shows it

**Owl Loft,** an original: a mouse gathers grain on a barn's floor of sheaves and posts while an owl on a beam turns its head. The floor the owl sees is pale, so the player reads the shadows and runs from one to the next. Each night has more grain and fewer sheaves. A key on the title picks which way the owl sees, and the edge of the pale floor changes with it: smooth for two of them, in tiles for the others.

Sheaves and posts stand on tiles the size of the sight's, so that all four hide the mouse in the same places. A method is not a live number, so there are four owls, one for each, and three of them leave as play begins.

Dark Manor's match could take `<light method="shadows">`, since a whole floor is lit there. It plays its tests so, but the manor would look different, and that is the author's to say.

## Left to [Light](../plan.md#e-light)

- **Half light and soft edges.** How nearly a line missed a wall is how soft a shadow's edge is. Here a thing is only seen or not seen.
- **Shadows cut out of a light's glow** can use the shapes made here.
