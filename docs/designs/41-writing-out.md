# Writing a game out

**Status:** a running record, kept as each game is written out. The suggestions are ideas. Reference: [generating a program](../reference/programs.md#generating-a-program).

## Why this matters most

- The description is the point. A game file should play on any platform. The engine is for testing the games and playing them, and is not the only way to run them (the author, after `volley.xml` was written out).
- So a change to the language is also weighed by how easily `windows-cpp` and `web-js` can write the game out as plain code, and not only by how easily the engine can run it.
- The gap list from `covers.xsl` is the measure: a part that is hard to write out shows up there first.

## What made Volley easy to write out

Volley had been written by hand on the engine's frame a month earlier, at about 530 lines that read as engine code. These changes since then are what let XSLT write it in the shape a person would:

| Change | What it gave the written game |
|---|---|
| Every number per second ([time](29-time.md)) | moving is `position += velocity * seconds`, with no frame counts to carry |
| No arithmetic in strings ([arithmetic](03-arithmetic.md)) | a value is a tree, so XSLT writes `a + b * c`, bracketing only where precedence needs it, with no parser |
| One name per attribute; no reserved names | each covered part is a plain match pattern (`collision[@edge]/bounce`), with nothing split or guessed |
| Conditions holding conditions | already shaped like `if` inside `if`: `computerHolds()` came out as written |
| Seats, `<people>`, `<computer seat>` | "the computer holds seat 2's keys while fewer play" is exactly two bools and one function |
| An object's start values; objects in states | an object that starts again becomes a `startBall()` function |
| A file per verb | a target's `verbs/` mirrors the engine's, so a new verb is a new file in each |

The largest single step was not a language change. It was dropping the frame-for-frame match with the engine: once the written game only had to do the same things, it could be plain code.

## What was still hard

- **What a part is for.** The file does not say which objects move or meet, which are only drawn, and which need a struct of their own. `kinds.xsl` works this out from use. It held for Volley and for Brickbat's groups and looks.
- **Centred words.** A centre needs the words' size, which only the window knows, so `main.cpp` measures before drawing.
- **What the engine does without being told.** A target has to copy each of these, and nothing in the file shows them:
  - a state's conditions stop at the first that holds, but every matching touch rule runs;
  - a refused press stops the verbs after it;
  - live numbers are worked out once a frame;
  - a reset also clears what is in flight.

## What Brickbat added

| Part of the file | What the written game does with it |
|---|---|
| A group of rows and columns | a list of bricks (`std::vector`, a JS array), built by a `startWall()` loop; a brick hit is removed from the list |
| Looks on the members | a brick's kind is a number into one colour table, not a type each |
| `<self>` in a group's touch rule | the brick being looped over (`cell.worth`) |
| Conditions inside conditions | `&&`, or an `if` inside an `if` |
| An action run by a touch rule | a function of its own, called from the rule |
| Pitch names (`A4`) | hertz, worked out by XSLT at writing time |
| Words in a row | each row measured on its own before centring |

- **Names the platform owns.** A plain page script shares the window's names, so `const top` clashed with `window.top`. The page is now a module script, which keeps its names to itself. Each new target will have its own such names to keep clear of. The game's own names clash the same way with the code's: a `box(..., size)` parameter hid volley_min's `size` constant, which only MSVC flags (C4459), so `test_generate.cpp` now checks that no parameter or local takes a constant's name.
- **The gap list held.** Every part Brickbat needed showed up in `covers.xsl` first, and each was a few lines to cover.

## What Comet Run added

| Part of the file | What the written game does with it |
|---|---|
| `<row>`s naming their `<number>`s, each a speed | a table of speeds by row (`rowSpeeds[row]`) in the start loop |
| `<wrap />` at the sides | one `if` per side, testing for itself: right off, then a window and its size back |
| A group of members with touch rules | a loop over the members (`for (Rocket* rocket : { &rocket1, &rocket2 })`) |
| A bare `<reset />` in that group's rule | back to a `start` kept in the member's record, its score kept |
| `<type>pixel</type>` and a `<bitmap>` | the picture as rows of text, `touchingPixels()` over its lit pixels, drawn a pixel at a time |
| Conditions in a state that waits for keys | tested at the top of `frame()` while that screen is on top |
| Several `<note>`s, a noise wave | the notes one after another; noise a held random level |

- **Names clash both ways.** Comet Run's own constant `seconds` met `frame(float seconds)` and the tone's `seconds`: the written names are now `elapsed` and `duration`, words a game is unlikely to use.
- **Two more hidden rules.** A `<wrap />` waits until the thing is right off the edge and moves it a window and its own size, so a lane keeps its spacing. A bare `<reset />` puts a thing back where it started and keeps its numbers; `<reset object>` starts it again whole.
- **Pixels were small.** The one subsystem-shaped part, a touch by lit pixels, is about a dozen lines once the picture is rows of text.

## What Embers added

| Part of the file | What the written game does with it |
|---|---|
| `<scenes>` each `from=` the one before, with the same numbers | a table, a row a scene (`waves[]`), `waveAt`, `wave().pace`, and `startWave()` starting the pieces the scenes take |
| A condition copied down the scenes, one replaced by name in the last | the tests merged by name, then one test for each run of scenes they come out the same in (`waveAt < 7`, `waveAt == 7`) |
| `<timers>` with `<every>` | a countdown in the record (`untilFire`), and a `while` that runs it as often as the time owes |
| `<fire object>`, `<most>` | a list of the piece (`embers`), a new one pushed from under the thing it leaves, none past the most |
| `<despawn object>`, a bare `<despawn />` | the list emptied (and out of the loop over it); the one met erased |
| `<animation>` on a fired piece | an `age` on each, the picture picked by `age / seconds` |
| `<become from= sprite=>` | an `if` on the look, the look's picture size set with it |
| `<color char>` on a picture or its style, `<background>` | a palette a picture (`Colors`), each lit pixel its letter's colour; the window cleared to the background |
| `axis="pad1.x"` | the stick's moves sent to `mouse()` |

- **More hidden rules.** The pieces a scene takes draw first, the screen's own objects next, what is fired last, so the score sits over the barn. A timer's wait is drawn again each time it is done, and the time over carries. A look of another size keeps the thing's top left. A shot leaves from the middle of the side its thing faces.
- **The scenes were a table all along.** Embers' eight waves differ only in six numbers and one test; written out, they are eight rows and two `else if`s. A scene that changes more than numbers would need more, and this target says so rather than guessing.
- **Names clash with the game's again.** The tone's `enum class Wave` met the game's `Wave` (a scene), so the sound's is now `Waveform`. In JavaScript, a start function that reads its own thing's size (`imp.height`) reads it before the thing is made, so the size is written as the number it is.

## What Hedgehop added

| Part of the file | What the written game does with it |
|---|---|
| Kinds in a grid each giving a place, a speed, a count, a spacing or a picture | one `addTraffics(look, first, size, speed, count, gap)` call a lane, the loop counting to `count` |
| Kinds each a picture, or a colour on the grid's picture | a table by look of the rows and colours (`trafficDrawings`), a kind's colour in place of its picture's own |
| `<hop>` in an action a key triggers | a function the press calls with the member (`up(hedgehog1)`): a refused hop `return`s before the move, so its sound never plays |
| `<move>` in a rule on meeting | that many pixels that way, once (`hedgehog->position.y += cell`) |
| `<timers>` in the played state | a countdown of the game's own (`untilTick`), started again with a new game |
| A `<sound>` of `<part>`s | the parts made one by one and added together (`together()`); in JavaScript, each part started at the same moment |
| A member's `<position>` with only `x` | its `y` the group's |

- **Numbers keep their kind.** `800 / 3` is two whole numbers in C++, and cut to 266; whole numbers divided are written `800.0f / 3`. A countdown starting at a game constant is a `float` like the constant, and is shown as the whole number it holds.
- **Names clash again.** The game's `cell` is also the word for a grid's cell, so the loop calls one `one`. Its `seconds` started the clock's own `seconds`, so that is written `hedgehop::seconds`. Actions named `up` and `down` met `key(..., bool down)`, so a key's state is now `pressed`.
- **One more hidden rule.** A kind's picture (lane 9's `<bitmap from="lane9" />`, rows only) takes what it leaves out, its scale and colours, from the grid's picture, so the trucks are 88 by 28, not 22 by 7. The written game works it out (`kind-scale`, `kind-colors` in `kinds.xsl`).

