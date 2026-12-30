# Two physics

**Status:** Built: swept (the default), stepped with fractions, and stepped in whole numbers. Next: [plan](../plan.md#x-two-ways-to-do-one-thing). Reference: [two physics](../reference/engine.md#two-physics).

## Why a second

The author: this is research as much as an engine, so keep two methods side by side and compare them. A processor with no multiply or divide may do many easy sums every frame more smoothly than a few hard ones that come in bursts.

- **The game file picks,** with a tag of its own, `<physics method>`: how things move is the whole game's, so no other tag could carry it. First built as a program's choice alone, as a window library is. The author wants the standard methods side by side and every one of them reachable from a description, the weaker ones too: comparing them is the point.
- **A program can say otherwise** (`--physics`), so any game is tried under each with its file as it is.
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

## In whole numbers

As an old machine would do it, with no multiply in a step:

- **A place is 65,536ths of a pixel,** in 64 bits so that a thing far off the screen is still somewhere. A number with a fraction goes over, and back, by one add.
- **A frame is halved, and halved again,** until its steps are short enough, so a step is a shift: 4 at 60 frames a second, not whatever 200 a second comes to. What the halving loses is kept and added back, so a slow thing still moves and a frame ends exactly where it should.
- **Two boxes are looked at** with adds and compares alone. How long ago they touched is found in 256ths of a step, by eight shifts and subtracts; the way they met is put right exactly, by how far in they are.
- **Fractions stay** for what turns, for round things and for drawn pixels, once their boxes overlap, and for the rules, which are the game's own sums. Coarser places, and tables for angles, are [the old ways](69-old-ways.md).
- **A round thing is put back to not quite touch.** The nearest 256th could leave it a thousandth of a pixel in, and a key a hero had picked up touched the hero for ever.

## What is near

Both physics first set aside the pairs too far apart to meet. Comparing every pair for that is quick for few things and hopeless for many: twice the things are four times the pairs. So two standard ways stand beside it, and [two older ones](69-old-ways.md#what-is-near), picked by `<nearby>` in a game's `<physics>`:

- **A grid of cells** needs a size. It is worked out from the things (twice their average), or given.
- **A list sorted by the left side** (sweep and prune) needs none. It stays nearly in order from one frame to the next, so sorting it again is a few swaps.

**They change the cost and nothing else.** What each names is a hint: the same boxes are compared after it, and the pairs are met in the order all pairs would be. All 88 games play to the same last digit under every one, in each physics. So a [target](../plan.md#3c-targets-with-limits) may take another way.

Boxes of 8 by 8 going every way and bouncing off each other, spread as thinly whatever their number; milliseconds a frame spent moving, on a PC:

| Things | `pairs` | `grid` | `sorted` |
|---|---|---|---|
| 100 | 0.16 | 0.02 | 0.02 |
| 300 | 1.7 | 0.11 | 0.11 |
| 1,000 | 22 | 0.8 | 0.8 |
| 3,000 | 260 | 11 | 10 |
| 20, among 2,980 that stand still | 2.5 | 0.7 | 0.8 |

- **The two are as quick as each other,** though the list compares 15 to 25 times as many: one compare of the next in a list is about the cheapest thing a machine does.
- **In the shipped games it hardly matters.** Added up over all 88, a frame's moving is 0.63 ms with pairs, 0.66 with the grid and 0.53 with the list. Short Order, the busiest, goes from 0.09 to 0.02; most have too few things to gain. So neither is felt on a PC.
- **The list is the default,** since it plays the same and saves a third of the hard sums of a usual game ([the methods compared](68-methods-compared.md)). A program written out keeps to pairs until its game names another: two loops are plainer than a list to keep.
- **What is left at 3,000** is mostly the 95 touches of a frame, each followed by a look at every object for what its rules changed.

## Written out

A program holds the one physics its game names, or the one `--generate` is told, so that a game studied from an old machine can come out close to how it was first written (the author).

- **Swept** solves for the moment two boxes meet. **Stepped** lets everything go a small step and compares what then overlaps; a divide only for two that do, to tell which of several touched first. **Whole** says the same with adds and shifts, and that divide as a long division, eight compares.
- **Not every number is whole.** Speeds, sizes and places stay fractions between frames, as in the engine, and are made whole where a frame's move begins. The rules of a game read the same under all three.
- **What is near** is written as named too. The page has one list of pairs, and at each look goes over the near ones alone; the C++ program, whose rules are each about two kinds of thing, asks a grid or a list of the one kind for those near each of the other.
- **Every shipped game's own tests hold** under each, in C++ and in JavaScript, but for what is noted below.

## What differs in kind

**A difference is noted here, not chased** (the author): the least change in the code can make even Volley play out another way. What must hold is that each physics does what the rules say. Known so far:

- **Thin and fast.** Something that goes further in a step than the two are thick together can pass through. More steps a second meet it. At 200 no shipped game's tests show it.
- **Gone before the first look.** Two that overlap by a hair as a frame starts and part in its first step were never seen to touch. A cat of Crumbs put half a pixel into the mouse, on its way out, catches it when swept; the page written with small steps, of either kind, lets it go.
- **Many at one moment.** A rack of balls struck at once is met in another order, so the balls part a little differently. Neither order is the true one.

Every game's own tests hold under all three, at frames from a twentieth of a second to a two hundredth.

## What each costs

Counted with `xgecount` over the 88 games, one play each by the computer and by random keys, 60 frames a second, 200 steps. A hard sum is a multiply, a divide or a square root. Moving and finding touches, against swept, in the 43 games where that is more than a hundred hard sums a frame:

| | Stepped, usual frame | Worst frame | Whole numbers, usual frame | Worst frame |
|---|---|---|---|---|
| Hard sums | 19% fewer; fewer in 38 games | 27% fewer; fewer in 41 | 26% fewer; fewer in 40 | 30% fewer; fewer in 41 |
| Adds | the same | the same | 5% more | the same |
| Comparisons | 35% more | about the same | 12% more | 10% fewer |

The count is of sums with a fraction, so the whole-number ones are not in it: up to eight adds and four compares for each pair of boxes looked at in a step, and two adds and two shifts for each thing that moves.

- **It is what was hoped for, and less of it.** Stepped trades hard sums for easy ones, and the busier the frame the more it saves. Scaffold's worst frame drops by a third.
- **Pinball and Ravine cost more:** they touch by pixels, and the moment is searched for by trying the pictures again.
- **The larger saving was in neither.** The first count showed both doing sums for things that stand still. Seeing first that a speed is nothing, by comparing, took the usual game from about 770 hard sums a frame to 200.
- **On a PC there is no difference to feel.** Either is a small part of a millisecond.
- **Whole numbers save little more,** because most of what is left is shared by all three: how far each thing goes in the frame, and the boxes that say which pairs are near enough to meet. Those are the next to go over, if a small machine is to have no hard sums at all.
