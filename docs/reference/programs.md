# Programs

`xgecli` runs a game, tests it, packs it and writes it out as a program; `xgegui` shows a game beside its file, to edit while it plays. Building them is in [engine](engine.md#building).

## xgecli

```
xgecli                       # plays "volley"
xgecli brickbat              # a bare name gets ".xml" added
xgecli path/to/volley.xml    # a name with an extension is used as given
xgecli volley -w sdl2 -x tinyxml2 -a none

xgecli --check               # load every game, a line each: ok or what is wrong
xgecli volley --test         # play the game's tests
xgecli brickbat --computer   # watch the computer play the first seat
xgecli swarmdive --record    # play, then write what was played into the file as its <demo>

xgecli crumbs --frames 600 --seed 1                                # 600 frames with no window, then stop
xgecli crumbs --frames 600 --keys start.xml --picture crumbs.png   # and draw the last one
xgecli volley --frames 600 --seed 1 --dump volley-state.xml --dump-every 60
xgecli crumbs --log play.txt --picture-every 60                    # what happens as it plays, and pictures
xgecli crumbs --playtest 4                                         # played eight times: how it ended, what never came up

xgecli volley --pack                    # volley.xge, the game in one file
xgecli volley --generate windows-cpp    # the game as a C++ program
```

A short option takes its value attached or spaced (`-gvolley`, `-g volley`); a long one needs the space (`--game volley`, never `--game=volley`). Names are not case sensitive, and each option may be given once. `xgecli --help` lists the libraries this build has; only those can be named ([backends](engine.md#backends)).

**The game and its libraries**

| Option | Means |
|---|---|
| *game*, `-g`, `--game` | the game, bare or with `-g` (not both). Default `volley` |
| `-w`, `--window` | `sfml3` (default), `raylib`, `sdl2`, `opengl`, `vulkan`, `direct3d9`, `direct3d10`, `direct3d11`, `direct3d12` (Windows only), or `none`: the game runs at its own size, nothing drawn, no keys |
| `-x`, `--xml` | `xerces` (default), `tinyxml2`, `pugixml`, `rapidxml` |
| `-a`, `--audio` | `sfml3` (default), `raylib`, `sdl2`, `none` |
| `--framerate <n>` | in a window: at most n frames a second, in place of the game's `<framerate>`. The game's speed stays the same |

**How it is played**

| Option | Means |
|---|---|
| `--computer` | the computer plays the first seat in every state, [looking ahead](states.md#looking-ahead): as a state's `<computer>` says if it names one, else with the measures' defaults |
| `--seed <n>` | the random numbers start from n, from the moment the game loads, so the same command plays the same game every time |
| `--keys <file>` | play back the `<demo>` in the file, its root or a child of it (so a game `--record` wrote into): a new game from the demo's seed, each key pressed and let go at its time. Not with `--seed` |
| `--record` | play from a new seed; when the window closes, write the play into the game file as its [`<demo>`](states.md#attract-mode) |
| `--log <file>` | write [what happens](#the-log) as the game plays into the file, in a window, with `--frames` or with `--playtest` |
| `--log-only <what>` | with `--log`: only a topic (`touch`), or an object, group, key or sound by name (`ball`). May be given several times |
| `--picture-every <n>` | with `--log`: a picture every n frames, beside the log and named after it (`play-000060.png`) |
| `--physics <name>` | in place of the game's [`<physics>`](format.md#physics), to compare: `swept`, `stepped` or `whole` ([two physics](engine.md#two-physics)) |
| `--physics-rate <n>` | with `--physics stepped` or `whole`: at least n small steps a second (default 200) |
| `--physics-fraction <n>` | with `--physics whole`: n bits of a place are its part of a pixel, 0 to 16 |
| `--bodies <name>` | in place of the game's [`<bodies>`](bodies.md#how-it-is-worked-out), to compare: `steps`, `rounds` or `places`, or, where it is built in, `box2d` or `chipmunk` ([bodies by a library](engine.md#bodies-by-a-library)) |
| `--directions <n>` | in place of the game's [`<sums>`](format.md#sums): n directions to face, 4 to 256, looked up in a table; 0: any way |
| `--distances <name>` | in place of the game's [`<sums>`](format.md#sums): `exact` or `rough` |
| `--pulls <name>` | in place of the game's [`<pulls>`](format.md#sums), to compare: `verlet`, `exact`, `euler` or `symplectic` |
| `--speeds <name>` | in place of the game's [`<speeds>`](format.md#sums): `exact` or `pixels`, which needs ticks |
| `--time <name>` | in place of the game's [`<time>`](format.md#time), to compare: `passed`, `ticks` or `frames` |
| `--time-rate <n>` | n ticks a second, 4 to 1000, in place of its `<rate>` |
| `--nearby <name>` | in place of the game's [`<nearby>`](format.md#physics), to compare: `pairs`, `grid`, `sorted`, `tiles` or `rows` ([what is near](engine.md#what-is-near)) |
| `--search <name>` | in place of what each [`<search>`](commands.md#hunting) says, to compare: `breadth`, `dijkstra`, `astar` or `shared` ([four searches](engine.md#four-searches)) |
| `--lookahead <name>` | in place of what each [`<lookahead>`](states.md#named-computers) at a board says, to compare: `alphabeta`, `minimax` or `playouts` |
| `--chase <name>` | in place of what each [`<chase>`](commands.md#ways-to-chase) says, to compare: `straight`, `meet`, `eight` or `four` |
| `--avoid <name>` | in place of how each [`<avoid>`](commands.md#round-what-is-in-the-way) says to go round, to compare: `field`, `corners` or `mesh` |
| `--sight <name>` | in place of what each [`<sight>` and `<light>`](states.md#ways-to-see) says, to compare: `line`, `tiles`, `shadows` or `steps` |
| `--darkness <name>` | in place of how each [`<darkness>`](pictures.md#darkness) looks, to compare: `smooth`, `bands`, `dither` or `tiles` |
| `--particles <name>` | in place of how the game's [`<particles>`](pictures.md#particles) fly, to compare: `free`, `table` or `off`, none at all |
| `--entry <name>` | in place of how each [`<entry>`](input.md#entering-a-word) is entered, to compare: `typed`, `panel` or `turned` |
| `--menu <name>` | in place of how each [`<menu>`](input.md#menus) is chosen from, to compare: `marked`, `numbered` or `turned` |
| `--screen <name>` | in place of the game's [`<screen>`](format.md#screen), to compare: `hardware`, `whole`, `changed` or `lines` |
| `--view <name>` | how every map is shown, to try: `above` (as it is), `fronts`, `leaning`, `isometric` or `slanted` ([ways to show a map](maps.md#ways-to-show-a-map)), in place of the views it has. Only the drawing changes, so the game plays the same |
| `--measure` | [what each frame takes and does](#what-a-frame-takes), as a table once the play is over. In a window, with `--frames` or with `--playtest` |
| `--measure-to <file>` | the same, and each frame a line in the file, with commas between, for a spreadsheet (`.csv`). Not with `--playtest` |

A recording in which the game's own attract mode started, and a key stopped it, does not play back the same: that key was not recorded.

**With no window.** The window and sound are `none` without saying; naming another is an error.

| Option | Means |
|---|---|
| `--frames <n>` | play n steps as fast as they go, print `played 600 frames of crumbs.xml; the state is playing` and exit (1, with the message, when the game throws) |
| `--step <seconds>` | with `--frames`, `--test` or `--playtest`: the length of each step, above 0 and at most a quarter second (default a sixtieth) |
| `--dump <file>` | with `--frames`: write the game as it is at the end as XML ([below](#the-dump)) |
| `--dump-every <n>` | with `--dump`: also every n frames on the way |
| `--picture <file>` | with `--frames`: draw the last frame into a PNG, the game's size times its `<scale>`. Each picture is drawn on its own, so a [`<flicker />`](format.md#screen) in it is always at its first turn |

**Instead of playing.** Each takes several games, except `--generate`.

| Option | Means |
|---|---|
| `--check` | load the games (none given: every game in `descriptions/`) as for play and print `volley.xml: ok` or what stopped it, a line each. Exits 1 if any failed. Takes `-x` |
| `--test` | play the [tests](tests.md) of the games (none given: every game with a file in `games/tests/`) and print a line each and what did not hold. Exits 1 if any did not. Takes `-x`, `--step`, `--seed` (default 1) |
| `--playtest <n>` | play the games (none given: every game) from n seeds and print [a report](#the-playtest-report). Exits 1 if an error stopped a play. Takes `-x`, `--step`, `--seed` (the first, default 1), `--seconds`, and for one game `--log` and its like |
| `--seconds <n>` | with `--playtest`: how long a play may last, counted from leaving the title (default 120) |
| `--by <program>` | with `--test` and one game: the tests played by that program, written from the same game, [in place of the engine](tests.md#played-by-another-program) |
| `--evidence <folder>` | with `--test`: where a test that does not hold [leaves its log and picture](tests.md#when-a-test-does-not-hold), in place of the system's temporary files |
| `--make-demo` | make each game's [`<demo>`](states.md#attract-mode) (none given: every game that has one) and write it in, with a timer on the title that plays it after ten seconds. The computer [looking ahead](states.md#looking-ahead) plays it, from 1 pressed on the title. A game it does not keep going to near the end is played again by keys tried at random, and the further of the two kept. Takes `-x` |
| `--pack` | pack each game given into a `<game>.xge` ([below](#packed-games)). Exits 1 if any was not packed. Takes `-o` and `-x` |
| `--generate <target>` | write the game out as a program ([below](#generating-a-program)). Takes `-o` and `-x` |
| `--answers` | with `--generate`: write only what lets the game's tests be [played in the written game](tests.md#played-by-another-program) |
| `-o`, `--output <dir>` | where `--generate` writes (default `<game>-<target>`), or the folder `--pack` writes in (default the working directory) |

### Finding the game

In order: as given; its file name in the working directory; `descriptions/` of the **games folder**.

- The games folder is the first folder holding both `descriptions/` and `assets/`, looked for in the working directory, the program's folder and the folder above, each itself and then its `games/`.
- The program then makes the games folder its working directory, so it runs from anywhere and asset paths (`assets/images/paddle.jpg`) are relative to it (`engine/folder.h`).
- A file a game names is looked for beside the game first, then in the games folder, so a game can have a folder of its own anywhere, with its own `assets/`.

### What it prints

In a window it prints what it is made of and how it did, never the game's own contents (`--dump` is for those):

| When | What |
|---|---|
| at once | the build (Debug or Release, and its compiler), the game's file, and the XML, window and sound library with their versions, one a line |
| once loaded | how long each step of loading took; how many objects, kinds, pictures and sounds there are, and the memory the program holds |
| once closed | how long was played; what a frame took to play and to draw, and the window itself apart from both, since one being moved or resized may hold the game still until it is let go; the copies made and gone; the pictures drawn while playing; the memory held beside what it began with, and how often a frame asked for more |

A game going along asks for memory a few times a frame at most. A large number, or memory that climbs as long as a game is played, says something is made over and over or never let go of. (The records Visual C++'s Debug library keeps to check iterators are its own, and left out: `allocations.cpp`.)

The frame the window closes in is not counted, nor written in the log as a slow one: closing takes a while.

`--frames` and `--check` print only their own line. A game that will not load prints a message to the error output saying where, and exits.

### The dump

One `<moment>` each time it was written, inside a `<dump>` that names `games/xgedump.xsd` by its full path, so it validates wherever it lands. A moment holds the steps played so far and how many seconds they were, the state on top and its scene, the game's variables, and each object in play:

```xml
<moment>
  <frame>600</frame>
  <seconds>10</seconds>
  <state name="playing" />
  <object name="playing.paddle1" class="paddle" group="playing.paddles">
    <position><x>30</x><y>242</y></position>
    <velocity><x>0</x><y>0</y></velocity>
    <variables>
      <variable name="score">1</variable>
    </variables>
  </object>
</moment>
```

An object has `sprite=` when it shows a named look. A run that throws still closes the file, with the moments written before it.

### The log

A line for each thing that happens, its parts separated by tabs: the steps played, the seconds, the topic, what happened, and the line of the game file that did it.

```
631	10.517	key	num1 pressed by the computer
631	10.517	state	playing began	line 260: <state name="playing">
702	11.700	touch	playing.ball met playing.paddle1: its rule ran	line 291: <collision class="paddle">
702	11.700	number	playing.paddle1.score 3 -> 4
```

| Topic | Said when |
|---|---|
| `state` | a state or a scene begins, or a new game |
| `key` | a key goes down or up, and who pressed it: a player, the computer or a recording |
| `touch` | something with a rule is met: the rule ran, or was passed over since its tests did not hold |
| `noise` | a noise is heard: the `<hears>` ran, or was passed over |
| `condition` | a state's or scene's condition holds; one in an action or a rule is asked, and holds or not |
| `timer` | a timer goes off |
| `action`, `verb` | an action runs; each of its verbs, done or refused |
| `object` | an object is spawned, gone, or becomes another look |
| `number` | an object's variable changes |
| `sound` | a sound is played, looped or stopped |
| `speed` | in a window: a frame took twice as long as it may: how long to play, on the window itself (moved, resized, made full screen) and to draw, and how many pictures were drawn for the first time or again |
| `warning` | the engine warns of something, loading included |

- **What goes on every step is written once,** and once more when it stops: how many times, until which step, and for a number what it then was.
- **State changes and warnings are written whatever `--log-only` says,** so there is always something to find the place by.
- **A picture is a line of the log too,** `picture` with its file, followed by a `value` line for each thing in play: its look, place, size, velocity and variables as `name=value`. A script can so read the numbers that belong to the pixels.

The files are the caller's: nothing removes them.

### What a frame takes

`--measure` times each part of a frame and counts what it does, in any build:

```
xgecli scaffold --measure                        # in a window, shown as it closes
xgecli scaffold --frames 1200 --measure-to w.csv # each frame a line
xgecli scaffold --playtest 2 --measure           # over all the plays, the titles left out
```

| Part | Holds |
|---|---|
| `keys` | what came from outside, and the commands it ran |
| `computer player` | the computer's presses, and all it tries out before them |
| `animations`, `timers`, `paths and cells`, `mazes and fields`, `ground and around`, `speeds and pulls` | the frame [in its order](engine.md#each-frame), steps 1 to 4 |
| `moving` | the move, and finding who touches whom |
| `rules of touches` | the rules those touches run |
| `carried and followed`, `pictures drawn again`, `conditions` | steps 7 and 8 |
| `particles` | the sparks, smoke and rain given off and moved |
| `drawing` | the engine's own drawing, for a game with a [`<screen>`](format.md#screen) |
| `the rest` | what lies between: copies joining, sounds asked for |

- **For each part:** its milliseconds a frame, the longest in one, and how often it asked for memory. A part begun inside another counts as its own, so together they are the whole frame. What a window's library draws is not in it; a window's own line says that.
- **What is counted,** a frame and the most in one: pairs that could touch (with `<nearby>` as `pairs`; else those near enough to), looks for what is near, tests for a touch, pixels compared, small steps, touches, looks past walls (a wall tried against a line, or a tile on the way), tiles searched for a way (of a maze, or round what a chaser avoids), verbs run, conditions looked at, pixels the engine drew itself, and the boards a computer [thinking](states.md#thinking) looked at. Nothing else that a computer player tries is counted.
- **The longest frame's number** is given: it is the step number in the [log](#the-log) of the same play, which says what happened then.
- **The first frame is left out** of the table, since it makes what the others use again. The file has it.

Counts are the same every time from the same seed; times are the machine's, and measuring adds a little to them. With `--playtest` several plays run at once, so the times are longer than one alone. Every sum a frame does can be counted too, in [a build for it](engine.md#counting-the-work).

### The playtest report

Each seed is played twice, several plays at once: by the computer, and by keys pressed at random. The computer is the game's own in every seat, for a game whose title has a key to [watch](games.md#the-key-convention) it, else the one [looking ahead](states.md#looking-ahead). The first gets far; the second does what no one thinks of. The same command prints the same report.

- **A play ends** in a state that starts a new game on a key and goes nowhere back (a game over), or when the game starts over by itself. One still going after `--seconds` is stopped.
- **For each player:** how many plays ended, after how long and in which state; the [score](states.md#looking-ahead) as the computer counts it, another player's points taken off; and what the last state's own things showed, which is who won.
- **Warnings** with how often each was given, and each play an **error** stopped, with its seed. An object at a place that is not a number is an error.
- **What never came up,** in any of the plays, with its line: states, scenes, objects, looks, actions, rules, conditions, timers, keys and sounds. What is inside something that never came up is left out. A rule says whether it was never met, or met so many times while its tests never held.

"Never" is of these plays only: a hint of where to look, not proof.

## Packed games

A `.xge` is one game in one file, to be given to somebody: a zip of the game's XML and every picture, sound and font it uses. It holds no program.

```
xgecli volley --pack               # writes volley.xge where it was started
xgecli volley snake --pack -o out  # out/volley.xge and out/snake.xge
xgecli volley.xge                  # plays it; so does xgegui
```

| In it | What |
|---|---|
| `volley.xml` | the game, at the top; there is only one |
| `assets/` | every file the game names, a font's licence with it. The engine's own [two fonts](pictures.md#fonts) are not files of the game, so they stay out |
| `readme.txt` | the `volley.txt` beside the game, or a `readme.txt` there, if there is one |

**The schema** stays out: it is the engine's. The packed game names plain `xgedef.xsd`, and is checked against the one in the games folder.

**Paths.** All files go under `assets/`, in the folders they were in. Where that makes another path, only the packed copy of the game is changed, and `--pack` prints each one.

| The game names | In the package |
|---|---|
| `assets/images/player.jpg` | `assets/images/player.jpg` |
| `../../../assets/pictures/player.jpg` | `assets/pictures/player.jpg` |
| `../../art/enemies/boss.png` | `assets/art/enemies/boss.png` |
| `sprites/hero.png` | `assets/sprites/hero.png` |
| `C:\pictures\hero.png` | `assets/hero.png` (whole paths lose the folders they all share) |

- Two different files that would get one name: the second is numbered (`boss2.png`).
- A missing file, a game that will not load, or an SVG naming picture files of its own stops the packing, and nothing is written.

**Playing.** A package is read from the zip; nothing is unpacked to disk. It uses only what is in it, and one naming anything else does not load. High scores go in `saves/` as any game's do, by the game's file name. `--check`, `--frames` and the rest of playing work on one; `--record`, `--make-demo` and `--generate` do not.

**Unpacking.** Any zip program, or Unpack and Edit in `xgegui`. The folder is a game that plays, can be edited, and can be packed again; an XML editor needs `xgedef.xsd` put beside it for its hints. One made by hand plays too: zip what is in the game's folder, not the folder itself.

Every shipped game is packed by the tests (`xgetest "[packages]"`, part of `ctest`) into `output/<config>/packages/`. Design: [packages](../designs/55-packages.md).

## xgegui

The Qt 6 application, built only when Qt is found. `xgegui volley` opens a game; with none, the one open last time, else a file dialog in `games/descriptions/`. File > Open Recent lists the last eight.

The game is drawn beside three tabs, as large as fits, or in a window of its own opened by the chosen library. A bar under it shows its size and the percent shown, with smaller, 100% and bigger buttons.

### The File tab

The game file as written: every element, attribute, text and comment, with the schema's sentence on each as its tip.

- **A double click edits a value by its kind:** a check box for true or false, a list for one of a few words, a number box, a list of the file's own names where a value names something, the engine's colours where it is a colour. A value or comment over several lines opens in a box of its own; a right click's **Edit lines** opens any text there.
- **A right click adds** what the schema lets the element hold, put in the schema's order with its required parts, or a comment. It also duplicates, moves up or down, and deletes.
- **The game is played again as edited** a moment later. A game that will not load says why, and the program carries on.
- **Save** (Ctrl+S) writes the file, changed only where it was edited. Undo and Redo step through the edits; `File *` marks edits not saved, and opening another game or quitting asks about them.
- **The file is watched.** Saved by another program, it is read again and the game starts over. Edits not yet saved here are kept, and the other program's are left for Reload.

### Playing

- **Play, Pause, Step and Reset** drive the game, and Reload reads the file again. A key pressed while paused is dropped.
- **The Live tab** is a tree of the running game's data, which can be edited while it runs.
- **The Cost tab** says what each part of a frame takes, in milliseconds, and how often it does each kind of work: the same parts and counts as [`--measure`](#what-a-frame-takes), on average and the most in one frame, over the last half second. After Step they are of that frame alone. Above them stands the physics in use, and whether the game named it or Options did. Nothing is measured while the tab is not shown.
- **Options** picks the window, XML and sound libraries. It also picks the [physics](engine.md#two-physics), how [what is near](engine.md#what-is-near) is found, and the [search](engine.md#four-searches) of a maze, in place of what the game says, each with its usual numbers. These change as the game goes on, and last until the program closes.
- **Under the frame rate** a line says where a frame's time goes, averaged over half a second: **step** (`input()` and `update()`), **draw** (`render()`), and **paint** (Qt putting the picture on the screen, the Qt renderer's only).

### What xgecli does, from the File menu

| Menu | As |
|---|---|
| Record Demo | `--record`: starts the game over and, chosen again, writes what was played into the file. Edits must be saved first |
| Play Demo, Play Demo from File | `--keys`, of the file's own `<demo>` or another's |
| Seed | `--seed`: every new game, and Reset, starts from it |
| Save Picture | `--picture`, of the frame as drawn now |
| Save State | `--dump`, one `<moment>` |
| Generate Program | `--generate`, when the build has libxslt |

### Packed games and help

- A [packed game](#packed-games) opens as any other does. File shows its XML but does not edit it, and Record Demo is off. **Unpack and Edit** writes the package's files into a folder of its name beside it (`volley/`, or `volley2/` when there is one) and opens the game there.
- **Help** opens the project's pages on GitHub. **About XMLGameEngine** shows the licence, how the program was built, and every library and font it is made with, each with its version (`libraries()`, `engine/libraries.h`); **Copy Versions** puts the list on the clipboard for a problem report.

Design: [gui](../designs/53-gui.md).

## Generating a program

```
xgecli volley_min --generate windows-cpp                # writes volley_min-windows-cpp/
xgecli volley_min --generate windows-cpp -o out/volley  # or into the folder named
xgecli sapper --generate web-js --search astar          # with that search, whatever its file says
```

| Target | Writes |
|---|---|
| `windows-cpp` | a C++ program on SFML 3 with its own `CMakeLists.txt`: `<game>.h` (the numbers and the objects), `<game>.cpp` (where things start, the keys, the rules, a frame), `verbs.h` (what things do, only the verbs the game uses), `main.cpp` (the window) and, when the game has them, `sounds.cpp`, `demo.h` and, for a [`<screen>`](format.md#screen), `canvas.cpp`, for [`<particles>`](pictures.md#particles), `particles.cpp`, for a [`<page>`](pictures.md#pages) of text, `pages.cpp`, for an [`<entry>`](input.md#entering-a-word), `entry.cpp`, and for a [`<view>`](maps.md#ways-to-show-a-map), `views.cpp` |
| `web-js` | one web page, `<game>.html`, in plain JavaScript on a canvas: a double click plays it. The numbers, a record per object, the verbs the game uses, its rules, its states and one `frame()`. A page with words holds the font too, at its end, and that font's licence, if it has one, is beside it |

**A written game does what the engine does,** not to the last decimal, and uses none of its code.

**Every shipped game is written by both,** and since every word of the language is in one of them, both know every word. `ctest --test-dir build/generated` writes each out, builds it and plays [the game's own tests](tests.md) in it.

**The methods a program is made of** are those the game names, and only those are in it, as code to be read: so a game studied from an old machine can come out close to how it was first written. `--search`, `--physics`, `--physics-fraction`, `--nearby`, `--directions`, `--distances`, `--lookahead`, `--chase`, `--avoid`, `--sight`, `--darkness`, `--particles`, `--entry` and `--screen` say otherwise for one program, as they do for a game played.

| | Written |
|---|---|
| [`<search method=>`](commands.md#hunting) | all four, and `<tiles>` a tick; hunters may differ in one game |
| [`<physics method=>`](format.md#physics) | all three, at the `<rate>` and `<fraction>` it names |
| `<nearby method=>` | all five; none named is written as `pairs`, the plainest to read, and plays the same. In C++, where a rule is about many things and many others, those near each are asked for; one thing and many are still looked at in turn |
| [`<lookahead method=>`](states.md#named-computers) | all three; computers may differ in one game |
| [`<sums>`](format.md#sums) | the table of directions and the rough distance |
| [`<page method=>`](pictures.md#pages) | both, each page by its own |
| [`<entry method=>`](input.md#entering-a-word) | all three, and the keyboard on the screen |
| [`<menu method=>`](input.md#menus) | all three, each menu by its own |
| [`<particles method=>`](pictures.md#particles) | both; `off` leaves them out |
| [`<lockstep method=>`](collisions.md#lockstep), [`<shifts>`](timers.md#timers) | all three; and the turns taken |

**A use of a word no shipped game makes may still be refused:** a `<chain>` beside another on one map, say, or a `<heading>` on something that is no picture. Nothing is written then, and each such use is listed with what is not known of it:

```
web-js cannot write these parts of mygame.xml yet:
  <facing> in <object>: of a thing that a key moves and that walks a map
```

### How a target is made

A target is a folder in `games/generators/` holding a `generate.xsl`, run by libxslt.

1. The engine loads the game as for play. A game that will not load is not written.
2. `words/prepare.xsl` says the game more plainly: what a thing takes from around it is written out where it is. A `prepare.xsl` of the target's own then reshapes it further.
3. Every word is asked whether the target knows it (`words/gaps.xsl`), and what it does not know stops it here.
4. The target's stylesheets, a file per word, write the program with `exsl:document`, relative to the output folder.
5. Their own result lists what was written and what `xgecli` copies in:

```xml
<generated>
  <file path="source/volley.cpp" />          <!-- written by the stylesheet -->
  <engine path="engine/x.h" from="lib/x.h" /> <!-- copied from the engine's xge/ folder -->
  <license path="LICENSE" from="LICENSE" />   <!-- the repository's licence -->
  <asset path="assets/images/paddle.png" />          <!-- copied from games/, a font's licence with it; the engine's fonts are written out of the engine -->
  <embedded path="assets/fonts/pressstart2p.ttf" />  <!-- a font a written file holds: only its licence is copied, beside that file -->
</generated>
```

The stylesheets are given the game's `name`, `source` file, `function` (`volleyMinGame`) and `date`. `files:base64('assets/fonts/tuffy.ttf')` (`xmlns:files="urn:xge:files"`) gives one of the game's files as text, for a target that writes a single file. `files:line(...)` and `files:ascent(...)` of a font say how high a line of it is, and how far down in it its letters stand, one pixel high.

`words/`, beside the targets, is what they share:

| File | Does |
|---|---|
| `prepare.xsl` | says the game more plainly, with the help of the others down to `holders.xsl` |
| `pieces.xsl`, `scenes.xsl`, `states.xsl` | what takes a piece has all of it; what every scene, or a state made from another, has is written once |
| `tiles.xsl`, `copies.xsl` | a map's letters become a thing a tile; a piece only ever spawned, a group of copies |
| `animations.xsl`, `lines.xsl`, `drawings.xsl`, `images.xsl` | an animation is a look; what is drawn with lines, or is in a file, is a picture so wide and high |
| `holders.xsl` | a pile no one sees is a plain list, with no place and no look |
| `gaps.xsl` | the list of what a target cannot write |
| `values.xsl`, `names.xsl`, `colors.xsl`, `pitches.xsl`, `waves.xsl` | sums, names, colours, a note in hertz, and the waves of the game's own |

`windows-cpp` works out the standard headers of each file it writes from the names in it (`headers.xsl`), and stops at a `std::` name it has no header for: add the name there.

A stylesheet that stops (`<xsl:message terminate="yes">`) leaves no folder behind. Without libxslt, `xgecli` is built without `--generate` and says so. Design: [generator](../designs/40-generator.md).