## What Lily Run added

| Part of the file | What the written game does with it |
|---|---|
| Groups in groups (the river's logs and lily pads, each with kinds) | made plain before writing (`prepare.xsl`): one list of logs, its looks each kind's and each lily pad look's |
| A kind with several looks, a `<timer sprite= after>` on one | a `look` per cell and a `lookTime`; each frame, an `if` per timed look moves it on |
| A rule on a kind by `sprite=` (a sinking lily pad drowns the duckling) | an `if` on the cell's look inside the loop |
| A grid with no kinds and several looks (the nests) | each cell its look, drawn by an `if` on it |
| `<die />` in an action, `<reveal>` later | an `inPlay` the duckling's actions, meetings and drawing wait on |
| `<spawn>` with `<most>`, `<animation><once />` and `<then>` | a list of splats, pushed centred on the duckling; each picture until its time is up, then what it does and erased |
| `<ride />` | the duckling moved by the log's speed for the frame |
| `<hitbox>` | a body pulled in from the picture's sides (`inset`), used for every touch |
| `unless=` | the rules wrapped in `if (!touchingAny(ducklingBody, nests))` |
| A bare `<reset />` in an action | back to the `start` kept in the record, standing still |

- **A third level was a shape, not a rule.** Every template knew grids of kinds; the river added groups of grids. Flattening the game first (`prepare.xsl`, run by `xgecli` before `generate.xsl`) kept the rest unchanged, and the six games before it come out byte for byte the same.
- **Hidden rules again.** An object out of play is not moved, drawn or touched, and its actions are refused, so a key pressed while the splat plays does nothing. A spawned piece with no place of its own is centred on what spawns it. A refused spawn (one splat at most) stops the rest of the action, so the duckling dies once.
- **Names.** A class word ends in an s more often than not (`logs`, `hazards`); one kind is `log`, but `debris` stays `debris`. A plural of a word ending in s takes `es` (`splashes`).

## What Prism Fall added

| Part of the file | What the written game does with it |
|---|---|
| `<lockstep>` on a group | one clock for the list; every `pace.beat` seconds each cell steps on, a picture and a sound a step |
| A grid at a side, `<bounce />` and a `<move>` down | all of the list turned round, back a step and down |
| Rows by `<number>` with their own looks and worth | tables by row (`rowLooks[row]`, `rowWorths[row]`) |
| `<timers>` in a grid, every so often at random, `<fire>` from a cell | a countdown in each cell (`untilFire`), a spark pushed onto its list |
| `<fire>` with one in flight at most | a beam list, the press refused while it holds one |
| `<hole>` | `cutHole(pylon, beam, 9, 0.5)`, clearing lit pixels in the pylon's own copy of its picture |
| `<waiting />`, and a timer's `<reveal>` | `inPlay: false` until `untilComet` runs out |
| A screen with an `<animation>` | its own time (`crackedTime`), the picture by `crackedTime / 0.12` |
| `<set group= variable=>` | a loop over the list (`for (const shard of shards) { shard.velocity.x *= 1.25; }`) |
| `<remaining>` and `total=` on a class | `shards.length === 0`, `shards.length <= pace.next`, `shards.some(...)` |
| A `<hitbox>` uneven on its sides | `inset(lens, 5, 10, 5, 0)`, pulled in by so much from each side |

- **Frames share a palette.** Pictures named `diamond-a` and `diamond-b` with the same colours share one `diamondColors`, not one each.
- **Names clash again.** The game's `top` and `pixel` met the inset's `top` and the drawing's `pixel`, which MSVC flags; the locals are now `fromTop` and `pixelSize`.
- **One hidden rule.** A picture's hole belongs to that one pylon, so each pylon keeps a copy of the rows.

## Suggestions

Each is an idea, to be weighed when the game that needs it is written out.

- **A page of what a target must do.** This would sit beside "What a window must do" in the [engine reference](../reference/engine.md), and list every behaviour above that a written game must copy. It would turn hidden rules into a checklist and show which ones are worth making explicit in the file.
- **Anchors** ([values-and-names](04-values-and-names.md), idea). `anchor="center"` would replace the common `windowWidth / 2 - size.x / 2` with a word that each platform writes in its own way.
- **A new verb should be easy to write out.** When adding one, ask whether it can be written as about ten lines of plain code. If it needs a subsystem (sweeps, pixel collisions, the board search), say so in its design. Those stay `engine-cpp` and `web-asm` only until a target needs them.
- **Regular groups.** Rows times columns become one loop over an array. Per-member exceptions and numbered names (`x.N`) each need special code, so prefer a look or a variable on the member.
- **Count the gaps.** A long test could run every game through `covers.xsl` and count how many games each gap blocks, giving a ranked to-do for the readable targets.

## Open

- Whether `kinds.xsl`'s guesses should become words in the file. So far, inferring them has been enough, and that keeps the file free of code-shaped hints.

## What Snake added

| Part of the file | What the written game does with it |
|---|---|
| A `<map>` with `<cells>` | its rows kept as drawn (`fieldMap`), read by `startField()` into a list of spots a kind (`walls`, `body`, `food`) |
| `<go direction>` in an action | `go({ 0, -1 }, status.speed)`: the head's way and how often it steps, never straight back into its body |
| A step into a taken cell | both sides' rules, then refused unless they took the piece away (`stepHead()`) |
| `<chain>` and `<grow />` | the body follows a cell behind, a link longer when `growing`; its tail is out of the way unless it grows (`inBody`) |
| `<spawn>` with `<free />` | `freeSpot(next)`: a cell at random that nothing is in, nor the head stepping into |
| A screen's timer `<after>` | a countdown that goes off once (`untilRight`), the press it stands for called |

- **The map stays a picture.** Its rows go in as the file draws them, so a reader sees the field; the code reads them once at the start, rather than the generator writing a list of numbers nobody can check by eye.
- **Hidden rules again.** A step into the tail is no bite, because the tail moves on in the same step; a link grown stays where the tail was. Both are one line each in the written game, and the checks pin them.

## What Crates added

| Part of the file | What the written game does with it |
|---|---|
| A map whose rows each scene gives | the rows in the scenes' table (`room().board`), read as the room starts |
| A group with two looks and a number | a list of records (`Crate`: spot, look, `home`) |
| `<hop>` by a piece of a map | `stepWorker(way)`: a cell that way, and whether it went; the rest of the action only if it did |
| `<shove />` in a rule | `shoveCrate(crate, way)`, refused when anything is in the cell beyond; then the step is refused if the crate stayed |
| `<trigger>` of a list's own action, `<count><here />` | `look(crate)`: the spots under it counted, its look by that |
| `<undo />` | a `Moment` kept before each press that moved a piece, `undo()` putting the last one back |
| `<reset way>` that leads back to its own scene | `startRoom(roomAt)`, which a later undo takes back |

- **Undo is cheap to write out when its rule is plain.** "Before each press that moved a cell piece" is one copy at the top of the press and one comparison at the bottom. Writing it out showed the engine kept the last game's moves past a new game; it no longer does.
- **Names collide across kinds.** `left` is a number of the game (where the board sits) and an action of the worker; C++ lets a member function hide it, JavaScript does not. The action takes its owner's name (`workerLeft()`) only when the clash is there.

## What Doubles added

| Part of the file | What the written game does with it |
|---|---|
| A map with `<columns>` and `<rows>`, no rows of its own | a board empty as it starts (`startBoard()` only clears it) |
| A group whose look is its own `<number>` in a style | a list of records (`Tile`: spot, `value`, `pairs`), each drawn as its number in the middle of its cell |
| `<slide class direction>` and the list's `<merge>` rule | `slideTiles(way)`: nearest that way first, each as far as it goes, an equal one met taken in once a slide; whether any moved |
| `<spawn object into><free /></spawn>` | `freeSpot()` and a new `Tile` pushed, if the board has room |
| `<trigger object action>` of a list's action | a loop over the list calling it (`count(tile)`) |
| `<count><around>` with `<straight />` and `<alike>` | the equal neighbours side by side, by `count_if` |
| `total="count"` and `total="sum"` on the list | `tiles.size() == 16`, `std::accumulate(...)` |

- **A big verb can be small written out.** In the engine `<slide>` is a step-and-touch loop over every piece; for one list alone on its map it is a sort and a loop of about twenty lines. The cover is narrow on purpose: one list, alone on its map, its rule `<merge>` first.
- **The order of the press is the reader's.** "Slide, and only when one moved the rest" reads in the code as `if (!slideTiles(...)) { return; }`, the same refused-verb rule every action keeps.

## What Minefield added

| Part of the file | What the written game does with it |
|---|---|
| A map piece with no letter, laid by `<spawn into>` | a list of spots (`mines`), filled while fewer than ten |
| A piece with looks and numbers on every cell | a list of records (`Square`: spot, look, `open`, `mine`, `near`), its actions functions on one (`open(square)`) |
| `<count around>` with nothing in it | the mines touching it, across, down or on a slant (`touching(a, b)`) |
| `<trigger class action><around />` | the same function on each square touching it: the flood is plain recursion |
| `<trigger class action>` with no `<around />` | the function on every square (`show(square)`) |
| `<trigger class><here />` in the cursor's action | the square under the cursor told (`cursorOpen()`) |
| `<track />` on `mouse.x` and `mouse.y` of a map piece | `mouse(at)`: the cursor to the cell under the pointer |
| `mouse.left`, `mouse.right` in `<inputs>` | `click(button, pressed)`, pressing what a key presses |
| looks of words, boxes and discs on a list | one `drawSquare` with a `switch` on the look |

- **A flood fill is small when the rule says it.** The engine's flood is a rule calling itself on its neighbours, so written out it is a function calling itself; nothing about flood fills had to be taught.
- **One name per thing in JavaScript.** A style and an action both called `flag` are two names in C++ (the style lives in `main.cpp`) but one in a page; the style takes `Style` after it only then.
- **Writing it out found an engine fault.** A piece on cells kept the corner its first look put it at, so a number shown later sat at the top left of its cell; it now stays in the middle whatever its look.

## What Sub Hunt added

| Part of the file | What the written game does with it |
|---|---|
| A grid of kinds, each kind a number of its own (`worth`) | Hedgehop's list of kinds, the number a field of each cell (`sub.worth`) |
| A grid's rule on meeting what is spawned | the barrel's loop finding the cell it touches by lit pixels, both rules, the cell erased |
| A timer of a grid with kinds, every `<random>` while | a countdown in each cell (`untilSpawn = between(3, 9)`), drawn again each time |
| `<spawn>` in a grid's timer | the mine from the cell's middle, while fewer than its `<most>` |
| `<spawn>` with a `<position>`, twice in one action | one line each (`barrels.push_back(...)`); the first refused ends the action |
| `<reveal>` of a grid whose cells die | the sunk kept on a list of their own (`subsOut`) with their `start`, the first put back, its timers anew |
| The state's `<music>`, a sound with `<loop />` | `main.cpp` (or `keepMusic()`) plays it round while that screen is on top, from the start after a pause |
| `<rest>` in a sound | a note of no pitch, silence as long |

- **The game had to be said as a grid first.** Its lanes were four groups each of a few loose members; said as one grid whose kinds each give their own columns and spacing, it reads as Hedgehop's lanes, and the generator had words for most of it.
- **Out of play is a list.** A thing out of play is a flag its loops wait on; for cells a second list is plainer: dying moves a cell there, a reveal moves it back, and nothing else looks at it.
- **Writing it out found a fault in the game.** A submarine past the window's side lays a mine that rises past the waterline, which is as wide as the window, and stays forever, one of six. The mine now goes at the top edge too.

## What Moss Worm added

| Part of the file | What the written game does with it |
|---|---|
| A list of a map whose every piece can lead a `<chain>` of its own kind | a record a chain (`Worm`: segments from the head, look, way), read from each head and the links beside it (`startWorms()`) |
| Its rules on stepping into a piece or off the map, by class, edge, side and look | `stepWorm(worm, way)`: a test each, both sides' rules, the one met touched on the other side |
| `<through />` | the step goes on (`blocked = false`) |
| `<split />` where it is hit | `cutWorm`: the segments behind a worm of their own, toward the cut when it lies across |
| A thing that moves by pixels meeting a map's pieces | by the cell each is in (`touching(thing, spot)`, `wormTouching(thing)`) |
| `<stick />` on such a touch | the thing put back the way it came this frame |
| A state's timer on the heads' action | a loop over the worms (`for (Worm& worm : worms) { start(worm); }`) |
| A `<once />` animation on a screen, with no `<then>` | its picture by the screen's own time, the last kept |

- **A chain whose links can lead is a list of records.** Snake's body follows one head, so it is a list of spots; a worm cut in two has two heads, so each worm is a record of its segments and a cut is a new record.
- **The touch is one function.** The engine runs both sides' rules on a touch; written out, the mover's tests and the met worm's tests sit in one `if` per kind of piece, which reads as the rules do.
- **Pixels meet cells by the cell.** Nothing new was needed to say the seed hitting a stone: the stone's cell is a box like any other thing's.

## What Junk Storm added

| Part of the file | What the written game does with it |
|---|---|
| A group piece of members that every scene takes, each scene giving it a picture and a way | a list of records (`Junk`: look, own timers), the scenes' table a column each (`wave().junkVelocity`), `startJunk()` as a scene starts |
| Its timers, edges and meetings | a grid's, looped over the list; one that dies is taken off it |
| A named `<after>` timer on an object | a number counting down (`fuel.level`), the action when it reaches 0 |
| Its time left, read as `fuel.level` | whole seconds rounded up (`std::ceil`, `Math.ceil`) |
| A fired piece whose place has `update="live"` | set again each frame from its owner (`zap.position.x = player.position.x + 16.5f`) |
| A thing only a command puts anywhere (`cover.x`) | a thing that never moves |

- **A squad is a grid said another way.** The members are loose objects in the file, but every scene restarts them and changes them together, so written out they are a list like a grid's cells, and the code for grids carried them.
- **What a scene changes is the scene's table.** Each wave gives the junk a picture and a speed; as columns beside the wave's numbers they read as a level table would by hand.
- **Writing it out found a fault in the generator.** A thing out of play still moved by the keys held; the dead ship slid. It moves now only while in play, which changed Moss Worm's and Prism Fall's output too.

## What Night Wings added

| Part of the file | What the written game does with it |
|---|---|
| A group a scene has of its own | a list per scene (`wave2Moths`), started by its own function from the members' places and speeds (`startWave2Moths()`), the scene's start calling the one for its scene |
| The same kind of group in several scenes, each with its sprites | one record (`Moth`), every sprite of every scene a look |
| A group's `<animation>` | one timer for the scene's list (`untilWave1MothsPicture`), every member's picture turned together |
| `<reverse />` in a group's timer | each member sent back (`moth.velocity = -moth.velocity`) |
| A fired piece meeting a member, by the member's look | an `if`/`else if` on `moth->look`, `<become>` and `<die />` on the one met |
| `<spawn>` with a `<count>` | a loop that stops at the count or the `<most>` |
| `<remaining>` of a group's class | the scene's list and what it fired both empty |
| `<smallest>`, `<largest>`, `<negate>` | `std::min`, `std::max`, `-` (`Math.min`, `Math.max` in JavaScript) |

- **A scene's own group is the squad again.** Junk Storm's junk is a piece every scene takes; Night Wings' moths are written in each scene. Both are a list of records restarted as the scene starts, so the same templates carry both, and only where the list lives differs.
- **One record for all the scenes' moths.** Three structs with the same fields would read as copied code; a look per sprite keeps one `Moth` and lets the meeting rules test the look.
- **A whole number stays whole through `<smallest>`.** Capping the lives at six must not turn them into a float, so the minimum of whole values is whole.

## What Rockfall added

| Part of the file | What the written game does with it |
|---|---|
| A grid whose rules start a cell again (a bare `<reset />`) | a list of loose records (`Rock`: look, `worth`, `start`), each moved, turned at the sides and met on its own |
| A `<random>` place or way of the grid's or a kind's | drawn per cell by its own start (`startRock(rock)`), at first and each time it starts again; by look where the kinds differ |
| `<reset object="rocks" />` | the whole list built again (`startRocks()`) |
| The grid's `<animation>` | one timer for the list (`untilBurrsPicture`), every cell's picture turned together |
| A condition on the cell's own number in its rule | `rock->worth == 10` |
| `<largest>` of `0` and a float | `std::max(0.0f, ...)`; JavaScript has one number type |
| `<divide>` of a cell's whole number | `static_cast<float>(rock.worth) / 2`, as the engine divides |

- **A grid is a list of records, however its cells move.** Prism Fall's cells march together and Sub Hunt's lanes slide; Rockfall's each fall on their own. The list, the record and the loops stay; only each cell's start becomes a function of its own, because a rule calls it for one cell.
- **A kind's random range is the kind's.** Boulders and pebbles fall from different heights at different speeds, so the start tests the look; when every kind starts the same, the test is left out.
- **Two names met.** The game's number `ground` and the ground thing would be one name in any language, so the file's number is now `groundheight`. A file is easier to write out when a number and a thing never share a name.

## What Flak Lanes added

| Part of the file | What the written game does with it |
|---|---|
| A `<heading>` on a thing | `heading` in its record; drawn turned about its middle in the square every turn fits (`picture.turned(...)`, the canvas turned in JavaScript) |
| `<set who="self" variable="heading">` in a key's action | `gun.heading = 315` on the member the key gives |
| `<fire>` from a thing with a heading | from its nose the way it points (`way{ sine(heading), -cosine(heading) }`), at the shot's own speed |
| A member's own action and colour | a function named for it (`fireGun1()`); the group's picture in its colour |
| `<reveal>` of one kind of a grid | the first of that look taken off the out list (`fliersOut`) |
| A state's last condition holding several | its test, and an `if`/`else if` of the ones it holds inside |

- **Groups of one are members.** Each player's gun is a group holding one member, so that each can say its own shell and colour. Written out, that is one `Gun` record and two guns, the differences each gun's own; `prepare.xsl` makes the guns one group of members first, and the group piece of shells a piece per player.
- **A lane is a row of cells.** The fliers were written as members at places worked out by hand; a lane of three evenly apart is what `<columns>` and `<padding>` say, as Sub Hunt's lanes do. The file is shorter, and the written game builds each lane with one call.
- **A name is one thing.** The words' style and the object showing them were both `outcome`; in JavaScript a style and an object share one space of names, so the style is now `result`.

## What Coral Keep added

| Part of the file | What the written game does with it |
|---|---|
| A group piece of lanes, each a group of waiting members | one list of records with a `lane` each (`Raider`), empty as a wave starts |
| `<reveal object="lane2" />` | one into that lane at its start while it has fewer in play than its members (`revealRaider(Raider::Lane::Lane2)`) |
| A lane's `<collision edge>` with `<die />` and `<reveal>` | in one loop over the list by index: erased where it is, the next lane's let in, `continue` |
| A lane's own `<timers>` and `<facing>` | its timers in the record, run behind `if (raider.lane != Raider::Lane::Lane4) { continue; }` |
| A scene's named `<timers>`, replaced by name down `from=` | one countdown (`untilLaunch`), wound up as a scene starts, runs of scenes alike sharing one body (`if (waveAt < 2)`) |
| A number a `from=` scene leaves out | the row takes the one it is from |
| A look a scene gives a piece it takes | a look per scene, a column of the table (`wave().labelLook`) |
| A `<heading>` nothing changes | the number itself (`sine(45)`, drawn turned by 45), no field |

- **The hidden pool is a count.** The engine keeps twelve raiders out of play and reveals the first free one of a lane. Written out, nothing is hidden: a lane has room while fewer than its members are in it, and one that leaves the lane is gone. The file's three `<member />`s a lane are the count.
- **A lane is a value, not a list.** Four lists, one per lane, would need four copies of every loop and moving a raider from one to the next; one list with a `lane` field keeps a single loop and a single meeting with the harpoons.
- **A building row is two lanes.** The keep's buildings stood at places worked out by hand; a dome lane and a tower lane, each three evenly apart, is what `<columns>` and `<padding>` say, as Flak Lanes' fliers. Its help text is a block in one style, and its number `lane` is now `spacing`, so that it never meets the record's `lane`.
- **Same-named actions.** Each post has its own `fire`; three functions named `fire` cannot sit in one class, so each is named for its owner (`fireLeftpost()`), as a member's own already was.

## What Sky Shield added

| Part of the file | What the written game does with it |
|---|---|
| A group piece of inner groups a scene makes `<ready />` or keeps `<waiting />` | one list, as many as the scene lets in, a column of the table (`wave().meteorsCount`) |
| `<random>`s in a squad's place, and a bare `<reset />` in its rules | one start function a member (`startMeteor(meteor)`), called again on a reset |
| `<chase object="hamlets">` on a squad's timer | `wayToNearest(meteor, hamlets)`, the way times the speed, the heading turned to it (`headingOf`) |
| `<aim object="sight" />` on a thing's timer | a way in its record (`tower.aim`), and `<fire>` along it |
| `<tether from="tower" to="flare.2">` | a line from the tower's middle to the second flare's, while there is one |
| A squad meeting a grid by class | one loop over the squad, the first cell it touches, both sides' rules, the cell erased |

- **Which part is not kept.** The engine keeps eight meteors in three groups and wakes a group per shower. Written out, the members are alike, so a shower is only how many there are: the table says 4, 6 and 8, and nothing says salvo or most.
- **A line is a picture.** A meteor was a turned `<line>`; as a picture of a head and a tail it is drawn turned the way Flak Lanes' guns are, and its colour per shower is a picture per shower, as Junk Storm's. A writer of lines would need a line drawn turned and a touch by a line, which only this game asked for.
- **Hamlets in a row.** Six members at hand-set places are six evenly apart (`<columns>`, `<padding>`), so they are a grid: a list, its touch and its `remaining` the grid's.
- **A tether names a copy by number.** `flare.2` is the engine's name for the second flare in flight; written out it is the second in the list. That is close, not the same: the engine's numbers stay with a flare, the list's shift when one ahead of it goes.

## What Snow House added

| Part of the file | What the written game does with it |
|---|---|
| A grid piece the scenes take | started anew as each night starts (`startIce()`, `startHouse()`) |
| Rows of a grid that are each one kind, alike but for place and speed | one list, each floe's `kind` in its record, the rule written once |
| `<become>` of its own kind | `for (Floe& kin : ice) { if (kin.kind == floe.kind) { ... } }` |
| A grid whose cells all `<waiting />` | an out list filled at the start (`houseOut`), a `<reveal>` moving the first across |
| `<hop>` with `<seconds>` | a hop under way in the record (`pim.hop`, `pim.airTime`), a share of it each frame, meetings skipped until it lands |
| A member's own looping `<animation>` | its picture by its age (`gull1Frame = age / 0.2 % 2`) |
| A `<way>` from the last scene back to the first | `startNight((nightAt + 1) % std::size(nights))` |
| A thing that can die, met by another's rule | `other.inPlay &&` in the test |

- **States that only wait are pieces.** Sinking and frozen were states that played a picture and then took a life. Written out, a state is a screen; a penguin sinking is not one. As pieces Pim `<spawn>`s, each with a `<once />` animation whose `<then>` takes the life, they are a list each (`sinkers`, `shivers`) played in the frame like Embers' sparks.
- **One rule pays.** Pim's rule and the fish's own both met the fish; the engine ran both, a writer runs one. The fish now pays its own bonus, and Pim's rule is gone.
- **A taken thing still starts.** The water is a piece every night takes but nothing changes; its place is set once in `newGame()`, not left empty.

## What Sparring added

| Part of the file | What the written game does with it |
|---|---|
| A state object `from=` a piece, with parts of its own | the piece with its parts merged in, by name (`prepare.xsl`) |
| Two things of one class, alike but for place, pictures and boxes | one record (`Boxer`), one function an action taking the one pressed for (`jab(boxer1)`) |
| An `<animation>` with `<once />` that a key's `<become>` starts | a look of its own, its picture by its `age`, back to the guard when played through |
| A `<hitbox>` in a frame | a box and a test that it is out (`boxer1FistOut = look == Jab && age >= 0.06 && age < 0.21`) |
| `by="fist"`, and inner rules with `hitbox=` and `sprite=` | each touch found before anything moves, then an `if` a touch, the inner rules by its own look, the first that holds |
| `<inc who="other">` | `boxer2.points += 1` |
| `<trigger from="guard">` | the key's test and `boxer1.look == Boxer::Look::Guard` |
| `<flip>` and `<color char>` in a sprite's bitmap | the picture's rows back to front (`guardFlippedPicture`), and a palette for its own letters (`boxer2Colors`) |

- **A name the language has.** The game's number `floor` met C's `floor` in the written C++; it is `ringfloor` now. A writer names numbers for what they are in the game, so this is rare, but a generator could rename a clash rather than the file.
- **Whole against whole.** `wins` is met only by `points`, a whole number, so it is written `constexpr int`; as a float the test warned.
- **Merging is the writer's job.** The engine merges `from=` as it loads; written out, the merged object is what a person would have typed, so `prepare.xsl` does the same merge before anything else sees it. Hitboxes are the one part replaced whole, as boxer 2's sides are the other way about.
- **Flipping is drawing.** Boxer 2's pictures are boxer 1's flipped. Reversing each row once at the top of the file reads plainer than a flip at every draw, and keeps `pixels` one function.

## What Cue Ball added

| Part of the file | What the written game does with it |
|---|---|
| A group of groups, one inner group a single named member | a thing of its own (`cueball`) and a list of the rest (`rack`) |
| A group of unnamed members | a `std::vector` started from a table, a record with a look if the members have their own colours |
| `<circle>` with `<radius>` | a thing as wide as it is round, drawn as a disc, its touch by distance (`touchingRound`) |
| `<drag>` on a group | the speed of each ball kept by `std::pow(0.5f, elapsed / cloth)` each frame |
| `<knock />` with `<mass>` | `knock(cueball, 1, ball, 1)`, sharing along the line through the touch; a thing with no mass knocks as `0`, as heavy as can be |
| A list's rule against a class | a loop by number over the list, `die` taking the ball out and going on with the next |
| A list's rule against itself | each pair met once, `next = at + 1` |
| `<reset />` in a thing's rule | `startCueball();` |
| `<remaining>` of a list | `rack.empty()` |

- **A name the generator has.** The numbers `ball`, `pocket` and `tip` met names the written game makes for the things themselves; they are `ballradius`, `pocketradius` and `tipradius` now, which also says what they are.
- **One pair, met once.** The engine meets ball against ball from both sides and knocks once; a writer loops over each pair a single time, so the knock is written once and needs no guard.
- **Dying only where it does nothing to them.** A list rule may `<die />`, but not when the same rule knocks or bounces the other: taking a ball out halfway through a pair would leave the other's half undone. Cue Ball's pockets only score and take the ball, so it is never met.

## What Tank Duel added

| Part of the file | What the written game does with it |
|---|---|
| A piece `from=` another piece | the piece merged in, as a state object's is; the piece only taken so goes (`prepare.xsl`) |
| Two groups of one member each in a group | two things of one record (`Tank`), each its own `<heading>`, colour and shell |
| `<thrust>` held | `tank1.velocity += pointing(tank1.heading) * (drive * elapsed)` |
| `<turn>` held | `tank1.heading += turnrate * elapsed` |
| A looping sound a held key plays | `engineSounding()`, which `main.cpp` asks each frame to start or stop the loop |
| A shell's rule on a list of logs | `touchingAny(*shell1, walls)` |
| A tank's `<knock />` on a shell | written with the shell's own rule: `tank1.hits += 1; knock(tank1, 1, *shell1, 1);` |
| A state timer that `<push>`es | the time left, the screen pushed when it runs out |

- **A turned picture touches by its box.** The file says `<type>pixel</type>` so a turned tank meets a log where it is drawn. Written out, its box is the one any turn fits in, and a tank stops a little short of a log at a slant. Pixels turned with the picture would be exact; no game has needed it yet.
- **A shot just clear of its box.** The engine fires from the nose, half the tank's size out, and lets the pixels keep a shell off its own tank. A box is bigger than the tank's lit pixels, so the written shell starts just clear of the box, the way it points (`clear`), or it would hit its own tank at a slant.
- **Thrust keeps the speed.** What the keys `<move>` is still each frame until a key is held. What they `<thrust>` keeps its speed, and `<drag>` takes it away, so the speed is not set to nothing first.

## What Speedway added

| Part of the file | What the written game does with it |
|---|---|
| A `<map>` of plain tiles, no cells | `trackRows`, drawn by `drawTrack`; the barriers a list `startBarriers()` makes from it |
| A `<surface>` on a tile | a `case` in `groundUnder(p1, { tarmac, hold })`: that ground's drag and grip |
| `<grip>` with a heading | `grip(p1, p1.heading, p1Ground.grip, elapsed)` after the ground's drag |
| A timer that `<follow>`s a `<path>` | `follow(cpu1, outerPath, elapsed)` every frame, the path a table of legs |
| `<bounce>0.4</bounce>` | `bounce(p1, wall, 0.4f)`: back off the side met, keeping that share |
| `<knock>0.5</knock>` | `knock(p1, 1, p2, 1, 0.5f)`: half the closing speed kept |
| `<thrust>` of a sum | `pointing(p1.heading) * ((0 - brake) * elapsed)` |

- **A path timer is the path's.** The file sends a car round its lane again each tenth of a second once it has come home; the engine rests it at the end till then. Written out, `follow` goes straight on to the first leg, so a lap is a frame or so quicker. Nothing in the race turns on it.
- **The ground is read, not met.** Grass, sand and oil are not things in the written game: a car asks the rows what is under its middle. That is how a person would write a track, and why the file's tarmac can be no piece at all.
- **Spaces in a text are the writer's.** A `<content>` is kept as written, in the engine and written out, so Speedway's lap counter has its spaces inside the contents round the number (`"LAP " + std::to_string(game.p1.lap) + " OF 3"`).

## What Putt Park added

| Part of the file | What the written game does with it |
|---|---|
| A scene's own object of `<line>`s, `<type>pixel</type>` | the hole's `course`, a list of `Wall`s in the `Hole` table |
| `<bounce>0.8</bounce>` on a course | `bounceOff(ball, awayFrom(wall, ball), 0.8f)`: off the nearest point of the wall |
| `<bounce>1.3</bounce>` round on round | `bounceOff(ball, awayFrom(post, ball), 1.3f)`: off the post's middle |
| Pieces a scene takes by `from=` | the hole's `posts` and `cushions`, each a list of `Thing`s |
| The cup placed again by each hole | `cupPosition` in the table, put on the cup as the hole starts |
| `on="hold"` with an `<inc>` | `arrow.power += charge * elapsed` while Space is down |
| `on="release"` | `if (!pressed) { ... putt(); }` in `key()` |
| A last way that leads to itself | `startHole(std::min(holeAt + 1, std::size(holes) - 1))` |
| `<bounce>0.8</bounce>` at an edge | turned round only while going out, keeping that share |

- **Lines are walls, not pixels.** The engine draws the course and tests the ball against its lit pixels, finding the normal from them. A person writes the walls as the lines the file gives and finds the nearest point on each; the bounce comes out the same, and a bank at 45 degrees turns a putt a quarter round in both.
- **A name the table takes.** The file's count `holes` met the table of holes the written game keeps; it is `holecount` now.
- **Let go is a press too.** `on="release"` is the key's own moment, so `key()` answers it before the presses, from the screen on top, and only while the arrow shows its ready look.

## What Baseline added

| Part of the file | What the written game does with it |
|---|---|
| `<altitude>` with a start, fall and bounce | `ball.altitude` and `ball.rise`, worked after the ball moves; drawn `- sf::Vector2f{ 0, game.ball.altitude }` |
| `<shadow object="ball" />` | `shadow.position = ball.position + ball.size / 2.0f - shadow.size / 2.0f;` each frame |
| An object of `<line>`s met by nothing | `picture.line({ 150, 80 }, { 650, 80 }, 2, sf::Color::White);` a line each |
| `<choose>` of words by a number | `wordOf({ "LOVE", "15", "30", "40", "AD" }, game.cpu.points)` |
| `update="live"` of `<people />` | `(game.people - 1)` where the variable is read |
| `<set group="players">` | `cpu.points = 0; player.points = 0;` |
| `<condition variable="altitude">` on a touch | `if (ball.altitude < reach)` inside the touch |

- **Height is the thing's own.** The engine keeps altitude beside position and draws by it; written out it is two fields of the ball, so what the ball meets is what it is over, and a ball over a head goes past because the touch asks how high it is.
- **The words are a list.** A `<choose>` is the words in order and a number to pick by, clamped to the list as the engine does; the pieces of a text are joined with one space, as the engine joins them.
- **A loop is named for what it holds.** The group is `players` and one of them is `player`, so the edge loop over the two is named for the group's class: `for (Player* racket : { &cpu, &player })`.

## What Touchdown added

| Part of the file | What the written game does with it |
|---|---|
| An object of `<line>`s met by its pixels | `terrainLines`, its lines where they lie; `meet(podLines, terrainLines)` |
| A `<drawing>` and a `<heading>` | `podDrawing` about its middle, `placed(podDrawing, middleOf(pod), pod.heading)` each frame |
| `<collision object="pads">`, a group | `for (const std::vector<Line>* pad : { &pad5Lines, &pad2Lines, &pad3Lines })` |
| `<acceleration>` | `pod.pull`, added to the speed before the move |
| `<thrust burn="fuel">` | `if (pod.fuel > 0) { ...; pod.fuel = std::max(0.0f, pod.fuel - 60 * elapsed); }` |
| `<stop />` | `pod.velocity = {}; pod.pull = {};` |
| `<spawn object="scrap">` of a group of members | `scraps.push_back(...)` a member's way each, from the pod's middle |
| A screen's `<timer>` that ends in `<pop />` | `landedTime`, the screen popped once it reaches 2.5 |
| `<silence sound="thrust" />` | nothing: the engine sounds only while the pod is in play and has fuel |

- **Pixels of lines are lines.** The engine draws the lines and tests their pixels; written out, two shapes meet where their lines come within half their thicknesses, the same answer without a picture. A pod's lines are kept about the middle it turns about, so turning it is turning its lines.
- **A heading a test reads wraps.** The engine keeps a heading from 0 to 360; written out it is only kept there where a test asks (`pod.heading >= 360 - upright`), with `std::fmod`.
- **The fuel goes round.** The pod's fuel is copied out, the pod put back, and copied in again; the two numbers each keep their own type rather than chase each other, and the score a pad's worth is added to stays whole.

## What Three Keys added

| Part of the file | What the written game does with it |
|---|---|
| Scenes joined by `<way>`s | `Room room`, and `roomEast()` a `switch` on it, the room itself where there is no way east |
| A scene's own `<variable>` | `trollspeed()`, the room's number |
| A scene's own `<conditions>` | `if (room == Room::Meadow) { ... }` after the game's own tests |
| An object in some scenes and not others | `keep(lump, room == Room::Meadow)`: in play here, away elsewhere until the hero is back |
| `<enter way="east" />` | `going = roomEast();`, gone through once all have met |
| `<carry />` | `hero.carried`, `hero.held`; what is carried follows and goes into the room it is carried to |
| `<drop />` | `hero.dropped = hero.carried; hero.carried = nullptr;` |
| `<condition distance="hero" object="lump">` | `if (distance(lump, hero) < 160)` |
| A room's `<color>` for an object | `game.room == Room::Meadow ? forestgreen : gold` |

- **What is left waits.** The engine keeps every room's things as they were; written out each has `away` beside `inPlay`, so a room left with a sleeping troll finds it asleep where it was, and a thing that died there stays gone.
- **A way out is taken last.** The engine changes scene after the frame's meetings; written out `going` is set and `goTo(going)` runs once all have met, so the hero's step back from the edge and the exit's way out both happen in the room being left.
- **Put down is let be.** The engine does not take up again what was just dropped until the carrier steps off it; written out that is `dropped`, cleared once the two no longer touch.

## What Vine Run added

| Part of the file | What the written game does with it |
|---|---|
| `<land />` on meeting a class | `if (!ivy.climbing && landOn(ivy, *ground, elapsed)) { ivy.grounded = true; ivy.jumping = false; }` |
| `<jump>` in an action | `if (!ivy.grounded \|\| ivy.climbing) { return; }`, then up at `std::sqrt(2 * ivy.pull.y * jumpheight)` |
| `<climb>` in a held action | `ivy.climb -= climbstep;`, and the frame takes Ivy up or down the ladder it is at |
| A group piece a room takes | a piece a member: `wheels1`, `wheels2` |
| A piece several rooms take that goes | a piece a room, as that room gives it: `treasureScreen2` |
| `<timer sprite="shut"><after>` that ends the look | `hippos1.untilOpen`, counting only while the hippo is shut |
| `<collision object="ivy" sprite="open">` | `if (hippos1.look == Hippo::Look::Open && touching(hippos1, ivy))` |
| A group of rows and columns of one picture | two loops drawing `vinesPicture` in each place |

- **Landing is from above.** The engine sweeps the move and lands what touches with its bottom edge; written out, a thing lands on what it overlaps when its feet were over that top before the step, which is the same answer at a walk or a jump's speed.
- **Feet are wider than the body.** Ivy's hitbox keeps the arms and hat out of the hazards, but she stands on the hole's two edges with her whole width, as the engine stands her over the ladder.
- **Each screen's relic is its own.** One piece in four rooms, each giving it a picture and a place, is four relics, so one taken stays taken while the others wait.

## What Robot Halls added

| Part of the file | What the written game does with it |
|---|---|
| A room's `<map>` of wall letters | `startWalls()` reads `mazeRows[room]`, a wall each letter, sized by a `switch` on it |
| A `<group>` of robot classes | one `Robot` struct with `enum class Kind`, kept in `std::vector<Robot> robots` |
| An action or timer only some kinds have | `if (robot.kind != Robot::Kind::Quiet)` |
| `<fire>` lined up, past no wall | `if (!robot.inPlay \|\| !sees(robot, player)) { return; }`, then `const auto aim = linedUp(robot, player, 8.0f);` |
| A robot meeting another robot | `destroyed(robot); destroyed(other);`, then `std::erase_if(robots, ...)` |
| A room's `<timer>` | `untilWarden`, started again in `goTo()` |
| A held key's way | the way faced, so a shot leaves that way |

- **A kind is data, not a class.** Four robot classes differ only in colour and whether they fire, so written out they are one struct with a kind, and the colours a table by kind.
- **Seeing is one line.** The engine's line of sight is the line between two middles crossing no wall; written out that is `crosses()`, a box clipped against the line, over the room's walls and the doorways in play.
- **The bonus clears the count.** A cleared room pays ten a wreck and starts the count again in the same frame, so a test reads the score, not the kills.

## What Dark Manor added

| Part of the file | What the written game does with it |
|---|---|
| A room map's own letters (stairs, the key) | a thing each, in its room, named apart where rooms share a name (`upstairsFloor2`) |
| `<maze>` with `<hunt><search /></hunt>` or `<wander>` | `walk(ratFloor1, 54.0f, &player, elapsed)` before anything moves; `wayOn()`, `stepsTo()`, `wallAt()`, `tileOf()` |
| `<light>` past the walls | `float light` on the candle, `lit(thing)` from the nearest point, `crosses()` over the walls |
| `<dark>unlit</dark>` | drawn inside `if (game.lit(wall))` |
| `<dark>unseen</dark>` | `bool seen`, set the first frame it is lit, then drawn from then on |
| A room's colour for the walls | `const sf::Color wallColor = game.room == Room::Floor2 ? darkblue : ...` |
| Poses in pictures of different palettes | the palette chosen as the picture is (`playerLookColors`) |

- **A walker turns only in the middle.** It is kept to the middle of its lane, so it never scrapes a wall; it chooses at each tile's middle and goes round the corner by what is left of its step.
- **The hunt counts from the hunted.** One count of steps out from the candle tells every tile how far it is, so the rat takes the open way with the lowest count, ties going up, left, down, right.
- **A wall does not hide itself.** The line from the light ends a pixel inside the nearest point of what it looks at, and that thing is not in its own way, so the face of a wall is lit and the walls behind it are not.

## What Hive Breaker added

| Part of the file | What the written game does with it |
|---|---|
| `<seek object="wasp">120</seek>` | `seek(guard, wasp, 120.0f, elapsed)`: the way turned at most 120 degrees a second, the speed kept |
| A map of cells that move, with the queen as its one letter | `cells` from the rows, each its own size in its tile; `queen` a thing of its own; `<reset object="comb" />` starts both |
| `<timer><every>turnround</every><reverse /></timer>` on the cells | `untilCellsReverse`, every cell's way turned round at once |
| A still grid of two pictures in turn, `<row><even />` the other way round | `Zone::Look` a cell, even rows starting on the second picture, all swapped every 0.05 s |
| A spawned piece's `<timer><after>` | `untilAfter` in its record, counted down once (`if (fury.untilAfter <= 0) continue;`) |
| `<y update="live">` on a thing | `stinger.position.y = wasp.position.y + 4;` after the moves |
| `<remaining>0</remaining>` of one thing | `!queen.inPlay` |

- **The haze is two looks.** The grid's frames and the even rows' frames are the same pictures from another start, so a cell keeps one look and every cell swaps on one timer; nothing counts frames.
- **The comb is the map's own cells, moving.** A map that only stood (Speedway's walls) is drawn tile by tile from its rows; one whose cells move is drawn from its list, where each cell is now.

