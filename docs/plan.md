# Plan

What is next, and nothing else. This is the only list of work in the repository: the design files say why, and point here for what is open.

All of it is in **blocks**, each one goal, and a block is in **steps**, each one commit. [The blocks](#blocks) are listed in the order to do them, and written out below in that same order: what to do, why, and how to check it, so any can be picked up cold. After them come what is [held](#held), what waits [for a look](#waiting-for-a-look-on-windows), and what is [untested](#known-untested).

## Where things stand

- **84 games,** every one an original: arcade, grid puzzles, tables and tracks, boards, cards and dice ([the shipped games](reference/games.md)).
- **Every game has tests in XML,** over 2,200 in all, played by the engine and by both written-out programs ([a game's tests](reference/tests.md)).
- **Both generators write every game** as plain code, `windows-cpp` and `web-js`, and each written game passes its own tests ([generating](reference/programs.md#generating-a-program)).
- **Computer players** are named in the game file: a search for boards, rules of thumb for cards and dice, and a computer that plays any game by looking ahead. Every arcade game ships a demo it made.
- **A game can be watched without a window:** what happens in it, why, and pictures with their numbers ([the log](reference/programs.md#the-log)), and [a playtest](reference/programs.md#the-playtest-report) that says how it ends and what in it never comes up.
- **The engine** runs on SFML, SDL2, raylib, OpenGL, Vulkan and Direct3D 9 to 12, holds its own two fonts, and plays a game packed in one `.xge` file.
- **Every test passes on Linux and on Windows,** the long ones and the written-out games among them.
- **Version 1 is non-scrolling games.** A camera is [version 2](#version-2).

Only block K is part done. Whatever needs no camera may come before 1.0, and there is no hurry (the author).

## Blocks

The number is the order, which may change; the letter is the block's name, which does not. **Chosen** is the author's word to go; **proposed** waits for it.

| | Block | What it gives | Size | Status |
|---|---|---|---|---|
| | **Words the others lean on** | | | |
| 1 | [N. The next scene](#n-the-next-scene) | on to the next scene, back to the one before, this one again, or one by number, with nothing counted by hand | L, in steps | chosen |
| 2 | [C. Which things](#c-which-things) | one way to ask what is near, in sight, that way or in an area, used in every condition and command | L, in steps | chosen |
| 3 | [M. Maps that draw themselves](#m-maps-that-draw-themselves) | a map says where the walls are; the corners, ends and T shapes draw themselves | L, in steps | chosen |
| | **What a game world does** | | | |
| 4 | [A. What a thing notices](#a-what-a-thing-notices) | a cone of sight, noises, and a memory: stealth on one screen | M, in steps | chosen |
| 5 | [F. Forces](#f-forces) | belts, wind, water and blasts that push | M, in steps | chosen |
| 6 | [X. Two ways to do one thing](#x-two-ways-to-do-one-thing) | a second physics (small fixed steps) and more searches, chosen as a window library is, and measured against the first | L, in steps | chosen |
| 7 | [B. Bodies](#b-bodies) | a real physics solver: things that stack and topple, ropes, hinges, springs | L, split first | chosen |
| | **How it is drawn** | | | |
| 8 | [H. Drawn by the graphics card](#h-drawn-by-the-graphics-card) | turning, mirroring, tinting and fading done as things are drawn, with no copies; today's drawing kept as the software one | L, in steps | chosen |
| 9 | [Q. Ways to show a map](#q-ways-to-show-a-map) | the same rows drawn straight down, with fronts, leaning or isometric, and switched as a game plays | L, in steps | chosen |
| 10 | [E. Light](#e-light) | darkness by degrees, soft and colored light, shadows, a torch's beam, day and night | L, in steps | chosen |
| 11 | [P. Particles](#p-particles) | sparks, smoke and rain by the hundred | M | chosen |
| | **What a player reads, picks and types** | | | |
| 12 | [Y. Words](#y-words) | a page of text laid out, a name typed in and kept, word games and text adventures | L, in steps | chosen |
| 13 | [I. Bars, menus and talk](#i-bars-menus-and-talk) | a gauge that follows a number, menus to move through, boxes of talk, things carried | L, in steps | chosen |
| 14 | [J. Joining in](#j-joining-in) | more pads, a button to join, teams, and a seat that anyone or anything can play | M, in steps | chosen |
| | **Larger games** | | | |
| 15 | [L. Places that go on](#l-places-that-go-on) | a scene that keeps running while the player is elsewhere, and characters who come and go | M | chosen |
| 16 | [Z. Random worlds](#z-random-worlds) | mazes, caves and islands made by chance, from noise and methods that work together | L, in steps | chosen |
| 17 | [S. Stop and go on later](#s-stop-and-go-on-later) | a game closed and gone on with, checkpoints, places to save; the base for rewind | L, in steps | chosen |
| 18 | [T. Rewind](#t-rewind) | play run backward a step at a time | L | the author's idea; proposed |
| | **What is still missing** | | | |
| 19 | [K. Kinds of game still missing](#k-kinds-of-game-still-missing) | the standard one-screen games the language cannot say cleanly | L, in steps | steps 2 to 4 done, the rest proposed |
| 20 | [O. Small gaps in the words](#o-small-gaps-in-the-words) | what games so far did without: timers, pieces, scenes, cards, sound | M, in steps | proposed |
| | **Making and releasing them** | | | |
| 21 | [W. The last words](#w-the-last-words) | a front page for the games, and the player's own keys and volume | M, twice | proposed |
| 22 | [D. An editor in xgegui](#d-an-editor-in-xgegui) | a game built and changed by hand: an editor in its own window with a toolbox, and a live tree to try things as it plays | L, in steps | chosen |
| 23 | [G. The generators' gaps](#g-the-generators-gaps) | a new game written out the first time, not only the shipped ones | M | proposed |
| 24 | [U. The programs' loose ends](#u-the-programs-loose-ends) | the Qt window's pace, the schema built in, packing from the menu, exact demos | M, in steps | proposed |
| 25 | [V. A language version](#v-a-language-version) | a file that says which version it was written for | S, built once | on hold: the author's choice |
| 26 | [R. Release 1.0](#r-release-10) | a tag, and a download that plays with nothing installed | S | chosen; the download proposed |
| | **Version 2** | | | |
| 27 | [2A. The camera](#2a-the-camera) | a world larger than the window, and what follows whom | L | on hold; step 1 proposed for before 1.0 |
| 28 | [2B. Layers](#2b-layers) | far hills that move slowly, and a score that stays put | M | on hold |
| 29 | [2C. A box to look through](#2c-a-box-to-look-through) | scrolling text, long lists, a small map, a split screen | L | on hold |
| 30 | [2D. Views that shrink with distance](#2d-views-that-shrink-with-distance) | a floor going away, a road, through the eyes | L | on hold |
| 31 | [2E. Games that show it](#2e-games-that-show-it) | a platformer, a shooter, a kart race, an adventure | L | proposed |
| | **Any time after** | | | |
| 32 | [3A. Smarter computer players](#3a-smarter-computer-players) | bots that team up or learn, and no wait while they think | L, in steps | proposed |
| 33 | [3B. Two machines](#3b-two-machines) | the same game played from two places | L, in steps | proposed |
| 34 | [3C. Targets with limits](#3c-targets-with-limits) | what of a game would not fit an old machine | M | proposed |

**Why this order.** It is a suggestion; the author picks.

- **N, C and M first.** N is the smallest, and eleven games want it now. C changes words already in use, and A, F and B ask through it. M's walls are what Q draws.
- **A before E:** a torch's beam is A's cone. **F** needs only C.
- **X's first two steps, with B's design, before the rest of either.** B is the largest piece, so what it will be is best known early.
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

## Words the others lean on

### N. The next scene

**Why.** Eleven games play their scenes one after another, and each says by hand what the file's order already says: 51 `<way>`s called `next` or `again`, the scene's number counted in a variable (six games), and the last scene's rule copied out only to end the game. Fifty levels would be fifty of each. What was looked at is in [the design](designs/12-scenes.md#one-after-another).

```xml
<enter><next /><otherwise><push state="over" /></otherwise></enter>   <!-- the last leads nowhere: the game is won -->
<enter><previous /></enter>                                           <!-- back one -->
<reset><current /></reset>                                            <!-- this one again -->
<enter><number>title.room</number></enter>                            <!-- by its place in the file, from 1 -->
<content>room </content><number><scene /></number>                    <!-- which one this is -->
```

Every step is made in the schema, the reader, the engine, both generators, the reference and the tests at once, and its first game moves with it.

- [x] **1. The author: the words** above.
- [x] **2. The next, the one before, and this one again (M).** `<next />`, `<previous />` and `<current />` in `<enter>` and `<reset>`, in the order written, a scene made `from=` another counted where it stands. Asked in a state pushed over the scenes (paused, over), they mean the state under it. A game with no scenes that says one stops the load. **Check:** Geode loses its five ways and its tests hold; `next` in the last scene, and `previous` in the first, do nothing and are said in the log.
- [x] **3. When there is none (S).** `<otherwise>` in `<enter>`, as `<trigger>` has it in a key. **Check:** one `out` condition serves all of Geode's caves, the last among them.
- [x] **4. Which one this is (M).** `<scene />`, a value as `<people />` is. **Check:** Geode's and Crates' counted variables go, and the number shown is right after a reset, a new game and an undo.
- [x] **5. By number (S).** `<enter><number>` and `<reset><number>`, any value; one that no scene has is as the last's `next`. **Check:** Crates' title chooses a room to start in, N and B go on and back a room in play, and room 7 of 6 is refused.
- [ ] **6. The games of waves (M).** Embers, Junk Storm, Coral Keep, Sky Shield, Night Wings and Cellar Pests. **Check:** their tests hold at every step length and seed (`build/long`), and in both written programs.
- [ ] **7. The rest (S).** Putt Park; Cannon Hill and Snow House, whose last leads to the first again (`<otherwise>` enters number 1). **Check:** no way in any game is called `next` or `again`. Ways stay for places that lie beside each other: Dark Manor, Vine Run, Three Keys, Robot Halls.
- [ ] **8. The odd pairs (S).** The next scene entered while something is carried, from a paused state, by a computer that looks ahead, in a demo, and just before an undo.

### C. Which things

**Why.** How far, in sight, in the next cell and the nearest few are each asked in words of their own, and only where a game first needed them. One way to say [which things](designs/61-which-things.md) (what kind, where, how many) replaces them, used in every condition, count, command and aim (the author). It comes before blocks A and F, which ask the same questions, and before the words freeze.

- [ ] **1. The words (M), and the author.** Tried on paper against every use in the shipped games, and on what blocks A and F need, before any code.
- [ ] **2. The question (M),** in one place in the engine: kind, distance, area, direction, sight, cells, touching; all, the nearest, the nearest few. **Check:** a test for each, and for two together.
- [ ] **3. In conditions and counts (M).** `distance=`, `touching=`, `<sees>`, `<here />`, `<around>` and `<beside>` move to it. **Check:** the games moved pass their tests unchanged, and the old words are refused with a message.
- [ ] **4. In commands (M).** A command acts on the things found; what is chased, sought, pulled at or followed is found the same way. **Check:** one rule hurts every enemy within a reach, and leaves the one behind a wall.
- [ ] **5. What conditions still cannot ask (M).** A total or a distance used as a value; each object of a class compared with a number of its own; conditions on an object ([states and conditions](designs/07-states-and-conditions.md)). Done here where the new words say them, and moved to [block O](#o-small-gaps-in-the-words) where they do not.
- [ ] **6. Both generators (L).**

### M. Maps that draw themselves

**Why.** A rounded maze has every tile spelled out by hand: a character and a picture for each corner, bend, T and end. A map should say `#`. What was looked at is in [the ideas](designs/57-ideas.md#walls-that-draw-themselves).

- [ ] **1. The author: the words.**
- [ ] **2. The outline (M).** Lines or a pattern, from the wall's edge inward, drawn by the engine. **Check:** a test holds the pixels of a bend, an end, a T, a cross and a thick block, and of a wall with a tile taken out.
- [ ] **3. Written out by both generators (M).** **Check:** Crumbs' maze drawn by it, the same in the engine and both programs.
- [ ] **4. A piece's own picture (M),** in place of the outline for that shape, turned to fit, in the engine and both generators. **Check:** a shipped game overrides one piece and another all of them, and every shape is tested.

## What a game world does

### A. What a thing notices

**Why.** `<sees>` looks all round and as far as the screen, so a guard cannot be slipped past from behind. The words are suggestions.

- [ ] **1. A cone of sight (S).** An angle and a reach in `<sees>`, about the way the watcher faces. **Check:** seen in front, not behind, not past the reach, not through a wall.
- [ ] **2. The cone drawn (S),** cut off by walls, for a player to read. It shares its shape with a light that walls block.
- [ ] **3. A noise (S).** Something done makes one with a reach, and what is near enough hears where it was; walls may dull it. **Check:** a running step is heard, a creeping one is not.
- [ ] **4. Where it was last seen (S).** A place kept to `<hunt>` or `<chase>` toward once the quarry is out of sight. **Check:** a guard goes to the corner the player turned, not to the player.
- [ ] **5. A stealth game** of one screen, original, that needs all four, with its tests and both generators.

### F. Forces

**Why.** The ground can drag and grip, but nothing carries what stands on it, and nothing blows.

- [ ] **1. Ground that pushes (S).** A push in `<surface>`: a belt, a river, an escalator. **Check:** a thing left on a belt goes at the belt's speed and stops at its end; a walker against it is slowed.
- [ ] **2. An area that pushes (S):** wind, a fan, a zone with a gravity of its own. **Check:** only what is inside is moved, a heavier thing less.
- [ ] **3. Water (M).** Things float or sink by how heavy they are for their size, and are slowed. **Check:** a cork rises and rests at the top, a stone goes down.
- [ ] **4. A blast (M).** Everything within a reach thrown outward and hurt, less the further off, and walls shelter. **Check:** a thing behind a wall is untouched.
- [ ] **5. A game** of belts and fans, and one of the others in a game that suits it.

### X. Two ways to do one thing

**Why.** This is a research project as much as an engine (the author): the same game played by two methods shows what each costs and where each fails. It is also for small machines. A processor with no multiply or divide may do many easy sums every frame more smoothly than a few hard ones that come in bursts.

A method is chosen as a window library is, by the program and later by a [target](#3c-targets-with-limits), with its own numbers. A game file does not change with it, and with none chosen a game plays as today. If some games turn out to want one, the file may later say so as a **hint**, never an order: the engine may carry out a game any way it likes (the author).

**The two physics.** *Swept*, today's and the default: one step of the time that passed, each touch found at its moment. *Stepped*: many small steps of one length (200 a second, say), each moving everything a little, then pushing apart what overlaps. It is a second way beside [real delta time](designs/29-time.md), not in place of it.

| | Swept | Stepped |
|---|---|---|
| Work | grows with the touches in a frame, so it comes in bursts | about the same every step |
| Fast and thin things | never passed through | passed through when a step is longer than the thing is thick |
| Piles and ropes | hard: touches without end in one frame | what it is best at |

- [ ] **1. A count of the work (S).** Multiplies, divides, square roots and comparisons a frame, the mean and the worst. A fast PC's clock hides what a small machine would feel. **Check:** the same seed gives the same counts.
- [ ] **2. The seam (M).** What moves things and finds touches behind one interface; the rules a touch runs stay shared. **Check:** nothing plays differently.
- [ ] **3. Stepped (L).** Its rate a number to choose. **Check:** every game's own tests, run under it; each that fails is explained, as a difference in kind or a fault.
- [ ] **4. Stepped with whole numbers (M):** fixed point, and shifts for multiplies, as an old machine would do it.
- [ ] **5. The searches (M).** For `<search />` in a maze: breadth first (today's, out from the target over the whole map at each choice), Dijkstra (ground that costs more), A* (one target, fewer tiles looked at), and one map of distances shared by every hunter of the same target. Where ways are equal all take the same one, so a game plays the same under each. **Check:** they agree on every maze shipped, and each says how many tiles it looked at.
- [ ] **6. Finding what is near (S):** every pair, as now, against a grid and against a list sorted by place, up to thousands of objects ([collisions](designs/21-collisions-open.md)).
- [ ] **7. The comparison (M),** a page in the designs: every game under each method, the mean, the worst frame and what played differently.
- [ ] **8. Written out (M).** A generator takes the method as an option and writes only that one.

**Later, if the first are worth it:** a second search for boards (random play-outs beside negamax).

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

**Why.** A game thinks in a flat grid, and how the grid is drawn can be a thing of its own: down with fronts, leaning, isometric or an uneven slant are [one feature](designs/60-views.md), three pairs of numbers. Because nothing but the drawing changes, a game can switch views as it plays (the author). After block M, whose walls it draws.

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
- [ ] **3. A light's color, flicker and shape (S):** the shape is [block A](#a-what-a-thing-notices)'s cone, for a torch.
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
- [ ] **3. Talk (M).** Who speaks, in a box of [laid out text](#y-words), pages turned by a key, and answers to choose from (a menu), each with commands. Its frame can be [block M](#m-maps-that-draw-themselves)'s outline.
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
- [ ] **10. Baseline serves in turn (S),** as tennis does. It serves to the near end every time now, and that end loses five matches in six when the computer plays both.

## Making and releasing them

### W. The last words

Two pieces that each add a word to the language. Both words would be optional, so either can also come after 1.0 without breaking a file. They come before 1.0 because a first release is where a player looks for them, and before [the editor](#d-an-editor-in-xgegui), which edits every word.

#### A front page for the games

**Why.** 84 games, and no way to look through them: `xgecli` wants a name and `xgegui` opens a file dialog. A game file says nothing of itself but its window's name, so [the shipped games](reference/games.md) keeps kinds and keys by hand.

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

- [ ] **1. The list (S).** The refusals of both targets gathered in one table, by word, and which of the two makes each. **The author** says which matter.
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

- **Games new since mid December:** Belfry, Burrow, Corner Hop, Crosswise, Crownfall, Fenceline, Foxfold, Hailword, Homefold, Millward, Mowline, Ravine, Sapper, Short Order, Starleap, Sunwell, Tin Row, Tumblers and Wicket; and since then Bramble, Geode, Picnic and Tidepool. Also Three Keys' magpie and marsh, Quadfall's hold and landing mark, Bead Drop's chains and Swarm Dive's looping queens.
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
