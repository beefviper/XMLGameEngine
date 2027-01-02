# The engine

How a game is loaded and played, the libraries behind it, how to build it, and where each part of the code lives.

## Loading

1. **Parse and validate** (`load/xml`). If the file names a schema it is validated: Xerces fully ("strong"); the other XML libraries with a small built-in validator for the XSD the schema uses ("weak", `load/xsd`), which parses a schema once for the program and again only when its file changes.
2. **Work out the pieces and every `from=`** on the XML (`load/merge`).
3. **Read** the tags into a `GameData` (`game/data.h`), the game as written: a group as one `WrittenObject` per member.
4. **Lay out states and scenes** (`layOutScenes`, `game/scenes.cpp`): owned objects named by path, every name written out in full.
5. **Evaluate** (`load/expr`, `load/calc`): every value worked out (`<random>` drawn), objects, states and sounds built ([an object](#an-object)), every name checked, every object's size known (text and image files included) and the positions made from sizes finished. Nothing needs a window.
6. **Open the window and sound** (`Engine`): sounds made into samples, each object's picture handed to the window, the first state pushed. If sound will not start the game plays silently, with a warning.

## An object

- **What every object has** is in `Object` (`game/object.h`): its `Moment` (place, speed, look, light, variables and the rest that change as it plays), its picture, and its handle, an `ObjectId`.
- **What alike objects share** and never change while playing (rules, actions, timers) is one `Kind`, held once for the members of a group or a piece and its copies.
- **Everything else is a part**, kept in a `Store` (`game/store.h`), one store per kind of part (`Game::parts()`, `game/parts.h`). Only an object that uses a part has one: Volley's ball has no holder, hand or cells. A part that a reset puts back keeps its start in its store.
- **A handle** is a slot and a generation. A slot freed by a despawn is used again a generation on, so an old handle finds nothing (`Game::find(ObjectId)`).
- **Names** (an object's, its group's, a variable's) are `Name`s: ids into one table for the program, made once at load and compared as ids while playing (`game/name.h`).
- **Pictures and sounds** are the game's `Resources` (`engine/resources.h`), each held once and named by an id, however many objects use it.

## Each frame

`Engine::run` is the loop, three stages a frame:

- **`input()`**: what came from outside, the window's keys, mouse and pads, or a demo's or replay's keys. Each press and release runs the current state's bindings for it.
- **`update(seconds)`**: the computer's presses, the `on="hold"` bindings of held keys, then the game's own step (`Game::updateObjects`: spawns and scene changes settled, `playOneFrame`, settled again, joined pieces shown, positions that read a text's size placed again), then the sounds asked for and what the game keeps.
- **`render()`**: what a `<show state>` shows still, then what is in play, except `<hidden />` objects. A game with a [`<screen>`](format.md#screen) is drawn by the engine's `Painter`, and the window is given the one picture.

`playOneFrame` (`play/frame.cpp`):

1. animations and blinking count;
2. timers count, and those due run;
3. paths set their followers' velocities; held moves on cells step; maze walkers choose; fields are laid out and drawn, and their riders step along its lines or draw;
4. what each thing with a mass is in (air, water, a gravity), climbing, grip, acceleration, held thrust, turns and swings, pulls and seeking, altitudes;
5. screen-edge rules for what is moving;
6. **the move**: hops are made, carried things lent their carrier's motion, everything moves (a swing turns through it), and each touch found on the way runs its rules; then what has a rule for a field meets its edge and the lines being drawn;
7. sticks hold, carried things are placed, `update="live"` numbers are worked out again (`Game::follow`), tethers and shadows follow, light and dark worked out, poses picked;
8. conditions: the state's, then its current scene's;
9. copies made join, despawned ones go; then [streams](pictures.md#particles) give off theirs, and [pages](pictures.md#pages) show more letters.

An object is **in play** when it is not out of play (`<waiting />`, dead, despawned) and belongs to the current state, its current scene, or the game, or is shown by the state. Timers count seconds, and every speed is a second.

**Pace.** `update` steps the game by the real time that passed since the last frame. There is no fixed step and no sub-step: every sum takes the step's length ([time](../designs/29-time.md)). A game with a [`<time>`](format.md#time) is handed ticks of one length instead (`TickClock`, `play/ticks.h`), and with `<between />` is drawn part way (`Engine::BetweenTicks`).

- `<framerate>` is the most frames a second: a frame waits until that much time has passed. On Windows the engine asks for 1 ms sleeps while it runs (`timeBeginPeriod`), or a wait would end on the 15.6 ms tick.
- Every library waits for the screen's refresh (vsync) but sets no speed of its own, so a game plays at the same speed with any library and on any screen.
- No step is longer than a quarter second (`kLongestStep`): after a stall (the window dragged, a breakpoint) the game goes on from now.
- `xgegui` and the tests call `input()`, `update()` and `render()` themselves, the same way.

### Two physics

How things are moved and their touches found (step 6) is one of two, the second with fractions or in whole numbers. A game picks with [`<physics>`](format.md#physics); a program can say otherwise for every game (`givePhysics`, [`--physics`](programs.md)) or for one (`Game::playBy`):

| | Swept, the default | Stepped |
|---|---|---|
| A frame | one move; the first touch is found at its moment, its rules run, and on from there | cut into equal small steps, at least 200 a second; after each, what overlaps is put back to where it touched and its rules run |
| Fast and thin things | never passed through | passed through when one step is longer than the two are thick together |
| Files | `play/swept.cpp` | `play/steps.cpp`, `play/stepped.cpp`, `play/whole.cpp` |

**In whole numbers** (`--physics whole`) the small steps are the same, made as an old machine would: a place is counted in 65,536ths of a pixel, and a frame is halved until its steps are short enough (4 at 60 frames a second). Moving by a step and looking for overlapping boxes adds, shifts and compares. What turns, is round or touches by its drawn pixels is looked at closer with fractions. With a [`<fraction>`](format.md#physics) (`--physics-fraction`) places are further apart, and the rest of the way is kept beside the place until something else puts the thing somewhere.

Everything else is shared: which pairs are looked at, what a touch is, its rules, and every other part of the frame (`FrameMoves`, `play/moves.cpp`). Every game's own tests hold under all three.

Design: [two physics](../designs/65-two-physics.md).

### What is near

The pairs a closer look is worth are found in one of five ways (`play/nearby.cpp`), picked by a game's [`<nearby>`](format.md#physics); a program can say otherwise (`giveNearWay`, [`--nearby`](programs.md), `Game::findBy`):

| Name | How | Costs most with |
|---|---|---|
| `pairs` | the pairs a rule answers for are listed as the game loads, and again when something is spawned; each is compared every frame | many things |
| `grid` | each thing is put in every cell its move covers; what is past the window is in the cells at its sides | many things in one cell, or off the window |
| `tiles` | what stands is on the tiles under it, kept from frame to frame; what moves is looked at with those under it, and with all else that moves | many things that move |
| `rows` | a grid with one column | many things side by side |
| `sorted`, the default | one list by the left sides, kept from frame to frame, so nearly in order already | many things one above another |

What a touch changes is looked up again where it now is. The pairs, and the order they are met in, are the same under all five, in each physics.

A group in [`<lockstep method="block" />`](collisions.md#lockstep) is one thing to all of them: the box around it is looked for, and its members only by what comes near that.

Design: [two physics](../designs/65-two-physics.md#what-is-near).

### Bodies by a library

What has a [`<body />`](bodies.md) is played by a `Solver` (`play/solver.h`): solids, the bonds between them, and what struck what, as plain numbers. Ours is `play/solvers/own.cpp`, which goes [three ways](bodies.md#how-it-is-worked-out); `play/bodies.cpp` brings a game's objects to it and back.

Two libraries stand beside it behind the same interface, off by default: [Box2D](https://github.com/erincatto/box2d) 3 (`-DXGE_WITH_BOX2D=ON`, `--bodies box2d`) and [Chipmunk2D](https://github.com/slembcke/Chipmunk2D) 7 (`-DXGE_WITH_CHIPMUNK=ON`, `--bodies chipmunk`). They show what ours ought to do and to cost. No game can name one, and no game is written out with one.

`xgetest "[bodies-table]"` prints how each plays a pile, a plank on a pin, a rope and a spring, and what two hundred boxes cost a frame. What it said, and where they differ: [the design](../designs/77-bodies.md#beside-the-libraries).

### Four searches

How a hunter with [`<search />`](commands.md#steering) finds the shortest way through its maze is one of four, picked by its [`method=`](commands.md#hunting), each hunter its own; a program can say otherwise for every hunter (`giveSearch`, [`--search`](programs.md), `Game::searchBy`). All go out from the target, and where ways are equal all take the same one:

| Name | How |
|---|---|
| `breadth`, the default | a step at a time, over the whole map |
| `dijkstra` | the cheapest tile first, a tile the hunter's `<slow>` halves its speed on costing double: the quickest way, not the shortest |
| `astar` | the tiles that lead toward the hunter first; every tile costs the same |
| `shared` | breadth first, the map of distances kept for whoever hunts the same tile while the maze looks the same |

With [`<tiles>`](commands.md#hunting) a breadth-first search looks at so many tiles a tick and goes on in the next (`PiecemealSearch`).

The code is `play/search.cpp`. How many tiles a frame's searches took up is in [`--measure`](programs.md#what-a-frame-takes) (maze tiles searched).

Design: [finding a way](../designs/66-finding-a-way.md).

## Backends

| Job | Interface | Libraries |
|---|---|---|
| Read XML | `XmlDocument` / `XmlNode` (`xml/document.h`) | Xerces (default), TinyXML2, PugiXML, RapidXML |
| Window, drawing, keys, mouse, pads | `Window` (`window/window.h`) | SFML 3 (default), raylib, SDL2, OpenGL and Vulkan (GLFW windows, keys and pads in `window/glfw.h`), Direct3D 9, 10, 11 and 12 (Windows only, one Win32 window in `window/win32.h`); `xgegui`'s Qt renderer |
| Sound | `Audio` (`audio/audio.h`) | SFML 3 (default), raylib, SDL2, none |
| Bodies | `Solver` (`play/solver.h`) | our own (always), Box2D, Chipmunk2D ([to measure ours by](#bodies-by-a-library)) |

- `Game` and `Engine` see only the interfaces. One factory per kind (`XmlDocumentFactory`, `WindowFactory`, `AudioFactory`) knows every library.
- **A build has some, not all**: SFML 3 and Xerces by default; `-DXGE_WITH_<NAME>=ON` adds one, `-DXGE_ALL_BACKENDS=ON` or `-DBUILD_TESTING=ON` all (Direct3D only on Windows). A library's code compiles only behind `XGE_WITH_<NAME>`. Each factory says what it has (`available()`, `availableBackends()`, `defaultBackend()`, `name()`); `create()` of one not built throws, naming those that are.
- **Pictures** are drawn by the engine, texts, circles and rectangles included, so a window library only shows bitmaps.
- **Sound** is made by the engine (`synthesize()`, `audio/sound.h`), so it is the same whichever library plays it. `Game` never makes a noise: `<play>` asks, and `Engine` hands the frame's sounds to its `Audio`. Window and sound libraries are chosen apart; any goes with any.
- `Engine::replaceWindow()` swaps the window of a running game (the old destroyed first), `Engine::replaceAudio()` the sound, `Engine::silence()` stops what plays, `Engine::pump()` keeps a paused window responsive, dropping the keys pressed meanwhile.

### What a window must do

A `Window` (`window/window.h`) is everything a window library adds. It must:

1. **Open** a window the game's size times its `<scale>`, titled with its name, or throw `std::runtime_error`.
2. **Keep the game's proportions** when the window is resized: the game's pixels as large as fit, centred, the rest bars.
3. **Make ready** each object's pictures in `init()`, and again when `drawn.visualDirty` is set (`prepare()`), then clear it: `Window` does this, and calls `ready(shown)` for each. Sizes are the game's own (`Object::pictureSize`), never the window's.
4. **Keep one texture a picture** (`Window::Textures`), by its `PictureId` from the game's `Resources`, however many objects show it. It is made again only when the picture's `version()` changes, and let go when the game lets go of the picture. When `pictureScale()` changes, objects that are `drawnAtScale()` are asked for again.
5. **Show what it is given** (`show(shown)`), after `clear()` with the background colour and before `display()`. A `Shown` is a picture, its top left and its size in the game's pixels, turned clockwise about its middle by `degrees`, mirrored left to right if `flipped`, its colours times `tint` (whose alpha is the opacity), laid over what is there or, if it `multiplies`, each color of what is there times its own (the [dark](pictures.md#darkness) comes so), smoothed if `smooth` and hard edged if not. `cornersOf(shown)` gives the four corners for a library that takes those.
6. **Report keys** that went down or up since the last call (`pollEvents()`), as `KeyCode`s, and, where the system says so, each character typed (`KeyChange::typed`), after the key that types it and again while that is held; and close itself when asked to.
7. **Report the mouse and pads** (`controls()`), the mouse in the game's own pixels; a library without them reports nothing.
8. **Say its size** (`fit()`): how many of its pixels show one of the game's now, and start `pictureScale()` at that when it opens.

It may assume:

- positions and sizes are the game's own pixels, and an object's picture changes only with `drawn.visualDirty` or `pictureScale()`;
- a bitmap is red, green, blue, alpha, a byte each, not premultiplied, row by row from the top left;
- every call comes from one thread.

It changes nothing on an object but `drawn.visualDirty`; it draws its texts and shapes into the game's `Resources`, which the engine gives it (`usePictures`). It counts the textures it makes (`texturesMade()`). It may also hand back what it drew (`capture()`), for the test below.

**The window test** (`test_backends.cpp`, hidden: `xgetest "[window]"`) holds every backend built to this list: it opens a 160 by 120 window, draws a bitmap, a rectangle and a circle, a picture turned, one mirrored a line half see-through and a dark that multiplies, reads the pixels back, presses A (xdotool on X, `SendInput` on Windows) and closes. A new backend passes it before it is done.

**Sharp at any size.** Once a window's `fit()` has held still a quarter of a second after a change (`SettledFit`), the engine sets its `pictureScale()`, and text, circles and rectangles are drawn again with that many pixels to each of the game's. While a window is being dragged it stretches what it has. Positions, sizes and touches stay in the game's pixels. Bitmaps and image files keep their own pixels, shown hard edged. SVGs are bitmaps for now, so they stretch.

Design: [backends](../designs/50-backends.md), [the graphics card](../designs/75-the-graphics-card.md), [gui](../designs/53-gui.md).

## Building

```
cmake -B build                      # SFML 3 and Xerces
cmake --build build --parallel
output/Debug/xgecli lilyrun
```

| Target | What |
|---|---|
| `xgelib` | the engine (`xge/lib/`), static by default (`-DXGE_BUILD_SHARED=ON` for shared) |
| `xgecli`, `xgegui` | the programs (`xge/cli/`, `xge/gui/`; the second only when Qt 6 is found) |
| `xgetest` | the tests, with `-DBUILD_TESTING=ON` |
| `xgedata` | copies `games/` beside the programs |

- **Output.** Everything to run lands in `output/<Config>/`: the programs, a copy of `games/` with the schema, and the libraries in `libraries/` (found through a manifest on Windows, a relative run path elsewhere). The folder can be copied anywhere.
- **Dependencies** are found through vcpkg or the system, or fetched and built (`FORCE_LOCAL_<NAME>` forces a fetch). Qt 6 and libxslt are only found, never fetched. Vulkan needs no SDK: its headers and volk are fetched, and volk opens the driver's own library when the window opens.
- **In Visual Studio** every fetched library's projects sit in one solution folder, `CMakeFetchedLibraries`. CMake modules are in `scripts/cmake/`.
- **Warnings** stay at zero under a strict set on GCC, Clang and MSVC (`xge_warnings()`, `platform.cmake`).

### Testing

`-DBUILD_TESTING=ON` builds every backend, and the tests:

| Run | Plays |
|---|---|
| `cd build && ctest -j16` | the ordinary tests, each case its own run. `output/Debug/xgetest` runs them in one, with Catch2's filters: `"[embers]"` |
| `ctest --test-dir build/long -j16` | the long ones, minutes, that the others skip (`[.long]`) |
| `ctest --test-dir build/generated -j16` | every game written out, built, and played by its own tests. A few games are written once more for each search and physics (`web-js: sapper, astar`). `-R "^windows-cpp"` or `-R "^web-js"` for one target; a page is played by Node.js, where it is found |
| `xvfb-run -a output/Debug/xgetest "[window]"` | opens every window backend (no `xvfb-run` on Windows) |

With Visual Studio add `-C Debug`. The long ones are every game:

- on random keys, 20,000 frames from two seeds, and with its file damaged 40 ways;
- by [its own tests](tests.md), on steps of three lengths and from two seeds, and in both kinds of the stepped physics; its demo, on its own steps and on uneven ones; and some played through whole;
- loaded by each XML library and compared, and changed seven ways to hold the light schema checker against Xerces;
- timed: loads, frames, the memory asked for, and the pace by the clock.

**Sanitizers** (GCC and Clang, off unless asked for): `-DXGE_SANITIZE=address` checks memory and undefined behaviour, `-DXGE_SANITIZE=thread` data races. Only the project's own targets are instrumented, unoptimized and without the strict warnings, which would make GCC take minutes to hours a file. Use a build type of its own (`RelWithDebInfo`) so `output/Release` is left alone, and run with `ASAN_OPTIONS=detect_container_overflow=0`, since the fetched libraries are not instrumented.

### Counting the work

`xgecli --measure` [times and counts](programs.md#what-a-frame-takes) in any build. This counts the sums themselves: how many adds, multiplies, divides, square roots, curves (sines, powers) and comparisons of numbers with a fraction each frame of a game takes: what a small machine would feel and a fast PC's clock hides. It needs Clang and LLVM's headers of the same version (`llvm-18-dev`), on Linux or a Mac.

```
cmake -S . -B build/count -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_CXX_COMPILER=clang++ -DCMAKE_C_COMPILER=clang \
	-DXGE_COUNT=ON -DXGE_OUTPUT_ROOT=$PWD/build/count/output
cmake --build build/count --target xgecount
cd games && ../build/count/output/Release/xgecount 1 20 0.0166667 descriptions/volley.xml   # seeds, seconds, step, games; before them `stepped` or `whole` for that physics, `dijkstra`, `astar` or `shared` for that search
```

A game is played as `--playtest` plays it, and its title's frames are left out. A line is the game, the part of the frame, the sum, the frames, then the mean, the middle, the 99th in a hundred and the worst frame. The parts are `moves`, `touches`, `maze`, `rules`, `other`, `computer` (all a computer player tries out) and `game`, which is all but the computer's. The same seed gives the same counts.

The compiler puts the counting in (`scripts/count/pass.cpp`) after it has made the code fast, so what is counted is what is done, and the engine's source holds nothing for it. Which function begins which part is in `scripts/count/parts.h`. Whole numbers are not counted: nearly all of those sums are a container's own.

Design: [build-and-layout](../designs/51-build-and-layout.md).

## Source map

| Part | Files | What |
|---|---|---|
| reading | `load/file.cpp` | a game file loaded with an XML library and checked against its schema, then read (`readGame(filename)`) |
| | `load/xml.cpp` | a checked `<game>` element's tags into a `GameData` (`readGame(root)`) |
| | `xml/text.cpp` | a game file kept exactly as written (`XmlText`), with edits that change only their own characters: xgegui's editing |
| | `load/reading.cpp` | what every reader shares: a child, an attribute, a value, `fail` |
| | `load/merge.cpp` | pieces and `from=` on the XML (`layOut`, `addWaiting`) |
| | `load/expr.cpp` | values, operations, building `Object`s and `State`s; the loading stages in order (`Evaluator::init`) |
| | `load/build.cpp` | one `Object` from its `WrittenObject` (`makeObject`), a step per part: looks, numbers, motion, timers, rules, actions, holder, moves |
| | `load/conditions.cpp` | conditions and their tests, as states, rules and holders use them |
| | `load/places.cpp` | [which things](states.md#which-things): the place tags, and the commands and values that hold them |
| | `load/pictures.cpp` | pictures (`buildPicture`, `drawPicture`), animations, styles and palettes, cell layout |
| | `load/particles.cpp` | each `<particle>`'s numbers worked out |
| | `load/calc.cpp` | a value's text: one number or one name, bound once |
| | `load/tests.cpp`, `engine/testplay.cpp`, `engine/tests.cpp` | a game's [tests](tests.md) read, one played, and a file of them |
| | `engine/played.h`, `playedhere.cpp`, `playedby.cpp`, `partnames.cpp`, `talk.cpp` | the game those tests are played in: the engine's, or [another program](tests.md#played-by-another-program) and the talk with it |
| | `load/check.cpp` | load-time checks of names, and of where commands may go (each verb's places) |
| | `load/xsd.cpp`, `load/spelling.cpp` | the weak validator, and `SchemaGuide` (the schema read as answers for an editor: what an element may hold, the kind of each value); "did you mean" (`didYouMean`, `listOf`) |
| the game | `game/game.cpp` | the interpreter: objects, the state stack, scenes, conditions, resets, paths, spawns, the answers to `FrameRules` |
| | `game/views.*` | where a [view](maps.md#ways-to-show-a-map) puts a place of the map, and which view is shown now |
| | `game/scenes.cpp` | `layOutScenes`, states `from=` others |
| | `game/command.cpp` | written commands into typed `Command`s (`makeCommand`, by the verb), printing them; `operationShape` |
| | `verbs/` | a file per verb: its name, the places it may go, `read`, `make`, `check`, `run`, `hold` and `print`, and the work it does; `verb.h` says what a verb is, `all.cpp` lists them |
| | `game/object.*`, `game/states.*`, `game/data.h`, `game/random.cpp` | the data model; the ways to draw random numbers |
| | `game/name.h`, `game/variables.h`, `game/words.h` | `Name`, a name from a game file held once in the program's `NameStore` (`Name::of`, or a `std::string` made a `Name`) and compared as an id; `Variables`, an object's variables as one short list under `Name`s; `words`, the names the engine gives itself (`turn`, `worth`, `self`), made once |
| | `game/parts.*`, `game/store.h` | every object's handle (`ObjectId`) and the parts it has, a `Store` per kind (`Game::parts()`) |
| | `game/goals.*` | what a game's player wants, read from how it is written: the lives kept, the score raised, the states that lose one (`goalsOf`, `Game::goals()`); `Game::Snapshot`, the whole game kept and put back while a computer tries moves |
| | `game/senses.cpp` | [noticing](states.md#noticing): the test of a `<sight>` and its cone drawn, noises heard, the place kept in mind |
| | `game/cells.*` | maps of cells and board games (`CellMaps`, `Game::cellMaps()`) |
| | `game/asking.*` | a [word entered](input.md#entering-a-word): whose, what each key does to it, the cursor and the engine's own keyboard (`Game::asking()`) |
| | `game/holders.*` | cards in holders and hands (`Holders`, `Game::holders()`) |
| | `game/players.*`, `game/sounds.*` | players as a group taking turns (`Players`); the sounds asked for and looping, which `Engine` plays (`Sounds`) |
| | `game/think.*` | the board-game search (`Thinker`). The game holds one of each of these, and they read it through its public functions |
| the frame | `play/frame.cpp` | `playOneFrame`: the order of a frame and the moving |
| | `play/moves.cpp`, `play/swept.cpp`, `play/steps.cpp`, `play/stepped.cpp`, `play/whole.cpp` | the move, by either of the [two physics](#two-physics) (`play/physics.h`): what they share, the sweep, then the small steps, with fractions and in whole numbers |
| | `play/geometry.cpp`, `play/collision.cpp` | touching (box, circle, swept, pixel walk, `contactOf`) and the verbs' arithmetic |
| | `play/verbs.cpp`, `play/executor.cpp` | what several verbs and the frame do to an object; running a list of commands by their verbs |
| | `play/maze.cpp` | walking a map's tiles |
| | `play/search.cpp` | the shortest way through them, by any of [four searches](#four-searches) |
| | `play/chasing.cpp` | the [ways to chase](commands.md#ways-to-chase), and the map of ways round what is in the way (`OpenGround`) |
| | `play/round.cpp` | the two other ways [round what is in the way](commands.md#round-what-is-in-the-way), corner to corner and through a mesh, and the bend |
| | `play/seeing.cpp` | the [ways to see](states.md#ways-to-see) past walls but the line: the window in tiles, the shadows cast over them, and the jumps (`SightGround`) |
| | `play/light.*` | the picture of a [`<darkness>`](pictures.md#darkness) and the lights in it, by any of its four looks |
| | `play/particles.*`, `game/particles.cpp` | [sparks, smoke and rain](pictures.md#particles), free or by the table; where they come from and what becomes of them |
| | `play/fields.cpp` | a field claimed by drawing lines: its polygons and picture, its riders, closing a line |
| | `play/bodies.*`, `play/solver.*`, `play/solvers/` | [what stacks, topples and hangs](bodies.md): objects as solids and ties as bonds, and [what plays them](#bodies-by-a-library) |
| | `play/nearby.*` | [what is near](#what-is-near) enough to be looked at |
| | `play/ripple.*` | a formation that goes [one at a time](collisions.md#lockstep) |
| | `play/sums.*` | a game's [`<sums>`](format.md#sums): the table of directions, the rough distance, the ways to add up a pull, whole pixels |
| | `play/ticks.*` | a game's [`<time>`](format.md#time), and the time handed out in ticks |
| | `play/numbers.h` | the one-number operations of a value (`sign`, `sine`, `cosine`) |
| pictures | `picture/bitmap.cpp`, `outline.cpp`, `svg.cpp`, `image.cpp`, `font.cpp`, `page.cpp`, `color.cpp` | pixels, flips and turns, and what of a turned drawing is at one pixel (`TurnedDrawing`); a tile of a [wall](pictures.md#outlines), by the ones beside it (`game/outlines.cpp` finds those); SVG with lunasvg; picture sheets cut and shrunk (`<pictures>`); text, and the engine's two fonts (`picture/fonts/`, put into the programs by the build); colour names |
| resources | `engine/resources.cpp` | `Resources`, one a game (in its `Evaluator`, `Game::resources()`): every picture loaded or made, held once and named by a `PictureId`, which objects hold; each sound's samples, shared by sounds that sound the same and handed to the audio library (`Audio::load`); a sheet's picture while the game loads |
| | `engine/ahead.cpp`, `engine/workers.*` | the computer that looks ahead (`Engine::Ahead`): plans of held keys tried on a snapshot of the game, the best kept; each round's tries on `Workers`, threads kept for the game, each with its own copy (`Game::makeCopy`) |
| packages | `engine/package.cpp`, `load/pack.cpp` | any file read, on the disk or in a `.xge` (`wholeFile`); a game packed into one (`packGame`) |
| watching a game | `game/event.h`, `game/warning.cpp` | what a game tells its listeners as it plays (`Game::tellTo`): a topic, what was done, to whom, from which line of the file; and the one way a warning goes (`warn`) |
| | `engine/log.cpp`, `engine/coverage.cpp` | two listeners: [the log](programs.md#the-log), and what came up of all the file says |
| | `engine/unseen.cpp`, `engine/playtest.cpp` | a game played with no window (`Unseen`), as `--frames`, the tests and the demos play it; [the playtest](programs.md#the-playtest-report) |
| | `engine/work.cpp` | [what a frame takes](programs.md#what-a-frame-takes): a stage is timed while a `Timed` lives, a deed counted by `countWork`, for the thread an engine measures (`Engine::measure`) |
| loop and libraries | `engine/engine.cpp`, `backends.cpp`, `libraries.cpp`, `keys.cpp`, `folder.cpp` | the loop (`run()`: `input()`, `update()`, `render()`), choosing libraries, the libraries built in with their versions, key names, the games folder, `findSchema` and files replaced whole (`replaceFile`) |
| | `load/steps.h`, `engine/memory.cpp` | how long each step of a load took (`StepClock`, `Game::loadSteps()`); the memory the program holds (`memoryInUse`) |
| | `window/*`, `audio/*`, `xml/*` | each kind's interface and factory, a file per library; `window/painter.cpp` draws frames [by the engine's own ways](format.md#screen), `window/view.cpp` a whole frame, with a map's things where its [view](maps.md#ways-to-show-a-map) puts them, `window/picture.cpp` one frame into an image (`--picture`); `audio/sound.cpp` is the synthesizer, `audio/voice.cpp` the waves of a game's own, `audio/file.cpp` reads a recording (.wav, .mp3, .ogg) |
| programs | `xge/cli/source/` | `cli.cpp` (options, finding the game), `report.cpp` (what it prints of a game), `allocations.cpp` (counting what is asked for), `demos.cpp` (`--make-demo`), `generate.cpp` (`--generate`), `main.cpp` |
| | `xge/gui/source/` | `main_window`, `game_session`, `game_stage`, `game_view`, `qt_window`, `key_queue`, `options_dialog`, `session_options`, `app_settings` (`xgegui.ini`), `inspector`, `cost_view`, `theme`, `help_menu` (Help and About) |
| generators | `games/generators/` | a folder per target, each with a `generate.xsl` and a file per word, and `words/`, what the targets share ([how a target is made](programs.md#how-a-target-is-made)) |
| tests | `games/tests/` | [the games' own](tests.md), a file per game |
| | `xge/tests/engine/` | the engine's, one `test_<topic>.cpp` per area. `test_vocabulary.cpp`: every schema word is used by a game and in the docs. `test_names.cpp`: names that match nothing |
| | `xge/tests/games/` | the computer's play, seen in some shipped games |
| | `xge/tests/long/` | the long runs |
| | `xge/tests/written/` | what a written program or page is like inside, and 17 small games made only for the generators (`descriptions/`, their tests in `tests/`) |
| | `xge/tests/helpers/` | what they share: `played.h`, `fleet_fixture.h` (a frozen fleet shooter), `scratch.h` (a scratch name per run), `test_main.cpp` |
