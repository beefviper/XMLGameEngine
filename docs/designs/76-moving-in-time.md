# Moving in time

**Status:** Built, in the engine and both generators. What the words mean: [Time](../reference/format.md#time), [Sums](../reference/format.md#sums).

Each frame plays the [time that passed](29-time.md) since the one before it. Most games ever made did something else: they moved by ticks of one length, added a pull up in the simplest way there is, and some of them knew only whole pixels. All of that is heard and felt in how they play, so a game may now say it. All of it is optional.

## The words

```xml
<time method="ticks">
  <rate>50</rate>      <!-- ticks a second; or the name of a number -->
  <between />          <!-- drawn on the way from one tick to the next -->
</time>
<sums>
  <pulls method="euler" />
  <pulls class="moon" method="verlet" />
  <speeds method="pixels" />
</sums>
```

| `<time method=` | When the game moves | Who did so |
|---|---|---|
| `passed`, the default | each frame, by the time that passed | most games of a computer since the 1990s |
| `ticks` | in ticks of one length, as many as the time that passed holds | [the usual advice](https://gafferongames.com/post/fix_your_timestep/) where play must repeat exactly |
| `frames` | the same, but one a frame at most: a slow frame slows the game | consoles and arcade boards, which waited for the screen |

| `<pulls method=` | A step |
|---|---|
| `verlet`, the default | moves by the mean speed, then asks again what pulls it where it has come to, and gains by the mean of the two |
| `exact` | moves by the mean speed, pulled all through as it was at the start |
| `euler` | moves, then gains |
| `symplectic` | gains, then moves |

- **A word of its own for time,** not a part of `<physics>`: timers, animations and keys go by the ticks too.
- **The pulls are with the sums,** because they are one: how a small sum is done many times over.
- **`class=` on `<pulls>`** lets ways stand side by side in one game, which is the only fair way to see them apart.

## A pull toward a thing drifted

`exact` was the only way until now. For a constant pull it is right at any frame rate. For a pull toward a thing it is not: the pull is somewhere else by the end of the step. So a moon went a little further out with each turn, and the more the slower the machine: a fault, in a game that is to play the same everywhere.

A moon on a circle of 100 pixels, once round in 5.2 seconds, after 30 seconds:

| Steps a second | `verlet` | `exact` | `euler` | `symplectic` |
|---|---|---|---|---|
| 60 | 100.0 | 124 | 148 | 100.3 |
| 30 | 100.0 | 148 | 195 | 100.5 |
| 15 | 100.0 | 193 | 290 | 101.1 |

With `verlet` as the usual way only games that pull toward a thing changed, and of those shipped that is Sunwell: its ships and shots now keep their ways round the star.

**[Runge-Kutta](https://en.wikipedia.org/wiki/Runge%E2%80%93Kutta_methods)** was left out. It asks for the pull four times a step, and over many turns it loses speed where `verlet` does not.

## Whole pixels

By `<speeds method="pixels">` a tick goes so many whole pixels, rounded, with nothing kept for the next one; what is slower than half a pixel goes one every so many ticks. That is how a game with no fractions was written: 1, 2 or 3 a frame, or 1 every other frame.

- **It changes speeds, and is meant to.** 150 pixels a second at 60 ticks is 2.5 a tick, and goes 3: a fifth faster. Half way between two is the faster of them.
- A game for it picks its speeds in pixels a tick.
- What rides a log goes the log's whole pixels and its own, so it keeps its place there.
- **It needs ticks,** as a pixel a frame on a fast screen is no speed at all.

## Keeping hold of the ground

A game knows that a thing stands on a floor because its pull moves it into the floor in every step. By `euler` a thing at rest moves before it is pulled, so not at all, and by whole pixels it seldom moves a whole one. Both lost the floor in some steps: no jump, and a belt that did not carry. Now in such a step a thing still leans the way it is pulled, by a thousandth of the gain or a millionth of the way: too little to see, and enough to touch.

## Drawn between ticks

At 15 ticks a second a game is seen to jerk, however fast the screen. With `<between />` each thing is drawn part way from where the last tick left it to where it is, so what is seen is up to a tick late, and smooth. What was put somewhere, not moved there (a hop, a side of the window to the other), is not drawn on the way. Only the drawing changes.

## How the games take it

The shipped games are not written for any of this. Each game's own tests, played by every way (`xgecli --pulls`, `--time`, `--speeds`):

| | Games whose tests do not all hold |
|---|---|
| `verlet`, `exact`, and `ticks` at 60 | none |
| `euler` | Puddle Pop: a duck stops a pixel lower |
| `symplectic` | Vine Run: a jump goes 3 pixels less far |
| `frames` | Crumbs and Robot Halls: their tests count long times to the tenth of a second, in steps that are not a tick long |
| `ticks` at 50 | 8, by a tick here and there |
| `pixels` | 16, nearly all by a speed that is no whole number of pixels: walking, a maze, a raft |

The written-out games end up where the engine does: on the moon's circle to the last digit, and in the 25 games with pulls or rides that were played by every way, with the same tests not holding.

## The game that shows it

**Brass Orrery,** an original: a clockmaker's table with a brass sun in the middle. Marbles are flicked from a spoon at its side to go round the sun, and enough of them must be going round each time the bell rings. Too hard and one rolls off, too soft and it falls in; they knock each other, and a moon among them knocks them all.

What tells its marbles apart is only how their pull is added up: glass by `verlet`, tin by `euler`, lead by `symplectic`. On the title M picks the metal and T the ticks: at 15 a second tin is off the table in two turns, and glass still goes round.

## Noted, and left for later

- **By `frames`, time in a game is ticks.** A screen faster than the rate waits for its tick, a slower one slows the game.
- **A quarter early.** A frame seldom lasts exactly a tick, so a tick is played up to a quarter of its length early, or a game at 60 on a screen at 59.9 would now and then show the same picture twice. With `<between />` it waits its time.
- **`<speeds>` with the small steps of a [stepped physics](65-two-physics.md):** whole pixels are a tick's, which the small steps then cut. The generators refuse the two together.
- **Recordings** go by time, not ticks, as before. In ticks a key is pressed as its tick begins, so a demo made in ticks plays back exactly.

Anything still to do is in [the plan](../plan.md).
