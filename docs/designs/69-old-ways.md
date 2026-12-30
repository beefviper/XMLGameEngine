# The old machines' ways

**Status:** Built. Reference: [physics](../reference/format.md#physics), [sums](../reference/format.md#sums), [lockstep](../reference/collisions.md#lockstep), [hunting](../reference/commands.md#hunting), [timers](../reference/timers.md#timers).

## What was wanted

The author means to take old games apart from their machine code, and to find the parts they were made of here already. The games were quick on slow machines by tricks, and each trick should be one a description can name. All of it is optional: for research, for testing, and for much weaker machines later.

- **Named in the game file,** each on the tag it is about, so that a program [written out](41-writing-out.md) comes close to the first code. The command line can say otherwise for those that are the whole game's.
- **None is the default.** A game that names none plays as before, to the last digit.
- **Some change how a game plays,** and some only what a frame costs. The reference says which.

## The words

| Trick | Said | Changes play |
|---|---|---|
| One byte for the pixel, one for its fraction | `<fraction>8</fraction>` in a `whole` physics | by a hair |
| A table of sines | `<sums><angles method="table">` with `<directions>` | yes |
| No square root | `<sums><distances method="rough" />` | yes |
| Look at the tile underneath | `<nearby method="tiles" />` | no |
| Look a row at a time | `<nearby method="rows" />` | no |
| A formation as one box | `<lockstep method="block" />` | no |
| One of a formation a tick | `<lockstep method="ripple" />` | yes |
| A share of the crowd a tick | `<shifts>4</shifts>` | by a few ticks |
| A search in pieces | `<search><tiles>16</tiles></search>` | a little late |

**Not redrawing what has not changed has no word:** nobody can see it, so the engine always does it.

## Coarse places

- **The rest is kept beside the place.** Dropped, a slow thing would never move, and speeds would come out wrong. It is forgotten when anything else puts the thing somewhere.
- **What goes together may be a place apart.** A rider and its log are rounded each by itself. So two with the same speed that overlap by no more than one place are resting, not touching.

## Tables

- **A direction is found by comparing,** not by an arc tangent: how far across for one up is compared with the slopes halfway between two directions.
- **The picture is turned to the direction too,** so that a tank looks where it shoots.
- **What swings is left exact.** A flipper that jumped from one direction to the next would hit the ball out of nowhere.

## What is near

- **Tiles suit a maze:** walls stand, and a few things move. Only what began to move, came or went changes the tiles. What moves is still compared with all else that moves.
- **Rows are a grid with one column,** as a machine that draws a line at a time would sort what is on it.

## Formations

- **The ripple is why the last invader is quick:** one of them moves a tick, so a round is as long as there are members left. Nothing speeds up on purpose. The step is as long as all of them would have gone in a round of the full formation, so that a full one is as fast as its `<velocity>` says.
- **It turns a round late.** Those that have moved this round cannot be called back, so the turn and the step down are taken by all in the next.
- **`block` moves each member as ever** and only looks for all of them at once. One place for all of them would save nothing here: rules read each member's own place, so it would have to be worked out anyway.

## Work spread over frames

- **A tick is a sixtieth of a second,** not a frame, so a game does as much at any frame rate.
- **A turn has the time since the last one,** so timers keep their pace.
- **A search in pieces ends on the old ground.** What moved since it began is seen by the next one. Until the first is done the hunter takes the nearest tile, as a hunter with no search does.

## What was found

Every shipped game's own tests, played under each:

| Way | Games whose tests all hold, of 88 |
|---|---|
| 8 bits | 87; Snow House's rider is a seventieth of a pixel off, where its test allows a hundredth |
| Whole pixels | 76: Burrow, Cellar Pests, Comet Run, Crumbs, Cue Ball, Fenceline, Lily Run, Ravine, Scaffold, Snow House, Updraft and Vine Run part |
| 32 directions | 86: Cannon Hill and Sky Shield aim at a point |
| Rough distances | 84: Lampkeeper, Sky Shield, Slyfoot and Three Keys measure a circle |
| Tiles, rows | 88 |
| A block, under every way of finding what is near | both games with a formation |
| A ripple | both, but for the step down coming a round later |
| 16 tiles a tick | all the games that search |
| Four shifts, on every timer there is | all but six, where a test asks for the very tick |

The differences are noted, not chased. The programs written out part from the exact ones in the same games, and in one more: Pinball's page, with 32 directions, sends one ball down the flipper a little otherwise.

**A rope is not cheap.** The one thing that cost more than all the tricks save was Dockside's fishing line, drawn anew each frame over its whole box: 152,000 hard sums. It is now drawn when an end moves, over the pixels near it: 10,400.
