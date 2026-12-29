# Plan

What is next, and nothing else. This is the only list of work in the repository: the design files say why, and point here for what is open.

All of it is in **blocks**, each one goal, and a block is in **steps**, each one commit. [The blocks](#blocks) are listed in the order to do them, and written out below in that same order: what to do, why, and how to check it, so any can be picked up cold. After them come what is [held](#held), what waits [for a look](#waiting-for-a-look-on-windows), and what is [untested](#known-untested).

## Where things stand

- **88 games,** every one an original: arcade, grid puzzles, tables and tracks, boards, cards and dice ([the shipped games](reference/games.md)).
- **Every game has tests in XML,** over 2,200 in all, played by the engine and by both written-out programs ([a game's tests](reference/tests.md)).
- **Both generators write every game** as plain code, `windows-cpp` and `web-js`, and each written game passes its own tests ([generating](reference/programs.md#generating-a-program)).
- **Computer players** are named in the game file: a search for boards, rules of thumb for cards and dice, and a computer that plays any game by looking ahead. Every arcade game ships a demo it made.
- **A game can be watched without a window:** what happens in it, why, and pictures with their numbers ([the log](reference/programs.md#the-log)), and [a playtest](reference/programs.md#the-playtest-report) that says how it ends and what in it never comes up.
- **The engine** runs on SFML, SDL2, raylib, OpenGL, Vulkan and Direct3D 9 to 12, holds its own two fonts, and plays a game packed in one `.xge` file.
- **Every test passes on Linux and on Windows,** the long ones and the written-out games among them.
- **Version 1 is non-scrolling games.** A camera is [version 2](#version-2).

Blocks X and K are part done. Whatever needs no camera may come before 1.0, and there is no hurry (the author).

## Blocks

The number is the order, which may change; the letter is the block's name, which does not. **Chosen** is the author's word to go; **proposed** waits for it.

| | Block | What it gives | Size | Status |
|---|---|---|---|---|
| | **What a game world does** | | | |
| 1 | [X. Two ways to do one thing](#x-two-ways-to-do-one-thing) | a second physics (small fixed steps) and more searches, picked in the game file, and measured against the first | L, in steps | chosen |
| 2 | [M. Collections of methods](#m-collections-of-methods) | several known ways to do one thing, side by side: random numbers, board players, chasing, sight, sound and more | L, in steps | chosen |
| 3 | [B. Bodies](#b-bodies) | a real physics solver: things that stack and topple, ropes, hinges, springs | L, split first | chosen |
| | **How it is drawn** | | | |
| 4 | [H. Drawn by the graphics card](#h-drawn-by-the-graphics-card) | turning, mirroring, tinting and fading done as things are drawn, with no copies; today's drawing kept as the software one | L, in steps | chosen |
| 5 | [Q. Ways to show a map](#q-ways-to-show-a-map) | the same rows drawn straight down, with fronts, leaning or isometric, and switched as a game plays | L, in steps | chosen |
| 6 | [E. Light](#e-light) | darkness by degrees, soft and colored light, shadows, a torch's beam, day and night | L, in steps | chosen |
| 7 | [P. Particles](#p-particles) | sparks, smoke and rain by the hundred | M | chosen |
| | **What a player reads, picks and types** | | | |
| 8 | [Y. Words](#y-words) | a page of text laid out, a name typed in and kept, word games and text adventures | L, in steps | chosen |
| 9 | [I. Bars, menus and talk](#i-bars-menus-and-talk) | a gauge that follows a number, menus to move through, boxes of talk, things carried | L, in steps | chosen |
| 10 | [J. Joining in](#j-joining-in) | more pads, a button to join, teams, and a seat that anyone or anything can play | M, in steps | chosen |
| | **Larger games** | | | |
| 11 | [L. Places that go on](#l-places-that-go-on) | a scene that keeps running while the player is elsewhere, and characters who come and go | M | chosen |
| 12 | [Z. Random worlds](#z-random-worlds) | mazes, caves and islands made by chance, from noise and methods that work together | L, in steps | chosen |
| 13 | [S. Stop and go on later](#s-stop-and-go-on-later) | a game closed and gone on with, checkpoints, places to save; the base for rewind | L, in steps | chosen |
| 14 | [T. Rewind](#t-rewind) | play run backward a step at a time | L | the author's idea; proposed |
| | **What is still missing** | | | |
| 15 | [K. Kinds of game still missing](#k-kinds-of-game-still-missing) | the standard one-screen games the language cannot say cleanly | L, in steps | steps 2 to 4 done, the rest proposed |
| 16 | [O. Small gaps in the words](#o-small-gaps-in-the-words) | what games so far did without: timers, pieces, scenes, cards, sound | M, in steps | proposed |
| | **Making and releasing them** | | | |
| 17 | [W. The last words](#w-the-last-words) | a front page for the games, and the player's own keys and volume | M, twice | proposed |
| 18 | [D. An editor in xgegui](#d-an-editor-in-xgegui) | a game built and changed by hand: an editor in its own window with a toolbox, and a live tree to try things as it plays | L, in steps | chosen |
| 19 | [G. The generators' gaps](#g-the-generators-gaps) | a new game written out the first time, not only the shipped ones | M | proposed |
| 20 | [U. The programs' loose ends](#u-the-programs-loose-ends) | the Qt window's pace, the schema built in, packing from the menu, exact demos | M, in steps | proposed |
| 21 | [V. A language version](#v-a-language-version) | a file that says which version it was written for | S, built once | on hold: the author's choice |
| 22 | [R. Release 1.0](#r-release-10) | a tag, and a download that plays with nothing installed | S | chosen; the download proposed |
| | **Version 2** | | | |
| 23 | [2A. The camera](#2a-the-camera) | a world larger than the window, and what follows whom | L | on hold; step 1 proposed for before 1.0 |
| 24 | [2B. Layers](#2b-layers) | far hills that move slowly, and a score that stays put | M | on hold |
| 25 | [2C. A box to look through](#2c-a-box-to-look-through) | scrolling text, long lists, a small map, a split screen | L | on hold |
| 26 | [2D. Views that shrink with distance](#2d-views-that-shrink-with-distance) | a floor going away, a road, through the eyes | L | on hold |
| 27 | [2E. Games that show it](#2e-games-that-show-it) | a platformer, a shooter, a kart race, an adventure | L | proposed |
| | **Any time after** | | | |
| 28 | [3A. Smarter computer players](#3a-smarter-computer-players) | bots that team up or learn, and no wait while they think | L, in steps | proposed |
| 29 | [3B. Two machines](#3b-two-machines) | the same game played from two places | L, in steps | proposed |
| 30 | [3C. Targets with limits](#3c-targets-with-limits) | what of a game would not fit an old machine | M | proposed |

**Why this order.** It is a suggestion; the author picks.

- **X's first two steps, with B's design, before the rest of either.** B is the largest piece, so what it will be is best known early.
- **M's random numbers early:** nearly every game draws them, and Z's worlds are made of them. Its other steps can come at any time.
- **H before Q, E and P:** heights, half-dark and smoke all want pictures stretched, tinted and faded as they are drawn.
- **Y's page of text before I:** a box of talk holds one. Y's last step (orders picked from a panel) waits for I's menus.
- **S after Z and I,** as a random world is saved as its seed and the saves are picked from a menu; **T after S,** whose record it builds on.
- **K and O once the large blocks have settled their words,** since those may fill some of the gaps. Any one step of them can be taken early.
- **W, then D:** the editor edits every word, so it comes when they are nearly all there. Its two windows (step 2) stand alone and can come at any time.
- **G after the last new word.** V, then R, close it: the words freeze there.

**Working a block:**

- Do its steps in order, one commit each, and tick the step's box in that commit. When every box is ticked, delete the block here and its row above. The numbers left need not close up. What it leaves open goes in the block it belongs to, or in [O](#o-small-gaps-in-the-words) or [U](#u-the-programs-loose-ends).
- **A step is done** when its **Check** holds, `ctest` passes and there are no warnings. A step that cannot leave the tests green is too big: split it here first.
- **A step marked "the author" stops for the author.**
- **What is built joins up with what is there** (the author): any seat, view, map, light or save with any other that makes sense. Each block ends with a try of the odd pairs.
- When a word is removed, the reader refuses it with a message that names the new form, and a test holds that message.
- When many games change, one is moved first as the proof, then the rest in groups of about ten.
- **Sizes:** **S** under two hours, **M** half a day, **L** more than a day.
- The rules for any change are in [AGENTS.md](../AGENTS.md); what a language change must touch is in [the agent notes](agents/readme.md#changing-the-language).
- **When the plan and the code disagree, the code wins.** Check that a file or function still exists before changing it, and correct this file.

**Before 1.0** is everything down to R. [The vision](designs/01-vision.md#version-1) says what 1.0 is: its words freeze. A change that breaks a file is then a new version; a new optional word is not.

## What a game world does

### X. Two ways to do one thing

**Why.** This is a research project as much as an engine (the author): the same game played by two methods shows what each costs and where each fails. It is also for small machines. A processor with no multiply or divide may do many easy sums every frame more smoothly than a few hard ones that come in bursts.

**A method is picked in the game file** (the author): by an attribute on the tag it is about (`<search method>`), or by a tag of its own (`<physics method>`), with its own numbers. All the standard ones stay, side by side, the weaker ones too. With none named a game plays as today. A program can say otherwise for a game (`xgecli --physics`, `--search`), and later a [target](#3c-targets-with-limits), to compare.

**The two physics.** *Swept*, the default, and *stepped*: many small steps a second, each only comparing places, with fractions or in whole numbers. How they differ, and what each costs, is in [their design](designs/65-two-physics.md).

- [x] **1. A count of the work:** `xgecount` ([Counting the work](reference/engine.md#counting-the-work)). What the 88 games said, besides the physics:

  - Dockside's rope, drawn again every frame, takes more than any game's touches: about 150,000 hard sums (multiplies, divides, square roots) where the usual game takes 200. That is [drawing](#h-drawn-by-the-graphics-card), not physics.
  - Six games search a maze. In the four whose demos do, it is one to four times a second, each time over the whole map.

- [x] **2. The seam.** Moving things and finding touches behind one interface, the rules a touch runs shared. Nothing plays differently.
- [x] **3. Stepped,** with fractions: `xgecli --physics stepped`. Every game's own tests hold under it.
- [x] **3b. Measuring in every build:** `xgecli --measure`, each part of a frame timed, its memory and its work counted ([what a frame takes](reference/programs.md#what-a-frame-takes)).
- [x] **4. Stepped with whole numbers:** `xgecli --physics whole`, places in parts of a pixel and shifts for multiplies. Every game's own tests hold under it. Most hard sums left are in what every physics shares: how far each thing goes in a frame, and which pairs are near enough to meet.
- [x] **5. The searches:** `xgecli --search`, breadth first, Dijkstra, A* and a shared map ([finding a way](designs/66-finding-a-way.md)). The six games that search a maze play the same under each; A* looks at the fewest tiles.
- [x] **6. Finding what is near:** `<nearby>`, every pair, a grid or a sorted list ([what is near](designs/65-two-physics.md#what-is-near)). Every game plays the same under each; with 1,000 things moving, the last two take a twenty-fifth of the time.
- [ ] **7. Written out (L).** A program written out holds the method it is told to, and only that one, as code to be read: so a game studied from an old machine comes out close to how it was first written (the author). The game file says which, and `xgecli --generate` may say otherwise (`--physics`, `--search`, `--nearby`). Today both generators write swept, breadth first and every pair: they refuse the other physics and Dijkstra, and write breadth first for A* and a shared map, and every pair for `<nearby>`, which play the same. The searches first, then what is near, then the small steps, then whole numbers. **Check:** each written game passes its own tests under each.
- [ ] **8. The comparison (M),** a page in the designs: every game under each method, the mean, the worst frame and what played differently. Differences are noted, not mended, as long as the rules do what they say (the author).
- [ ] **9. The old machines' ways (M).** What early games really did, each a method a game can pick, so that a game studied from its own machine finds its parts here (the author). Heading for the nearest tile (`<hunt>` with no search), small steps and whole numbers are in already. Each says its cost and what plays differently:
  - places with one byte for the pixel and one for its fraction, coarser than [today's whole numbers](designs/65-two-physics.md#in-whole-numbers);
  - tables worked out before play, for sines, square roots and angles;
  - look only at what is near: the tile a thing stands on in place of every pair, or one row of the screen at a time;
  - work spread over frames: one of a formation moved in each, half the crowd thinking, a search a few tiles at a time;
  - a whole formation moved by one place, as `<lockstep />` things already could be;
  - stop redrawing what has not changed, starting with Dockside's rope.
- [ ] **10. In xgegui (S):** the physics picked in Options, and what a frame takes shown live as a game plays.

**A search with no tiles,** for ground walked freely between obstacles (tanks, robots). Its words are to be agreed with the author first; the pieces are known:

- **A visibility graph:** a point at each outward corner of each obstacle, moved out by half the walker's width; a line between every two that see each other. A* over the lines, from the walker to its target, gives the shortest way there is, which hugs the corners. Still obstacles are joined once, as the game loads, and again only when one moves or goes; the walker and its target are joined each time it looks.
- **Smoothing:** the way is rounded at each corner, so the walker turns as it goes and does not stop to.
- **Against it:** with many corners the lines grow with their square. A navigation mesh (the open ground cut into shapes, a way through them pulled tight) is the other to compare.

It uses the same test of sight as `<sees>`.

### M. Collections of methods

**Why.** What [block X](#x-two-ways-to-do-one-thing) does for physics and searching, for every part that has several well-known ways (the author): to compare them, to say an old game with the parts it was really made of, and to fit machines that cannot carry the best of them.

**Where a method is written** follows from what it changes:

- **It changes the game,** so it is the game's own, and named in its file. Pitfall's map is no table: each screen is a byte that a shift register makes from the one before, and back again when walked the other way, and its bits say what stands there.
- **It changes only the cost.** Then the file may name it, and a program or a [target](#3c-targets-with-limits) may take another. A machine with a few kilobytes of memory, such as an Arduino with a 128 by 64 screen, has no room for a table that a few shifts can make.

Each step: the ways, each picked by name; what each costs in time and in memory; and a game that shows them apart. The first two are the ones to begin with.

- [ ] **1. Random numbers (M).** Today: a Mersenne Twister, which takes 2.5 KB of memory. Beside it: a shift register (its width and taps given, stepped forward and back, its bits read as numbers), linear congruential, a fixed table as in Doom, and a shuffled bag that deals every one before any comes again. A game may have several going at once, one for its map and one for its play. The words are [drafted](designs/67-random-numbers.md), for the author to agree. **Check:** Fenlight, a small original game of 255 screens, none of them stored, that can be walked both ways.
- [ ] **2. Board players (M).** Today: negamax with alpha-beta. Beside it: plain minimax, greedy (one move ahead), and random play-outs (Monte Carlo). **Check:** each plays each at every board game shipped, and the scores are kept.
- [ ] **3. Chasing and crowds (M).** Today: straight at it, and the nearest tile. Beside it: heading it off, keeping apart and together as a flock does, a field of ways that a whole crowd follows, and rounds walked from a table.
- [ ] **4. Sight (M),** with [Light](#e-light). Today: a straight line to each thing. Beside it: shadows cast tile by tile, a line walked over tiles (Bresenham), and a ray stepped by how near the nearest wall is.
- [ ] **5. Sound (M).** Today: plain waves. Beside it: one wave bending another (FM), a wave drawn by hand (wavetable), noise from a shift register, and a plucked string (Karplus-Strong).
- [ ] **6. Drawing (M),** with [block H](#h-drawn-by-the-graphics-card)'s software way. Today: everything, every frame. Beside it: only what changed, a line of the screen at a time, and so many sprites to a line, the rest left out in turn, which is what made them flicker.
- [ ] **7. Moving in time (M).** Today: the time that passed. Beside it: fixed ticks, whole pixels a frame, and other ways of adding up a pull (Euler, Verlet).

Two more have blocks of their own: [mazes and maps made by chance](#z-random-worlds), and finding what is near, [block X](#x-two-ways-to-do-one-thing)'s step 6.

### B. Bodies

**Why.** `<knock>` meets things in pairs: they never turn from it, and one resting on another is held by special rules. A tower that topples, a crate on a crate, a bridge that sags and a rope that is cut need every touch and tie of a frame worked out together.

It is the largest piece here, and both generators write it out as well, so it stays as small as it can be: circles, boxes and convex polygons, touches and ties, and nothing else.

- [ ] **1. The design (M), and the author.** Written before any code, together with [block X](#x-two-ways-to-do-one-thing): how piles and ties are worked out in each of the two physics, or in the stepped one alone; our own solver or a library (one must also be readable code in a written-out game, in C++ and in JavaScript); and how it lives beside `<knock>`, `<land />` and `<ride />`, or takes their place.
- [ ] **2. Bodies that turn (L).** A knock off centre spins it, friction rolls it, and it comes to rest on a side. **Check:** a box dropped on a corner ends flat.
- [ ] **3. Piles (L).** **Check:** ten boxes stand still for a minute at 30, 60 and 144 frames a second, and fall when the lowest is taken.
- [ ] **4. Ties (M):** a pin, a stiff rod, a spring, a rope of links; each may break past a strain. **Check:** a pendulum keeps its length; a cut rope drops its load.
- [ ] **5. Both generators (L).** The same games pass their own tests.
- [ ] **6. Games:** a tower to knock down, a rope to cut, a bridge to build.

## How it is drawn

### H. Drawn by the graphics card

**Why.** The engine makes every picture, which is right: sizes are known when a game loads, everything is in one place ([`Resources`](designs/30-pictures.md)), and a game can be drawn and tested with no window. But it also makes a new picture for each whole degree a thing turns, up to 360 of one drawing, each a texture as well. A graphics card turns, mirrors, stretches, tints and fades a picture as it draws it, and every window library offers that.

So two ways, as in [block X](#x-two-ways-to-do-one-thing), and compared like them:

- **Software:** the engine does all of it, today's way. Kept for tests and frames with no window, and for hardware that cannot turn a sprite.
- **Hardware:** the engine still loads or draws each picture once; the window is told how to show it.

What to watch: nine of the shipped games turn things that touch by their **pixels**. A touch needs the turned shape whoever draws it, so it has to look the point up in the picture as it was, turned back, with no copy made.

- [ ] **1. How a picture is shown (M).** A picture, a place, a size, a turn about a point, mirrored, a tint and an opacity, handed to the window as one thing. The software way carries it out. **Check:** every game's frames are the same as before, pixel for pixel.
- [ ] **2. Touching with no copies (M).** The turned touch asks the unturned picture. **Check:** the nine games' tests pass; turned bitmaps are no longer kept for touching (Ravine's grow to about 33 MB in half a minute).
- [ ] **3. One library first (S):** SFML, with a switch to choose the way. **Check:** a turning game makes one texture a drawing, and its frame is near the software one. The window lets go of a texture when the game lets go of its picture.
- [ ] **4. The other libraries (L),** each saying what it can do; the engine does the rest for it. **Check:** the window test turns, mirrors, tints and fades in each.
- [ ] **5. Compared (S),** in block X's page: textures made, memory, time a frame, for every game that turns something.
- [ ] **6. A whole frame in software, shown as one picture (S):** the least a window library can be asked for.

### Q. Ways to show a map

**Why.** A game thinks in a flat grid, and how the grid is drawn can be a thing of its own: down with fronts, leaning, isometric or an uneven slant are [one feature](designs/60-views.md), three pairs of numbers. Because nothing but the drawing changes, a game can switch views as it plays (the author). Its walls are the [outlines](reference/pictures.md#outlines) of a map.

- [ ] **1. The author: the words,** and what a key means on a slant: along the grid, or up the screen. Suggested: along the grid, and a game may say otherwise.
- [ ] **2. A map's view (M).** Named ones, and the numbers for any other. What is on the map is drawn where the view puts it, nearer things over further ones. **Check:** a shipped game passes its own tests, unchanged, in every view.
- [ ] **3. Height (M).** Walls and ground that stand up, and the engine's own plain blocks from a color and a height; any piece may have its own picture instead, one a view if it likes.
- [ ] **4. The mouse (S).** A click finds its tile in every view.
- [ ] **5. Switched in play (S).** A command, at once or gliding over some seconds, the numbers moving from one view's to the other's. **Check:** the game's state is the same after a switch as without one.
- [ ] **6. Written out by both generators (M).**
- [ ] **7. A game** in which switching matters: something hidden behind a wall in one view is seen in another.

The views that shrink with distance (a floor going away, a road, through the eyes) come after [the camera](designs/57-ideas.md).

### E. Light

**Why.** A `<dark>` thing is drawn or not drawn: no glow, no color, no half light. The words are suggestions.

- [ ] **1. Opacity (S).** From 0 to 1, a live number: ghosts, fades, smoke. Block H's way of showing a picture carries it.
- [ ] **2. How dark a place is (M).** A scene's own darkness and its color, live, so day and night is a number that moves. A light lifts it, bright in the middle and fading to its reach. `<dark>` stays for what is not to be seen at all.
- [ ] **3. A light's color, flicker and shape (S):** the shape is a [`<sight>`](reference/states.md#sight)'s cone, for a torch.
- [ ] **4. Shadows (M).** Walls cut the light, by the same shape as the cone cut off by walls. **Check:** no light past a wall's corner.
- [ ] **5. Both ways of drawing (M).** Hardware blends it; software mixes it, at a smaller size if a full one is too slow. **Check:** the two are near each other.
- [ ] **6. Dark Manor by real lantern light,** and both generators.

### P. Particles

**Why.** `<spawn>` with a `<count>` throws a few shards, each a whole object with rules. Sparks, smoke, rain and dust want hundreds that touch nothing.

- [ ] **1. The author: the words.** Suggested: a named kind said once (how many, how long they live, their speed, spread and pull, and the colors, size and opacity they go through), then a steady stream from an object, or one burst by a command.
- [ ] **2. The engine (M).** Not objects: no names, no rules, no touches. **Check:** a thousand at once cost a set part of a frame; the same seed gives the same ones.
- [ ] **3. Written out by both generators (M).**
- [ ] **4. The shipped games:** where a burst or smoke would suit one.

## What a player reads, picks and types

### Y. Words

**Why.** A text is one line: anything longer is broken by hand, a row an object. And a name, a guess or an answer cannot be typed: Swarm Dive takes three initials in three states, each letter turned up and down and kept as a number.

What a page can hold comes before 1.0. What is longer than its box and slides through it comes [with the camera](designs/57-ideas.md#a-box-to-look-through).

**A page of text**

- [ ] **1. A width to fill (M).** Lines broken between words; left, right, centred, or both edges straight, the gaps between words stretched to fit; the space between lines and between paragraphs; a height, and what is too long for it goes to a next page. **Check:** the same breaks in the engine and both written-out programs.
- [ ] **2. Letters shown one by one (S),** at a speed, a key showing the rest.
- [ ] **3. A word of another color or font** inside a text (S).

**Typing**

- [ ] **4. Letters as typed (M).** A window reports the character typed beside the key pressed, since they are not the same on every keyboard. **Check:** the window test types a small letter, a capital and a digit in every library.
- [ ] **5. A field to type in (M).** A word an object holds: at most so many letters, of which kinds, with a cursor and backspace, and commands when done. The field says what is wanted and the engine how it is entered: a keyboard where there is one, else step 7's. It may ask for the arcade's way, a few letters each turned up and down, which suits three initials and nothing longer. **Check:** a test types, corrects and ends a name.
- [ ] **6. Names kept (S).** What is held goes where a number does: into a table of the best, from one object to another, and into a save. **Check:** Swarm Dive's three states become one field, and `<letter>` (a number shown as a letter), which only it uses, goes: a letter is a word of one. A table of the best can say a row's place, too.
- [ ] **7. An on-screen keyboard, the engine's own (M),** for systems with no keyboard (the author). It opens when a field is typed in with a pad, a mouse or a finger, shows only the letters the field takes, and closes when done; a game may give it a style and a place, and need not. Where a system has one of its own (a phone's), a written-out game uses that. **Check:** a name entered with a pad alone, in the engine and both programs, in a game that says nothing of a keyboard.

**Word games**

- [ ] **8. A word as a row of letters (M).** Its letters are members like any group's, so `<match>` tells which are right and which are only in it, a letter can be looked for, and a letter can lie on a cell. **Check:** a hidden-word game and a guess-in-six game, both original.
- [ ] **9. Lists of words (S).** A named list, in the game or a file beside it, to draw from and to ask whether a word is in it.
- [ ] **10. Two words as an order (M):** TAKE LAMP, a list of deeds and one of things, with others that mean the same. **Check:** a small text adventure: the page printed from the top down, an order typed under it, the screen cleared.
- [ ] **11. An order picked, not typed (S).** The same deeds and things chosen from a panel of deeds and from what is on the screen, so one adventure can be played either way. Made of block I's menus.

The word is `<word>`, not string: it says what it is to someone who has never programmed. No arithmetic on text: no cutting, joining or replacing. A game that needs one says so first.

### I. Bars, menus and talk

**Why.** Each is made by a trick, or not at all: Junk Storm's fuel gauge is a green strip with a black cover slid over it, a title's options are a key each, and nobody can say more than fits a line. The interface stays ordinary objects, with no word or layer of its own; with a camera, any object may [keep its place in the window](designs/57-ideas.md#layers-right-after-the-camera). The words are suggestions.

- [ ] **1. A bar (S).** A picture whose filled share follows a live number out of a most, in any of four directions, its color changing at a share; or a row of small pictures, so many full (hearts). **Check:** Junk Storm's gauge is one object.
- [ ] **2. A menu (M).** A list of choices with one marked, moved by keys, a pad or the mouse, each with commands; one may step a value (a level, a volume); a menu under a menu is a state pushed over it. **Check:** a shipped title's options become one.
- [ ] **3. Talk (M).** Who speaks, in a box of [laid out text](#y-words), pages turned by a key, and answers to choose from (a menu), each with commands. Its frame can be an [outline](reference/pictures.md#outlines).
- [ ] **4. Things carried (M).** An inventory as a holder, as cards have: so many places, like things counted together, one chosen to use. First tried with today's holders, to see what is missing.
- [ ] **5. A small adventure** of one screen a room that uses them all, with its tests and both generators.

### J. Joining in

**Why.** Four seats, but two pads, each tied to its seat. More than that, the author wants every part to work with every other: a game should never know or care who plays a seat.

So one rule holds this block and [two machines](#3b-two-machines) together: **a seat is presses, and anything that presses can sit in it.** A keyboard, a pad, the game's own computer, a recording, a program outside, a player far away. Any mix of them, changed while a game runs.

- [ ] **1. One way in for presses (M).** Each kind above behind the same small interface, a seat holding one at a time. A recording takes in the mouse and pads, not only keys. **Check:** one recorded play gives the same game from each of them.
- [ ] **2. More pads (S),** as many as there are seats, in every window library.
- [ ] **3. A button to join (M).** The pad or half of the keyboard that presses gets the next free seat, on a title or in play; leaving, or a pad pulled out, gives the seat back to the computer. **Check:** a test joins, leaves and joins again on another pad.
- [ ] **4. Teams (M).** Seats on one side: a score between them, no harm to each other if the game says so, the last side standing, and every player's score asked about at once. **Check:** two against two, and all against the computer.
- [ ] **5. A program outside in a seat (S):** told what is in play, answering with presses, over the pipe the written-out games' tests use. For a player's own bots. **Check:** a small one plays Volley.
- [ ] **6. A party game** for four, original, each seat filled any way.

A camera that keeps several players in sight, or splits, comes with [the camera](designs/57-ideas.md#a-box-to-look-through).

## Larger games

### L. Places that go on

**Why.** A scene left stands still until entered again, so nobody can cross a town while the player is indoors.

- [ ] **1. A scene that keeps running (S)** while another is current: unseen, unheard, its timers counting. **Check:** a candle burns down while the player is away.
- [ ] **2. A character that takes a way (M)** by itself, out of one scene and into the next, and a scene can tell who came in and from which side. **Check:** a cat leaves the hall and is found in the garden.
- [ ] **3. A game** of a few rooms and people with places to be at certain hours.

### Z. Random worlds

**Why.** A thing can start at a place drawn by chance, but a map cannot be made by it, but for a trick: every wall there, and some knocked out. [The methods](designs/58-random-worlds.md) are sorted by what they pass between them: a map of characters, and a field of numbers.

- [ ] **1. The author: the words,** and which methods come first. Suggested: those named in the steps.
- [ ] **2. The same everywhere (S).** Draws with a seed of their own, whole numbers, the same in the engine and both written-out programs. **Check:** one seed, three programs, the same thousand numbers.
- [ ] **3. Mazes (M).** Backtracker, Kruskal, division and sidewinder, and any of them with its dead ends opened. **Check:** every tile reached, one way only until the loops are opened, for a hundred seeds each.
- [ ] **4. Rooms and caves (M).** Rooms by division, cell rules, a random walk; loose parts joined or filled. **Check:** every open tile reached.
- [ ] **5. Noise (M).** Value, gradient, cell and midpoint; layered, ridged and warped; mixed by nesting; cut into a map's characters by levels.
- [ ] **6. Placing (S).** Evenly apart, by a field, or far from something.
- [ ] **7. Rooms drawn by hand, joined by chance (M),** and a check that it can be played: the key not behind its own door.
- [ ] **8. Compared (S):** work and memory of each, on [block X](#x-two-ways-to-do-one-thing)'s page. Eller's and the sidewinder need one row in memory, which is what a small machine has.
- [ ] **9. Two games,** original: a maze new each time, and an island to explore.

**After these:** tiles by who may lie beside whom, a plan of keys and locks before the rooms, rivers and plants that grow, noise that moves with time for water and fire.

### S. Stop and go on later

**Why.** A long card or board game is lost when the window closes: a save holds numbers and looks, not places. [Rewind](#t-rewind) and starting a bug report from the moment it happened want the same thing, a whole game kept and put back. `Game::Snapshot` already does it, but only in memory.

- [ ] **1. A game written out (L, split first).** A snapshot as XML, read back by the same game (`xgecli --save`, `--load`), refused with a message when the game file has changed since. **Check:** for every game: play, save, load, play on, and the dump is the same as without the save.
- [ ] **2. The programs offer to go on (S).** Suggested: the program's own, with no word in the game file. **The author** says.
- [ ] **3. A checkpoint (S).** A command that keeps the game as it is, and one that goes back to it when a life is lost. **The author:** the words, and what is not put back (the score, the lives).
- [ ] **4. Places to save (M).** Several saves with a menu to pick from ([block I](#i-bars-menus-and-talk)); the game may say where saving is allowed.
- [ ] **5. A random world saved (S)** as its seed and what has changed since. After [block Z](#z-random-worlds).

### T. Rewind

**Why.** Play run backward a step at a time (the author), beside `<undo />`. `<undo />` keeps a step for each press that changed the game, a few kilobytes a move; an action game changes every frame, so it needs a cheaper record. It shares its base with [block S](#s-stop-and-go-on-later).

- [ ] **1. The author: the words,** and how far back a game may go.
- [ ] **2. The record (M).** Changes only, in a ring of the last seconds. **Check:** every arcade game run back ten seconds is where it was, and the memory it takes is said.
- [ ] **3. The command (S),** at the speed play went or another. **Check:** a game rewound and played on with the same presses ends the same.
- [ ] **4. Both generators (M),** and an original game that is about it.

## What is still missing

### K. Kinds of game still missing

**Why.** A search through lists of the early arcade, console and home computer games found the kinds below still out of reach, or said only by a trick. Where they come from, what was tried, and what turned out to be sayable already is in [the survey](designs/56-missing-kinds.md). Each would be a new optional word, so none has to be in 1.0.

Each step brings its word and one original game that needs it, with the game's tests, and both generators. The words are suggestions. In the order of how much each opens for its size:

- [ ] **1. The author:** which of 5 to 8 are wanted.
- [x] **2. Pieces that touch (M).** Tidepool and Bramble.
- [x] **3. One cell beside (S).** Geode.
- [x] **4. The second stick (S).** Picnic.
- [ ] **5. A step toward something, on cells (S).** `<hunt>` by hops for a piece on cells, four or eight ways, instead of eight conditions. Opens the turn-by-turn chase (Robots). **Check:** two robots that step onto one cell both go.
- [ ] **6. Moves by distance (M).** In `<moves>`, up to so many steps, round what is in the way, with ground that costs more, and the computer's search knowing it. Opens Archon's kind and small war games. **Check:** the cells marked are exactly those in reach.
- [ ] **7. Chess by its rules (M).** A step only when it takes, a first move of its own, castling, en passant, and check. Crownfall left [check](designs/26-board-games.md) out on purpose, so this is worth it only for real chess. **Check:** known positions give the known number of moves.
- [ ] **8. A loop that catches (M).** What a line drawn any way has closed round (Quantum's kind). **Check:** one inside is caught, one outside is not.

**Trial games, probably with no new word:** a team sport (soccer or hockey on one screen), a sowing game (Awari's kind), a mirror puzzle on cells, a ruling game (Hamurabi's kind). Each is an M; what one cannot say comes back here.

### O. Small gaps in the words

**Why.** Each was met while a game was built or its design written, and left because that game did without. None is large enough for a block of its own. The words freeze at 1.0, so a gap whose filling would change files is settled before then.

- [ ] **1. The author:** which of these are wanted. The rest go to [held](#held).
- [ ] **2. Spawning and timers (S)** ([pools and enemies](designs/10-pools-and-enemies.md), [lists](designs/15-lists.md)). Only the front one of a column fires; a timer's numbers follow variables; a `<send>` after a `<spawn>` in one list.
- [ ] **3. Pieces (S)** ([pieces](designs/13-pieces.md)). A waiting piece placed other than beside its spawner; a map's pieces taken from the pieces one by one; a numbered member (`rocks.2`) changed without naming it.
- [ ] **4. Scenes (S)** ([scenes](designs/12-scenes.md)). `<random>`s drawn again on entering; a copied condition or timer taken away; a map of many screens.
- [ ] **5. Movement (S).** Air control in a jump ([platforming](designs/23-platforming.md)); gliding between cells, and a chain that wraps round its map ([groups](designs/06-groups.md#cells)).
- [ ] **6. Ends (S).** "No legal move" as a loss in action games.
- [ ] **7. Cards (S)** ([cards](designs/27-cards.md)). `<picked>` and `<starts>` in more forms; a trick following any variable; named values in rows.
- [ ] **8. Pictures (S)** ([pictures](designs/30-pictures.md), [looks](designs/31-animation-and-looks.md)). Decals; a hole the shape of a bitmap.
- [ ] **9. Sound (S)** ([sound](designs/33-sound.md)). A state's music silenced while it is current; the faint pulse where a loop meets its start.
- [ ] **10. Conditions (S)** ([states and conditions](designs/07-states-and-conditions.md)). Each object of a class compared with a number of its own; conditions written on an object.
- [ ] **11. Baseline serves in turn (S),** as tennis does. It serves to the near end every time now, and that end loses five matches in six when the computer plays both.
- [ ] **12. A refused command that does not end its list (S to look, then split; the author's, in no set order).** Today [what is written after a refused command is not done](reference/commands.md#a-press-that-cannot-be-done). It was made so that a `<fire>` with no shot left plays no firing sound ([why](designs/08-input.md#a-press-that-cannot-be-done)), but nothing in the file says that the sound hangs on the shot. The list would run on, and what depends on a command would say so.
  - **First, who leans on it.** A rough count of the shipped files: about 240 places in 60 of the 84 games have something after a command that can be refused, mostly a `<send>`, `<spawn>`, `<hop>`, `<pick>`, `<place>` or `<fire>`, and mostly a sound or a change of look. Many of them may never be refused in play. Running every game's tests with the stop turned off finds the ones that matter.
  - **Then the form.** A `<condition>` round the command and its answers works where the game can ask first (how many shots are out). Whether a move is legal, only the command knows: there an answer held by the command itself, as the `<otherwise>` of a key's `<trigger>` and of `<enter>` is, may fit.
  - **It is uneven today:** a refusal inside a `<condition>` in an action ends only that condition's list, and the action goes on.
  - **Check:** the games changed pass their tests, in the engine and both written-out programs.

## Making and releasing them

### W. The last words

Two pieces that each add a word to the language. Both words would be optional, so either can also come after 1.0 without breaking a file. They come before 1.0 because a first release is where a player looks for them, and before [the editor](#d-an-editor-in-xgegui), which edits every word.

#### A front page for the games

**Why.** 88 games, and no way to look through them: `xgecli` wants a name and `xgegui` opens a file dialog. A game file says nothing of itself but its window's name, so [the shipped games](reference/games.md) keeps kinds and keys by hand.

- [ ] **1. The author: the words.** Suggested: an optional `<about>` at the top of a game with `<kind>`, `<players>` and one sentence, the kinds a fixed list.
- [ ] **2. The word (S).** Schema, reader, reference, and every shipped game. **Check:** a test holds that every shipped game has one, and that the table in the reference agrees.
- [ ] **3. The page (M).** `xgegui` with no game named shows each game's picture (drawn as `--picture` does), its sentence and its best score. **Check:** it opens any of them.

#### The player's own settings

**Why.** Nothing belongs to the player: no volume, no keys of their own, nothing for someone who cannot tell two colors apart. A left-handed player, or one whose laptop has no Pause key, edits the game file. Keys are only labels on actions, so one table remaps every game with no game changed.

- [ ] **1. Volume and keys (M).** A settings file beside the programs with a volume and a button for button table, used by `xgecli` and `xgegui`. **Check:** a test plays Volley with other keys, and a demo still plays with its own.
- [ ] **2. The author: the word** for "the key for this action" in a text, since the screens name keys (SPACE TO PLAY AGAIN).
- [ ] **3. That word (M),** in the shipped games' texts. **Check:** a remapped game's title names the new key.
- [ ] **4. Colors (M).** Another set of the engine's colors, swapped in the one place they are read. **The author** picks which.

### D. An editor in xgegui

**Why.** The File tab edits any value, but as rows of XML beside a game that wants the room. The author wants a real editor, with toolbars and a toolbox and everything changeable in the easiest way, in a window of its own. The tree beside the game shows live data only: changing it is for trying things as the game plays, and is never saved. The layout and the reasons are in [the editor](designs/59-editor.md).

- [ ] **1. The author: the layout,** from the sketch.
- [ ] **2. Two windows (M).** The File tab moves into the editor, opened by a button, as text or as a tree; the game's window keeps the live tree, with the selected thing's details under it. **Check:** nothing the File tab does is lost.
- [ ] **3. Live things by hand (M).** Click one in the game to select it, drag it, change any of its numbers as it plays. **Check:** a reset puts all of it back, and the file is untouched.
- [ ] **4. From the game to the file (S).** A button opens the editor at the element of the selected object, by its name.
- [ ] **5. Fields (L).** Every element the schema allows, as fields; rules as sentences whose words can be changed. **Check:** every element of every shipped game can be reached and changed.
- [ ] **6. The rules in other words (L).** [Blocks, like C, and like BASIC](designs/59-editor.md#ways-to-read-the-rules), beside the XML, any two at once and always in step. Only the edits that make sense in one (the author). The exact wording of the two text ones is settled with the author first. [The mockup](designs/mockups/editor-views.html) shows how they work together, and is deleted when this step is done. **Check:** every element of every shipped game shows in each, and an edit made in one changes only its own characters in the file.
- [ ] **7. Paint a picture (M).** A `<bitmap>` as a grid, its characters the inks. **Check:** paint, undo and save change only the rows painted.
- [ ] **8. Paint a map (M),** the map's pieces as the paint.
- [ ] **9. Hitboxes and paths (M):** a box dragged over its picture, a path by its points.
- [ ] **10. The drawer (M).** Pieces, pictures, sounds to hear, numbers, problems, and [the log](designs/52-cli.md) as the game plays, which only `xgecli` can show now.
- [ ] **11. Random worlds tried (S):** the seed or a number changed, and the map with it. After [block Z](#z-random-worlds).
- [ ] **12. A new game (S)** from a small working one.

### G. The generators' gaps

**Why.** Both generators write every shipped game, and so know every word, but not every use of one: a use no shipped game makes may be refused, by name. Each target's stylesheets hold those refusals (the templates with `mode="knows"` that say something), and nobody has looked at which of them a new game would soon meet.

- [ ] **1. The list (S).** The refusals of both targets gathered in one table, by word, and which of the two makes each. [Places](reference/states.md#which-things) are the newest: a condition on cells (Geode's variables would go), `<touching>` or `<nearest>` beside another place, and several kinds of thing in one class are not written yet. Nor is an [outline](reference/pictures.md#outlines) with a `class=`, one among several looks, one touched by its pixels, or a shape's picture that is not a bitmap. Of [noticing](reference/states.md#noticing), what blocks a sight or a noise must be a plain box and stand on no map; and `windows-cpp` wants a `<heading>` on what has a `<sight>`, and the same `<past>` classes on all of them. Of [forces](reference/objects.md#air-water-and-gravity), what blows, holds up or flows must stand on no map, and a `<ride>` with a share comes last in its rule. **The author** says which matter.
- [ ] **2. Games never seen (M).** Five or six small games of known words, written as a newcomer would (the guide's Rally already writes out with both), each written, built and played by its tests. What is refused or plays wrong is filled in, a word at a time. **Check:** they join `xge/tests/written/descriptions/` with nothing added for them.
- [ ] **3. The worst of the list (M, in steps)** as the author picked.

### U. The programs' loose ends

**Why.** Things about the programs and the code that a player or the next change would trip on. Nothing here touches the language.

- [ ] **1. xgegui's Qt window on Windows (M).** Slow and uneven on some games, docked more than popped out, while SFML and SDL2 play them smoothly. **The author:** the step, draw and paint times under the frame rate, which say where it goes.
- [ ] **2. The schema inside the programs (S).** The engine reads `games/xgedef.xsd` from the disk and loads no game without it. Built in as well, it is used, or written out again, when the file is gone.
- [ ] **3. Packed games (S)** ([packages](designs/55-packages.md)). A Pack item in `xgegui`'s File menu; two games of one file name no longer share one file in `saves/`.
- [ ] **4. Demos (M)** ([time](designs/29-time.md), [states and conditions](designs/07-states-and-conditions.md)). A demo drives the step itself, so it replays exactly at any rate; it follows game-level `<random>`s; an older recording is noticed; whether a window with no `<framerate>` follows the screen. The author may record one by hand (`--record`) where the computer's is poor.
- [ ] **5. A verb added in one place (M)** ([verbs](designs/14-verbs.md)): its structs in its own header, one list building both variants and the table.
- [ ] **6. Memory (S).** The objects as written are kept for as long as the game is.

### V. A language version

**Why.** A file says which version it was written for, and each breaking change ships a stylesheet that upgrades older files.

**On hold.** The author is not sure about version numbers. All of it was built in commit `63b6b9b` and taken out again; `git cherry-pick 63b6b9b` brings it back, though the tree has moved since. Without it 1.0 can still be released, and a file with no version then reads as version 1 for good.

- [ ] **1. The author:** in or out for 1.0.
- [ ] **2. The attribute (S).** `<game version="1">`, a whole number, on every shipped game; a file with none is version 1; a newer one is refused with a message. **Check:** a test loads a game with, without and with a newer version.
- [ ] **3. The upgrade (S).** `xgecli <game> --upgrade` runs the stylesheets in `games/upgrades/` from the file's version to the current one, each file kept byte for byte where nothing changes. **Check:** a test upgrades a copy of a game and loads it.
- [ ] **4. Docs (S).** [The game file](reference/format.md), [programs](reference/programs.md), [file-format](designs/02-file-format.md).

### R. Release 1.0

- [x] **1. Suites green (S)** on Linux and on Windows, a Release build with no warnings.
- [ ] **2. A download (S), proposed.** A game can be given in one file, but not the engine that plays it: today playing means having CMake, a compiler and the libraries.
  - A CMake target that zips `output/Release` with the games and every library's licence. The build leaves out Microsoft's C++ runtime (`windeployqt --no-compiler-runtime`), so that goes in too.
  - Suggested: Windows only at first, with `xgegui` and Qt in it.
  - **Check, the author:** unzipped on a Windows machine with no Visual Studio, it plays.
- [ ] **3. The camera on paper (M), proposed.** [Block 2A](#2a-the-camera)'s first step, done now so that no word 1.0 freezes stands in the camera's way.
- [ ] **4. The suites once more (S)** on the commit that will be tagged: `ctest`, `build/long` and `build/generated`, on both systems.
- [ ] **5. The author: `master` and the tag.**

```
git fetch origin
git checkout master
git merge --ff-only origin/working
git tag v1.0
git push origin master v1.0
git checkout working
```

## Version 2

The camera and all that needs one. Positions, screen edges and collisions all assume today that the window is the world. **On hold by the author's choice** until 1.0 is out, but for the first step.

### 2A. The camera

- [ ] **1. The author: on paper.** [The camera](designs/57-ideas.md#a-first-shape-to-be-talked-over) and the layers talked over again and written out. Proposed for before 1.0 ([block R](#r-release-10)).
- [ ] **2. A world and a camera for each scene (L):** following, a screen at a time, or along a path. Split into steps once the shape is agreed.

### 2B. Layers

- [ ] **1. [Layers](designs/57-ideas.md#layers-right-after-the-camera) (M),** right after the camera: what is drawn over what, how fast each follows, and what keeps its place in the window.

### 2C. A box to look through

- [ ] **1. [A view of a part](designs/57-ideas.md#a-box-to-look-through) (L, split first):** text and lists that scroll, a small map, a split screen, a camera that keeps several players in sight.

### 2D. Views that shrink with distance

- [ ] **1. [The three views](designs/60-views.md) (L, split first):** a floor going away, a road, through the eyes. After [block Q](#q-ways-to-show-a-map).

### 2E. Games that show it

- [ ] **1. The author:** which of these. A scrolling platformer, a scrolling shooter, a kart race on a floor going away, a dungeon new each time, and a large adventure that uses nearly everything.

## Any time after

These need no camera, and nothing before them needs them.

### 3A. Smarter computer players

**Why.** The computer plays every game, but alone and always the same ([computer players](designs/18-computer-players.md)). Not talked over yet.

- [ ] **1. The author: what is wanted.** Bots that work as a team, or that learn from playing. A bot from outside in a seat ([block J](#j-joining-in)) is a way to try them.
- [ ] **2. No hitch while it thinks (S).** The game waits for a round of looking ahead; it could run while the last pace plays.
- [ ] **3. What a good move is in a puzzle (M),** such as Capsules, which looking ahead cannot tell.
- [ ] **4. Backgammon (M)** a roll deeper, and the cube judged beyond the race ([board games](designs/26-board-games.md)).
- [ ] **5. More in `<knows>` (S),** such as the suits a player is out of, when a game needs it.

### 3B. Two machines

**Why.** A demo already writes a game as a seed and timed presses, and by [block J](#j-joining-in) a player far away is one more thing in a seat. Any seat may be the computer's or a program's, on whichever machine.

- [ ] **1. To oneself (M; the author).** Two games in one program joined by a pretend line, with a delay and losses to choose, or two programs by a real one. All the rest can then be tested with nobody there.
- [ ] **2. Games by turns (M).** Only the presses are sent. Cards need the hidden hands kept from the other machine.
- [ ] **3. Action games (L).** Each machine plays steps of its own length today, and would drift apart. Either one plays and the others show it, or all play the same whole-number steps ([block X](#x-two-ways-to-do-one-thing)) and send only presses.

### 3C. Targets with limits

**Why.** A profile says what a machine can do: colors, objects at once, voices, size ([ideas](designs/57-ideas.md#targets-and-capability-profiles-long-term)).

- [ ] **1. The author: the first machine,** and whether its profile is a file beside the engine.
- [ ] **2. The report (M).** `xgecli` says what of a game would not fit, before anything is written for that machine.

## Held

Not work: looked at, and waiting for a reason. One that finds its reason goes into a block.

- **Win and lose as built-in words** (the author: wait). The shipped games share a title, play and over for convenience; it is not part of every game.
- **Moves as timelines** (key sequences, blocking, hit-stun, rounds). Animations that run once and a hitbox for each frame are built, and Sparring proves them. Stop before combos.
- **A deck of single cards,** each its own picture and numbers ([cards](designs/27-cards.md)): until a game cannot be written without it.
- **Sums among cards** (Cribbage's fifteens) and **a partner's hand played for them** (Bridge): each a word for a single game, so it waits for the game.
- **Other forms of card games,** dropped by the author: Blackjack's shoe; Hold'em with more players, side pots or no limit; Hearts' passing all at once; TriPeaks and Golf.
- **The reference's word list made from the schema.** The author keeps the index in `docs/readme.md` made by hand.
- **The written checks** (`xge/tests/written/`) stay until the author says they can go ([game tests](designs/42-game-tests.md)). Every rule they hold has an XML test; only what a page or program looks like inside, and a frame far too long, are theirs alone.

## Waiting for a look on Windows

What only eyes and ears can judge; everything a test can ask is asked. Whoever lands a change that needs one adds its line; the author deletes it once seen.

**Do they look and feel right?**

- **Walls that draw themselves:** Crumbs' new maze (its size, its speeds, its lanes), Crates' planks, Snake's pipe and Wicket's hedges.
- **Games new since mid December:** Belfry, Burrow, Corner Hop, Crosswise, Crownfall, Fenceline, Foxfold, Hailword, Homefold, Millward, Mowline, Ravine, Sapper, Short Order, Starleap, Sunwell, Tin Row, Tumblers and Wicket; and since then Bramble, Geode, Lampkeeper, Picnic, Puddle Pop (does a blast throw the ducks far enough to be fun?), Slyfoot (is the dog fair, and its light easy to read?), Tidepool and Updraft (are the belt and the power easy to follow?). Also Three Keys' magpie and marsh, Quadfall's hold and landing mark, Bead Drop's chains and Swarm Dive's looping queens.
- **Riding a log** in Lily Run, and a floe in Snow House: a third of you must be on it now.
- **Boards, cards and dice:** Backgammon's stacks, cursor and bar; Five Dice's card and gold kept dice; Klondike's draw of one or three, undo and automatic finish; a knock in Gin.
- **Cannon Hill and Putt Park:** the computer lands near you in still air and misses by the wind; the cup feels fair.
- **The computer's pace:** Five Dice, Hold'em and Backgammon feel like a person playing, and their turns are easy to follow.
- **Demos:** a title left ten seconds plays its game like a person would.

**Do they work on a real screen?**

- **A pad's right stick** in Picnic, on each window library.
- **F11 on each window library:** the whole screen and back, the game fitted with bars, the mouse still right. Under Linux only SFML could be seen to change.
- **xgegui:** Help and About, the box for a value over several lines, the File tab's edit and reload, a `.xge` opened and unpacked.
- **A `.xge` renamed to `.zip`** opens in Windows' own zip folder.
- **What `xgecli` prints** reads well in the Windows console.
- **Scaffold's title:** its keys line smooth among pixel letters, from the fonts inside the engine.

## Known untested

- **How a game feels and sounds:** agents build in a Linux sandbox and cannot watch or listen.
- **MSVC** is checked by hand, by the author; older versions are untested.
- **A default build** (no options) and one with a single backend have no automatic check ([build-and-layout](designs/51-build-and-layout.md)).
- **Sanitizers** are run by hand: `xgetest` was clean under `address`, and the board search on its own thread under `thread`, when last tried.