## What Cube Hop added

| Part of the file | What the written game does with it |
|---|---|
| A map of blocks that stand, and balloons beside them | `blocks` and `balloons` from the rows, each with its look; a block knows whether it is of the bottom |
| `<hop direction="down-right">` with `<x>`, `<y>`, `<seconds>` and `<arc>` | `hop(pip, { across, down }, flight)`, and `pip.altitude` up off the straight line while `pip.airTime` lasts |
| A meeting with the stack, and a `<hitbox>` at the feet | met once each landing (`pip.metAt`), a block where its solid pixels are under `inset(pip, 4, 12, 4, 0)` |
| Rules nested inside a rule on the stack | `if` inside `if`, on the block's look, on whether it is of the bottom, and on the game's numbers |
| `<hunt>` with a `<hop>` | `hop(hornet, nearestHop(hornet, pip, across, down), bounce)`: the diagonal landing nearest |
| `<mirror>left</mirror>` | `pip.mirrored` set by the way it went, and `mirroredIf(pip.mirrored, rows)` when drawn |
| Named `<animation>`s as looks | the look's frame by `age`, set back to 0 at each `<become>` |

- **Nothing flies through.** A thing in the air meets nothing, and nothing meets it: the hornet and Pip pass each other mid-hop.
- **The page has no font file.** The C++ writes the game's font beside the program; the page draws its words in the browser's own sans-serif, so it stays one file.

