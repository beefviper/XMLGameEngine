# Views

**Status:** Views 1 to 5 are words of the language ([how they are written](../reference/maps.md#ways-to-show-a-map)); 8 to 10 wait for the camera.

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

- **2 to 5 are one feature.** Three pairs of numbers say them all, so a game may name one or give its own numbers. A thing keeps its size wherever it stands. They fit on one screen and need no camera.
- **6 and 7 were here.** Hexagons are cells that join six ways, not only a way of drawing.
- **8 to 10 shrink with distance.** They need a place to look from, which is a camera, and pictures stretched as they are drawn ([the graphics card](75-the-graphics-card.md) does that).

## What was chosen

- **Everything follows the view unless it says not to.** A word on each thing that follows is easy to forget, and most of a game stands on its map. So walkers, shots and hens need no word, and a button says `<flat />`.
- **Upright is the usual.** A hen drawn from the side looks right in every view. Only ground and walls need a word, `<lies />` or `<tall>`. An outline lies by itself: its drawing is a ground plan already.
- **The engine draws the sides of what is tall,** from the picture of its top, each side its own shade. A box and a round post need no drawing of their own, and a hedge with leaves keeps them in every view. Who draws their own has `<sprite view="corner">`.
- **What is slanted or raised is worked out as a picture** once for a view, and kept. No window library had to learn anything, and all show the same pixels. The cost is in a glide, where each frame is a view of its own.
- **Turned tiles are put on whole pixels,** and each is taken a sixteenth of a pixel over its edge: otherwise the ground between two shows as a line.
- **What is written before the map is behind it.** A sky or a board round the map is scenery where it stands. What lies there (a yard under the whole court) is ground.
- **Keys along the grid.** It works in every maze, and the player who turns the court is still walking the same lane. Up the screen is a choice of the view.
- **A switch goes round,** as scenes in order do not: there is no last side to look from.
- **A new game starts in the first view,** as all else in it starts afresh.

## Switching in play

Only the drawing knows the view, so it can change while a game runs, and glide, as the numbers move from one view's to the other's (the author's idea). Blocks follow by themselves. A picture drawn for one slant looks wrong in another, so it needs one a view, or stays upright in all. The file holds all a view needs, each thing's height too: the engine makes nothing up.

## What it does not do

- **Height is only seen.** A `<tall>` wall is as much a wall as a low one, and a walker does not climb on it: `<altitude>` lifts what should stand higher.
- **Things are sorted by where their middles are,** so two long things side by side on a slant may cover each other wrongly. Pieces of one tile do not.
- **One map at a time** is shown by its view.

## Not views of a grid

- **A painted place** (adventure games): a picture with walkable areas and things that shrink further up.
- **Layers sliding at different speeds** are [layers](57-ideas.md#layers-right-after-the-camera), and go with any view.
- **Cube Hop** is drawn as cubes by its pictures alone: a flat map of tiles half a block wide, and hops that go one across and one down.
- **Points joined by lines** ([board games](26-board-games.md#boards-of-points-and-lines)) say which cells are neighbours, not how they look.
