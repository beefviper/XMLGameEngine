# Finding a way

**Status:** Built: four searches behind `<search />`, breadth first the default. Ground walked freely: [round what is in the way](71-chasing-and-crowds.md#round-what-is-in-the-way). Reference: [four searches](../reference/engine.md#four-searches).

## What was wanted

The author: two or more ways to do one thing, side by side, to see what each costs and where each fails, on a fast machine and a small one. The game file picks: `<search method>`, on the tag it is about, so two hunters in one maze can search in two ways. As with [the two physics](65-two-physics.md), a program can say otherwise for all of them, to compare.

## The four

All go **out from the target**, not from the hunter. A hunter asks which of its next tiles is best, up to four of them, and one search from the target answers for all.

| | How it goes | Good for |
|---|---|---|
| Breadth first, the default | every tile, a step at a time, over the whole map | the simplest to read and to write out; no sorting |
| Dijkstra | the cheapest tile first, and stops once the best step is sure | ground that costs more: a hunter's own `<slow>` tiles |
| A* | the same, adding the tiles still to go to the hunter | one target, looked for often |
| Shared | breadth first, and its map kept while the maze looks the same | many hunters, one target, a target that stands still |

## Ties

A maze is full of ways of equal length, and four searches that broke ties each its own way would be four different games. **Ties go up, left, down, right,** as in the arcade's own rule, so the two that stop early must first see every step that is as good. That costs them a few tiles, and buys that every game plays the same.

**Dijkstra alone may choose otherwise,** and only where a hunter is slowed by some tiles: it takes the quickest way, the others the shortest. Of the shipped games' hunters that search, only Crumbs' cats are slowed, in the tunnel, and in the plays compared they took the same way.

## A map that is shared

What may change under a kept map is everything: a wall dug, a gate swung, a guard to stand on, and each hunter's own list of what is a wall. Following every cause was looked at and dropped: each new verb could be one more.

So a maze is **looked over once**, a few bits a tile (wall, ladder, held up), and a kept map is used if its maze looked the same and led to the same tile. Two hunters that see the same maze then share a map, without anything saying that they do. The looking over is not in the count below. It is one look at each tile, where making the map asks up to four times.

## What each costs

Tiles taken up by the search in a usual frame, from `xgecli --measure` over 30 seconds of each game that searches (its demo, or the computer playing). No game searches in most frames, so the most in one frame is beside it:

| | Breadth | Dijkstra | A* | Shared |
|---|---|---|---|---|
| Crumbs | 11.6, most 242 | 1.9, 136 | 0.7, 44 | 0.1, 242 |
| Dark Manor | 3.8, 173 | 0.6, 107 | 0.3, 53 | 1.6, 173 |
| Wicket | 6.1, 98 | 3.2, 98 | 1.7, 95 | 3.8, 98 |
| Sapper | 3.3, 184 | 1.2, 92 | 0.8, 92 | 1.0, 92 |
| Burrow | 2.9, 109 | 0.9, 91 | 0.6, 85 | 2.4, 109 |
| Short Order | 6.7, 218 | 3.0, 210 | 1.8, 170 | 2.6, 109 |

- **A\* looks at the fewest** in five of the six, 6% to 28% of today's. When the hunter is far off, its worst frame is much like the others'.
- **Shared wins where the target stands still:** Crumbs' cats going home to their basket.
- **A tile costs more in Dijkstra and A\*,** which keep a sorted heap; breadth first only adds to the end of a list.
- **On a PC there is no difference to feel:** a frame's mazes take a few thousandths of a millisecond by any of them.

## Written out

A program holds the searches its game names and no other, each a function of its own (`breadthFirst`, `sharedMap`, `dijkstra`, `aStar`), so that a game studied from an old machine can come out close to how it was first written (the author). Dijkstra's and A* are one loop told what a step costs and what is still to go, which is the whole difference between them. The small game Ferrets has all four at once, and mud that only Dijkstra's goes round.

## Looked at and left

- **From the hunter outward.** Four searches, or one that must remember its first step, and nothing to share.
- **Mending a kept map** where a wall changed (D* Lite). Much more to write out, for maps of a few hundred tiles.