## What Swarm Dive added

| Part of the file | What the written game does with it |
|---|---|
| A swarm of rows, each member a home in its place | `swarm`, a list of `Hornet`, each its `row`, `home` and `worth` |
| `<path>`s with `<leg>`s, and `<follow>` | `paths` by name, each its speed, start and legs; `follow(hornet, fromleftPath, wait)`, and `fly()` along it until home |
| A dive, its legs aimed at the dragonfly | `diveLeg()` made when the dive starts, from where the dragonfly is then |
| `<nearest>` guards going along | the two guards nearest the queen, sorted by distance, sent with her |
| `<shift>` of the swarm | `home.x` moved a pixel each way in turn, and the position of any not flying |
| A sky of motes, a map of letters | `motes` from the rows, drifting and wrapping, lit by one clock (`motesTime`) |
| A ranked group and `<letter>` texts | `table` of the best five, `rank()` and initials a letter at a time |
| `<alternate>`, `<pass>` and `<out>` | each player's game a copy, swapped at a turn's end (`bringBack()`) |

- **The swarm needs no scene table.** A game of one bare scene keeps no table of scenes at all: the swarm's start is the scene's start.
- **Taking turns copies everything that is one player's.** The C++ copies the whole game object; the page names the globals that are one player's and copies them with `structuredClone` (`thisGame()`).

