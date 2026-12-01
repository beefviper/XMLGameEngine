# Generating a program

**Status:** Built: `xgecli --generate engine-cpp` covers every game, and `web-asm` builds the same into one web page; `windows-cpp` and `web-js` write `volley_min`, `volley`, `brickbat`, `cometrun`, `embers`, `hedgehop`, `lilyrun`, `prismfall`, `snake`, `crates`, `doubles`, `minefield`, `subhunt`, `mossworm`, `junkstorm`, `nightwings` and `rockfall` as a person would, in C++ and in JavaScript. XSLT writes the game file out as a tree of C++ data, and the program reads it with the engine's own reader and plays it with the engine's own code on SFML. A test plays each generated game beside the engine's. Reference: [programs](../reference/programs.md#generating-a-program).

## What we looked for

The format was chosen partly so a game could be transformed with XML's own tools: XSD to check it, XSLT to turn it into a program of its own. The rule set later: **a generated game must play exactly as xgecli and xgegui play it**, using the same code for the frame, physics, collisions, keys and sound, differing only in having no XML library and no choice of libraries. And it stays XSLT.

## What we looked at

| Option | Verdict |
|---|---|
| G1. XSLT writes the rules out as C++ statements | Readable, but every verb and the frame order written a second time. Built first, drifted, replaced |
| G2. Embed the XML and link the whole engine | Plays the same, but is the engine with one game, and no transform at all |
| G3. C++ writes the engine's data, runtime copied in | Plays the same, but no XSLT. Built and replaced the same day |
| G4. XSLT writes the engine's data, runtime copied in | A second reader, in XSLT, kept honest by a test against `readGame`. Built and kept until the second reader cost more than it gave |
| **G6. XSLT writes the file as a tree, the engine's reader reads it** | Chosen. One reader; the program carries it and reads its tree at start |
| G5. xgecli dumps XML, XSLT templates it into C++ | Uses the tool without the point of it |

## How it runs

- xgecli first loads the game as it would to play it, so a broken game never reaches the stylesheets. Then the target's `prepare.xsl`, when it has one, reshapes the game (the readable targets make groups in groups plain), `generate.xsl` runs on that with libxslt, and xgecli copies what it lists.
- **`tree.xsl`** writes `source/<game>.cpp`: every element a `TreeElement` (`xml/tree.h`) with its name, attributes, trimmed text and children, each list a static array. `viewOfTree` shows it as an `XmlNode`, and `readGame` (`load/xml.cpp`) reads it as it reads a file: pieces, `from=` and pictures are worked out there.
- **`program.xsl`** writes `main.cpp`, `CMakeLists.txt` and a readme; **`engine.xml`** lists the engine files copied byte for byte from `xge/lib/`, the reader among them (none of the XML libraries, other backends or factories).
- **Why it plays the same:** the reader is the engine's, and after it everything is the same code. `xgetest-generated` plays both for 900 frames with the same keys and seed, comparing every object each frame.
- **Lines are 0** in the tree: XSLT 1.0 cannot say a node's line, and the file was checked before it was written out, so the reader never has a fault to place.
- **The second reader it replaced** (`data.xsl` writing a line of C++ per tag, `merge.xsl`, `game_parts.h`, about 6,000 lines with its test) had to change with every field `load/xml.cpp` gained. It went once `windows-cpp` took over being the readable target.

## What G1 taught

The first target wrote each game as a program a person might write (Volley about 480 lines). Its verbs moved into the engine's `play/geometry.cpp` and the sweep was shared, but differences remained (thrust applied as the key was read, members never touching each other). **A copy of the engine's behaviour, however carefully kept, drifts.** So the stylesheets write only what the file says.

## A readable game on the shared frame, then on its own

