# Particles

**Status:** Built, in the engine and both generators. Use: [particles](../reference/pictures.md#particles).

A game could throw a few shards with a `<spawn>`, each a whole object with rules. Sparks, smoke, rain and dust want hundreds of things that touch nothing and mean nothing, and a way to say them in a line or two.

![Short Fuse: each free above, by the table below](mockups/particles.png)

## Why no objects

| Sparks in one burst | Objects that fade: the frame of the burst | Particles: the longest such stage |
|---|---|---|
| 200 | 7.5 ms | 0.02 ms |
| 1,000 | 107 ms, more than six frames' time | 0.02 ms |

An object has a name, looks, timers and rules, and is compared with what is near it. A spark needs none of that. So a particle has no name, no rule can read one, and nothing touches it.

**They never change play.** They draw their random numbers from a source of their own, which starts the same with each new game. So a demo or a test goes the same with them, without them, and by either way to make them.

## The words

```xml
<particle name="smoke">
  <count>14</count>
  <life><random><min>0.8</min><max>1.8</max></random></life>
  <speed><random><min>10</min><max>45</max></random></speed>
  <size>5</size><size>20</size>
  <opacity>0.35</opacity><opacity>0</opacity>
</particle>

<burst particle="smoke" />
<stream particle="smoke">30</stream>
```

- **A kind is said once,** beside the sounds and the pictures, and named where it is thrown, as a sound is where it is played.
- **Written more than once, it is gone through.** A `<size>` twice is where it starts and where it ends. Colors step, as an old machine's did and as names of colors must; sizes and opacities glide.
- **`<speed>` and `<acceleration>`** are an object's words, and so is `<drag>`, in seconds to lose half.
- **A burst is a command and a stream is a part.** One happens and the other goes on. A stream's number is a live one, like an `<opacity>`, so a `<set>` turns it up, down and off.
- **`<pieces>`** cuts the thing's own picture into squares, so that what breaks looks like what it was. It needs no picture of a shard.
- **`<across />`** exists for rain: a cloud gives it off over its whole width.
- **The dark takes a class.** A spark glows and its smoke does not, which one `<bright class="glowing" />` says.

## Two ways

| `method=` | How | Belongs to |
|---|---|---|
| `free` | each has its own way, speed and life, [as Reeves described in 1983](https://www.cs.princeton.edu/courses/archive/spr15/cos426/papers/Reeves83.pdf) | today's machines |
| `table` | the ways are the sixteen of a small table, taken by turns, and a whole burst has one age | 8-bit machines, an Arduino |

By the table a burst is one record of about 40 bytes, whatever it throws: where each of them is follows from its number and the burst's age. Free, each is such a record. The table makes rings and stars, and no clouds, as the picture shows; rain falls in even rows.

Where one is follows from where it started and how long ago, in both. Nothing adds up from frame to frame, so the length of a frame changes nothing.

| Milliseconds a frame, no window | `free` | `table` |
|---|---|---|
| 200 at once | 0.0002 | 0.0001 |
| 1,000 at once | 0.0007 | 0.0001 |
| Short Fuse, of 0.016 for the whole frame | 0.0007 | 0.0006 |

Those are for moving them. Drawing is the window's and not in it: each is a square or a picture handed to the card, as an object is.

## The game that shows it

**Short Fuse,** an original: a crew of one on a barge at night, with five mortars. The nearer the top a shell goes off, the more it is worth; shells of one color near each other chain; the crowd wants its colors in the order of the lamps, and rain puts fuses out. It has trails, bursts of four shapes, smoke, rain and confetti, and every rule is about the shells, the cloud and the fuses, never about a spark.

The rain is the one place where that shows: what puts a fuse out is the cloud overhead, not a drop.

## Left for later

- **Fire as cells.** A grid where each cell copies the one under it and cools, [as in Doom's fire](https://fabiensanglard.net/doom_fire_psx/). It has no particles, and belongs with other grids that run by themselves, such as sand and water.
- **The games there were** have none. Where one suits is the author's choice: a jug that breaks in Kettle Alley, the dust in Still Life.