## What Cannon Hill added

| Part of the file | What the written game does with it |
|---|---|
| A players group of two barrels, `<seat>`s of inputs | one `Barrel` record for both; each key's action takes the barrel (`fire(Barrel& barrel)`) |
| `<pass object>` | `turn`, and each barrel's look by whose turn it is (`passTurn()`, `giveTurn()` on the page) |
| A heading `update="live"` | `heading()` worked out from the barrel's own numbers, never stored |
| A `<polygon>` ground met by its pixels | the field's corners filled into rows (`filled()`), `touchingGround()` on the pixels under a shell |
| `<hole>` in the ground | `cutHole()` clears the pixels round where the shell struck, the edge rough |
| A spawn's `<velocity>` and `<acceleration>` | the shell's own speed and pull, the wind and the fall, added to its speed each frame |
| `distance=` of a fired piece, `total="count"`, `sprite=` | `std::any_of` over the blasts, `blasts.size()`, and a test on the table's look |
| `<clamp>` and `<round>` | `std::clamp` and `std::round`; `Math.min`/`Math.max` and `Math.round` on the page |

- **The hill is a picture of the field's size.** Each field's corners fill it anew as the field starts, so a crater lasts only as long as its field.
- **Shown numbers changed while a key is held are cut to whole ones.** The angle and the power grow by the time Space or W is held, and show as whole numbers.