- The first aim: a generated game that reads like a program written for it and plays exactly the same by calling the engine's code for the work.
- **Built and kept for the engine:** the frame order moved out of `Game` into `play/frame.cpp` (`playOneFrame` asks a `FrameRules` what the game says), and the verbs into `play/verbs.cpp`.
- **Tried for `windows-cpp`:** `volley_min` and then `volley` by hand on that frame, matching the engine every frame (`volley` about 530 lines). The author read it and turned it down: too much engine in it. A stand-alone game should not mention the engine at all, nor carry its verbs, `Object` and layers; it needs a few SFML shapes, simple collision and generated sounds, and should do the same things, not the same sums. Writing it found an engine fault: a move in a `<condition>` of an action was never let go.
- **Now:** the written games stand alone, linked to SFML only. Nothing generated is kept in the repository: `ctest --test-dir build/generated` writes each into `output/<config>/generated/<generator>/<game>/` and builds it at full warnings (the author: only what is part of the project belongs in the repository). `volley` is about 390 lines of rules and 230 of window: screens, text, square-wave tones, a computer player and kept choices, `tuffy.ttf` beside it.
- **How `windows-cpp` writes:** the game's numbers become constants in the header, each object a `Thing` (position, velocity, size) named as in the file, and an object that starts again (a `<reset />`, its own variables) a start function whose locals are its variables, a `<random>` drawn anew each time. `key()` only notes which keys are down; `frame(elapsed)` is the keys held (a `<move>` per held key), every thing moving by its velocity times the seconds passed (`main` measures them, as the engine does), the edges (an `if` per edge, or one when the rule does the same at each; a group a loop over its members) and the meetings (`touching()`, then the verbs). Small functions (`sine`, `sign`, `touching`, `deflect`) are written in only when used. Each verb is a file in `verbs/` with a template per place it can stand (`held`, `edge`, `touch`), so a new verb is a new file.
- **With `volley`:** the parts are sorted once (`kinds.xsl`, shared with `web-js`) by what the code needs, not by the file's nesting: things (what moves, meets or counts), words and still pictures (only `main.cpp` draws them), records (an object with live variables or more than one look gets a struct, `Computer` with its `Look` enum), and each variable a constant, a start value or a member. States become a `Screen` stack, a `drawX` each in `main.cpp`, a state's held seat filled by `computerHolds()` while nobody has it; sounds a `Sound` enum `main.cpp` plays as square waves; a kept object's parts a text file read at start and written on a new game. A value is bracketed only where its precedence needs it.
- **How it is checked:** what it does, not every frame. A game's checks are a function template in `xge/tests/written/<game>.h`, run on freshly generated code in `xgetest-generated`; `test_generate.cpp` checks lines of each, that nothing in it names the engine, and that no parameter or local shares a constant's name. A stylesheet change no longer shows as a diff of the code it writes.
- **It taught:** values were the hard part while it matched the engine: the old expression library regrouped constants, and the order of random draws had to match. Standing alone, a value is written as the file nests it and the game draws its own random numbers.

## Where it goes next (chosen by the author)

