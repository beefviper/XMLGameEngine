# Notes: how a game runs

Tips for changing values, objects, frames, touches, spawning and loading. Back to [the notes](readme.md).

## Loading

- The schema checks shape and where commands go; the loader checks names.
- The pieces (top-level `<objects>`) and every `from=` are worked out on the XML first (`load/merge.cpp`). Then `layOutScenes` flattens owned objects into `data.objects`, named by path, and writes every name out in full.
- **A verb is one file** in `xge/lib/verbs/`: its name, places, `read`, `make`, `check`, `run`, `hold` and `print`, and the work it does. Its table lists only what it has; `run` takes its own `Cmd*` through `runAs<runX>`.
  - A new one needs that file, a line in `verbs/all.cpp`, its `Cmd*` struct in `game/command.h` and the schema's command group; `xgetest "[verbs]"` says which is missing.
  - The folder is compiled as one unit, so name a file's functions for its verb (`makeBounce`), never in an unnamed namespace.
  - A verb's own numbers (`WrittenSpawn`, `WrittenHop`...) are renamed for `self`, a copy and a scene only through `forEachValue`: a new number goes in its struct's `eachValue`, and nowhere else.
- **Every name must match something** (`xge/tests/engine/test_names.cpp`): a rule's class, a condition's object, a show, a holder. So a test's game must have what its rules name: give it a far-off object of that class. Use `didYouMean` and `listOf` in any name error.

## Values and variables

- Most numbers are worked out **once at load**. Read again while running: a timer's interval, positions using a measured text size, a command's numbers that name something live (`CmdLive`, remade by `Game::makeNow`), a condition's number (`Condition::live`).
- Variables are `float`. Anything that changes one goes through `Game::setVariable`, so bound texts and expressions see it.
- A value's text is one number or one name (`load/calc`). Arithmetic in text stops the load: it is written as an operation (`<subtract>`, `<smallest>`).
- **Names a game cannot write start with `@`:** `<window><right /></window>` is `@window.right`, `<self>x</self>` and `who="self"` are `@self.x`. Every rename of `@self`, `@other` and `@others` (`renameStart`, `nameSelfIn`, `game/scenes.cpp` `expression`) must treat `@` as part of a word.
- A new live number is one row of `liveParts` (`game/object.cpp`).
- A new operation is a row in `operationShape` (`game/command.cpp`), a case in `evaluateOperation` (`load/expr.cpp`) and the schema types. Each `Answer` has a `late` flag for values not final while loading; keep it.
- **Random numbers are drawn only where the file leaves something to chance.** A change to how many are drawn, or when, plays every recorded demo differently: compare them all, old against new (`--frames 5400 --dump`), and remake those that broke (`--make-demo`).
- `<random>` is drawn again when its object comes back into play, not when a scene is entered.

## Objects

