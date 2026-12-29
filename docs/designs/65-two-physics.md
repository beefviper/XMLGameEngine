# Two physics

**Status:** Built: swept (the default) and stepped with fractions. Whole numbers next ([plan](../plan.md#x-two-ways-to-do-one-thing)). Reference: [two physics](../reference/engine.md#two-physics).

## Why a second

The author: this is research as much as an engine, so keep two methods side by side and compare them. A processor with no multiply or divide may do many easy sums every frame more smoothly than a few hard ones that come in bursts.

- **The program picks, never the game file.** A description says what happens; how it is worked out is the engine's own, as its window library is. A file may one day carry a hint, never an order.
- **Swept stays the default.** It misses nothing, however fast a thing or long a frame.
- **This is not a fixed time step.** A frame is still the time that passed ([time](29-time.md)); stepped cuts that into equal parts. A frame of any length ends exactly where it should, and nothing waits for a next tick.

## What is shared

Two physics must differ in how a touch is found and in nothing else, or a game would mean two things. `FrameMoves` holds the rest: the pairs that could touch, where each thing started, running a touch's rules, and seeing what they changed. With swept moved behind it, all 88 games played exactly as before, to the last digit.

## How stepped works

1. How far each goes in one step is worked out as the frame begins, and again when a touch changes it. A step is then adding that.
2. Pairs too far apart to meet in this frame are set aside; the rest are compared by place after each step.
3. Of those that overlap, the first to have touched goes first. Which side was crossed, and how long ago, is worked out only here, so this is where the dividing is.
4. The two go back to where they touched, the rules run there, and what they changed goes the rest of the step its new way.

What made the games play the same under both:

- **Going back, not pushing apart.** The usual way moves two overlapping things out by the shortest side. A ball deep in a paddle's end then leaves by the wrong side, and a rider loses part of a step.
- **Nearly at once is at once.** A thing standing on two tiles touches both; adding small steps puts one a hair before the other. Times that close are ties, met in the order swept meets them.
- **Along a side is not into it.** By that same hair a walker would catch on the join of two floor tiles, so an overlap thinner than a rounding is none.
- **By pixels, the moment is searched for** between the step's start and end, halving.

## What differs in kind

- **Thin and fast.** Something that goes further in a step than the two are thick together can pass through. More steps a second meet it. At 200 no shipped game's tests show it.
- **Many at one moment.** A rack of balls struck at once is met in another order, so the balls part a little differently. Neither order is the true one.

Every game's own tests hold under both, at frames from a twentieth of a second to a two hundredth.

## What each costs

Counted with `xgecount` over the 88 games, one play each by the computer and by random keys, 60 frames a second, 200 steps. A hard sum is a multiply, a divide or a square root. Finding touches, stepped against swept, in the 43 games where that is more than a hundred hard sums a frame:

| | Usual frame | Worst frame |
|---|---|---|
| Hard sums | 19% fewer; fewer in 38 games | 27% fewer; fewer in 41 |
| Adds | the same | the same |
| Comparisons | 35% more | about the same |

- **It is what was hoped for, and less of it.** Stepped trades hard sums for easy ones, and the busier the frame the more it saves. Scaffold's worst frame drops by a third.
- **Pinball and Ravine cost more:** they touch by pixels, and the moment is searched for by trying the pictures again.
- **The larger saving was in neither.** The first count showed both doing sums for things that stand still. Seeing first that a speed is nothing, by comparing, took the usual game from about 770 hard sums a frame to 200.
- **On a PC there is no difference to feel.** Either is a small part of a millisecond.

Not yet known: what whole numbers do to the picture, where a multiply becomes a shift and a rounding is a fixed size.
