# Plan

What is next, and nothing else. This is the only list of work in the repository: the design files say why, and point here for what is open. The ordered tasks come first, each written to be picked up cold: what to do, why, which files, what "done" is, and how to check it. Under them are [large pieces](#large-pieces) proposed for the author to pick from, and the backlog, which is not ordered and not decided.

- **Working a task:** do its steps in order, one commit each, and tick the step's box in that commit. When every box is ticked, delete the task from this file and from [the order](#order-of-work). Anything it leaves open goes in [the backlog](#backlog).
- **Why something was decided** is in [the design files](designs/00-designs.md), not here.
- **When the plan and the code disagree, the code wins.** Check that a file or function still exists before changing it, and correct this file.

## Where things stand

- **80 games** in `games/descriptions/`, every one an original: arcade, grid puzzles, tables and tracks, boards and cards ([the shipped games](reference/games.md)). Every game from a commercial original was replaced (G1, done).
- **Generators:** `windows-cpp` and `web-js` write the words of `volley_min`, `volley`, `snake`, `brickbat`, `cometrun` and `cueball`, and each some of its own ([W1](#w1-writing-out-by-the-words)). The four there were before are [retired](#retired).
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
| [P1](#p1-a-games-tests-written-in-xml) | The games' tests moved from C++ to XML, to hold for a game anywhere | L, in steps |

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
  - [x] **1. The smallest game (S).** `windows-cpp` writes `volley_min` by its words, and a test builds it and checks what it does (`ctest --test-dir build/generated`, with two more games of the same words). The author has read it: that is the shape.
  - [x] **2. The words (L, in steps).** Both targets write all the shipped games. A word at a time, the games whose words are all written coming along with them; `web-js` the same pieces in JavaScript. Both have those of `volley` (text, states, sounds, seats, computers by rules, the demo), `snake` (maps of cells, `<go>`, chains, `<spawn>`, `<despawn>`, circles), `brickbat` (groups in groups, rows with their own words, `<die />`, `<remaining>`, the mouse), `cometrun` (pictures written as text and touches by what is drawn, `<wrap />`, rows at a speed of their own, noise) and `cueball` (round things that touch, `<knock>` by `<mass>`, `<drag>`). What each has besides:
    - `web-js` writes all the shipped games. Its words: those of `crates` (pieces, scenes, `<shove />`, `<undo />`) and `embers` (pieces spawned and fired, a thing's own timers, animations that go round) and `coralkeep` (a look a scene, a scene's timers, `<waiting />` and `<reveal>`, `<heading>`, animations shown `<once />`), `skyshield` (`<aim>`, `<chase>`, `<tether>`, things that wait in some scenes), `nightwings` (groups that differ in each scene, `<hitbox>`, places and numbers `update="live"`, a death as an animation), `junkstorm` (the [time left](reference/timers.md#time-left) on a timer, a place and a speed of each scene), `rockfall` (one of some in columns and rows starting over, a touch that asks another thing for an action), `subhunt` and `flaklanes` (`<loop />`, `<music>`, `<silence>`, sounds in parts and with an envelope, what the groups in a group do, a heading set by a key), `wicket`, `burrow`, `sapper` and `shortorder` (maps of tiles, [walking them](reference/maps.md#walking-a-map) flat or upright, `<font>`, `<land />`, timed hops, `<touchable />`, keys held and let go), `tankduel` (`<thrust>`, `<turn>` and a sound while a key is held, bouncing off what is drawn) and `puttpark` (pictures of `<line>`s, a `<bounce>` that keeps a share, keys that act only while a look shows), `hedgehop` and `homefold` (`<hop>` over no map, `<move>` in a touch, a state's condition on `self` and `others`, `<clamp>`), `sunwell` (`<pull>`, and `<seek>`), `lilyrun` (`<ride />`, `unless=`), `dockside` (`<carry />`, `<drop />`, `<stop />`, `<choose>`, `<people />` as a number), `hivebreaker` (a `<facing>` that keys turn, rows with a look of their own, one name in two states), `baseline` (`<altitude>` and `<shadow>`, `<set group>`), `sparring` (named `<hitbox>`es, `by=` and `hitbox=`, a look that shows `<once />` among others), `pinball` (`<swing>` about a `<pivot>`, `<friction>`, round looks), `robothalls` (a `<map>` of tiles in each scene, `<reset way>` before `<enter way>`, `<sees>`, `<aim>` with `<lined>`, an action that moves and does something else), `snowhouse` (what rides something stops at a side it sticks to), `speedway` (`<paths>` and `<follow path>`, `<grip>` of what is turned, `<surface>`), `darkmanor` (`<scenes>` gone back to, `<light>` and `<dark>`, `<stop>` of what keys move), `threekeys` (`touching=`, `<carry />` of what is drawn or round), `vinerun` (`<jump>`, `<climb>`, `<land />` of what jumps, `<copy>`), `belfry` (`<holds>` and its packs, `<starts>`, `<order>`, `<send>`), `touchdown` (`<thrust burn>`, pieces made each in its turn), `hailword` (`<words>`, `<letters />`, `<type>`, what a key does `<otherwise>`), `cubehop` (`<hop>` on a slant with an `<arc>`, `<mirror>`, `<hunt>` by a `<hop>`, `<solid char>`, a named animation among the looks, `<scale>`), `doubles` (`<slide class>`, `<merge>`, `<count>` of what is `<around>`, `<undo />` of pieces made and taken away), `minefield` (squares opening round each other, what a `<class>` in a cell does, the buttons of the mouse, `<count>` in a `<spawn>`), `tumblers` (`<match>`, a `<spawn>` of a `<member>`, what each of a group of columns does, a state `from=` another), `tinrow` (`<image>` and `<cell sheet>`, the pictures in the page, `<other>worth</other>`, a live number of what is not drawn), `scaffold` (columns on a `<slope>`, a `<climb>` a touch starts, `side=`, a live number of `<self>`), `ravine` (`<sway>`, a `<pivot>` of what is drawn in rows, `<carry />` round it, `<solid char>` of what is turned), `fenceline` (`<field>`, `<rides>`, pictures of polygons), `voiddrift` (members of a piece with rules of their own, a piece whose members are made in turn, `<poses>`, `<lead>`), `mossworm` (groups in a group of cells, `<split />`, `<through />`, what moves freely touching the cells), `prismfall` (`<stepped />`, `<lockstep />`, live `<seconds>`, `<hole>`), `prismfall2` (`<svg>`, recordings), `mowline` (`<trail>`, `<fill>`, `<count>` of a class, `<move>` from cell to cell), `beaddrop`, `quadfall` and `capsules` (`<shape>`, `<settle>`, `<full>`, `<line>`, `<fall>`, `<joins>`, `<landing>`), `blackjack` (what `<holds>` and is seen, `<spread>`, `<counts>`), `pyramid` (`<pick>`, `<place>`, `<drop>`, `<hop>` of a hand, `<accepts>`, `<distribute>`), `klondike` (`<carry />`, `<top>`, `<fits />`, `<undo />` of cards), `crazyeights` (`<turns>`, `<pass />`, `<owns>`, a pile of each player, `<wild>` and `<call>`, the computer `<think>`ing over its cards), `hearts` (`<trick>`, `<select />` and `<selecting>`, a computer that keeps out of tricks), `spades` (`<trumps>`, `<tricks>` reckoned from a hand, `<team>`, `<think by>`), `gin` (`<patterns>`, `<melds />`, `<onto>`, a computer that draws what melds), `holdem` (hands of cards [scored](reference/cards.md#patterns) with those of the board and their odds, one set of keys for whoever's turn it is, a computer of `<rules>` that presses at a `<manner>`'s pace), `tictactoe`, `fourinarow` and `reversi` (a board: `<moves>` with `<fall />` and `<flank>`, `<owns>`, `<put />`, `<checks>` of a `<line>`, `<marks>` of the last move and of where one may go, and `<think>` that looks ahead and walks the cursor there), `crosswise` (`<hex />` cells, `<connects>`, and the measures `<chain>`, `<ways>` and `<middle>`), `dotsandboxes` (moves `<on>` a place, `<close>`, `<onto>`, and `<claims>`) and `checkers` (pieces that are picked up and placed on a [board](reference/boards.md): `<step>`, `<jump>`, `<forced />`, `<promote>`, `<repeats>`), `crownfall` (`<slide>`, `<take>`, a `<worth>` each), `cornerhop` and `starleap` (`<leap>`, `<toward>`, a board with gaps), `foxfold` (sides that move and think each in their own way), `millward` (a `<supply>`, `<fly>`, a `<line>` that takes), `backgammon` (dice that are thrown, a `<route>` with its `<steps>`, `<hit>`, cells that hold a pile, and a computer that weighs `<race>`, `<points>` and `<risk>`), `crumbs` (a `<maze>`'s `<slow>`, `<hunt>` with `<with>` and `<retreat>`, `<home />` in a path, an action each of a family has of its own, a holder kept in `<order>` that nobody sees), `swarmdive` (players taking turns, each with a game of their own; letters, a table of the best, things swayed on their homes), `cannonhill` (hills by their corners that a `<hole>` is cut in, members with live numbers of their own, `<acceleration>` in a `<spawn>`, `<tangent>`, `<power>` and `<round>`), `fivedice` (dice that change their colors by `<become style>`, a roll scored by `<score patterns><with>`, live numbers of what stands in rows and of a `<row>`) and `cellarpests` (things made from one piece as one family, a blow that goes `through=` a shelf, `<grip>` and `<mirror>` of what walks, `blink`, `<first>` in a touch, `<despawn />` of what is there from the start). Left of scenes: single things and maps that differ in more than their look, where they start and whether they wait, and going back to one as it was left.
    - `windows-cpp` writes all the shipped games. Its words: those of `hedgehop` (`<hop>`, `<move>`, groups gone over as one list, sounds with parts and envelopes) and `homefold` (a thing's own timers, `<chase>`, `distance=`, `<untouchable />`, `self` and `others` of a state's condition), `embers` (scenes gone through in one direction, copies, `<fire>`, `<animation>`, `<reverse />`, a pad's stick), and `coralkeep` (a look and timers of each scene, `<waiting />` and `<reveal>`, `<heading>`, `<once />` and `<then>`), and `skyshield` (`<aim>`, `<tether>`, a thing turned as it goes, `<waiting />` in some scenes), `subhunt` and `flaklanes` (`<music>` and sounds that `<loop />`, `<reveal>` of things in rows, a `heading` set by a key), `nightwings` (`<hitbox>`, `update="live"`, `<smallest>` and `<largest>`, a `<collision sprite>` in a collision, groups that differ in each scene), `junkstorm` (what is left of a named timer, an object that is only its timers), `rockfall` (rows of things that each fall, change or start again on their own), `tankduel` (`<thrust>`, `<turn>`, `<acceleration>`, a sound that goes round while a key is held), `lilyrun` (`<ride>`, `unless=`, `<reset>` by an action), `sunwell` (pictures drawn with `<line>`s, `<pull>`, collisions that start `<off />`), `dockside` (`<carry />` and `<drop />`, `<stop />`, `<choose>`, `<people />` as a number, groups in a group that each look their own way), `threekeys` (rooms gone back to, each as it was left; pieces taken by a member's name; `<stop />` of what keys move; `touching=`), `baseline` (`<altitude>` and `<shadow>`, `<set group>`), `hivebreaker` (a `<map>` of tiles, `<seek>`, a thing that looks where its keys take it, rows with a look of their own), `sparring` (parts of a thing that touch, `<hitbox name>` and `by=`, some of them only on one picture of an animation; `<inc who="other">`, `<trigger from>`), and `speedway` (`<paths>` and `<follow>`, `<surface>` and `<grip>`, a `<bounce>` that keeps a share of the speed and goes off at any slope, `on="start"`), and `puttpark` (a key held and let go, `from=` on an action held, a scene that just began, `variable="speed"`, a round `<hitbox>`, round things beside walls drawn at any slope), and `pinball` (`<pivot>` and `<swing>`, `<friction>` and lying still, a pulled ball that stops bouncing, `<framerate>`); those of `wicket` (`<maze>`, `<hunt>`, `<wander>`, `<go>` along a map's lanes, conditions in an action that hold others, a group told to do something at once, looks in which nothing shows, `<font>`) and `sapper` (`<ladder>`, `<stand>` and falling, a rule that tells what it met to do something, what is put there or made to be touched again beside what stands still), Marmots' words (a leap with `<seconds>`, `<land />`, `who="group"`), `shortorder` (layers told by their letter, `who="group"` on a `<trigger>`, `total="count"`), `burrow` (walls that are some only while a walker shows a look, turned as it walks), `darkmanor` (`<light>` and `<dark>`, a map with other rows in each room, a thing of each room under one name), snowhouse (scenes started again as they are entered), a person who jumps, lands and climbs a ladder, what one thing sees of another past what stands between them, a shot sent only when lined up, and rooms that are each a map of the same pieces, copies made in turn of a group's members, fuel that a push burns, a rule about one of a group before one about its class, looks picked by how a thing moves, a shot that leads what it is aimed at, what sways about its top and takes along what it catches, what goes down a ladder by itself, words that fall and are typed, and maps of cells whose pieces step, are shoved, slide and merge, with `<undo />`, squares opened that open those about them, with the mouse's buttons, how many of one row match another, pictures in files, whole or a cell of a sheet of them, piles that hold a pack's pieces, Moss Worm, hops that rise and land, Cube Hop, fields that lines are drawn across, filled shapes, Fenceline, and `prismfall` (a block in `<lockstep />`, `<stepped />` pictures to a live beat, `<hole>`), and `prismfall2` (`<svg>` drawn by LunaSVG, recorded sounds), and `quadfall` (pieces of several parts that step, turn and land as one, `<checks>` for full rows, `<landing>` marks), and `beaddrop` (`<cycle>`, `<checks>` for lines of so many alike, what is over them falling), and `capsules` (`<joins>`, groups of a map with numbers of their own, `<free>` cells under a row), and `mowline` (`<trail>`, `<fill>`, `<move>` from cell to cell while a key is held, a map with things of its own rules), Swarm Dive with paths of bends that end at home, turns taken by two players and a table of the best with initials, and Tic-Tac-Toe, the first with a board: `<moves>`, `<put />`, players who `<owns>` pieces and a computer that looks ahead, its rules in a `board.h` of their own, and Four in a Row with a piece that `<fall>`s where it is put and a `<marks>` of the `<last>` move, and Reversi with `<flank>`, marks of where a disc can go, and a computer that weighs pieces, moves and corners, and Dots and Boxes: pieces put `<on>` places that wait for them, boxes `<close>`d and claimed, and a cursor that goes only `<onto>` some cells, and Checkers: pieces picked up and moved by `<step>` and `<jump>`, a computer that looks ahead over whole runs of jumps, and draws, and Corner Hop and Star Leap: `<leap>`s that go on, pieces going `<toward>` the far corner, and a star of `<hex />` cells with `<gap>`s, and Crownfall: pieces that slide and take by ending on another, each worth its own, and Foxfold: lines drawn from point to point that pieces go along, and two computers that weigh a board each its own way, Millward, Crosswise, and Backgammon: a `<route>` gone along by what the dice show, dice as things held, stacks in tall cells, and a computer that also doubles and takes, and Cannon Hill: a hill that is one `<polygon>` touched where it is drawn and worn by craters, players whose keys are held down, and a computer that holds them, and Five Dice: what dice make by `<patterns>`, a score card in rows with live numbers of their own, and a computer that taps keys at the pace of its `<manner>`, and `cellarpests`: `<knock>` through a shelf to what stands on it, `<grip>` on foot, `blink`, `<mirror>` of what walks, groups taken from one group piece as one record, and two objects of one piece as a group of it, and `crumbs`: a maze whose hunters aim ahead of the mouse, from the far side of a partner, or turn home when near, and go slower in a tunnel, the lengths of their turns held as a pile, and keys still down that are asked again when the screen comes back., and `klondike`: piles that say what they `<accepts>`, a hand that `<pick>`s up a run and lays it, by keys or with the mouse, cards dealt round by round, and `<undo />` of all of it, and `pyramid`: a hand that holds the tops of two piles, and one that takes what adds up to so much, and Blackjack (cards worth numbers of their own, an ace that counts as eleven or one, hands with a limit, a hand's second card turned over, a hand split, wide hands drawn closer), and Crazy Eights (players who each own a pile of cards, a wild card and the suit it calls, passing when there is nothing left to draw, a computer that picks a card as the engine's does), and Spades (a turn given to a player or to nobody, a trick with its trumps and what breaks them, bids reckoned from a hand, partners, computers that take tricks or keep out of them), and Hearts (three cards selected and passed on, who holds the opening card, points in a trick, what is done to each player or to all the others), and those of `gin` (`<melds />` with the `deadwood` they leave and what is `laidoff` onto another's), and `holdem` (poker hands ranked by `<patterns>`, the best five of what two piles hold, how often they win, a number of the game's worked out where it is read, a computer of rules in each seat).
  - [ ] **3. The rest (M).** What still cannot be written out is written down here.
- **Check:** each written game built with zero warnings and checked by a test; the stylesheets stay a file per word.

### P1. A game's tests written in XML

- **Why.** Most of what the games should do is still in C++, in `xge/tests/games/`, so it holds for this engine only. [The tests file](reference/tests.md) says it in XML; [why it is so](designs/42-game-tests.md).
- **Steps.**
  - [x] **1. Volley (L).** `games/tests/volley.xml`, its schema, `xgecli --test`, and every file played by `xgetest "[tests]"`.
  - [x] **2. The author** reads Volley's and says whether to move the rest.
  - [x] **3. Homefold and Checkers (M).** Counts and totals, a whole group set, a map to begin from and one to expect, drawn as rows.
  - [x] **4. The other games (L).** Every shipped game has its file. A C++ test is taken out only when an XML one checks the same, and every test of a game moves: only a test of the engine that borrows a game stays in C++. That a game plays alike at every step length (`xge/tests/long/test_whole_games.cpp`) is the engine's to keep, and stays there. A word still found missing is said to the author and added.
  - [x] **5. A written-out game (M),** with [W1](#w1-writing-out-by-the-words): how a program answers the same few questions, so one file checks both. [The form](reference/tests.md#played-by-another-program) is settled; both generators answer for every game with nothing written for it by hand. Every game written by either holds all its tests.
  - [x] **6. Parity with the written checks and the old C++ tests (M).** Every rule and number of every game was broken, one at a time, and played by the XML tests, by the C++ tests they replaced and by the written checks; what only an older test noticed was given an XML test ([how](designs/42-game-tests.md#whether-the-tests-check-enough)). The written checks stay until the author says otherwise: what a page or a program looks like inside, and a frame far too long, are only theirs.

### Retired

Taken out whole, kept in git. Each is restored by checking its files out of the commit named.

- **The four generators** (the author, 2026-12-20). `engine-cpp` (the engine copied in with the game as a tree of C++ data) and `web-asm` (the same built by Emscripten into one page) were not needed; `windows-cpp` and `web-js` wrote a game by its shape (W1). Commit `6a10508` holds them, renamed, under `games/generators/deprecated/`: `windows-engine`, `web-asm`, `windows-cpp-shape` and `web-js-shape`, with their tests (`xge/tests/generated/`, `xge/tests/written/`, `test_generate.cpp`), `xgetest-generated` and `ctest --test-dir build/generated` (`scripts/cmake/tests.cmake`, `build_generated.cmake`), the page's window and sound (`window/web`, `audio/web`) and the game as C++ data (`xml/tree`). `git checkout 6a10508 -- <path>` brings a part back. `scripts/shell/windows/xgegen.bat`, which wrote every game out with one generator, was taken out after them; `bb516ea` still has it.

## Large pieces

Whole areas that nothing in this plan covered, found by reading the plan and the designs against the code. **Proposed, not chosen:** the author picks, and a piece picked is split into steps and moves up to [the tasks](#tasks). They are in the order suggested. None needs a camera, and only P4 and P5 add words to the language.

| Piece | What it gives | Size | Suggested |
|---|---|---|---|
| [P2](#p2-a-playtest-report) | The computer plays a game many times and reports what never happened | M | first |
| [P3](#p3-a-download) | Programs to download (a game in one `.xge` file is [built](designs/55-packages.md)) | S | before 1.0 |
| [P4](#p4-a-front-page-for-the-games) | A page to pick a game from | M | with P3 |
| [P5](#p5-the-players-own-settings) | Keys, volume and flashing set by the player, for every game | M | before the words freeze |
| [P6](#p6-drawing-and-placing-in-xgegui) | Pictures, maps and places edited by hand in `xgegui` | L, in steps | after 1.0 |
| [P7](#p7-stop-and-go-on-later) | A game closed and gone on with later; the base for rewind | L | after 1.0 |

### P2. A playtest report

- **Why.** The loader finds names that do not exist, but not a rule that can never happen, a scene nobody reaches, or a game its first player always wins. Today a person has to notice.
- **There already:** the computer plays any game by looking ahead, and the board and card games by their own; a seed replays a game.
- **First step.** `xgecli <game> --playtest 20` plays seeds 1 to 20 and prints how many games ended, how long they took, the scores, who won by seat, and each rule, condition, state, scene and look that never came up, with its line and, for a failure, the seed.
- **Check:** a game with a rule nothing can set off is told so; the 80 games are run once and what is found is fixed or written down.
- **Limits.** Looking ahead is slow (a demo's thirty seconds takes minutes in a Debug build), so this is a tool run by hand, not part of `ctest`. "Never happened in 20 games" is a hint, not proof.

### P3. A download

- **Why.** A game can be given to somebody in one file ([packed games](reference/programs.md#packed-games)), but not the engine that plays it: [V7](#v7-the-release) ends in a tag, so playing means having CMake, a compiler and the libraries.
- **First step.** A CMake target that zips `output/Release` with the games and every library's licence. The build leaves out Microsoft's C++ runtime (`windeployqt --no-compiler-runtime`), so that has to go in too.
- **Check:** the author unzips it on a Windows machine with no Visual Studio, and it plays.
- **To settle:** Windows only at first (suggested); whether `xgegui` with Qt is in it.

### P4. A front page for the games

- **Why.** 80 games, and no way to look through them: `xgecli` wants a name and `xgegui` opens a file dialog. A game file says nothing of itself but its window's name, so [the shipped games](reference/games.md) keeps kinds and keys by hand.
- **First step.** An `<about>` at the top of a game (kind, players, one sentence), optional so no older file breaks; then a page in `xgegui`, shown when no game is named, with each game's picture (drawn as `--picture` does), its line and its best score.
- **Check:** every shipped game has one, held by a test, and the page opens any of them.
- **To settle:** the words in `<about>`; whether the kinds are a fixed list; whether the table in the reference is then checked against the games.

### P5. The player's own settings

- **Why.** Nothing belongs to the player: no volume, no keys of their own, nothing for someone who cannot tell two colours apart or must not see flashing. A left-handed player, or one whose laptop has no Pause key, edits the game file.
- **There already:** keys are only labels on actions, so one table over the bindings remaps every game with no game changed; colours are the engine's names, so they can be swapped in one place too.
- **First step.** A settings file beside the programs with a volume and a button-for-button table, used by `xgecli` and `xgegui`. Then the language half: text on the screen names keys ("SPACE TO PLAY AGAIN"), so a text needs a way to say "the key for this action".
- **Check:** a test plays Volley with other keys; a demo still plays with its own.
- **To settle:** the word for a key in a text, which is why this comes before the words freeze; which colour sets.

### P6. Drawing and placing in xgegui

- **Why.** The File tab edits any value, but as text: a bitmap is rows of characters, a level is a map of characters, a place is two numbers. 57 of the 80 games hold bitmaps and 33 have a map.
- **First step.** Selecting a `<bitmap>` in the File tab opens a grid to paint, its characters the inks, written back through `XmlText` so only those rows change. Then the same for a `<map>` with its pieces as the paint, then dragging an object on a paused game, then a button that plays a `<sound>`.
- **Check:** paint, undo and save change only the rows painted, held by a test; the result plays.
- **Limits.** Only a place written as two plain numbers can be dragged. One said by `<centered />`, an operation or a group's columns shows where it is said instead of being overwritten.

### P7. Stop and go on later

- **Why.** A long card or board game is lost when the window closes: a save holds numbers and looks, not places. Rewind ([backlog](#language-and-engine)) and starting a bug report from the moment it happened want the same thing, a whole game kept and put back.
- **There already:** `Game::Snapshot` holds all a frame changes and puts it back exactly, but only in memory and made of the engine's own objects.
- **First step.** A snapshot written as XML and read back by the same game (`xgecli --save` and `--load`), refused with a message when the game file has changed since. Then the programs offer to go on. Rewind keeps changes only, and is its own step.
- **Check:** for every game: play, save, load, play on, and the dump is the same as without the save.
- **To settle:** whether going on is the program's (suggested, no new word) or something a game says.

## Long term

### A camera and scrolling

- **Version 2, on hold by the author's choice** ([ideas](designs/57-ideas.md)).
- Positions, screen edges and collisions all assume the window is the world, so the design is worth writing before much more code leans on that.

### Two machines

- **Proposed, after 1.0.** Seats already split a game's keys by player, and a demo already writes a game as a seed and timed presses. A game played by turns needs only those presses sent, so board games are the start.
- An action game cannot do the same: each machine plays steps of its own length and drifts apart, so one would have to play and the other show it. Cards need the hidden hands kept from the other machine.

### Targets with limits

- **Proposed, after [W1](#w1-writing-out-by-the-words)** ([ideas](designs/57-ideas.md#targets-and-capability-profiles-long-term)). A profile says what a machine can do (colours, objects at once, voices, size), and `xgecli` says what of a game would not fit, before anything is written for that machine.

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
- **Computer players** ([computer players](designs/18-computer-players.md)): the searched games written out; more to `<knows>` (suits a player is out of, cards passed) when a game needs it; a round of looking-ahead tries run while the last pace plays (the game now waits for them, a hitch a person may feel); a hint in the strategy for points further off than two seconds (Lily Run, Hedgehop, Comet Run) and what a good move is in a puzzle (Capsules).
- **Demos** ([states-and-conditions](designs/07-states-and-conditions.md), [time](designs/29-time.md)): a demo recorded by hand (`--record`) where the author wants a better one than the computer's; recording the mouse and pads; following game-level `<random>`s; noticing an older recording; a demo driving the step itself so it replays exactly at any rate; whether a window with no `<framerate>` follows the screen.
- **Spawning and timers** ([pools-and-enemies](designs/10-pools-and-enemies.md)): only the front one of a column firing; timers whose numbers follow variables; a `<send>` after a `<spawn>` in one list ([lists](designs/15-lists.md)).
- **Scenes** ([scenes](designs/12-scenes.md)): drawing `<random>`s again on entering; maps of many screens (Robot Halls' larger grid of rooms); who entered and from which side; taking a copied condition or timer away.
- **Pieces** ([pieces](designs/13-pieces.md)): placing a waiting piece other than beside its spawner; a map's pieces taken from the pieces one by one; changing a numbered member (`rocks.2`) without naming it.
- **Platforms** ([platforming](designs/23-platforming.md)): air control.
- **Cells** ([groups](designs/06-groups.md#cells)): gliding between cells.
- **Board games** ([board-games](designs/26-board-games.md)): Backgammon's computer looking a roll deeper, and judging the cube beyond the race.
- **Cards** ([cards](designs/27-cards.md)): `<picked>` and `<starts>` in more forms; a trick following any variable; named values in rows. Dropped by the author as other forms of a game, not missing rules: Blackjack's shoe; Hold'em with more players, side pots or no limit; Hearts' passing all at once; TriPeaks and Golf (new games, not rules).
- **Rewind** (the author): play run backward a step at a time, beside `<undo />`. `<undo />` keeps a step for each press that changed the game (only the objects that changed, a few kilobytes a move); a rewind needs a step for every frame of an action game, so it wants a cheaper record (changes only, a ring of the last seconds) and a word for how far back. It shares its base with [P7](#p7-stop-and-go-on-later).
- **Pictures** ([pictures](designs/30-pictures.md), [animation-and-looks](designs/31-animation-and-looks.md)): decals, a hole the shape of a bitmap, pixels turned with a picture for touching.
- **Sound** ([sound](designs/33-sound.md)): silencing a state's music while current; the faint pulse where a loop meets its start.
- **Verbs** ([verbs](designs/14-verbs.md)): a verb added in one place: its structs in its own header, one list building both variants and the table.
- **Generating** ([generator](designs/40-generator.md), [writing-out](designs/41-writing-out.md)): what a target must write for each word ([W1](#w1-writing-out-by-the-words)); another target is a port of the runtime, not a generator ([ideas](designs/57-ideas.md)).
- **Collisions** ([collisions-open](designs/21-collisions-open.md)): a spatial broad phase for thousands of objects.

### The project

- **The reference's word list generated from the schema** (`docs/reference/words.md`). Held by the author: the word index in `docs/readme.md` stays hand made, with its groups, for now.

### Code

- **Memory that only grows a little:** Ravine's turned bitmaps, kept a degree at a time (about 33 MB after half a minute); a window's textures of pictures the game has let go of; the objects as written, kept for as long as the game is.
- **Controllers** (the author's idea): [seats](reference/input.md#seats) are built; a person or the computer plays each. Left: a demo driving the step itself (see Demos above).
- **xgegui's File tab:** the Live tab's own editors could go once File covers them.
- **The schema inside the programs:** the engine reads `games/xgedef.xsd` from the disk and loads no game without it. Built into the programs as well, it could be used, or written out again, when the file is gone.
- **Packed games** ([packages](designs/55-packages.md)): a Pack item in `xgegui`'s File menu; two games of one file name share one file in `saves/`, packed or not.
- **xgegui's Qt window on Windows** (the author): slow and uneven on some games, docked more than popped out, while SFML2 and SDL2 play them smoothly. xgegui now shows step, draw and paint times under the frame rate: the author's Windows numbers say where it goes.

## Waiting for a look on Windows

What only eyes, ears or MSVC can check. Whoever lands a change that needs one adds its line; the author deletes it once seen.

- **Backgammon:** the stacks read well, the cursor frames a point, and a hit checker shows on the bar; the computer's turn is easy to follow.
- **Five Dice:** the dice read well at their size, kept dice turn gold, the card's offers are easy to follow, and the two columns and the computer's turn read well.
- **Demos:** a title left ten seconds plays its game like a person would, in a window, and any key brings the title back.
- **Cannon Hill and Putt Park:** a cannon sits still on its hill (it rests within a quarter pixel) and drops into a crater dug under it; the computer (title 1) lands near you in still air and misses by the wind; Putt Park's cup feels fair, a firm putt running across it.
- **Klondike, Gin and Spades:** draw one shows one card and draw three three, U takes back a whole move, the automatic finish is easy to follow; a knock in Gin counts the cards laid off; a Spades computer that bids nil keeps out of tricks.
- **Computer pacing:** Five Dice's computer (a 0.8 s beat between keys, 0.25 s down the card) and Hold'em's (0.9 s) feel like a person playing.
- **Packed games:** a `.xge` from `output/<config>/packages/` plays with `xgecli` and opens in `xgegui` (File > Open Game lists them, the File tab's Unpack and Edit makes a folder beside it and opens that), sounds and all; Windows' own zip folder opens one renamed to `.zip`.
- **The engine's own fonts:** the build writes `embedded/fonts.cpp` and MSVC compiles it with no warning; Scaffold's title shows its keys line smooth among pixel letters; a `.xge` holds no font.
- **What xgecli prints** in place of the whole game: the libraries, the loading steps, and the play once its window is closed, on MSVC and in the Windows console.
- **F11 on each window library:** the whole screen and back, the game fitted with bars, the mouse still right, on SFML, SDL2, raylib, OpenGL, Vulkan, the four Direct3Ds (Win32's part written blind), and xgegui. Under Xvfb only SFML could be seen to change.
- **Games new since mid December:** Belfry, Burrow, Corner Hop, Crosswise, Crownfall, Fenceline, Foxfold, Hailword, Homefold, Millward, Mowline, Ravine, Sapper, Short Order, Starleap, Sunwell, Tin Row, Tumblers and Wicket play well and read well; so do Three Keys' magpie and marsh, Quadfall's hold and landing mark, Bead Drop's chains and Swarm Dive's looping queens.
- **xgegui:** the Help menu and About (every library's version, Copy Versions), the box for a value over several lines, the File tab's edit and reload, and the step, draw and paint times on the Qt window that plays unevenly.
- **The schema's documentation in an editor, not urgent:** hovering a tag in VS Code with the XML extension shows its sentence.

## Known untested

- Sanitizers: the whole of `xgetest` is clean under `-DXGE_SANITIZE=address`, as are its hidden long tests' random keys and damaged files; the board-game search on its own thread is clean under `-DXGE_SANITIZE=thread`. `xgegui` played and quit ten games under `address` with nothing of ours found (one leak inside the system's D-Bus library), and so did its File tab's editing: values typed and picked, a comment edited in its box, an element added that stops the load, undo, redo, save and reload.
- MSVC is checked by hand, not automatically; older versions are untested.
- A default build (no options) and one with only `-DXGE_WITH_OPENGL=ON` have no automatic check ([build-and-layout](designs/51-build-and-layout.md)); both built clean by hand after the default one was found not to link (SFML's audio carries its own MP3 decoder).
- Agents build in a Linux sandbox and cannot watch or listen, so how a game feels and sounds is unchecked.
