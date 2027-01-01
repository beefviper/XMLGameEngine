# Views

**Status:** Views 2 to 5 chosen; where things go in them is built, to try with `xgecli --view`, and the words for a game file are not ([plan, block Q](../plan.md#q-ways-to-show-a-map)); 8 to 10 wait for the camera.

A map drawn as rows of characters could be shown in other ways than straight down or from the side. Which views are there, and do they all come from a grid?

## The idea

**The game thinks in a flat grid and only the drawing changes.** Rows, walls, walkers, searches and touches stay as they are. A view is one rule: where on the screen a place on the map goes, given how far across, how far down and how high it is.

## The main views

| View | Known from | How a place is drawn |
|---|---|---|
| 1. Straight down | Pac-Man | as it is |
| 2. Down, with fronts | early Zelda, Pokémon | as it is, height going up the screen, so a wall shows its face |
| 3. Down, leaning (oblique) | Ultima VII, EarthBound | squares stay square, height goes up and to one side |
| 4. Isometric | Zaxxon, Landstalker, Diablo | the grid turned to a diamond, usually two pixels across for one down |
| 5. Uneven slant (trimetric) | Crystal Castles, Fallout, SimCity 4 | as 4, the two ways at different slants |
| 6. Hexagons | war games | every other row moved half a tile |
| 7. From the side | Super Mario Bros. | the grid stood on its edge: down is down |
| 8. Floor going away | F-Zero, Super Mario Kart | the further off, the smaller |
| 9. Road, row by row | Pole Position, Out Run | each row its own width and its own shift sideways |
| 10. Through the eyes | Wolfenstein 3D | a line of sight for each column of the screen, to the first wall |

## Sorted by the work

- **1, 6 and 7 are here.** Hexagons are cells that join six ways, not only a way of drawing.
- **2 to 5 are one feature.** Three pairs of numbers say them all: where one tile across, one tile down and one unit of height go on the screen. A thing keeps its size wherever it stands, so pictures are drawn once. They fit on one screen and need no camera.
- **8 to 10 shrink with distance.** They need a place to look from, which is a camera, and pictures stretched as they are drawn ([the graphics card](75-the-graphics-card.md) does that). Each is a way of drawing of its own, though 8 and 10 still read an ordinary map.

## What 2 to 5 need besides

- Nearer things drawn over further ones, by how far down the map they stand.
- Height: `<altitude>` has it for a thing in the air, not for a wall or the ground.
- A click turned back into a tile.
- What a key means on a slant: along the grid, or up the screen.

## Switching in play

Only the drawing knows the view, so it can change while a game runs, and glide, as the numbers move from one view's to the other's (the author's idea). Plain blocks follow by themselves. A picture drawn for one slant looks wrong in another, so it needs one a view, or stays upright in all.

## Not views of a grid

- **A painted place** (adventure games): a picture with walkable areas and things that shrink further up.
- **Layers sliding at different speeds** are [layers](57-ideas.md#layers-right-after-the-camera), and go with any view.

## What there is that looks like this

- **Cube Hop** is drawn as cubes by its pictures alone: a flat map of tiles half a block wide, and hops that go one across and one down. The engine knows nothing of cubes.
- **Points joined by lines** ([board games](26-board-games.md#boards-of-points-and-lines)) say which cells are neighbours, not how they look. A map can have both.
