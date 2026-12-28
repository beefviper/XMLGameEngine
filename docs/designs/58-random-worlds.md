# Random worlds

**Status:** Research for [the plan's block Z](../plan.md#z-random-worlds); nothing here is built. The words are not chosen.

What a game can have made by chance: a maze, a cave, an island, a wood. The author wants the kinds named, several of each to compare, and noise to layer. There are many methods and few ideas under them, so they are sorted here by what each takes and gives.

## Two things passed between them

Nearly every method makes, changes or reads one of two things. If the language has both, the methods join up without knowing of each other:

- **A map of characters,** as a `<map>`'s rows are today. A made map is then an ordinary one: walls, walkers and searches need nothing new.
- **A field:** a number at every place, 0 to 1. Noise is one; so are a slope, a distance from the middle and a drawn picture.

A field becomes a map by levels: below 0.3 is `~`, below 0.4 is `.`, the rest `#`. A map becomes a field by distance from something on it.

## Five parts

| Part | Takes | Gives |
|---|---|---|
| 1. Draws | a seed | one number after another |
| 2. Noise | draws | a field |
| 3. Mixing | fields | a field |
| 4. Map making | draws, a field, or pieces drawn by hand | a map |
| 5. Placing and checking | a map or a field | where things go; whether it can be played |

## 1. Draws

A **seed** gives the same world each time, and is short enough to write down. Beside a plain draw: **weighted** (rare things rare), a **bag** (each once before any again, which holders do), and a **shift register**, the few-instruction way of early machines (River Raid's river).

A world wants a stream of its own, so that one more spark in play does not change the next cave.

## 2. Noise

| Name | How | Looks | Cost |
|---|---|---|---|
| White | a draw at each place | static | least |
| Value | draws at the corners of a grid, smoothed between | soft, blocky | low |
| Gradient (Perlin) | a slope at each corner, smoothed between | rolling, even | middle |
| Simplex, OpenSimplex | the same on triangles | the same, less of a grid in it | middle |
| Cell (Worley) | distance to the nearest of scattered points | cells, scales, cracked earth, stones | more |
| Midpoint, diamond-square | halve, nudge, and again, each nudge smaller | mountains; may show creases | low, no multiply needed |
| Blue | points kept apart | even, never clumped | more |

Left out: Gabor, wavelet and sparse convolution noise, which are for film and texture work.

**In one direction** noise is a line of hills, a flicker of a lamp, or a sound's hiss. **With time as one more direction** it is water, fire and cloud.

## 3. Mixing

- **Layers** (fractal sum, octaves): the same noise again, finer and weaker each time. Coast, hills and stones from one word.
- **Ridged:** folded at the middle, for mountain ridges and rivers. **Billowed:** folded the other way, for clouds.
- **Warped:** one field pushes where another is read, for marble and bent coasts.
- **Sums:** add, multiply, the greater, the lesser, turned over; and a **shape** to multiply by, such as high in the middle, which makes an island.
- **Steps:** a field cut into levels, for terraces.
- **Two fields read together:** height and wet give sea, sand, wood, marsh and snow.

## 4. Map making

**Mazes.** All but the last two have exactly one way between any two places.

| Name | Feel |
|---|---|
| Backtracker (depth first) | long winding ways, few branches |
| Prim | many short dead ends, spreading from the start |
| Kruskal | many short dead ends, even all over |
| Wilson | no leaning at all: every maze as likely |
| Division | long straight walls, rooms within rooms |
| Eller | made a row at a time, so it can go on without end |
| Sidewinder, binary tree | a row or a cell at a time, almost no memory; one side is easy |
| Loops (braided) | dead ends opened, for a chase: a hunted player needs a way round |
| Slashes | `/` or `\` in each cell; the one-line classic, not a true maze |

**Rooms and caves.**

| Name | Feel |
|---|---|
| Division into rooms (BSP) | tidy rooms, never overlapping, joined by corridors |
| Rooms dropped, then joined | looser; some thrown away |
| Digger | one or several wander, digging ways and rooms |
| Random walk (drunkard's) | one ragged cave, always joined |
| Cell rules (cellular automata) | smooth caves; loose ones must be joined or filled |
| Levels of a field | caves, lakes, islands |

**From pieces drawn by hand.**

- **Rooms from a list,** fitted door to door, some tiles in them left to chance (Spelunky's way): the writer keeps the taste.
- **Tiles by who may lie beside whom** (wave function collapse): a small drawn sample gives a large map like it. It can fail and start again.
- **A plan first** (grammars): key, lock, treasure as steps, then rooms to hold them. The way to a world with a point to it.
- **Left to right in beats:** gaps, steps and foes for a runner, never wider than a jump.

## 5. Placing and checking

- **Placing:** anywhere free; **evenly** (a grid with each point nudged, or Poisson disc: none nearer than so much); in clumps, by a field; or by distance, such as the way out furthest from the way in.
- **Checking:** every place can be reached; the key is not behind its own door; the way is so long. What fails is mended (join, fill) or made again from the next seed.
- **Growing:** plants and rivers by a rule applied again and again (L-systems), rivers by running downhill, and water wearing a field away (erosion).

## What it means for the language

- One word for making a map, holding a method's name as a tag and its few numbers, and characters to fill; the rows as they are now stay the plain way.
- A field is named once, like a sound or a picture, and mixed by nesting, as arithmetic is.
- A method is part of the description here, not a [switch of the engine](../plan.md#x-two-ways-to-do-one-thing): a backtracker maze plays unlike a divided one. How it is worked out may still differ.
- The same seed must give the same world in the engine and in every written-out program, so the draws and the sums are fixed down to the last bit: whole numbers where they can be.

## Read

- [Maze generation](https://en.wikipedia.org/wiki/Maze_generation_algorithm), [procedural generation](https://en.wikipedia.org/wiki/Procedural_generation), [diamond-square](https://en.wikipedia.org/wiki/Diamond-square_algorithm)
- [Dungeons and platform levels](https://antoniosliapis.com/articles/pcgbook_dungeons.php), a chapter of the book on procedural content
- [Wave function collapse](https://github.com/mxgmn/WaveFunctionCollapse), [FastNoiseLite](https://github.com/Auburn/FastNoiseLite) (MIT, in C++ and JavaScript among others)