## What Dockside added

| Part of the file | What the written game does with it |
|---|---|
| A group of a class of kinds, each a group of members (a school) | one `std::vector<Fish>`, each its `Kind`, `Look` and numbers; `fishStarts` where each starts |
| A thing's rule on meeting the school's class, beside the school's own | in the loop over the fish, the thing's rule first, then the fish's (`hook1.carried = &one`) |
| `<reset />` and `<trigger>` in a school's rules | `fish[at] = fishStarts[at];`, an action by the fish's place (`landed(at)`) |
| `grouper.2.y` | `fish[5].position.y`: the kinds' members in order |
| `<tether>` between two things | a line from one middle to the other, as thick as it says |
| A look that is a rectangle beside pictures | a plain box for that look, the picture of the others |
| A member's picture `<flip>`ped | the picture written out turned round (`anglersFlippedPicture`) |
| An object named as a game number | `theSurface`, the number keeping its name |

- **The hook's rule runs before the fish's, fish by fish.** A free hook carries the first fish it touches and that fish claims it at once, so the fish on a line is the one carried.
- **The shark's turn swaps its looks through the third.** The three becomes run in turn, as in the file, so it ends facing the other way.

## What Crumbs added

| Part of the file | What the written game does with it |
|---|---|
| A `<map>` with walkers (`<maze>`) | its rows kept as they are: walls drawn from them, `crumbs` and `cheese` spread from them, `placeOf('G', size)` |
| `<go>` in the walker's actions | `go(way, speed)`: the way wished, taken at the first gap; straight back at once |
| `<hunt>` and `<wander>` by look and mode | `wayOf()` the open way nearest `targetOf()`, at random while scared, never back but at a dead end |
| `<ahead>`, `<with>` and `<retreat>` in a chase | worked out in `targetOf()`: so many tiles ahead, doubled from another cat, the corner when near |
| `<follow path>` out of the basket | `letOut()` and `takePath()`: home first, then each leg at the path's speed |
| `<send from into>` the waves, the mode's timers | `schedule`, run down by `switchMode()`, every normal cat turned round |
| `<become from>` on all the cats | `scare()`: each not chased off scared anew and turned round |
| `remaining` and `total="count"` of the food | `crumbs.size() + cheese.size()` |
| A nudge object's timer, `reset` of it | `untilNudge`, set back to its seconds |

