# Plan

What is next, and nothing else. The ordered tasks come first, each written to be picked up cold: what to do, why, which files, what "done" is, and how to check it. Under them is the backlog, which is not ordered and not decided.

- **Working a task:** do its steps in order, one commit each, and tick the step's box in that commit. When every box is ticked, delete the task from this file and from [the order](#order-of-work). Anything it leaves open goes in [the backlog](#backlog).
- **Goals with no date** are under [long term](#long-term).
- **Why something was decided** is in [the design files](designs/00-designs.md), not here. This file started as a review of the whole project; its findings became these tasks, and its settled arguments moved to the design file each belongs to.
- **When the plan and the code disagree, the code wins.** Check that a file or function still exists before changing it, and correct this file.

## Order of work

One task at a time, top to bottom. A task's steps are done in their own order, and the tests are green after every step. Where a line says "steps 1 to 4", the rest of that task comes back further down.

[G1](#g1-an-original-for-every-copied-game) is done, all 34 steps; A5 goes on. [F9](#f9-sound-files) waits on the author.

**Under way:** [A5](#a5-a-game-written-out-as-if-by-hand), the stand-alone generator, a game a step. It writes `volley_min`, `volley`, `brickbat`, `cometrun`, `embers`, `hedgehop`, `lilyrun`, `prismfall`, `snake`, `crates`, `doubles`, `minefield`, `subhunt`, `mossworm`, `junkstorm`, `nightwings`, `rockfall`, `flaklanes`, `coralkeep`, `skyshield`, `snowhouse`, `sparring`, `cueball`, `tankduel`, `speedway`, `puttpark` and `baseline`; the author reads Baseline's output next.

## Rules for every task

The rules for any change are in [AGENTS.md](../AGENTS.md), and what a language change must touch is in [the agent notes](agents/readme.md#changing-the-language). On top of those, for work from this plan:

- Work is on a branch off `working`, merged when a step's checks pass.
- Each step leaves the tests green. If a step cannot, it is too big: split it, and write the smaller steps into this file first.
- One game is moved first as the proof, then the rest in groups of about ten, running that group's tests after each.
- When a word is removed, the reader must refuse it with a message that names the new form, and a test must hold that message.

## Tasks

Every task has the same shape: why, then numbered steps with a box each, then the files and what "done" means.

- **A step is one commit.** It says what to do and has a **Check** that proves it. Tick its box (`[x]`) in the same commit.
- **Every check also includes** `ctest` passing and zero warnings; a step that touches the reader, a `Raw*` struct or the generator also runs `xgetest-generated`. The check written on a step is what to run on top of that.
- **Sizes:** **S** under two hours, **M** half a day, **L** more than a day. An L step should be split further by whoever starts it, before starting.
- **A step marked "the author" stops for the author:** do not go past it without an answer.

### Architecture

#### A5. A game written out as if by hand

- **Needs** nothing. Open-ended; steps 1 to 3 are a few days.
- **Why.** The author's aim for the generator: a stand-alone version of a game that looks hand-coded over a weekend, as the route to any platform ([generator](designs/40-generator.md)).
  - `engine-cpp` (renamed from `windows-cpp`) writes the engine with the game's data built in: complete and exact, and unreadable as a game. The new target takes the name `windows-cpp`: a generic, single-purpose looking Windows program, on SFML only for now.
  - A hand-written paddle game on the shared frame once matched the engine frame for frame over ten seeds of 3,600 frames, and was set aside (in `games/prototypes/` at `7163ea2^`).
- **What it writes** (the author, after reading the first hand-written `volley.xml`): a stand-alone program with no mention of the engine and as few abstractions as the game needs. A couple of SFML shapes, plain collision code, sounds made from a few lines of square wave; no verbs, no frame order, no `Object`. The verbs are for matching the file to the engine; a stand-alone game is plain functions, and a class where one makes sense.
  - It does the same things the file says, not the engine's exact sums, so it is checked by what it does (serves, bounces, returns, points, screens, the computer), not frame for frame.
  - What the generator writes today for `volley_min`, `volley`, `brickbat`, `cometrun`, `embers`, `hedgehop`, `lilyrun`, `prismfall`, `snake`, `crates`, `doubles`, `minefield`, `subhunt`, `mossworm`, `junkstorm`, `nightwings`, `rockfall`, `flaklanes`, `coralkeep`, `skyshield`, `snowhouse`, `sparring`, `cueball`, `tankduel`, `speedway`, `puttpark` and `baseline` (`ctest --test-dir build/generated` puts it in `output/<config>/generated/windows-cpp/` and `web-js/`): a `Thing` (where, how fast, how big) per object, a struct where one counts, a start function where one starts again, a `Screen` stack, a `std::vector` for a grid whose cells meet things or for what is fired, a table for the scenes, a map of cells as its rows of letters with a `Spot` list a kind of piece (a record each where pieces have looks or numbers, a record of its segments each where every piece can lead a chain), a `history` of `Moment`s for undo, a function per action a key presses (`up(hedgehog1)`), and one `frame()`: keys held, timers, moves, edges, meetings, the game's own tests.
- **Steps.**
  - [x] **1. Bring the prototype back (M).** Restore the prototype from the commit above into `games/prototypes/` and port it to today's engine. This file is the specification by example (since rewritten stand-alone).
  - [x] **2. A new target folder (M).** `games/generators/windows-cpp/`: `generate.xsl`, `game.xsl`, `program.xsl` (main, CMake), `names.xsl`, `values.xsl` and `verbs/` with one file per verb it can write, a template per mode (`<xsl:template match="bounce" mode="edge">`); since the author's ruling it copies none of the engine. **Check:** `xgecli volley_min --generate windows-cpp` writes the hand-written files but for their date line (`test_generate.cpp` holds it), and it builds with no warnings on GCC and Clang.
  - [x] **3. Say what it cannot write (S).** Before running, the generator walks the game (`covers.xsl`, and a template in each verb's file saying where it is covered) and lists every verb or part with no words in this target, once each with the object it is in; if any, it stops and prints them with "use `engine-cpp` for this game". Nothing is silently approximated. **Check:** `test_generate.cpp` holds the games `windows-cpp` covers (`volley_min`), and every other game fails with its list.
  - [x] **4. The checks (M).** Each covered game has its behaviour checks in `xge/tests/written/<game>.h`, a function template over the game's class: `xgetest-generated` runs them on the generated copy (`test_written_games.cpp`; the covered games and their classes are listed in `tests.cmake`). First built as an every-frame match with the engine; changed with the author's ruling. **Check:** they pass for `volley_min`.
  - [x] **5. `volley.xml` (M).** States, conditions, text, sounds, a computer player, written as a person would, and by `web-js` as one page. **Check:** the behaviour checks of step 4 for it (`xge/tests/written/volley.h`). **Then the author** reads the output: its look is the point, and only the author can judge it.
  - [x] **6. Brickbat (M).** The wall a `std::vector<Brick>` built a colour at a time (`grids.xsl`), a brick's worth, look and sound its own, `wall.erase` when one dies; the mouse steering (`<track />`), `<dec>`, `<bounce />` off a brick, an action run by a rule (`faster()`), a look that halves the bat, nested state conditions, help text in rows, text colours, notes by name, a triangle wave sliding down. **Check:** `xge/tests/written/brickbat.h`, and the page played in Chromium. **Then the author** reads the output again.
  - [x] **7. Comet Run (M).** The comets a list whose rows each move at their own speed (`rowSpeeds`), `<wrap />` at the sides, the rockets one member loop (`for (Rocket* rocket : ...)`) going back to a `start` kept in their record, a touch by the picture's lit pixels (`touchingPixels`), a picture drawn a pixel at a time, the win screen's own tests while it waits, a tune of several notes and a noise wave. **Check:** `xge/tests/written/cometrun.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **8. Embers (M).** The waves a table of their numbers (`waves[]`, `wave().pace`) and one `startWave()`, their tests shared where they are written the same (`waveAt < 7`); timers counting down (`untilFire`), `<fire>` onto a list (`embers`, ten at most), `<despawn>` one or all, `<reverse />`, an ember that glows and flares by how long it has flown, `<become from=>`, pictures with a colour a letter, a background, the pad's stick as the mouse. **Check:** `xge/tests/written/embers.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **9. Hedgehop (M).** The lanes one list built a lane at a time, each lane its own place, speed, count, spacing and picture (`addTraffics(look, first, size, speed, count, gap)`), drawn from a table of picture and colours by look; `<hop>` a function a press runs (`up(hedgehog1)`), refused off the window; a `<move>` in a rule a shove of a lane; the screen's own timer (`untilTick`); a sound of two parts at once. **Check:** `xge/tests/written/hedgehop.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **10. Lily Run (M).** A target's `prepare.xsl` first reshapes the game: groups in groups made plain, so the river is one list of logs whose looks are each kind's and each lily pad look (`lilyrow3-under`), a look that lasts a while a `lookTime` and an `if` a look; the nests a list of looks of their own; `<die>` and `<reveal>` an `inPlay` that the duckling's actions, meetings and drawing wait on; `<spawn>` a splat pushed onto its list, played once through and then what it does; `<ride />` the duckling moved by the log's speed; `<hitbox>` a body pulled in (`inset`), `unless=` a `touchingAny`. **Check:** `xge/tests/written/lilyrun.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **11. Prism Fall (M).** The shards one list stepping together every `pace.beat` seconds, a hum a step, each row's look and worth from a table (`rowLooks[row]`), a picture a step (`shardFrame % 2`); at a side all of them turned round and down; a timer a shard (`untilFire`) firing a spark; one beam in flight; `<hole>` a `cutHole` in the pylon's own picture; a comet waiting out of play; the cracked screen's two pictures by its own time; `<set group=>` a loop over the list; `remaining` and `total=` tests on the list (`shards.length <= pace.next`, `shards.some(...)`). **Check:** `xge/tests/written/prismfall.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **12. Snake (S).** The field a map of cells, its rows of letters kept as drawn (`fieldMap`) and read into a list of spots a kind of piece (`walls`, `body`, `food`) by `startField()`; the head a `Head` stepping a cell every `1 / speed` seconds (`go(way, speed)`, never straight back); a step into a taken cell a touch, refused unless the touch took it away (`stepHead()`); the body following, a link longer on `<grow />`, its tail out of the way (`inBody`); food again in a free cell (`freeSpot`); a timer that goes off once (`untilRight`). **Check:** `xge/tests/written/snake.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **13. Crates (S).** The rooms' rows a table (`rooms[]`, `room().board`), read by `startBoard()` as each room starts; crates a list of records with a look and a count (`Crate`); a step a function that says whether it went (`stepWorker(way)`), stepping into a crate shoving it on when its cell is free (`shoveCrate`) and running the crate's own action (`look(crate)`: `<count><here />` the spots under it, a look by that); `<undo />` a copy of what a move changes kept before each press that moved a piece (`Moment`, `history`); `<reset way>` back to itself the room again; `total=` over the crates (`std::all_of`). An action named as a game number is named for its owner too (`workerLeft()`, as `left` is a number). **Check:** `xge/tests/written/crates.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **14. Doubles (S).** A board empty as it starts (`<columns>`/`<rows>` and no rows of its own), its tiles a list of records (`Tile`: spot, `value`, `pairs`) drawn as their own number in a style; `<slide>` one function (`slideTiles(way)`): the nearest that way first, each as far as it goes, one meeting its like taking it in once a slide (`<merge>`, the rest of the rule after it), and whether any moved, so the rest of the press waits on that; `<spawn into>` a new tile in a free cell (`freeSpot()`); `<trigger object>` a list's action on each (`count(tile)`, `<count><around>` its equal neighbours); `total="count"` and `"sum"` over the tiles (`tiles.size()`, `std::accumulate`). **Check:** `xge/tests/written/doubles.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **15. Minefield (S).** A map piece with no letter of its own a list (`mines`, laid by `<spawn into>` while fewer than ten); the squares a list of records with a look and three numbers (`Square`: `open`, `mine`, `near`), an action of theirs a function on one (`open(square)`, `reveal(square)`); `<count around>` the mines touching it (`touching(a, b)`), `<trigger class><around />` the flood, the same function on each square touching it, and with no `<around />` on every square (`show(square)`); the cursor's own action telling the square under it (`cursorOpen()`), named for its owner beside the squares'; the mouse pointing the cursor to a cell (`mouse(at)`) and its buttons pressing as keys do (`click(button, pressed)`); each look of a list drawn by one `switch` (`drawSquare`); a style named as an action is named `flagStyle` in JavaScript. **Check:** `xge/tests/written/minefield.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **16. Sub Hunt (M).** The lanes one list of kinds as Hedgehop's, each kind its own number too (`worth`), a barrel meeting a cell by its lit pixels; a cell's own timer at a random time each (`untilSpawn = between(3, 9)`) laying a mine from its middle; `<spawn>` with a place of its own a line each (`barrels.push_back(...)`), the action's `<most>` ending it; a grid that is `<reveal>`ed keeps its sunk cells on a list of their own (`subsOut`), each with its `start`, the first back in on the state's timer; the state's `<music>` a sound that loops while its screen is on top, from the start after a pause, and a `<rest>` a note of no pitch. **Check:** `xge/tests/written/subhunt.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **17. Moss Worm (M).** A list of chains a list of records (`Worm`: its segments from the head, its look, its way), each from a head on the map with the links beside it in turn (`startWorms()`); a step into a piece or off the map a touch, the rules of both sides by class, side and look compiled to tests (`stepWorm(worm, way)`), let through by `<through />`, a rule that moved it its own step; `<split />` the segments behind a worm of their own (`cutWorm`); things moving by pixels meeting the pieces by their cells (`touching(thing, spot)`, `wormTouching`), a `<stick />` putting the thing back the way it came; a state's timer on the heads' action a loop over the worms; a burst played once over the caught screen, kept on its last picture. **Check:** `xge/tests/written/mossworm.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **18. Junk Storm (M).** A group piece every scene takes a list of records (`Junk`: its look, its own timers), each scene giving it a picture and a way as columns of the scenes' table (`wave().junkLook`, `junkVelocity`), started anew from the members' places as a scene starts (`startJunk()`); its timers, moves, edges and meetings a grid's, looped over the list; a thing's timer that goes off once a number counting down (`fuel.level`), read as its whole seconds left (`std::ceil`); a piece fired with a place worked out each frame steered after its owner; a thing only ever put somewhere by a command, never moved. A thing out of play no longer moves by the keys held. **Check:** `xge/tests/written/junkstorm.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **19. Night Wings (M).** A group in a scene of its own, not a piece the scenes take, a list per scene (`wave2Moths`), one record for every scene's moths with each sprite a look (`Moth`), started by its own function from where the file puts each member, own speeds and all (`startWave2Moths()`, a `Start` table), the scene's start calling the one for its scene (`switch (waveAt)`); a group's animation all its members' pictures turned together on one timer (`untilWave1MothsPicture`); a group timer's `<reverse />` each member sent back; meetings by the fired piece's look (`else if (moth->look == Moth::Look::Full)`), `<become>` and `<die />` on the one met; `<spawn>` with a `<count>` a loop to the `<most>`; the scene cleared when its list and what it fired are both empty; `<negate>`, `<smallest>` and `<largest>` as values (`std::min(6, player.lives + 1)`). **Check:** `xge/tests/written/nightwings.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **20. Rockfall (M).** A grid whose cells each start again by themselves (a bare `<reset />` in its rule) a list of loose records (`Rock`: look, `worth`, `start`), each started by its own function from its column, its height and way drawn anew, by its look where the kinds fall apart (`startRock(rock)`); its moves, edges and meetings with things and what is fired looped over the list; its pictures in turn all together on one timer (`untilBurrsPicture`); a rule on the shot tested on the cell's own number (`rock->worth == 10`); a smallest or largest of an int and a float a float (`std::max(0.0f, ...)`), a whole number of a thing's divided not cut (`static_cast<float>(rock.worth) / 2`), a float against an int said outright. A fired piece's `<despawn />` may come before its sounds. The game's number `ground` is now `groundheight`, the ground being a thing. **Check:** `xge/tests/written/rockfall.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **21. Flak Lanes (M).** A thing with a `<heading>` drawn turned about its middle in the square every turn of it fits (`picture.turned(...)`, `heading` in its record), set by a key's action on the member given (`gun.heading = 315`), and firing from its nose the way it points (`way{ sine(heading), -cosine(heading) }`); a member's own action named for it (`fireGun1()`) and its own colour of the group's picture; `<reveal>` of one kind of a grid the first of that look off the out list (`fliersOut`); a state's last condition holding several the test and an `if`/`else if` inside it. Before writing, `prepare.xsl` makes a group piece of members a piece each (`shell1`, `shell2`) and a group of one-member groups one group of members, each with its group's parts. The file's fliers are laid out in lanes as Sub Hunt's subs (`<columns>`, `<padding>`), and its words' style is `result`, not the outcome's name. **Check:** `xge/tests/written/flaklanes.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **22. Coral Keep (M).** A group piece the scenes take made of lanes of waiting members a list of records with a lane each (`Raider`: look, `lane`, its lane's timers), none in play as a scene starts; `<reveal>` of a lane one let in at that lane's start while it has fewer in play than its members (`revealRaider(Raider::Lane::Lane2)`); each lane's rules at the edges in one loop over the list, one that dies erased where it is (`raiders.erase(...)`, `continue`), its timers behind a test of its lane; a scene's named timers a countdown each, wound up as a scene starts, runs of scenes that do the same sharing one body (`untilLaunch`); a scene's numbers and timers taken from the scene it is `from=`; a piece the scenes each give a look of their own a look per scene, a column of the table (`wave().labelLook`); headings nothing changes written as numbers (`sine(45)`); one of several things' actions of the same name named for it (`fireLeftpost()`); a thing's own height where it starts its picture's. Before writing, `prepare.xsl` makes a `<despawn>` of a group piece a despawn of each of its pieces, and a scene's own look of a piece a look of the piece named for the scene. The file's keep is two lanes of buildings (`<columns>`, `<padding>`), its help a block in one style, and its number `lane` now `spacing`. **Check:** `xge/tests/written/coralkeep.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **23. Sky Shield (M).** A group piece the scenes take whose inner groups each scene makes `<ready />` or keeps `<waiting />` one list started from a count a scene (`wave().meteorsCount`), each member by its own start function, its `<random>`s drawn anew, that `<reset />` at an edge or on a touch calls again (`startMeteor(meteor)`); a squad's `<heading>` a field drawn turned, set by a `<chase>` on its timer (`wayToNearest(meteor, hamlets)`, `headingOf(*way)`); a thing's `<aim>` on a timer a way kept in its record (`tower.aim`) that what it fires flies along; a `<tether>` to one of what is fired a line drawn while that one is in flight (`picture.line(...)`); a squad meeting a grid by class, both sides' rules, the cell erased; a grid of one picture drawn with it. The file's meteors are a picture each shower, not a line, and its hamlets a row of six (`<columns>`, `<padding>`). **Check:** `xge/tests/written/skyshield.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **24. Snow House (M).** A grid piece the scenes take started anew each night (`startIce()`, `startHouse()`); a grid of rows that are each one kind a record with its `kind` (`Floe::Kind::Row1`), its rules written once and a `<become>` of its own kind a loop over the kin; a grid whose cells all wait until revealed one at a time an out list filled at the start (`houseOut`), a reveal moving the first across; a `<hop>` with `<seconds>` a hop under way in the record (`pim.hop`, `pim.airTime`), touching nothing until it lands; a member's own flapping animation its picture by its age (`gull1Frame`); a `<way>` from the last scene back to the first `(nightAt + 1) % std::size(nights)`; a thing that can die tested `inPlay` in every meeting with it. The file's sinking and frozen states are pieces Pim `<spawn>`s as it goes (`sinker`, `shiver`), each costing the life when its `<once />` animation ends, and the fish pays its own bonus. **Check:** `xge/tests/written/snowhouse.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **25. Sparring (M).** A state object `from=` a piece is the piece with the state's parts merged in before writing (`prepare.xsl`: sprites and animations by name, numbers and rules child by child, its own hitboxes replacing the piece's); things of one class alike in sprites, animations and numbers one record (`Boxer`), its pressed actions one function taking the one pressed for (`jab(boxer1)`); an `<animation>` that plays `<once />` from a key a pose, a look of its own whose picture is by its `age` and which goes back to the first look when played through; a frame's `<hitbox>` a box out only for that frame's seconds (`boxer1FistOut`), a thing's own named hitbox its body (`boxer1Body`); rules `by=` a box and with `hitbox=` and `sprite=` inside them every touch found before anything moves, then an `if` a touch and the inner rules by its own look, the first that holds; `<inc who="other">` the one met's number; `<trigger from>` a key only from that look; a picture `<flip>`ped its rows back to front, its own letters' colours a palette of its own; a game number met only by whole numbers an `int`. The file's number `floor` is now `ringfloor`, `floor` being C's. **Check:** `xge/tests/written/sparring.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **26. Cue Ball (M).** A group of groups of members is made plain first (`prepare.xsl`): each inner group given the outer one's parts, one of a single member that member as a thing (the white ball). A group of members with no names of its own is a list (`kinds.xsl`, `$member-lists`): `cushions` and `pockets` of `Thing`, the `rack` of a `Ball` record whose look is each member's colour, started from the file's places (`startRack()`); a `<circle>` a thing as wide as its box, drawn as a disc, met as a circle by another circle (`touchingRound`, `touchingAnyRound(cueball, pockets)`); `<drag>` a share of each speed a frame (`std::pow(0.5f, elapsed / cloth)`); `<knock />` with the `<mass>` of each side (`knock(cueball, 1, ball, 1)`, 0 as heavy as can be); a list's own rules a loop by number, one that dies taken out, two of it meeting once, what a thing's rule already meets left to it; `<reset />` in a thing's rule its start function; `<remaining>` of a list its size (`windows-cpp/tables.xsl`, and `web-js`'s). The file's numbers `ball`, `pocket` and `tip` are now `ballradius`, `pocketradius` and `tipradius`. **Check:** `xge/tests/written/cueball.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **27. Tank Duel (M).** A piece `from=` another piece is merged as a state object's is, the piece only taken so gone (`prepare.xsl`: the two shells); a group of groups of one member each its members, each a thing with its own `<heading>` (`tank1`, `tank2`, one `Tank` record); `<thrust>` held a share of the amount added along the heading each frame (`tank1.velocity += pointing(tank1.heading) * (drive * elapsed)`, `speedUp(tank1, ...)` in JavaScript), `<turn>` held the heading by degrees a second, and the speed not set to nothing each frame for what is thrust; named members with a mass on the table (`tables.xsl`): their rules on a list (`for (const Thing& wall : walls)`), on each other, and on what is fired, where the fired one's `knock(tank1, 1, *shell1, 1)` is written with the shell's own rule; what is fired meeting a list `touchingAny(*shell1, walls)`; a shot that could hit what fires it starts just clear of its box (`clear`); a sound that loops played by held keys sounds while any is held (`engineSounding()`, kept in `main.cpp` or by `keepEngine()`); a state timer that `<push>`es; a picture that turns touches by its box, not its pixels. **Check:** `xge/tests/written/tankduel.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **28. Speedway (M).** A map with no cells whose pieces are plain tiles of one colour (`$ground-maps`): its rows a table of letters (`trackRows`), drawn a tile at a time (`drawTrack`), its walls a list made from it (`startBarriers()`), and the ground under a thing read from it (`groundUnder(p1, { tarmac, hold })`, a `switch` over the letters with each `<surface>`'s drag and grip); a `<grip>` with a heading the speed across the way it points halved in its half-life (`grip(p1, p1.heading, ...)`), the drag the ground's in place of the cloth's; a timer that only `<follow>`s a `<path>` the path's own, flown round and round (`follow(cpu1, outerPath, elapsed)`, a corner passed with the rest of the step, `legLeft` in the record, the heading the way it goes); `<bounce>` keeping a share (`bounce(p1, wall, 0.4f)`, only into the side met) and `<knock>` saying how bouncy (`knock(p1, 1, p2, 1, 0.5f)`); a `<thrust>` of any value, bracketed (`(0 - brake) * elapsed`). **Check:** `xge/tests/written/speedway.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **29. Putt Park (M).** A scene's own object of `<line>`s met by its pixels a course (`$courses`): a list of `Wall`s a row of the scenes' table, a round thing meeting one within half the wall's thickness (`touchingWall(ball, wall)`) and going off it the way out from its nearest point (`bounceOff(ball, awayFrom(wall, ball), 0.8f)`, only while going in); pieces the scenes take by `from=` under names of their own a list a row (`posts`, `cushions`), a round one met round and bounced from its middle, a box one by the side met; a thing of the first scene that later ones place again a place a row (`cupPosition`); the table taken as each hole starts (`startHole`), the last way leading to itself the last again (`std::min(holeAt + 1, ...)`); a key's three moments, `on="hold"` adding by the time held (`arrow.power += charge * elapsed`) and `on="release"` a press of its own when let go; a `<bounce>` at an edge keeping a share; a `<become sprite>` in a thing's own action its own look (`prepare.xsl`); `arrow.heading` as a number. The file's number `holes` is now `holecount`, `holes` being the table. **Check:** `xge/tests/written/puttpark.h`, and the page played in Chromium. **Then the author** reads the output.
  - [x] **30. Baseline (M).** An `<altitude>` two numbers of the thing's own, `altitude` and `rise`, worked each frame as the engine does (rising less by the fall, bouncing where it lands with a share, staying down when that is too little) and the thing drawn raised by it; a `<shadow object>` put under its caster's middle each frame; an object of `<line>`s met by nothing drawn a line at a time where it is put (the court); a `<choose>` of words by a number `wordOf({ "LOVE", ... }, game.cpu.points)` in a text's pieces, a space between each, also in a look's text; a variable `update="live"` worked out where it is read (`(game.people - 1)`), `<people />` the count the title sets; `<set group>` of a group of members each member's; a game number met only by a member's whole-number variable a `constexpr int`; a group's loop named for its class where its singular is a member's own name (`for (Player* racket : ...)`). **Check:** `xge/tests/written/baseline.h`, and the page played in Chromium. **Then the author** reads the output.
  - [ ] **31. One game a step after that (M each),** simplest first, picked from the gap lists of the games still out. Each adds a few templates and a line in the covered list. **Check:** step 4's test for that game.
  - Each step also teaches `web-js` (`games/generators/web-js/`), the same game in JavaScript as one page: it shares `covers.xsl`, so a verb file in each.
- **Not doing.** Cards, the board-game search and the larger cell puzzles (falling shapes, chains) in this target: they are large engines in themselves, and a "weekend" version would be those files copied. They stay on `engine-cpp` until the author asks otherwise. Another platform is a later task: [targets](designs/57-ideas.md).
- **Files.** `games/generators/windows-cpp/`, `xge/cli/source/generate.cpp` (targets are folders already; add the coverage check), `xge/tests/generated/test_generated_games.cpp`, `scripts/cmake/assets.cmake` (`data_generators`), `scripts/cmake/build_generated.cmake` (a target argument), `docs/reference/programs.md`, `docs/designs/40-generator.md`.
- **Done, first milestone:** `xgecli volley --generate windows-cpp` writes a program under 300 lines of its own code that builds with no warnings at `/W4` and GCC's strict set, and does what the file says, by its behaviour checks.

### Games

#### G1. An original for every copied game

- **Why.** The repository is public and MIT-licensed, so a game that copies a commercial one (its name, characters, pictures, layouts or tunes) is rewritten as an original of the same kind: a new name, a new theme, new pictures, its own layouts and tunes, the same kind of play. The author's ruling: none is skipped for being a copy. Prism Fall (for Space Invaders) and Capsules (for Dr. Mario) are the pattern.
- **Each step**, one game: write the new file from the old one; keep what it teaches the engine; move every test, fixture and doc mention onto it; delete the old file and every old part; a line in [games as tests](designs/54-games.md) saying what it replaced. A game the generators write out also moves its `xge/tests/written/` checks and its `test_generate.cpp` lines. **Check:** its game tests, and nothing in the repository names the old game but that history line.
- **Steps**, the grid games first, as A5 needs them next:

| Step | Was | Becomes | The new game |
|---|---|---|---|
| [x] 1 | `tetris` | `quadfall` | falling shapes of four cells in a glass well |
| [x] 2 | `columns` | `beaddrop` | falling rods of three beads, three alike in a line clear |
| [x] 3 | `centipede` | `mossworm` | a worm winding down through stones, a wand at the bottom |
| [x] 4 | `pacman` | `crumbs` | a mouse eating crumbs in its own maze, four cats with their own ways |
| [x] 5 | `qbert` | `cubehop` | Pip, a golden sprout, turning stone blocks mossy on a stack |
| [x] 6 | `donkeykong` | `scaffold` | a builder climbing scaffold planks to fetch a kitten while a goat kicks tyres down |
| [x] 7 | `mariobros` | `cellarpests` | two caretakers knocking pests off cellar floors from below |
| [x] 8 | `pitfall` | `vinerun` | an explorer running through temple-garden screens: stone wheels, mud, hippos, four relics |
| [x] 9 | `berserk` | `robothalls` | a scout in a robot works: rooms of robots that line up and fire, and a warden who never stops |
| [x] 10 | `adventure` | `threekeys` | five rooms, a sun key, a moon key and a star key to bring home, trolls that wake |
| [x] 11 | `hauntedhouse` | `darkmanor` | a candle in a manor seen only by match light, a locket in three parts |
| [x] 12 | `asteroids` | `voiddrift` | a ship turning and thrusting among drifting boulders |
| [x] 13 | `astrosmash` | `rockfall` | rocks and spinners falling on a sliding base |
| [x] 14 | `demonattack` | `nightwings` | waves of moths that fire back and split |
| [x] 15 | `galaxian` | `swarmdive` | a swaying hive of hornets diving with escorts |
| [x] 16 | `megamania` | `junkstorm` | eight wrapping waves of space junk |
| [x] 17 | `atlantis` | `coralkeep` | an undersea keep firing from three posts |
| [x] 18 | `missilecommand` | `skyshield` | a sight launching counter-shots over towns |
| [x] 19 | `depthcharge` | `subhunt` | a ship dropping charges on submarines |
| [x] 20 | `yarsrevenge` | `hivebreaker` | a wasp eating through a hive wall to fire at its queen |
| [x] 21 | `frostbite` | `snowhouse` | hopping ice floes to build a snow house |
| [x] 22 | `lunarlander` | `touchdown` | landing a craft on fuel and thrust |
| [x] 23 | `combat` | `tankduel` | two tanks in a field of walls |
| [x] 24 | `airseabattle` | `flaklanes` | two guns against four lanes of planes |
| [x] 25 | `fishingderby` | `dockside` | two anglers on a dock, a shark after the catch |
| [x] 26 | `tennis` | `baseline` | a court seen from above, a ball with a shadow |
| [x] 27 | `sparring` | `sparring` | the same name, two robots for boxers |
| [x] 28 | `trickshot` | `cueball` | a pool table of balls that knock |
| [x] 29 | `frogger` | `lilyrun` | a duckling over road and river to five nests |
| [x] 30 | `freeway` | `hedgehop` | two hedgehogs across a ten-lane road |
| [x] 31 | `kaboom` | `embers` | a fire sprite dropping embers, pails of water catching them |
| [x] 32 | `spacerace` | `cometrun` | two rockets crossing a comet stream |
| [x] 33 | `breakout` | `brickbat` | a wall of bricks and a paddle |
| [x] 34 | `pong`, `pong_min` | `volley`, `volley_min` | two paddles and a ball |

- **Files.** `games/descriptions/`, `scripts/cmake/assets.cmake` and `tests.cmake`, `xge/tests/games/` and every test that loads the game, `docs/reference/games.md` and every page naming it, `readme.md`.

### Additions

Ordered by how many existing games gain. Each ends with the docs, a game or two moved to the new word, and the limitation removed from `docs/reference/limits.md`.

#### F9. Sound files

- **Built:** a `<sound>` can be a `<path>` to an uncompressed WAV, decoded by the engine (`audio/wave.cpp`) into the same samples as notes ([sounds](reference/sounds.md#recordings), [sound](designs/33-sound.md)). What is left is the author's.
- **Steps.**
  - [ ] **5. The author: a recording and a game.** `path` is already a word of the schema (an image's), so the vocabulary test forces no game. The author picks a recording and a game to use it in; the file's licence goes beside it in `games/assets/`, as the font's does. Then a line in [Waiting for a look on Windows](#waiting-for-a-look-on-windows): the author listens on each sound library.
  - [ ] **6. The author: compressed files (M once picked).** MP3 and Ogg each need a decoder in the engine: one small library, fetched like the others, behind one `readSoundFile` that picks by the file's ending and returns the same samples. Which library, and its licence, is the author's call: ask before fetching one.

## Long term

Goals the author has set, beyond the tasks above. None is scheduled.

### A camera and scrolling

- **Version 2, on hold by the author's choice** ([ideas](designs/57-ideas.md)).
- Positions, screen edges and collisions all assume the window is the world, so the design is worth writing before much more code leans on that.

### A version on the language, and a definition of 1.0

- **Held by the author for now:** the language still changes and breaks files too often for a number to mean much. The two go together when the time comes.
- A game file says which version of the language it was written for. Suggested: an attribute on `<game>`, since it picks something (`<game version="1">`), a whole number that goes up with each change that breaks older files.
- Each such change comes with a stylesheet that upgrades older files, which is also how the shipped games would be moved. Add the number and the first upgrade stylesheet together; the number alone is only a label.
- 1.0 says which genres, which vocabulary is frozen and which targets. The plan has no finish line without it.

## Backlog

Not ordered and not decided. Each item points at the design file that holds the reasoning. An item becomes a task above when it is chosen.

### Next classes of game

The review that started this plan argued with this list; its view is beside each.

| Listed | The review's view |
|---|---|
| **Moves as timelines** (fighting games: key sequences, blocking that a fist meets first, hit-stun, rounds), the next class after tables and tracks ([tables-and-tracks](designs/25-tables-and-tracks.md)) | Animations that run once and a hitbox per frame are built (F2, done; `sparring` proves them). Stop before combos |
| **Lookahead for action games' computers** ([board-games](designs/26-board-games.md#open)) | A research project; arcade enemies are better on their simple rules |
| **A deck of single cards**, each its own picture and numbers ([cards](designs/27-cards.md)) | Wait until a game cannot be written without it |
| **Typed text, a word as data** (Hangman, initials beyond `<letter>`) | Small genre, large addition |

Games the vocabulary cannot say yet: [near misses](designs/54-games.md#near-misses).

### The project

- **The reference's word list generated from the schema** (`docs/reference/words.md`), now that each element documents itself (A6, done). Held by the author: the word index in `docs/readme.md` stays hand made, with its groups, for now.
- **A build that runs in a browser,** so a game can be played from a link without compiling anything. Not hard, but better done once the language has settled.

### Language and engine

- **Steering** ([chase-and-paths](designs/24-chase-and-paths.md)): leading a target, chasing round walls, a real maze search as another verb, curved path legs.
- **Platforms** ([platforming](designs/23-platforming.md)): Scaffold's tyres choosing ladders by where the builder is, more screens, air control.
- **Cells** ([groups](designs/06-groups.md#cells)): gliding between cells; Quadfall hold, lock delay, drop shadow, row scoring; Bead Drop chain scoring; more creatures in Mossworm's bed.
- **Cell puzzles** ([cell-puzzles](designs/28-cell-puzzles.md#open)): undo of despawned copies, a weighted spawn, a safe first square, conditions in a condition in an action.
- **Pictures** ([pictures](designs/30-pictures.md), [animation-and-looks](designs/31-animation-and-looks.md)): decals, a hole the shape of a bitmap.
- **Sound** ([sound](designs/33-sound.md)): the rest of an envelope (attack, sustain, release) beside `<decay>`.
- **Stereo** (the author's wish): every sound is one channel today, and a stereo recording is averaged into it. Some later games, music above all, will want two. A mono sound then plays the same on both sides, so every game so far sounds as it does now.
- **Values** ([arithmetic](designs/03-arithmetic.md)): tangent, square root, power, `pick`, when a game needs one.
- **Conditions** ([states-and-conditions](designs/07-states-and-conditions.md)): object-level conditions, a total inside a value, conditions on edge rules.
- **Starting between tiles** (the author): a doubled character (`@@`) starts an object half a tile over, which does for now; a better way is wanted, such as the map holding only the maze and an object placing itself at a column like 13.5.
- **Scenes** ([scenes](designs/12-scenes.md)): Robot Halls' larger grid of rooms, which needs maps made while playing.
- **Demos** ([time](designs/29-time.md#open)): the shipped games have none; record them again (`xgecli <game> --record`), about thirty seconds each.

### The games

- Swarm Dive: guards' points. Void Drift: the hunters' shots cracking shards. Touchdown: hard landings.
- A Lode Runner kind of chase is now possible: a `<hunt>` with `<search />` finds the way round.
- Crumbs: the later levels' schedules, other treats. Three Keys: a thief that moves things, a third troll, more rooms.
- Putt Park: a cup that takes only a slow ball wholly over it. Cannon Hill: cannons falling into craters.
- Pinball at 10 frames a second (the author, after DT4): the ball never fully settles, and once a flipper went on turning round and round on the game over screen, as if it started turning as the ball went out and never stopped.

### Code

- **Controllers** (the author's idea): [seats](reference/input.md#seats) are built; a person or the computer plays each, and the computer presses its seat's keys. Left: a demo driving the step itself (delta time) so a demo is simple to describe and exact to replay, letting go of `Engine::playRecording` splitting steps at key times; played in a window at another rate it must still keep to real time.
- **xgegui's Qt window on Windows** (the author, after DT5): slow and uneven on some games, docked more than popped out, while SFML2 and SDL2 play them smoothly. On Linux every game draws a frame in under 1.5 ms. Left for now; a readout of step, draw and paint times would show where it goes.

- `Engine::handleKeyPressed`/`handleKeyReleased` are public only because the tests and `played.h` press keys through them; a test seam would let them go private.
- Objects not shown (`isShown`) are left out of the swept collision pass in `play/frame.cpp`, so nothing hidden can touch or be touched; a game with invisible things that collide would need them in it.

## Waiting for a look on Windows

What only eyes, ears or MSVC can check. Whoever lands a change that needs one adds its line; the author deletes it once seen.

- **Backgammon:** the stacks read well, the cursor frames a point, and a hit checker shows on the bar; the computer's turn is easy to follow.
- **Five Dice:** the dice read well at their size, kept dice turn gold, the card's offers are easy to follow, and the two columns and the computer's turn read well.

- **The schema's documentation in an editor (A6), not urgent (the author works mostly from the command line):** hovering `<deflect>` (or any tag) in VS Code with the XML extension shows its sentence, and completion lists show them too.

## Known untested

- Sanitizers: the whole of `xgetest` is clean under `-DXGE_SANITIZE=address` (address and undefined behaviour), as are its hidden long tests' random keys and damaged files; the board-game search on its own thread is clean under `-DXGE_SANITIZE=thread`.
  - The damaged files found one fault: a line out at 1e9 or a text of a huge size asked for hundreds of gigabytes.
  - Pictures and texts are now at most 4096 pixels a side (`refusePictureSize`).
  - Generated programs and `xgegui` have not been run under one.
- MSVC is checked by hand, not automatically; older versions are untested.
- A default build (no options) and one with only `-DXGE_WITH_OPENGL=ON` have no automatic check ([build-and-layout](designs/51-build-and-layout.md)).
- Agents build in a Linux sandbox and cannot watch or listen, so how a game feels and sounds is unchecked.