- **The point of a description is to free a game from its platform,** so a target should write the game itself, standing alone, in that platform's own terms: a program that reads as if someone wrote it by hand over a weekend.
- `engine-cpp` (once called `windows-cpp`) stays as the exact target that covers every game, and gets no new design work: it is the engine copied over with the game's data in it.
- `windows-cpp` is the name for the new one: a generic, single-purpose looking Windows program on SFML, as the author put it. It grows beside `engine-cpp` game by game, checked by what each game does ([plan](../plan.md#a5-a-game-written-out-as-if-by-hand)). This is G1 again, now on purpose: the written game is its own code, and `engine-cpp` remains the exact copy.
- Since nobody reads `engine-cpp`'s game, it became the file as a tree for the engine's own reader (G6), first turned down as further from a game anyone could read.

## A web page

- **Wanted:** a game as one HTML file that plays when dropped into a browser, from the disk, with nothing beside it.
- **Looked at:** a JavaScript game written per game by XSLT (`windows-cpp` again, in another language: Volley only for a long time); the engine ported to JavaScript (a second engine, which drifts as G1 did); **the engine itself compiled to WebAssembly** with Emscripten.
- **Chosen:** the last. `web-asm` is `engine-cpp` with two new backends, so it covers every game the engine does and plays as `xgecli` does. Its stylesheets add only `main.cpp`, the page and the build; the tree is `engine-cpp`'s.
- **The backends are thin** because the engine draws every picture: `window/web` hands each bitmap to a canvas of its own on the page and draws it on the game's canvas, and `audio/web` hands each sound's samples to a Web Audio buffer. They compile only under Emscripten, so the native build leaves them out.
- **One file:** `-sSINGLE_FILE` puts the WebAssembly in the page, and the assets go into Emscripten's in-memory files. A browser forbids loading anything else from a page opened from the disk, so a page that fetched its parts would not play by double-click.
- **The browser's loop:** a frame runs each time the browser draws, at most `<framerate>` a second. The computer's thinking, on a thread of its own in a window, is done in the frame instead (the page has no threads), so a deep search holds the picture until it is done.
- **Then the readable one too:** `web-asm`'s page is about 5 MB, nearly all WebAssembly. The author wanted a page a person can read as well, so `web-js` is the first option above after all, beside `web-asm` rather than in its place: `windows-cpp`'s shape in JavaScript, one page with no build. It shares `windows-cpp`'s `covers.xsl`, so the two readable targets grow together; its own verb files say how each verb is written and where it may stand.

## Open

- Other targets (another language, an 8-bit machine) need the runtime in that language: a port, not a generator. The web page escapes this only because C++ compiles to WebAssembly.
- Built with GCC and Clang on Linux, and MSVC at `/W4`, each game by its own `engine-cpp build: <game>` test in `build/generated`.
- Not yet in `windows-cpp`: a `<move>` for something with its own `<velocity>`, a touch rule on a group of members, and a grid's own rule other than one that ends in `<die />` or goes by its looks. The next game's list is the next step's to-do.
- **A map of cells is its rows of letters and a list a kind.** Snake's field keeps its map as drawn (`fieldMap`); `startField()` reads it into a list of spots a kind of piece, and the piece that goes is a record stepping a cell every `1 / speed` seconds (`cells.xsl`). A step into a taken cell runs both sides' rules and is refused unless they took the piece away, as the engine does.
- **Rooms are rows in the scenes' table, and undo is a copy.** A map whose rows each scene gives (Crates' board and floor) keeps them in the `Room` table and reads `room().board` as the room starts. A list whose pieces have looks or numbers is a list of records (`Crate`); a piece that steps a cell a press says whether it went (`stepWorker`), and shoving runs both sides' rules as the engine does. `<undo />` keeps a `Moment` (the played screen's numbers and the pieces that move) before each press, and only when a piece moved.
- **A slide is one function.** `<slide>` with its list's `<merge>` rule is written as `slideTiles(way)`: sort the nearest that way first, step each as far as it goes, take in an equal one met once a slide, and say whether any moved. The engine's general step-and-touch is not copied; the checks hold the two to the same play.
- **A grid that marches is one list stepping together.** Prism Fall's lattice keeps one clock (`shardTime`) and steps every cell on each `pace.beat`, a picture and a sound a step; at a side the whole list turns. Its rows by number are tables (`rowLooks[row]`), its timers a countdown a cell.
- **Groups in groups are made plain first.** Lily Run's river holds logs and lily pads, each holding its kinds. Rather than teach every template a third level, `prepare.xsl` (shared by both readable targets) dissolves a holder group into its groups and a middle group into its kinds, each taking what it left out from the group it leaves; the rest of the target then sees grids of kinds, as before.
- **A grid is a list.** A group of rows and columns whose cells meet something (Brickbat's wall) is a `std::vector` of a record, built by a start function a kind (a subgroup) at a time, with the kind's look, numbers and sound in each cell; rows that move each take their speed from a table (Comet Run's comets). A group of members that meets things is a loop over them, each going back to a `start` kept in its record. It is found from use (`kinds.xsl`, `$grids`), as the things are; a group of words in rows is drawn a row at a time, each measured. The page writes the same with an array, its script a module so that a name such as `top` stays the game's and not the browser's.
- **Scenes are a table.** Scenes that each say the same numbers (Embers' waves) are rows of one record (`Wave`), the game keeps which it is at and reads `wave().pace`; starting one starts the pieces it takes. Their conditions are merged by name down the `from=` chain, and runs of scenes whose tests come out the same share one test (`waveAt < 7`). What a thing fires is a list of its own (`embers`), a timer a countdown in its owner's record.
- `web-js` has no play checks of its own: its page is held to a few lines by `test_generate.cpp`, and played by hand in a browser.
- What made each game easy or hard to write out, and suggestions for the language, are kept in [writing-out](41-writing-out.md).
- `windows-cpp` and `web-js` write seventeen games so far (`volley_min.xml`, `volley.xml`, `brickbat.xml`, `cometrun.xml`, `embers.xml`, `hedgehop.xml`, `lilyrun.xml`, `prismfall.xml`, `snake.xml`, `crates.xml`, `doubles.xml`, `minefield.xml`, `subhunt.xml`, `mossworm.xml`, `junkstorm.xml`, `nightwings.xml`, `rockfall.xml`). For any other it lists every part it has no words for and writes nothing: what it covers is said as match patterns in `covers.xsl` and in each verb's file, so a new verb says where it may stand beside how it is written. The list doubles as the to-do for the next game.