- **A walker rounds a corner at the tile's middle.** The step that reaches the middle chooses there and goes on along the new way, so nothing stalls a frame at a turn.
- **The cats keep their names as a kind.** `Cat::Name` picks each one's colours and chase; the look picks the picture and the speed.

## What Void Drift added

| Part of the file | What the written game does with it |
|---|---|
| Groups of shards with drawings, wrapping, cracked by spawns | a list a size of `Shard` (`shards`, `mediumshards`), each its own drawing; `spawnMediumshards(at, 2)` the shapes in turn |
| `type="pixel"` collisions among drawings and shots | `meet(outlineOf(shard), shipLines)`: lines within half their thicknesses, a shot a dot |
| One thing's rule that several sizes and shots meet | a function of its own (`shipMeetsHazard()`) |
| `<condition distance total="lowest">` of a class | `nearestHazard(centre) > 150` |
| `first` and `otherwise` in a test | the first commands, then the first inner test that holds, else the rest |
| A ship's thrusting pose | a second drawing about the same middle, shown while a thrust key is held and the flicker is on (`flameShows()`) |
| A drawing with lines in several colours | a colour a line (`hunterInks`) |
| A once-timer setting its owner's number | `untilReady`, counting only while the centre is in play |

- **Each pair meets once, both rules run.** A shard and a shot meeting both act, then both go; the sizes are tried smallest first, so a shard cracked out this frame meets nothing till the next.
- **A member's own drawing and way win over its group's.** Each axis the member leaves out is the group's.

