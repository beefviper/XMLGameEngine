# Four ways to see

**Status:** Draft: the words are not agreed, and nothing is built.

Whether one thing sees another is today a straight line between their middles, tried against everything that blocks it. A `<light>` with a `<past>` does the same. The other well-known ways would stand beside it, picked by name. All are optional, and a game that names none plays as it does now.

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

- **`<tile>`** is for `tiles` and `shadows`: how finely the ground is cut. Left out, it is the tile of the map the watcher walks, else the watcher's size, as in an [`<avoid>`](71-chasing-and-crowds.md#round-what-is-in-the-way).
- **A thing is seen when the tile its middle is on is seen.** A tile is a wall when the middle of it is inside a blocker.
- **`<color>` draws what is really seen:** whole tiles for `tiles` and `shadows`, the smooth cone for the other two.
- **`<sees>` and `<seen>` do not change.** They ask the watcher's `<sight>`, as they do now. One with no `<sight>` uses `line`.
- **`xgecli --sight shadows`** picks one for every sight and light, to compare.

## Which change the game

`tiles` and `shadows` do: a middle just past a corner can be seen by one and not by the other. So the method belongs in the file. `steps` gives the same answers as `line`, but for lines that graze a corner, and changes what it costs.

A line walked over tiles can also differ by which end it starts from: the guard sees the fox and the fox does not see the guard. Ours would always start from the same one of the two, so that both see or neither does. `shadows` would be the [even kind](https://lib.rs/crates/symmetric-shadowcasting), for the same reason.

## What a sketch says already

In the room above, 361 open tiles and 107 wall tiles, asking whether every open tile is seen:

| | Looks | Tiles that differ from `line` |
|---|---|---|
| `line` | up to 107 walls for each, 38,627 in all | |
| `tiles` | 7 tiles for each, 2,621 in all | 16 |
| `shadows` | 406 tiles, once | 20 |
| `steps` | 6 jumps for each | only where a line grazes a corner |

So one guard looking for one fox is cheapest by `tiles`, and a whole floor to light is cheapest by `shadows`. A jump of `steps` is only cheap when how far the nearest wall is has been worked out beforehand, a number for each tile, made again when a wall moves.

## How they would be compared

- **The cost** of 1, 10 and 50 watchers of one hero, and of a whole floor lit.
- **How often they disagree,** over a thousand places in the shipped games' rooms.

## The game that shows it

**Owl Loft,** an original: a mouse gathers grain on a barn's floor of sheaves and posts while an owl on a beam turns its head. The floor the owl sees is pale, the rest dark, so the player reads the shadows and runs from one to the next. Each night has more grain and fewer sheaves. A key on the title picks which way the owl sees, and the edge of the pale floor changes with it.

Dark Manor's match could take `<light method="shadows">`, since a whole floor is lit there. That waits for the author too, as it changes how the manor looks.

## Left to [Light](../plan.md#e-light)

- **Half light and soft edges.** `steps` can tell how nearly a line missed a wall, which is how soft a shadow's edge is. Block E draws that; this step only says seen or not seen.
- **Shadows cut out of a light's glow** would use the shapes made here.
