# Plan

What is next, and nothing else. This is the only list of work in the repository: the design files say why, and point here for what is open. The ordered tasks come first, each written to be picked up cold: what to do, why, which files, what "done" is, and how to check it. Under them is the backlog, which is not ordered and not decided.

- **Working a task:** do its steps in order, one commit each, and tick the step's box in that commit. When every box is ticked, delete the task from this file and from [the order](#order-of-work). Anything it leaves open goes in [the backlog](#backlog).
- **Why something was decided** is in [the design files](designs/00-designs.md), not here.
- **When the plan and the code disagree, the code wins.** Check that a file or function still exists before changing it, and correct this file.

## Where things stand

- **79 games** in `games/descriptions/`, every one an original: arcade, grid puzzles, tables and tracks, boards and cards ([the shipped games](reference/games.md)). Every game from a commercial original was replaced (G1, done).
- **Generators:** `engine-cpp` and `web-asm` write every game; `windows-cpp` and `web-js` write 43 of them as plain code (A5, done to its scope: cards, the searched board games and the larger cell puzzles stay on `engine-cpp`, [generator](designs/40-generator.md)).
- **Engine:** delta time, the C++ review, verbs a file each, parts in stores, windows on SFML, SDL2, raylib, GLFW, OpenGL, Vulkan, Win32 and Direct3D 9 to 12: all done.
- **Version 1 is non-scrolling games.** A camera is [version 2](#a-camera-and-scrolling).

## Order of work

One task at a time, top to bottom, toward 1.0 as [the vision](designs/01-vision.md#version-1) defines it (V1, done). [F9](#f9-sound-files) waits on the author and can be done at any point.

| Task | What | Size |
|---|---|---|
| [V2](#v2-the-vocabulary-before-it-freezes) | The vocabulary before it freezes: unused words, file-shape changes | M |
| [V3](#v3-a-language-version-on-every-game) | A language version on every game, and the first upgrade stylesheet: on hold, the author is not sure about versions yet | M |
| [V4](#v4-the-genres-still-missing) | The genres version 1 still misses, a new original game each | L, in steps |
| [C1](#c1-computer-players-described-in-the-file) | Computer players described in the file: done, steps 1 to 5 | L, done |
| [C2](#c2-a-computer-that-plays-any-game) | A computer that plays any game, as opponent or main player, for tests and demos: done, steps 1 to 3 | L, done |
| [V5](#v5-attract-mode-in-the-shipped-games) | Attract mode in the shipped games: done | M, done |
| [V6](#v6-a-first-game-guide) | A guide that walks through writing a first game: done | M, done |
| [V7](#v7-the-release) | The release: suites green, master, a tag | S |
| [X1](#x1-xgegui-catches-up) | xgegui does what xgecli does, and helps write a game; the author picks which steps | M, in steps |
| [W1](#w1-writing-out-by-the-words) | The readable generators write a game from its words, not by recognising its kind; the author picks when | L, in steps |

## Rules for every task

The rules for any change are in [AGENTS.md](../AGENTS.md), and what a language change must touch is in [the agent notes](agents/readme.md#changing-the-language). On top of those:

- Work is on a branch off `working`, merged when a step's checks pass.
- Each step leaves the tests green. If a step cannot, it is too big: split it, and write the smaller steps into this file first.
- One game is moved first as the proof, then the rest in groups of about ten, running that group's tests after each.
- When a word is removed, the reader must refuse it with a message that names the new form, and a test must hold that message.
- **A step is one commit.** Its **Check** is on top of `ctest` passing with zero warnings; a step that touches the reader, a `Raw*` struct or the generator also runs `ctest --test-dir build/generated -R "windows-cpp|web-js"`.
- **Sizes:** **S** under two hours, **M** half a day, **L** more than a day (split before starting). **A step marked "the author" stops for the author.**

## Tasks

### V2. The vocabulary before it freezes

- **Why.** After 1.0 a word cannot change shape without an upgrade stylesheet, so whatever would change a file's shape is settled first.
- **Steps.**
  - **1. Words no game uses.** 18 words were in `kUnused` (`test_vocabulary.cpp`); `rise` is left besides V5's. The author: every word the schema has gets a game that uses it, new games where an old one would be bent to fit. `demo`, `press`, `release`, `seed` are V5's.
    - [x] **1a. A shooting gallery.** Tin Row (`tinrow.xml`): `<odd />`, `<image>`, `<margin>`, `<gap>`, `<other>`, `<absolute>`, `<remainder>`. Left: `<rise>`, likely Baseline's serve tossed up.
    - [x] **1b. A herding game.** Homefold (`homefold.xml`): lambs follow the shepherd by `<chase>` with `<near>`; a taken lamb sends the others bolting (`<others>`).
    - [x] **1c. A duel round a star.** Sunwell (`sunwell.xml`): `<pull>`, `<off />`, `<untouchable />`, `<touchable />`.
    - [x] **1d. The whole screen.** F11 in every game toggles it, from an `<inputs>` beside the states that every state answers (the author's idea); `<fullscreen />` is also a command now.
    - [x] **1e. Pinball's frame rate.** `<framerate>120</framerate>`.
    - [x] **1f. `<untouchable />` and `<touchable />`.** The author: games need to turn collisions off and on (a player slipping behind the scenery). Self verbs with `object=`; Sunwell phases out with them.
  - [x] **2. Shapes that would break files later.** The author picked five; win and lose as built-in words waits (the shipped games share a title-play-over wrapper for convenience, which is not part of every game).
  - [ ] **3. Each picked shape (M each).** One step a shape, the games moved, the old form refused with a message. Each is described to the author first.
    - [x] **3a. A condition that holds once.** The author picked `on="start"` and `on="end"` on a state's or scene's condition ([states](reference/states.md#once-on)); with no test, `on="start"` is the state or scene beginning. Crumbs, Cannon Hill and Putt Park lost their flags, and windows-cpp and web-js write `on=`. Left: Speedway's `started` stays until the readable generators write `on="start"` testing nothing in a state (only scenes so far).
    - [x] **3b. More conditions, in more places.** An action's condition holds conditions with `<first>` and `<otherwise>` as a state's does; an object's and a state's or scene's timer hold conditions; a holder may test nothing, to choose the first that holds ([commands](reference/commands.md#conditions-in-an-action-or-a-timer)). Homefold's lambs and Hold'em's choice moved onto it. Left: windows-cpp and web-js write neither yet, so Robot Halls' timer still triggers an action to reach its condition.
    - [x] **3c. A game `<variable>` that can be live.** `update="live"`, as on an object's number, worked out every frame ([variables](reference/format.md#variables)); Hold'em's pot odds, written three times, became `potodds`. A text showing one shows it as at load.
    - [x] **3d. Anchors.** `object=` on `<centered>`, `<left>`, `<right>`, `<top>` and `<bottom>` measures from that object as it starts ([objects](reference/objects.md)). No shipped game needed one yet: the one candidate (Robot Halls' life icon beside a number that changes width) wants to follow, which a start anchor does not.
    - [x] **3e. Starting between tiles.** A map object written once with `between="right"` or `"down"` starts half a tile on ([maps](reference/maps.md)); a doubled letter stops the load and says so. Crumbs' mouse and cookie moved onto it, and windows-cpp and web-js write it.

### V3. A language version on every game

- **Why.** The author's long-term goal, held until the language settled: a file says which version it was written for, and each breaking change ships a stylesheet that upgrades older files ([vision](designs/01-vision.md)).
- **On hold.** The author is not sure about version numbers yet. All three steps below were built in commit `63b6b9b` (`version="1"` on every game, the loader refusing a newer file, `xgecli --upgrade` running `games/upgrades/1.xsl` with each file kept byte for byte, docs and tests) and reverted without being taken in. `git cherry-pick 63b6b9b` brings it back if the author decides for it.
- **Steps.**
  - [ ] **1. The attribute (S).** `<game version="1">`, a whole number (an attribute: it picks something). Every shipped game gets it; a file without it is read as version 1 until 1.0 ships, then refused with a message. **Check:** a test loads a file with and without it.
  - [ ] **2. The upgrade path (M).** `games/upgrades/` holds one stylesheet per version step; `xgecli <game> --upgrade` runs those from the file's version to the current one and writes the result. The first is an identity from 0 to 1 that adds the attribute. **Check:** a test upgrades a copy of a game without the attribute and loads it.
  - [ ] **3. Docs (S).** [The game file](reference/format.md), [programs](reference/programs.md), [file-format](designs/02-file-format.md).

### V4. The genres still missing

- **Why.** The surveys of single-screen games ([coverage](designs/54-games.md#near-misses)) left these classes of the late 1970s and early 1980s out of reach. Each is an original game of its own, as every shipped game is, adding words only where it cannot be said without them.
- **Steps**, biggest gap first:
  - [x] **1. Claiming area.** Mowline (`mowline.xml`): a mower's [`<trail>`](reference/maps.md#trails-and-claiming-area) cuts a line through tall grass, and back on mown grass `<fill>` mows the line and every patch it shuts off with no snake in it ([design](designs/19-claiming-area.md)). The author asked for the game straight away, so the design was written with it. Then Fenceline (`fenceline.xml`), the same on true lines: a [`<field>`](reference/maps.md#fields-of-lines) whose open part is one polygon, a marker that [`<rides>`](reference/maps.md#fields-of-lines) its lines and `<draws />` new fences, sparks riding them steered by `<hunt>` and `<wander>`. Left: `windows-cpp` and `web-js` write out neither.
  - [x] **2. Digging.** Burrow (`burrow.xml`): a mole digs through four layers of soil, bugs hunt it along its tunnels or burrow through the soil as eyes, puffs daze them, stones dug under drop. No new words: soil is map tiles that die when the mole touches them, which are walls to a bug only by its look ([design](designs/24-chase-and-paths.md#digging)). Left: `windows-cpp` and `web-js` do not write it out.
  - [x] **3a. A sequence played back.** Belfry (`belfry.xml`): a peal on four bells a stroke longer each round, rung back in order. No new words: the strokes are a shuffled pack of 32 of each bell, the peal two holders (`tune` read from its top, `heard` taking each stroke read), and sending all of one into the other turns the order round, so it is read from its start every time ([lists](designs/15-lists.md)).
  - [x] **3b. A hidden row guessed place by place.** Tumblers (`tumblers.xml`): four hidden colours of six found in ten tries. One new verb, [`<match>`](reference/commands.md#numbers): how many members of two groups or holders hold the same number at the same place, or with `<anywhere />` wherever they are ([lists](designs/15-lists.md)).
  - [x] **4. Sliding moves.** Crownfall (`crownfall.xml`): a chess-like game on six by six. [`<slide>`](reference/boards.md#moves) in `<moves>`, and `class=` on a step or slide to take by landing; the crown taken wins, a side stuck loses, two lone crowns draw; the computer searches it by the same rules ([board-games](designs/26-board-games.md)).
  - [x] **4b. Climbing and digging, seen from the side.** Sapper (`sapper.xml`): a sapper takes the kegs on the floors of a fort while guards hunt it over the floors and ladders; holes it digs fill back in, burying a guard caught in one. A [`<maze>`](reference/maps.md#upright-mazes) with a `<ladder class>` is upright: climbing only on ladders, falling (`<falling>`) where nothing holds a walker up, `<stand class>` for what holds one up wherever it is; an untouchable wall is open, but a `<search />` still plans over it ([design](designs/24-chase-and-paths.md#upright-mazes)). Left: `windows-cpp` and `web-js` do not write it out.
  - [x] **4c. Layers stepped down, seen from the side.** Short Order (`shortorder.xml`): a cook walks sandwich layers off their shelves, layer knocking layer, onto their plates, mice hunting it over Sapper's upright maze. One new word, [`who="group"`](reference/format.md#pronouns): a member's own group, so one rule drops the whole layer. A mouse standing on a layer as it drops rides it down for points. Left: `windows-cpp` and `web-js` do not write it out.
  - [x] **5. Hex boards.** Crosswise (`crosswise.xml`): a connection game of Hex's kind on eleven by eleven. [`<cells><hex />`](reference/maps.md#hexagons), each row half a tile further right and six cells beside each, and a [`<connects class from to>`](reference/maps.md#checks) check; the computer weighs a board by two-distance ([board-games](designs/26-board-games.md#hexagons-and-chains)). Starleap (`starleap.xml`): Chinese checkers' kind, a star by [`<gap>`](reference/maps.md#gaps) tiles, [`<leap>` runs and `<toward>`](reference/boards.md#moves). Then boards of points and lines: Foxfold (`foxfold.xml`, fox and geese's kind) and Millward (`millward.xml`, a mill game), drawn in the rows with [`<edge>`](reference/maps.md#edges) tiles, mills by [`<line><moved />`](reference/maps.md#checks). Millward's stones fly when down to three ([`<fly>`](reference/boards.md#moves)) and a take spares stones in a mill ([`<spare />`](reference/maps.md#checks)). Left: an opponent's marble left in your point counting as yours; `windows-cpp` and `web-js` do not write it out.
- **Check, each step:** the game's own test in `xge/tests/games/`, a row in [the shipped games](reference/games.md), the words in the reference and the word index.

### C1. Computer players described in the file

- **Why** (the author, 2026-12-17). A computer player should be said in the game file, the engine holding only the parts it is built from, so they can be joined in different ways toward different goals. Pac-Man's ghosts are the model: each is a walker with a maze search, and its goal (straight at Pac-Man, ahead of him, its corner) is written in the file. The dice and card computers are near that already: `<computer>` conditions on live numbers pressing keys. The board games are not: `<think>` (`game/think.cpp`) works out what a good board is from the rules and its own tuning, and the file gives only `<depth>`, `<worth sprite>` and `<avoid />`. So the levers are in C++, a level (easy, smart) cannot be written, and `windows-cpp` and `web-js` cannot write the searched games out.
- **What `<think>` decides today**, each to become something a game can name or leave out:
  - **Search:** how far ahead (negamax with alpha-beta, `<depth>`); boards seen remembered; quiet puts searched once; equal moves chosen at random.
  - **What a board is worth:** pieces by look (`<worth sprite>`); no move loses (or passes, in games of puts); a `<line>` check made wins, and short of it open runs squared; a `<connects>` chain wins, short of it two-distance, then ways, then nearness to the middle; `<toward>` steps to the far goal cell, the hindmost six times; a closing put keeps the turn.
  - **Routes and dice:** Backgammon's race, points made and blot shots from a 36-roll table; never doubling.
  - **Cards** (`Holders::thinkHeld`): the suit held most, wild cards last, else draw; `<avoid />` sheds points.
  - **Pacing:** a pause before starting less the time spent thinking, steady cursor steps, a beat before each press.
- **Steps:**
  - [x] **1. The inventory (M).** Every decision with the games that lean on it and the constant it hides, beside the arcade steering words and the dice and card computers: [computer players](designs/18-computer-players.md). It found measures (two-distance, goal steps, `odds`) and decisions (which to weigh, how much, how far ahead) mixed in C++, and a board worth one measure picked by priority, never several added.
  - [x] **2. The words, the author picks (M).** The author agreed six parts: rules and goals come from the game; a named `<computer>` holds strategy, knowledge, lookahead and manner, and took every default proposed: a top-level `<computers>`, `from=` for levels, goals inferred from the board (later also read from conditions the search can follow), strategy as weighted measures (or `<computer>` conditions for games that react), pacing and slips as manner.
  - [x] **3. One game moved (M).** Foxfold's fox is `<think computer="fox">`: pieces and mobility, four ahead, the old pacing written out ([named computers](reference/states.md#named-computers)). The board search adds weighted measures (the old priority is now the weights suggested when none are written), and `<slip>` takes a move a step worse. Left for later steps: `<knows>`, levels chosen on the title (`<become>` of a computer), dice and cards, arcade objects.
  - [x] **4. The rest of the board games (L, split).** Done: Checkers, Reversi, Four in a Row, Tic-Tac-Toe (`easy` is `from="smart"` at depth 1), Dots and Boxes, Crownfall, Starleap and Crosswise each name a `<computer>` whose strategy is the old suggested one, written out. Backgammon stays as it is: a route's plan is its own sum (race, points, blots), not yet named measures. Millward has a computer: the author made the take a rule (`<take />` on the line and on the picker), and the hand became `<supply>` on the pieces, so the search reads both.
  - [x] **5. One language (M, split).** The author agreed three parts. Computers that react are named computers with [`<rules>`](reference/states.md#rules), paced by `<manner>` (Volley's levels, Baseline, Dockside, Five Dice and Hold'em; the file countdowns are gone; `windows-cpp` and `web-js` write it). Card players name computers: `<avoid />` became the measure `<tricks>`, the half second an item the manner's pause and beat. Arcade enemies keep their steering verbs: the words already line up with a computer's parts ([computer players](designs/18-computer-players.md#arcade-enemies)).
  - **Left for later** (not steps): `<knows>`, once a game needs a player that knows more or less; a level chosen on the title by `<become>` of a computer; Backgammon's route plan as named measures; the searched games written out.
- **Check, each step:** the game's own `[think]` tests play as before, or better where a step says so; computer-against-computer runs of the moved games finish, as Starleap's did.

### C2. A computer that plays any game

- **Why** (the author, 2026-12-18). A computer should be able to play any game, as the opponent or as the main player: for testing, and for good demos. Today only boards, cards, dice and games with written `<rules>` have one; an arcade game's player has none, and `xgecli --make-demo` plays by random tries with a search outside the game.
- **Steps:**
  - [x] **1. The shape (M).** The author agreed: goals read from how the game is written (lives kept, score raised, losing states not reached), a snapshot of the whole game played on a couple of seconds for each plan of held keys, the knobs in a named computer (`<lives>`, `<score>`, `<roam>`, `<lookahead><seconds>`, `<manner><pace>`), taken by a bare `<think computer>` in a state's `<computer seat>` ([looking ahead](reference/states.md#looking-ahead)).
  - [x] **2. One arcade game as the proof (M).** Brickbat names one; it plays four minutes without losing a ball. `xgecli --computer` gives it the first seat in any game.
  - [x] **3. `--make-demo` and the long tests on it (M).** `--make-demo` lets the computer play first and keeps the random tries only where they did better; a long test plays Brickbat for a minute.
  - **Left for later** (not steps): a round's tries run on threads (several times real time), but the game waits for them each pace, a hitch a person may feel in live play: trying the next round while this pace plays would hide it; collisions checked pair by pair (a grid would speed every game); a game whose points lie further off than two seconds takes a hint in the strategy (`<toward>`, `<lower>`; Lily Run, Hedgehop, Comet Run), and puzzles (Capsules) still need one that says what a good move is; a title key to watch the computer; `<knows>`; `windows-cpp` and `web-js` leave it out.

### V5. Attract mode in the shipped games

- **Why.** Attract mode (`<demo>`, `xgecli --record`) is built and tested, but no shipped game has a demo, so the title screens of the arcade games stand still, and four words are kept only for it.
- **Steps.**
  - [x] **1. Who records (S).** The author: a computer plays them. `xgecli --make-demo` lets the game's computer play it ([C2](#c2-a-computer-that-plays-any-game)), falling back on random tries a second at a time, and writes the keys as the game's `<demo>`.
  - [x] **2. The demos (M).** The 52 arcade games each have a thirty-second demo, played by their title after ten seconds. A long test plays each through, at least 25 seconds before the game ends; `demo`, `press`, `release`, `seed` left `kUnused`. Left: `windows-cpp` and `web-js` leave the attract mode out (`prepare.xsl`); a demo by hand (`--record`) where the author wants a better one.

### V6. A first-game guide

- **Why.** The reference answers "what does this tag do"; nothing walks a newcomer from an empty file to a game. Version 1 is the point where other people may write games.
- **Steps.**
  - [x] **1. The guide (M).** [Your first game](guide.md): Rally, a paddle game grown in six steps (a ball, walls, a paddle and its keys, a score and three balls, a title and a pause, sound), each a whole file and a picture (`docs/guide/`), linked from both readmes. `test_guide.cpp` loads every whole game out of the page and plays the last from title to game over.

### V7. The release

- **Steps.**
  - [ ] **1. Suites green (S).** `ctest`, `build/long` and `build/generated` all pass on Linux; the author runs them on Windows with MSVC. Flaky tests fixed or written down here.
  - [x] **2. Zero warnings in a Release build (S).** GCC 13's `-Wnull-dereference` follows paths only when it optimises, so Release showed what Debug and MSVC never do: a `PictureId` read through `get()`'s `nullptr` branch (its `*` and `->` now read the picture straight), and tests reading `clocksOf`/`mazeOf` (pointers, maybe none) with no check; `windows-cpp` shifts a chain along instead of inserting at a vector's front. A clean Release build of everything gives none. The warnings had hidden a link error: generated engine-cpp programs lacked `window/null`, where the computer's tries play.
  - [ ] **3. The author: master and a tag.** `working` fast-forwarded into `master` (the author runs `git fetch origin && git push origin origin/working:master`), tagged `v1.0`, with release notes from the readme.

### X1. xgegui catches up

- **Why.** xgegui was last grown in November (sizing, paused keys). Since then `xgecli` gained recording and demos, seeds, dumps, pictures, `--check` and the generators, and none of it is in the window. Version 1 is when other people start writing games, and the window is where they would.
- **Steps**, each one the author picks or drops:
  - [x] **1. Reload on save (S).** The game file is watched (`QFileSystemWatcher` in the inspector): saved by an editor, it loads again and restarts a moment after the last write, a load error shown above the File tree with its line. Its own Save, and edits not yet saved in File, are left alone.
  - [x] **2. What xgecli does (M).** File menu: record a demo into the game, play a demo back (the game's own or from a file), a seed, save a picture of the frame, a dump of the state, generate a program (each target the build has). Each calls the code `xgecli` does (`generate.cpp` is built into both; `beginDump` in `game/game.h`).
  - [x] **3. Recent games (S).** The last eight opened, in File > Open Recent and `xgegui.ini`.
  - [x] **4. The tree is the file (L, the author's pick, done 2026-12-17).** The author: the tree should mirror the XML it represents, show all of it, make all of it editable with controls that fit (a toggle for a true/false, a text box, a dropdown where a value comes from a list), and a right click on any node adds what may go there. Dark, in two shades of grey, text just under white, as editors of games, pictures and 3D models look.
    - [x] **a. What may go where (M).** The schema reader (`load/xsd.h`) answers questions as well as checking: an element's children in order with how many, its attributes, the kind of its text and of each attribute (a list of words, true/false, a number, a name, text), its documentation. **Check:** tests on several elements of `xgedef.xsd`.
    - [x] **b. The file as it is written (M).** An editable copy of the file's text that changes only what is edited: comments, spacing and attribute order stay, so a saved file differs from the old one only by the edit. **Check:** every shipped game read and written back is byte for byte the same; each kind of edit tested. Done: `SchemaGuide` (`load/xsd.h`) and `XmlText` (`xml/text.h`).
    - [x] **c. The tree (M).** Every element, attribute, text and comment of the file in the tree, as written, with the documentation as a tip; the running objects' live values move to a tab of their own.
    - [x] **d. Editing (M).** Each value by its kind: a check box, a dropdown, a number box, a text box; each edit reloads the game, undo and redo, Save writes the file, a mark while unsaved.
    - [x] **e. Adding and taking away (M).** A right click offers the children and attributes that may still go there, in the schema's order and with what they need filled in; delete, duplicate, move up and down.
    - [x] **f. Names to pick from (S).** A dropdown of the file's own names where an attribute names one: objects, classes, looks, sounds, states. Done, with the engine's colours (a swatch each) where a value is a colour. Left for later: the Live tab's own editors could go once File covers them; a value over several lines (a map's rows are one a line already) has no editor.
  - [x] **5. A frame-time readout (S).** Step, draw and paint times beside the frame rate, to find why the Qt window is slow and uneven on Windows (the backlog's note).
- **Check:** each step's behaviour driven in the cloud under `xvfb-run` and a picture of the window; the author's look on Windows.

### W1. Writing out by the words

- **Why.** `windows-cpp` and `web-js` drifted from what the author meant. They have grown to about 40 stylesheets (some 28,600 lines for `windows-cpp`, 20,700 for `web-js`), many named after a kind of game (`chases`, `swarms`, `dice`, `flippers`, `fallers`). Each recognises a shape an earlier game had, such as one walker by keys plus one group hunting it, and writes code for that shape. So a game made only of words the engine knows still cannot be written out (Burrow: a map walked by stones and bugs as well, keys on hold and release, a reset of a whole map), and coverage grows a game at a time, not a word at a time.
- **What the author meant** (2026-12-17): no engine abstractions carried into a written game just because they came from the engine (its `Object`, frame layers, a runtime wrapping everything). But the same verbs, done right, are a good way to write the games. Writing a game out on any platform should be mostly defining its objects and things, then using the same verbs as plain code, not wrapped in the engine.
- **So:** a word written out is a small plain piece of code of its own (a `walk()` and `hunt()` for `<maze>`, an `if` that kills a tile for `<die>` on a touch), written into a program only when the game uses that word. The objects stay the game's own records with the file's names. A game made of words the target knows writes out with no new template.
- **Steps.**
  - [ ] **1. Side by side (S).** One game (Crumbs) written out both ways, the shape templates of today and by the words, to read and compare. The author decides from it.
  - [ ] **2. The words (L, in steps).** Each word's piece in both targets, the shape stylesheets folded into them a kind at a time, every game written out today still passing its checks (`xge/tests/written/`).
  - [ ] **3. The rest (M).** Games no target writes today (Burrow, Mowline, Fenceline) written out once their words are; what still cannot be is written down here.
- **Check:** `ctest --test-dir build/generated -R "windows-cpp|web-js"` green at each step; the stylesheets' line count goes down, not up.

### F9. Sound files

- **Built:** a `<sound>` can be a `<path>` to an uncompressed WAV, decoded by the engine (`audio/wave.cpp`) into the same samples as notes ([sounds](reference/sounds.md#recordings)). No shipped game uses one yet. What is left is the author's.
- **Steps.**
  - [ ] **5. The author: a recording and a game.** The author picks a recording and a game to use it in; the file's licence goes beside it in `games/assets/`, as the font's does. Then a line in [Waiting for a look on Windows](#waiting-for-a-look-on-windows).
  - [ ] **6. The author: compressed files (M once picked).** MP3 and Ogg each need a decoder: one small library, fetched like the others, behind one `readSoundFile` that picks by the file's ending. Which library, and its licence, is the author's call.

## Long term

### A camera and scrolling

- **Version 2, on hold by the author's choice** ([ideas](designs/57-ideas.md)).
- Positions, screen edges and collisions all assume the window is the world, so the design is worth writing before much more code leans on that.

## Backlog

Not ordered and not decided. Each item points at the design file that holds the reasoning. An item becomes a task above when it is chosen; one that would change the shape of files belongs in [V2](#v2-the-vocabulary-before-it-freezes) before 1.0.

### Classes of game

| Listed | View |
|---|---|
| **Moves as timelines** (key sequences, blocking, hit-stun, rounds) | Animations that run once and a hitbox per frame are built; `sparring` proves them. Stop before combos |
| **Lookahead for action games' computers** ([board-games](designs/26-board-games.md)) | A research project; arcade enemies are better on their simple rules |
| **A deck of single cards**, each its own picture and numbers ([cards](designs/27-cards.md)) | Wait until a game cannot be written without it |
| **Typed text, a word as data** (word games, initials beyond `<letter>`) | Small genre, large addition: version 2 unless the author says otherwise |
| **Team sports, management games** (number entry and report screens) | Not surveyed in depth |

### Language and engine

- **Win and lose as built-in words** (the author: wait). The shipped games share a title, play, over wrapper for convenience; it is not part of every game, so it may never need words of its own.
- **Values** ([arithmetic](designs/03-arithmetic.md)): tangent, square root, power, a whole-number `random`, when a game needs one.
- **Conditions** ([states-and-conditions](designs/07-states-and-conditions.md)): object-level conditions; a total or distance inside a value; comparing each object of a class with its own other variable; all players' scores at once; place numbers in a best table; a settings vocabulary; "no legal move" as a loss in action games.
- **Demos** ([states-and-conditions](designs/07-states-and-conditions.md), [time](designs/29-time.md)): recording the mouse and pads; following game-level `<random>`s; noticing an older recording; a demo driving the step itself so it replays exactly at any rate; whether a window with no `<framerate>` follows the screen.
- **Spawning and timers** ([pools-and-enemies](designs/10-pools-and-enemies.md)): only the front one of a column firing; timers whose numbers follow variables; a `<send>` after a `<spawn>` in one list ([lists](designs/15-lists.md)).
- **Scenes** ([scenes](designs/12-scenes.md)): drawing `<random>`s again on entering; maps of many screens (Robot Halls' larger grid of rooms); who entered and from which side; taking a copied condition or timer away.
- **Pieces** ([pieces](designs/13-pieces.md)): placing a waiting piece other than beside its spawner; a map's pieces taken from the pieces one by one; changing a numbered member (`rocks.2`) without naming it.
- **Steering** ([chase-and-paths](designs/24-chase-and-paths.md)): leading a target, curved path legs.
- **Platforms** ([platforming](designs/23-platforming.md)): air control; Scaffold's tyres choosing ladders by where the builder is, not by luck.
- **Cells** ([groups](designs/06-groups.md#cells)): gliding between cells; Quadfall hold, lock delay, drop shadow, row scoring; Bead Drop chain scoring.
- **Cell puzzles** ([cell-puzzles](designs/28-cell-puzzles.md)): undo of despawned copies; a weighted spawn (Doubles' one 4 in ten); a safe first square in Minefield; more rooms for Crates and a best per room.
- **Board games** ([board-games](designs/26-board-games.md)): a stronger Dots and Boxes (chains) and Reversi (corners, mobility); `<onto>` for Checkers' and Reversi's cursors; draws by repetition or forty quiet moves; Backgammon's computer doubling and looking a roll deeper; Halma.
- **Cards** ([cards](designs/27-cards.md)): `<picked>` and `<starts>` in more forms; a trick following any variable; named values in rows; a held `<send>` checked at load; a pass when nothing goes; Hold'em with more players, no-limit, side pots, blinds; Blackjack doubling, splits, insurance, a shoe; Hearts' passing and first-trick rules; nil bids; laying off in Gin Rummy; Klondike's three-card deal, undo, automatic finish; TriPeaks and Golf.
- **Pictures** ([pictures](designs/30-pictures.md), [animation-and-looks](designs/31-animation-and-looks.md)): decals, a hole the shape of a bitmap, pixels turned with a picture for touching.
- **Sound** ([sound](designs/33-sound.md)): the rest of an envelope (attack, sustain, release) and a curved decay; stereo (a mono sound the same on both sides); silencing a state's music while current; the faint pulse where a loop meets its start.
- **Verbs** ([verbs](designs/14-verbs.md)): a verb added in one place: its structs in its own header, one list building both variants and the table, the generator copying the folder.
- **Generating** ([generator](designs/40-generator.md), [writing-out](designs/41-writing-out.md)): a page of what a target must copy; counting how many games each `covers.xsl` gap blocks; another target is a port of the runtime, not a generator ([ideas](designs/57-ideas.md)).
- **Collisions** ([collisions-open](designs/21-collisions-open.md)): a spatial broad phase for thousands of objects; a "while touching" condition.

### The games

- Void Drift: the hunters' shots cracking shards. Touchdown: a hard landing that costs less than a wreck.
- Crumbs: the later levels' schedules, other treats. Three Keys: a thief that moves things, a third troll, more rooms. Mossworm: more creatures in the bed.
- Putt Park: a cup that takes only a slow ball wholly over it. Cannon Hill: cannons falling into craters.
- Pinball at 10 frames a second (the author): the ball never fully settles, and once a flipper went on turning on the game over screen.

### The project

- **The reference's word list generated from the schema** (`docs/reference/words.md`). Held by the author: the word index in `docs/readme.md` stays hand made, with its groups, for now.

### Code

- **Controllers** (the author's idea): [seats](reference/input.md#seats) are built; a person or the computer plays each. Left: a demo driving the step itself (see Demos above).
- **xgegui's Qt window on Windows** (the author): slow and uneven on some games, docked more than popped out, while SFML2 and SDL2 play them smoothly. xgegui now shows step, draw and paint times under the frame rate (X1.5): the author's Windows numbers say where it goes.
- `Engine::handleKeyPressed`/`handleKeyReleased` are public only because the tests and `played.h` press keys through them; a test seam would let them go private.
- **A replayed demo can be off by a hair:** Baseline's, recorded on seed 1 with F11 among the random keys, came back 0.0000001 px from the recording (`demos` long test, which now leaves F11 out). The replay is meant to be exact on its own steps.
- Objects not shown (`isShown`) are left out of the swept collision pass in `play/frame.cpp`; a game with invisible things that collide would need them in it.

## Waiting for a look on Windows

What only eyes, ears or MSVC can check. Whoever lands a change that needs one adds its line; the author deletes it once seen.

- **Backgammon:** the stacks read well, the cursor frames a point, and a hit checker shows on the bar; the computer's turn is easy to follow.
- **Five Dice:** the dice read well at their size, kept dice turn gold, the card's offers are easy to follow, and the two columns and the computer's turn read well.
- **Demos:** a title left ten seconds plays its game like a person would, in a window, and any key brings the title back.
- **Computer pacing:** Five Dice's computer (a 0.8 s beat between keys, 0.25 s down the card) and Hold'em's (0.9 s) feel like a person playing.
- **F11 on each window library:** the whole screen and back, the game fitted with bars, the mouse still right, on SFML, SDL2, raylib, OpenGL, Vulkan, the four Direct3Ds (Win32's part written blind), xgegui, and a `windows-cpp` game. Under Xvfb only SFML could be seen to change.
- **The schema's documentation in an editor, not urgent:** hovering a tag in VS Code with the XML extension shows its sentence.

## Known untested

- Sanitizers: the whole of `xgetest` is clean under `-DXGE_SANITIZE=address`, as are its hidden long tests' random keys and damaged files; the board-game search on its own thread is clean under `-DXGE_SANITIZE=thread`. Generated programs and `xgegui` have not been run under one.
- MSVC is checked by hand, not automatically; older versions are untested.
- A default build (no options) and one with only `-DXGE_WITH_OPENGL=ON` have no automatic check ([build-and-layout](designs/51-build-and-layout.md)).
- Agents build in a Linux sandbox and cannot watch or listen, so how a game feels and sounds is unchecked.
