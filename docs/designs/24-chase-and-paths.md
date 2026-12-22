# Chasing, aiming and paths

**Status:** Built: `<chase>`, `<aim>`, maze walking, paths of straight steps, computer players. Built too: a maze search (`<search />`), upright mazes, line of sight (`<sees>`). Built too: curved legs (`<bend>`). Reference: [steering](../reference/commands.md#steering), [maps](../reference/maps.md#walking-a-map), [paths](../reference/timers.md#paths).

## Chasing and aiming

- The ask: "chase to get close, then aim to target, then fire". Robot Halls' warden should come for the scout, its robots shoot at it.
- Looked at: a behaviour property running every frame (needs its own frame order); **verbs that act once, run by a timer or a rule**; an `at=` on `<fire>` (could not face without firing). **Chosen: verbs,** so the timer says how often the chaser looks again, which is also how sluggish it is.
- `<chase object>speed<near>8</near></chase>` sets the velocity at the nearest one of a name; a heading turns to it.
- `<aim object />` stores the way; the next `<fire>`s go along it. `<lined>` refuses unless the target is on one of eight lines.
- **Seeing:** a condition test `<sees object><past class /></sees>`, true when the straight line between middles crosses nothing of those classes (`lineCrosses`: shapes by sweeping a point, pixel walls half a pixel at a time). Robot Halls' robots fire only at a scout they see. A test rather than a verb, so it gates anything.
- **Leading** is `<lead object="shot" />` in the aim: the piece's own speed and the target's velocity now give the meeting point (a quadratic; a target faster than the shot is aimed at where it is). Naming the piece, not a speed, keeps the number in one place.
- Open: chasing round walls.

## Walking a maze

- A mouse and four cats on a tile maze (Crumbs). **A `<maze map>` on the walker and three verbs for how it chooses at a tile:** `<go>` (a player's stick, taken at the first open tile), `<hunt>` (arcade targeting), `<wander>` (random). The walking itself is one engine pass, the same for all three (`play/maze.cpp`).
- **Arcade targeting, not a search:** of the open ways other than back, the one whose next tile is nearest the target; ties up, left, down, right. The four cats are four targets on one verb (the quarry, `<ahead>`, doubled `<with>` a partner, `<retreat>` within a range). A* was rejected as the default: getting stuck and doubling back is how the game plays. **`<search />`** in a `<hunt>` is the opt-in: breadth-first steps out from the target's tile (`mazeDistances`; a few thousand tiles at most), kept until the target changes tile, then the open way with fewest steps; the nearest rule again when none leads there. Not A*: one count from the target serves every tile the hunter passes. Open: walls that change (a door) are not seen until the target moves tile.
- **Walls are the walker's own list**, by class and look, so the basket's flap is a wall to a hunter and open to eyes going home.
- **Gates that swing** (Wicket): a gate is four arms round a crossing, two of them the bar. **A wall whose touches are off is open**, so the bar is the pair touching and the rest `<off />`; the rabbit, to which arms are no wall, touches the bar and every arm turns, `<untouchable />` or `<touchable />` with its look. No word for gates. A wall with no `<collisions>` at all stays a wall, as the hedges of every maze game.
- **`<slow class>`** in the maze, as the cats crawl through the tunnel. Rejected: a rule that changes speed and must change it back.
- Rejected: one `<ai targeting>` attribute with a mode per cat (packs choices into attributes), a verb per cat (names a character, not a behaviour).

## Digging

- The genre (tunnels dug through earth, enemies following them, rocks that drop when dug under) was the next one version 1 missed. Burrow came of it with **no new word**; the plan had expected a verb that takes cells away and a hunt that keeps to dug ones.
- **Digging is a touch.** Soil is map tiles; the mole walks the map with soil no wall to it, and a tile's rule for the mole `<die>`s. A dug tile is out of play, so it is no longer a wall to anyone: the bugs' hunt with `<search />` follows the tunnels as they grow.
- **Through the soil is a look.** Walls are by the walker's look already (the cats' eyes through the flap), so a bug's eyes pass through soil. It comes back out where no soil is within a tile of it, a `distance=` condition in a timer.
- **A stone is a walker with a reach.** Its hitbox reaches into the tile below, so the mole digging there touches it; it rocks, then `<go>`es down the map, stopping at soil, and breaks on what it lands on.
- Looked at: a cell map, with digging as a `<trail>` the other way round. Cells move a whole tile at a time, where a digger glides; and the falling stone would need a gravity rule for single pieces.

## Upright mazes

- Climbing and digging seen from the side (Sapper): floors, ladders, holes dug beside the player that fill back in, guards that route over all of it. Asked of the maze: which steps a side view allows. **A `<ladder class>` makes a maze upright**; then up is only on a ladder, down only on or over one, and a walker held up by nothing falls (`<falling>` speed), told or not. Back is allowed, since a guard on a floor must turn to follow.
- **Holes are touches turned off.** Digging spawns a spade into the earth beside; the earth's rule shows a dug look and goes `<untouchable />`, and an untouchable wall is open, so a walker over it falls in. A timer turns it back, and whatever is in the hole then is touching it. No word for holes.
- **A hunter plans over the walls as built.** A search that saw holes would walk round them, and the trap would never catch. Upright, the steps are counted backwards from the target over one-way steps (falls, ladder tops), afresh at each choice, since holes open and close.
- **`<stand class>`** holds a walker up wherever those objects are now, so the sapper walks over a guard stuck in a hole.
- Looked at: `<climb>` and `<land>` with gravity (Scaffold's goat). Free movement has no tiles to search over, and the guards must route.

## Paths and formations

- Swarm Dive's hornets fly in, hold a formation, then dive: scripted motion flown by many objects.
- Looked at: a table of steps, a parametric curve, Bezier curves, a turtle command sequence. **Chosen: steps, the simplest.**
- **Relative steps, not points:** the same dive is flown from any slot, and a `<wrap />` mid-step does not upset it. Swarm Dive's dive adds up to the window's height plus a hornet's, so a diver that misses wraps home.
- **Home is the formation:** `<home />` flies back to the object's position. A formation needs no grid of slots.
- **A step can run commands** as it sets off (bombs on the way down).
- **A path sets the velocity,** so the follower moves, wraps and collides as anything does.
- **`<stagger>`** sends a group one behind another; an object on a path ignores another `<follow>`.
- **Sway** is `<shift>` on a timer, moving objects and their home places together. **Aim** is a step whose `<x>` names something live, worked out as the step starts. **Escorts** are `<follow><nearest>2</nearest>`. A step's `self` is made for each object that can fly it, at load.
- **Curves are a bend on a step:** the same relative step, flown round an arc of a circle that turns through so many degrees. Looked at: Bezier control points (two more points to place, and no speed along them without measuring), a centre and an angle (the end then comes out of a sum). A bend keeps the end the writer wrote and the leg's length a known sum, so a path still reads as where it goes.
- Open: easing, a capture beam that takes the player's piece.

## Computer players

- Baseline and Volley need a computer player. **A state's `<computer>`:** conditions whose commands are `<hold button>`; every one is tested each frame and the engine presses keys as a person would (`Engine::playComputer`). A second person could take its place, and no verbs are new.
- What made it possible: a condition reads an object's live numbers (`x`, `velocity.x`) when it has no variable of that name.
- Rejected: AI verbs on the object (a second vocabulary), a script of moves (a program), the demo stream (cannot react).
- Board games search instead ([board games](26-board-games.md#the-computer)). Open: a reaction delay.