## What Pinball added

| Part of the file | What the written game does with it |
|---|---|
| A flipper's `<pivot>` and `<swing>` held | its lines from the hinge (`leftflipperHinge`), `swing(leftflipper, aHeld \|\| leftHeld, 30, -60, 0.1f, elapsed)`: the stroke eased, and how fast it turned |
| A ball with a `<mass>` and a `<friction>` | `roll()`: eight short steps a frame, pulled and moved, then off what it touches in its rules' order |
| `<bounce>` off lines, discs and a box; a flipper's `<knock>` | `bounceOffLines()`, `bounceOffRound()`, `bounceOffBox()`: put back out, then `rubOff()` keeps the share and rubs along it; a flipper lends the speed of the point that meets |
| Looks that differ only in colour | drawn in the colour of the look shown (`lane1.look == Lane::Look::Lit ? ... : ...`) |
| A key that triggers a swing and plays a sound | the sound as the key goes down; the swing in the keys held |
| A sound's `<decay>` | the note fading to nothing over that long |

- **Lines are met as drawn.** A line is a band as thick as it is drawn, square at its ends (`nearestIn()`), as the engine draws it; round ends made a notch by the right flipper's hinge where the ball came to rest.
- **A box that moves onto the ball** (the plunger springing back) puts it out the way it is going, not the shorter way.

## What Scaffold added

| Part of the file | What the written game does with it |
|---|---|
| A fired piece with a pull that lands (tyres, embers) | a list of a record with its look, numbers and how it stands; pulled down unless on a ladder, then moved |
| An action of its own with `<climb>`, triggered by its rule | a function of it (`descend(tyre)`): the climb it starts, taken to the ladder's end, then let go |
| A rule by look and by side (`sprite=`, `side=`) | tests on its look and on how it met (`sideways(ember, ladder)`) beside the rule's own |
| A timer counting in one look | counted only while it shows it, started over when it becomes it again |
| A group of ladders, each `<rows>` long; planks with a `<slope>` | `addLadders(first, rows)`: one whole ladder, drawn a rung at a time; `addPlanks(first, count, slope)` each a slope lower |
| A look shown a while, then another (`<once>`, `<then>`) | `builder.wrenchFor` counting down, then the look and what it does |
| A sound a rule plays that loops, silenced by another | `clatterOn`, the sound kept going round while it is on and the play screen is up |

- **Overlapping cells land the lowest.** A slope's planks overlap their neighbours a little, so something falling onto them is landed on the lowest it touches; the first found could be one beside it whose top it has passed.
- **A climb from a rule lets go at the end.** Its speed across is what it held before it climbed, worked out by the rule (`way`), not kept.
- **Parts of a sound end together.** A tune in parts ends when the longest part does, so music that loops waits for it.

## What Cellar Pests added

| Part of the file | What the written game does with it |
|---|---|
| Pests in groups that wait in a pipe till a phase reveals them | a list per kind (`beetles`), each a record waiting off screen; `letOut(pest)` puts it in play at its pipe |
| A keeper's jump that meets a floor from below | `bumpThrough(keeper, brick)`: every pest resting on that brick bumped over (`bumpedBeetle(pest)`) |
| A pest's looks, timers and rules (walking, mad, flipped, kicked) | `pestTimers(pest)`, `pestMeets(pest)` and an action a function each (`getup`, `kicked`) |
| `<become style>` on a pest or a keeper | its `colors` set to the style's name, drawn in that style's palette (`beetleAngryColors`, `keeperBessColors`) |
| A keeper's poses and `<blink>` | `pose(keeper)` picks the picture; blink counts down while it plays and hides it every other moment |
| A phase's once timers and a screen-only thing (the coin rush clock) | `phaseTime` counted from the phase's start, each timer run when it passes; the clock put in play by `startPhase` |
| A picture an object shows where the file puts it (pipes) | `pixels(pipesPicture, x, y, width, height, pipesColors)` on the screen that has it |

- **A bump goes through the floor.** What a jump meets from below is the brick over the keeper; the pests resting on that brick are bumped, not the keeper's own box.
- **Blinking counts down.** A keeper back after a life lost blinks for its time and is then touchable again; the count runs only while it plays.

## What Five Dice added

| Part of the file | What the written game does with it |
|---|---|
| A group of dice a cup holds and counts | an array of a record (`std::array<Die, 5> dice`, a list of objects in JavaScript); `cupWorth()` adds up their worth |
| A die's `<set>` of a random worth and its looks by worth | `roll(die)`, `show(die)`: an action a function of the die it is done to |
| Holders that judge the cup by `<patterns>` (`<alike>`, `<run>`) | `housePattern()` and the like, on `makesAlike(faces, sizes)` and `makesRun(faces, length)` over how many dice show each number |
| A column of boxes taken twice from one piece, rows that override a live number | an array of `Box` a column; `offer(box)` a `switch` on its row, the rest by default |
| Live numbers (`update="live"`) | a function each, worked out when read: `cardBest()`, `pick(box)`, `onecardTotal()` |
| `<compare>` and `<floor>` in values | `(a >= b ? 1 : 0)`, `std::floor` / `Math.floor` |
| A condition on a whole column with no total | holds when any of it does: `std::any_of` / `.some()` |
| Seats with the same keys and a `<computer>` holding buttons | the keys answer only while a person has the seat on turn (`seated()`); `computerPlays()` calls what each held key would |
| `<pass>` to the players | `playersTurn = playersTurn % 2 + 1` |

- **A full house needs two numbers.** Each alike in a pattern takes a number of its own, the fewest dice that are enough; five alike is not a house.
- **A row with a step of its own** is placed by every step before it, the group's and the rows' own, not the group's step times its number.