- **What members share is `object.kind`** (`Kind`, `game/object.h`): collision rules, actions and timers, one for a group's members and their copies. Never change it while playing. What a rule says of `self` or `other` is found as it runs (`Game::makeNow`, `Game::holdsFor`), so nothing is made for one object by name at load.
- **What changes in play is its `Moment`,** with `start` (a whole `Moment`) and `before` (what the next frame reads). A number a reset should put back goes in `Moment`. If only some objects have it, it goes in their part, with a `start` of its own (a cell piece's `Object::Cells::Place`).
- **The rest is in parts,** one per feature. Those every object has are in `struct Object`; the others live in a store each (`Game::parts()`, `FrameRules::parts()` in the frame) and are added when loaded, or on first use by a verb (`Parts::give`).
- Read a cell place with `Game::place` (an empty one for an object with none) and write it with `placeFor`. `placed` marks a reset or load between frames, whose place is not a move.
- `collisionData.others` is the object-against-object rule list.
- `Game::find` falls back to the end of one path, so tests may say `object("ball")`; `carry.what` and owners hold full names.

## States and resets

- `isShown` is visible and running in the top state; `isStill` is drawn under a `<show state>`; `isAway` is in a scene not current.
- **`<reset object="x" />` resets every variable of x;** a rule's bare `<reset />` only its own object. Never put `<reset object="player" />` in someone else's rule; keep score and lives on an object no state shows.
- A bare `<reset />` in an object's timer only moves it back; it does not restart timers or variables.
- A thing a held key moves is driven on after a reset (`Engine::holdAgain`).
- A push starts a state's timers over; a pop back does not.
- `on="hold"` and `on="release"` answer only a press made in the current state.

## Frames and touches

- `Game::applyPaths` runs after timers, before acceleration. Anything ending a path clears `path.name`.
- An object mid-jump (`isAirborne()`) is in no pair. A resting object stays touching its platform only because its pull moves it each frame, so `<stop />` ends that.
- **Touches at one moment run in file order, and a still pair is skipped:** a `<land />` that runs first can hide a hazard met at the same moment (Vine Run's open mouths are written before the hippos).
- `sprite=` on a rule is the look as the touch happened, taken once.
- A thing stopped by what it touched is put a hair clear of it (`comeClear`), so the seam to the next tile does not catch it.
- Drag and grip in a frame are `object.ground.drag` and `object.ground.grip` from `findGround`; not `drag` and `grip`.
- Edge rules: `sprite=` and `unless=` are an `EdgeGuard`; `class=` or `object=` on one is a load error.
- `Game` never touches audio: `<play>` queues a name.

**Swings.** A swing's turn is `turning.spin`; the move (`FrameMoves`) turns it through the frame in `advanceTo`, and `sweepTurning` tests the pictures at each whole degree. The heading follows half a cosine over its `Swing` part's `seconds`. `knock` uses `velocityAt(touch.point)`.

**Resting.** Pixel contact depth is measured by pixels. `knockedApart`'s settle (four frames of pull) stops a resting ball hopping. `<friction>` (`rub`) may set `rest.resting`, which `applyAcceleration` wakes when the thing or a support moves.

**Bodies** (`play/bodies.cpp`, `play/solvers/own.cpp`).
- A solid is `placed` when something but the solver put it where it is: what it touched is told anew. `disturbed` is a new speed: it wakes, and keeps its touches. A walker is disturbed each frame it walks.
- The solver runs before the move and gives each object the velocity that brings it there; `settle` then puts it exactly there, unless a rule changed it.
- A picture that turns sits in a square, and `x` and `y` are that square's: compare middles, not corners.
- The two written-out solvers (`windows-cpp/words/solver.xsl`, `web-js/bodies.xsl`) follow `own.cpp` step by step. Change all three, then play the three games' tests by each of the three ways in each: `--bodies rounds`, and with `--generate`.
- `--bodies box2d` is the quickest way to tell a wrong number of ours from a hard game.

## Spawning

- Copies wait in `Game::spawned` and join, and despawned ones go, in `settleSpawns()`, which calls `rosterChanged()` and drops every cache.
- A spawned piece lands beside its spawner, so copies are named by that list (`playing.wave1.ember.1`).
- New state that points into `objects` must be rebuilt in `rosterChanged()`.

## Caches and memory

Each cache rests on something that never changes while a game runs: `FrameRules::partners` and `mazeGrid`; `find`'s answers and `matching`; `Evaluator::compiled`; `isShown`, kept until `stageChanged()`. Anything new that changes the state stack, a scene or an object's owner calls `stageChanged()`.

A frame makes nothing it can keep:

- A list worked out each frame is a member emptied and filled again (`MoveLists`, `SweepLists`). It belongs to a `Game` or its `FrameRules`, never to the program: copies of a game play side by side on worker threads.
- A picture drawn again goes into the room it had (`Resources::redraw`).
- An error message's text is put together only where it is thrown.

`xgetest "[speed]"` prints every game's load and frame times to compare builds; `xgetest "[every_allocation]"` how often each asks for memory a frame, and how much more it holds after three minutes.
