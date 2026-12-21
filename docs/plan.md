# Plan

What is next, and nothing else. This is the only list of work in the repository: the design files say why, and point here for what is open. The ordered tasks come first, each written to be picked up cold: what to do, why, which files, what "done" is, and how to check it. Under them is the backlog, which is not ordered and not decided.

- **Working a task:** do its steps in order, one commit each, and tick the step's box in that commit. When every box is ticked, delete the task from this file and from [the order](#order-of-work). Anything it leaves open goes in [the backlog](#backlog).
- **Why something was decided** is in [the design files](designs/00-designs.md), not here.
- **When the plan and the code disagree, the code wins.** Check that a file or function still exists before changing it, and correct this file.

## Where things stand

- **79 games** in `games/descriptions/`, every one an original: arcade, grid puzzles, tables and tracks, boards and cards ([the shipped games](reference/games.md)). Every game from a commercial original was replaced (G1, done).
- **Generators: none.** The four there were are [retired](#retired); `windows-cpp` and `web-js` start again by the words ([W1](#w1-writing-out-by-the-words)).
- **Engine:** delta time, the C++ review, verbs a file each, parts in stores, windows on SFML, SDL2, raylib, GLFW, OpenGL, Vulkan, Win32 and Direct3D 9 to 12: all done. Sounds play from WAV, MP3 and Ogg files as well as synth.
- **Computer players** are named `<computer>`s in the game file: boards by a search over weighted measures, cards and dice by rules of thumb or written `<rules>`, and any game's player by looking ahead (`xgecli --computer`, `--make-demo`). Every arcade game ships a demo.
- **Cards:** every card game's rules are written; `<undo />` takes back a move in any game played by steps (Crates, Klondike).
- **xgegui** does what `xgecli` does, and its File tab edits the game file as written.
- **Version 1 is non-scrolling games.** A camera is [version 2](#a-camera-and-scrolling).

## Order of work

One task at a time, top to bottom, toward 1.0 as [the vision](designs/01-vision.md#version-1) defines it. Done and deleted, in git's history: V1 (what version 1 is), V2 (the vocabulary before it freezes), V4 (the missing genres), C1 and C2 (computer players), V5 (attract mode), V6 (the first-game guide), X1 (xgegui catching up). What they left open is in [the backlog](#backlog).

| Task | What | Size |
|---|---|---|
| [V3](#v3-a-language-version-on-every-game) | A language version on every game, and the first upgrade stylesheet: on hold, the author is not sure about versions yet | M |
| [V7](#v7-the-release) | The release: suites green, master, a tag | S |
| [W1](#w1-writing-out-by-the-words) | `windows-cpp` and `web-js` written anew: a game from its words, not by recognising its kind | L, in steps |

## Rules for every task

The rules for any change are in [AGENTS.md](../AGENTS.md), and what a language change must touch is in [the agent notes](agents/readme.md#changing-the-language). On top of those:

- Work is on a branch off `working`, merged when a step's checks pass.
- Each step leaves the tests green. If a step cannot, it is too big: split it, and write the smaller steps into this file first.
- One game is moved first as the proof, then the rest in groups of about ten, running that group's tests after each.
- When a word is removed, the reader must refuse it with a message that names the new form, and a test must hold that message.
- **A step is one commit.** Its **Check** is on top of `ctest` passing with zero warnings.
- **Sizes:** **S** under two hours, **M** half a day, **L** more than a day (split before starting). **A step marked "the author" stops for the author.**

## Tasks

### V3. A language version on every game

- **Why.** The author's long-term goal, held until the language settled: a file says which version it was written for, and each breaking change ships a stylesheet that upgrades older files ([vision](designs/01-vision.md)).
- **On hold.** The author is not sure about version numbers yet. All three steps below were built in commit `63b6b9b` (`version="1"` on every game, the loader refusing a newer file, `xgecli --upgrade` running `games/upgrades/1.xsl` with each file kept byte for byte, docs and tests) and reverted without being taken in. `git cherry-pick 63b6b9b` brings it back if the author decides for it.
- **Steps.**
  - [ ] **1. The attribute (S).** `<game version="1">`, a whole number (an attribute: it picks something). Every shipped game gets it; a file without it is read as version 1 until 1.0 ships, then refused with a message. **Check:** a test loads a file with and without it.
  - [ ] **2. The upgrade path (M).** `games/upgrades/` holds one stylesheet per version step; `xgecli <game> --upgrade` runs those from the file's version to the current one and writes the result. The first is an identity from 0 to 1 that adds the attribute. **Check:** a test upgrades a copy of a game without the attribute and loads it.
  - [ ] **3. Docs (S).** [The game file](reference/format.md), [programs](reference/programs.md), [file-format](designs/02-file-format.md).

### V7. The release

- **Steps.**
  - [ ] **1. Suites green (S).** `ctest` and `build/long` both pass on Linux; the author runs them on Windows with MSVC. Flaky tests fixed or written down here.
  - [x] **2. Zero warnings in a Release build (S).** GCC 13's `-Wnull-dereference` follows paths only when it optimises, so Release showed what Debug and MSVC never do: a `PictureId` read through `get()`'s `nullptr` branch (its `*` and `->` now read the picture straight), and tests reading `clocksOf`/`mazeOf` (pointers, maybe none) with no check. A clean Release build of everything gives none.
  - [ ] **3. The author: master and a tag.** `working` fast-forwarded into `master` (the author runs `git fetch origin && git push origin origin/working:master`), tagged `v1.0`, with release notes from the readme.

### W1. Writing out by the words

- **Why.** The first `windows-cpp` and `web-js` drifted from what the author meant. They grew to about 40 stylesheets each (some 28,600 lines and 20,700), many named after a kind of game (`chases`, `swarms`, `dice`, `flippers`), each recognising a shape an earlier game had and writing code for that shape. So a game made only of words the engine knows still could not be written out, and coverage grew a game at a time, not a word at a time. The author retired them, with the engine-copying targets, and starts both again ([retired](#retired)).
- **What the author meant** (2026-12-17): no engine abstractions carried into a written game just because they came from the engine (its `Object`, frame layers, a runtime wrapping everything). But the same verbs, done right, are a good way to write the games. Writing a game out on any platform should be mostly defining its objects and things, then using the same verbs as plain code, not wrapped in the engine.
- **So:** a word written out is a small plain piece of code of its own (a `walk()` and `hunt()` for `<maze>`, an `if` that kills a tile for `<die>` on a touch), written into a program only when the game uses that word. The objects stay the game's own records with the file's names. A game made of words the target knows writes out with no new template.
- **Steps.**
  - [ ] **1. The smallest game (S).** `windows-cpp` writes `volley_min` by its words, and a test builds it and checks what it does. The author reads it and says whether that is the shape.
  - [ ] **2. The words (L, in steps).** A word at a time, the games whose words are all written coming along with them; `web-js` the same pieces in JavaScript.
  - [ ] **3. The rest (M).** What still cannot be written out is written down here.
- **Check:** each written game built with zero warnings and checked by a test; the stylesheets stay a file per word.

### Retired

Taken out whole, kept in git. Each is restored by checking its files out of the commit named.

- **The four generators** (the author, 2026-12-20). `engine-cpp` (the engine copied in with the game as a tree of C++ data) and `web-asm` (the same built by Emscripten into one page) were not needed; `windows-cpp` and `web-js` wrote a game by its shape (W1). Commit `6a10508` holds them, renamed, under `games/generators/deprecated/`: `windows-engine`, `web-asm`, `windows-cpp-shape` and `web-js-shape`, with their tests (`xge/tests/generated/`, `xge/tests/written/`, `test_generate.cpp`), `xgetest-generated` and `ctest --test-dir build/generated` (`scripts/cmake/tests.cmake`, `build_generated.cmake`), the page's window and sound (`window/web`, `audio/web`) and the game as C++ data (`xml/tree`). `git checkout 6a10508 -- <path>` brings a part back.

## Long term

### A camera and scrolling

- **Version 2, on hold by the author's choice** ([ideas](designs/57-ideas.md)).
- Positions, screen edges and collisions all assume the window is the world, so the design is worth writing before much more code leans on that.

## Backlog

Not ordered and not decided. Each item points at the design file that holds the reasoning. An item becomes a task above when it is chosen; one that would change the shape of files is settled before 1.0, when the words freeze.

### Classes of game

| Listed | View |
|---|---|
| **Moves as timelines** (key sequences, blocking, hit-stun, rounds) | Animations that run once and a hitbox per frame are built; `sparring` proves them. Stop before combos |
| **Lookahead for action games' computers** ([computer players](designs/18-computer-players.md)) | Built for a player (C2: Brickbat, `--make-demo`); arcade enemies keep their steering verbs |
| **A deck of single cards**, each its own picture and numbers ([cards](designs/27-cards.md)) | Wait until a game cannot be written without it |
| **Typed text, a word as data** (word games, initials beyond `<letter>`) | Small genre, large addition: version 2 unless the author says otherwise |
| **Team sports, management games** (number entry and report screens) | Not surveyed in depth |

### Language and engine

- **Win and lose as built-in words** (the author: wait). The shipped games share a title, play, over wrapper for convenience; it is not part of every game, so it may never need words of its own.
- **Conditions** ([states-and-conditions](designs/07-states-and-conditions.md)): object-level conditions; a total or distance inside a value; comparing each object of a class with its own other variable; all players' scores at once; place numbers in a best table; a settings vocabulary; "no legal move" as a loss in action games.
- **Computer players** ([computer players](designs/18-computer-players.md)): the searched games written out; more to `<knows>` (suits a player is out of, cards passed) when a game needs it; a round of looking-ahead tries run while the last pace plays (the game now waits for them, a hitch a person may feel); a hint in the strategy for points further off than two seconds (Lily Run, Hedgehop, Comet Run) and what a good move is in a puzzle (Capsules); a title key to watch the computer play.
- **Demos** ([states-and-conditions](designs/07-states-and-conditions.md), [time](designs/29-time.md)): a demo recorded by hand (`--record`) where the author wants a better one than the computer's; recording the mouse and pads; following game-level `<random>`s; noticing an older recording; a demo driving the step itself so it replays exactly at any rate; whether a window with no `<framerate>` follows the screen.
- **Spawning and timers** ([pools-and-enemies](designs/10-pools-and-enemies.md)): only the front one of a column firing; timers whose numbers follow variables; a `<send>` after a `<spawn>` in one list ([lists](designs/15-lists.md)).
- **Scenes** ([scenes](designs/12-scenes.md)): drawing `<random>`s again on entering; maps of many screens (Robot Halls' larger grid of rooms); who entered and from which side; taking a copied condition or timer away.
- **Pieces** ([pieces](designs/13-pieces.md)): placing a waiting piece other than beside its spawner; a map's pieces taken from the pieces one by one; changing a numbered member (`rocks.2`) without naming it.
- **Steering** ([chase-and-paths](designs/24-chase-and-paths.md)): leading a target, curved path legs.
- **Platforms** ([platforming](designs/23-platforming.md)): air control; Scaffold's tyres choosing ladders by where the builder is, not by luck.
- **Cells** ([groups](designs/06-groups.md#cells)): gliding between cells; Quadfall hold, lock delay, drop shadow, row scoring; Bead Drop chain scoring.
- **Cell puzzles** ([cell-puzzles](designs/28-cell-puzzles.md)): more rooms for Crates and a best per room.
- **Board games** ([board-games](designs/26-board-games.md)): draws by repetition or forty quiet moves; Backgammon's computer doubling and looking a roll deeper; Halma.
- **Cards** ([cards](designs/27-cards.md)): `<picked>` and `<starts>` in more forms; a trick following any variable; named values in rows; a held `<send>` checked at load. Dropped by the author as other forms of a game, not missing rules: Blackjack's shoe; Hold'em with more players, side pots or no limit; Hearts' passing all at once; TriPeaks and Golf (new games, not rules).
- **Rewind** (the author): play run backward a step at a time, beside `<undo />`. `<undo />` keeps a step for each press that changed the game (only the objects that changed, a few kilobytes a move); a rewind needs a step for every frame of an action game, so it wants a cheaper record (changes only, a ring of the last seconds) and a word for how far back.
- **Pictures** ([pictures](designs/30-pictures.md), [animation-and-looks](designs/31-animation-and-looks.md)): decals, a hole the shape of a bitmap, pixels turned with a picture for touching.
- **Sound** ([sound](designs/33-sound.md)): the rest of an envelope (attack, sustain, release) and a curved decay; stereo (a mono sound the same on both sides); silencing a state's music while current; the faint pulse where a loop meets its start.
- **Verbs** ([verbs](designs/14-verbs.md)): a verb added in one place: its structs in its own header, one list building both variants and the table.
- **Generating** ([generator](designs/40-generator.md), [writing-out](designs/41-writing-out.md)): what a target must write for each word ([W1](#w1-writing-out-by-the-words)); another target is a port of the runtime, not a generator ([ideas](designs/57-ideas.md)).
- **Collisions** ([collisions-open](designs/21-collisions-open.md)): a spatial broad phase for thousands of objects; a "while touching" condition.

### The games

- Void Drift: the hunters' shots cracking shards. Touchdown: a hard landing that costs less than a wreck.
- Crumbs: the later levels' schedules, other treats. Three Keys: a thief that moves things, a third troll, more rooms. Mossworm: more creatures in the bed.
- Pinball at 10 frames a second (the author): once a flipper went on turning on the game over screen (not seen again; the ball now settles).

### The project

- **The reference's word list generated from the schema** (`docs/reference/words.md`). Held by the author: the word index in `docs/readme.md` stays hand made, with its groups, for now.

### Code

- **Controllers** (the author's idea): [seats](reference/input.md#seats) are built; a person or the computer plays each. Left: a demo driving the step itself (see Demos above).
- **xgegui's File tab:** a value over several lines has no editor; the Live tab's own editors could go once File covers them.
- **xgegui's Qt window on Windows** (the author): slow and uneven on some games, docked more than popped out, while SFML2 and SDL2 play them smoothly. xgegui now shows step, draw and paint times under the frame rate: the author's Windows numbers say where it goes.
- **A replayed demo can be off by a hair:** Baseline's, recorded on seed 1 with F11 among the random keys, came back 0.0000001 px from the recording (`demos` long test, which now leaves F11 out). The replay is meant to be exact on its own steps.

## Waiting for a look on Windows

What only eyes, ears or MSVC can check. Whoever lands a change that needs one adds its line; the author deletes it once seen.

- **Backgammon:** the stacks read well, the cursor frames a point, and a hit checker shows on the bar; the computer's turn is easy to follow.
- **Five Dice:** the dice read well at their size, kept dice turn gold, the card's offers are easy to follow, and the two columns and the computer's turn read well.
- **Demos:** a title left ten seconds plays its game like a person would, in a window, and any key brings the title back.
- **Cannon Hill and Putt Park:** a cannon sits still on its hill (it rests within a quarter pixel) and drops into a crater dug under it; the computer (title 1) lands near you in still air and misses by the wind; Putt Park's cup feels fair, a firm putt running across it.
- **Klondike, Gin and Spades:** draw one shows one card and draw three three, U takes back a whole move, the automatic finish is easy to follow; a knock in Gin counts the cards laid off; a Spades computer that bids nil keeps out of tricks.
- **Computer pacing:** Five Dice's computer (a 0.8 s beat between keys, 0.25 s down the card) and Hold'em's (0.9 s) feel like a person playing.
- **F11 on each window library:** the whole screen and back, the game fitted with bars, the mouse still right, on SFML, SDL2, raylib, OpenGL, Vulkan, the four Direct3Ds (Win32's part written blind), and xgegui. Under Xvfb only SFML could be seen to change.
- **The schema's documentation in an editor, not urgent:** hovering a tag in VS Code with the XML extension shows its sentence.

## Known untested

- Sanitizers: the whole of `xgetest` is clean under `-DXGE_SANITIZE=address`, as are its hidden long tests' random keys and damaged files; the board-game search on its own thread is clean under `-DXGE_SANITIZE=thread`. `xgegui` played and quit ten games under `address` with nothing of ours found (one leak inside the system's D-Bus library); its File tab's editing has not been run under one.
- MSVC is checked by hand, not automatically; older versions are untested.
- A default build (no options) and one with only `-DXGE_WITH_OPENGL=ON` have no automatic check ([build-and-layout](designs/51-build-and-layout.md)); both built clean by hand after the default one was found not to link (SFML's audio carries its own MP3 decoder).
- Agents build in a Linux sandbox and cannot watch or listen, so how a game feels and sounds is unchecked.
