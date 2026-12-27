# Programs

How to run a game, and how to turn one into a program of its own. Building the engine is in [engine](engine.md#building).

## xgecli

```
xgecli                       # loads "volley"
xgecli brickbat              # a bare name gets ".xml" added
xgecli path/to/volley.xml      # a name with an extension is used as given
xgecli volley -w sdl2 -x tinyxml2 -a none
xgecli swarmdive --record    # play, then write what was played into the file as its <demo>
xgecli brickbat --make-demo  # the computer plays it with no window; what it played is its <demo>
xgecli brickbat --computer   # watch the computer play the first seat
xgecli --check               # load every game, a line each: ok or what is wrong
xgecli volley lilyrun --check -x tinyxml2
xgecli volley --test         # play the game's tests
xgecli crumbs --frames 600 --seed 1  # play 600 frames with no window, then stop
xgecli swarmdive --frames 3600 --keys swarmdive.xml  # play the <demo> --record wrote back
xgecli volley --frames 600 --seed 1 --dump volley-state.xml --dump-every 60
xgecli volley --frames 80 --step 0.1  # eight seconds in steps of a tenth
xgecli volley --framerate 8           # in a window, at most 8 frames a second
xgecli crumbs --frames 600 --keys start.xml --picture crumbs.png  # draw the last frame
```

| Option | Means |
|---|---|
| *game*, `-g`, `--game` | the game, bare or with `-g` (not both). Default `volley` |
| `-w`, `--window` | `sfml3` (default), `raylib`, `sdl2`, `opengl`, `vulkan`, `direct3d9`, `direct3d10`, `direct3d11`, `direct3d12` (Windows only), `none` (no window: the game runs at its own size, nothing drawn, no keys) |
| `-x`, `--xml` | `xerces` (default), `tinyxml2`, `pugixml`, `rapidxml` |
| `-a`, `--audio` | `sfml3` (default), `raylib`, `sdl2`, `none` |
| `--record` | play from a new seed; when the window closes, write the play into the game file as its [`<demo>`](states.md#attract-mode) |
| `--make-demo` | make each game's [`<demo>`](states.md#attract-mode) by playing it with no window and no sound (several games allowed; none: every game that has one), write it in, and give the title a timer that plays it after ten seconds. The computer [looking ahead](states.md#looking-ahead) plays it, from 1 pressed on the title; a game it does not keep going to near the end is played again by keys tried at random, and the further of the two kept. Takes `-x` only |
| `--computer` | the computer plays the first seat, [looking ahead](states.md#looking-ahead), in every state: as a state's `<computer>` says if it names one, else with the measures' defaults. With a window, `--frames` or `--record` (which then records its keys too); not with `--check`, `--generate` or `--make-demo` |
| `--check` | load the games given (several allowed; none: every game in `descriptions/`) as for play, with a null window and no sound, and print `volley.xml: ok` or what stopped it, a line each. Exits 1 if any failed. Takes `-x`; not `-w`, `-a`, `--record` or `--generate` |
| `--test` | play the [tests](tests.md) of the games given (several allowed; none: every game with a file in `games/tests/`), with no window and no sound, and print a line each and what did not hold. Exits 1 if any did not. Takes `-x`, `--seed` (default 1) and `--step` only |
| `--frames <n>` | play n steps (each `--step` long) as fast as they go, with no window and no sound, then print `played 600 frames of crumbs.xml; the state is playing` and exit (1, with the message, when the game throws). The window and sound are `none` without saying; naming another is an error. Not with `--record`, `--check` or `--generate` |
| `--by <program>` | with `--test` and one game: the tests played by that program, written from the same game, [in place of the engine](tests.md#played-by-another-program) |
| `--step <seconds>` | with `--frames` or `--test`: the length of each step, above 0 and at most a quarter second (default a sixtieth) |
| `--framerate <n>` | in a window: at most n frames a second, in place of the game's `<framerate>`. Each frame plays the time that passed, so the game's speed stays the same. Not with `--frames` |
| `--seed <n>` | the random numbers start from n, from the moment the game loads, so the same command plays the same game every time. With or without `--frames`; not with `--check` or `--generate` |
| `--keys <file>` | play back the `<demo>` in the file, the file's root or a child of it (a game file `--record` wrote into): a new game from the demo's seed, each key pressed and let go at its recorded time. With `--frames` or in a window; not with `--seed`, `--record`, `--check` or `--generate`. A recording in which the game's own attract mode started and was stopped by a key does not play back the same, since that key was not recorded |
| `--dump <file>` | with `--frames`: write the game as it is into the file as XML at the end ([below](#the-dump)) |
| `--dump-every <n>` | with `--dump`: also every n frames on the way |
| `--picture <file>` | with `--frames`: draw the last frame into the file as a PNG, the game's size times its `<scale>`, with no window (`window/picture.h` draws it from the engine's own pictures) |
| `--generate <target>` | write the game out as a program instead of playing it ([below](#generating-a-program)) |
| `--answers` | with `--generate`: write only what lets the game's tests be [played in the written game](tests.md#played-by-another-program) |
| `--pack` | pack the games given (several allowed, at least one) into a `<game>.xge` each ([below](#packed-games)). Exits 1 if any was not packed. Takes `-o` and `-x` only |
| `-o`, `--output <dir>` | where `--generate` writes (default `<game>-<target>`), or the folder `--pack` writes in (default the working directory); an error without one of them |
| `-h`, `--help` | usage, listing the libraries this build has |

**Options.** A short option takes its value attached or spaced (`-gvolley`, `-g volley`); a long one needs the space (`--game volley`, never `--game=volley`). Names are not case sensitive, and each option may be given once. Only libraries this build has can be named ([backends](engine.md#backends)). `--record`, `--check`, `--test`, `--generate`, `--frames`, `--step`, `--framerate`, `--seed`, `--keys`, `--dump`, `--picture` and `--pack` are long only; `--record`, `--check`, `--generate` and `--frames` do not go together.

**Finding the game.** In order: as given; its file name in the working directory; `descriptions/` of the **games folder**.

- The games folder is the first folder holding both `descriptions/` and `assets/`, looked for in the working directory, the program's folder and the folder above, each itself and then its `games/`.
- The program then makes the games folder its working directory, so it runs from anywhere and asset paths (`assets/images/paddle.jpg`) are relative to it (`engine/folder.h`).
- A file a game names is looked for beside the game first, then in the games folder, so a game can have a folder of its own anywhere, with its own `assets/`.

**Output.** In a window it prints what it is made of and how it did, never the game's own contents (`--dump` is for those):

| When | What |
|---|---|
| at once | the build (Debug or Release, and its compiler), the game's file, and the XML, window and sound library it uses with their versions, one a line |
| once loaded | how long each step of loading took and all of them together; how many objects, kinds, pictures and sounds there are, and the memory the program holds |
| once closed | how long was played; what a frame took to play and to draw; the copies made and gone; the pictures drawn while playing; the memory held beside what it began with, and how often a frame asked for more |

A game going along asks for memory a few times a frame at most. A number that is large, or memory that climbs as long as a game is played, says something is made over and over or never let go of. The records Visual C++'s Debug library keeps to check iterators are left out of the count (`allocations.cpp`): they are the library's own.

`--frames` and `--check` print only their own line. A game that will not load (schema, an expression, a name it does not have) prints a message to the error output saying where, and exits.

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

The Qt 6 application, built only when Qt is found.

- `xgegui volley` opens a game; with none, the one open last time, else a file dialog in `games/descriptions/`. File > Open Recent lists the last eight opened (`Session/recent` in `xgegui.ini`), leaving out any gone from the disk.
- The game is drawn beside two tabs: **File**, the game file as written (every element, attribute, text and comment, the schema's documentation as each row's tip), and **Live**, a tree of the running game's data, which can be edited while it runs. In File, a double click edits a value by its kind (a check box for true or false, a list for one of a few words, a number box, a text box, which also lists the file's own names where a value names something, and the engine's colours where it is a colour; a value or comment over several lines opens in a box of its own, written back with the file's own line ends, and a right click's **Edit lines** opens any text there to make it several); the game is played again as edited a moment later, and File > Save (Ctrl+S) writes the file, changed only where it was edited. A right click on a row adds what the schema lets its element hold (an element, put in the schema's order with its required parts, or an attribute not yet given) or a comment, and duplicates, moves up or down, or deletes. Edit > Undo and Redo step through the edits; `File *` and a `*` in the title mark edits not saved, and opening another game or quitting asks about them. Play, Pause, Step and Reset drive it; Reload reads the file again and starts the game over (as edited, when there are edits not yet saved), also after it would not load. The file is watched: saved by another program (an editor), it is read again and the game starts over a moment later, a load problem shown above the tree with its line; edits not yet saved in File are kept and the save is left for Reload. Options picks the video, XML and sound libraries. A key pressed while paused is dropped: Play or Step does not play it.
- The File menu does what `xgecli` does from its command line, on the game open now. **Record Demo** starts the game over (from the seed, if one is set) and, chosen again, writes what was played into the game file as its `<demo>` (`--record`); edits not saved must be saved first. **Play Demo** plays the file's own `<demo>`, and **Play Demo from File** one in another file (`--keys`). **Seed** sets the seed every new game starts its random numbers from, or none (`--seed`), and starts the game over; Reset starts over from it too. **Save Picture** writes the frame as drawn now as a PNG (`--picture`), **Save State** the game's state as one `<moment>` of a dump (`--dump`), and **Generate Program** writes the game out for a target into a folder (`--generate`), when the build has libxslt.
- **Help** opens the project's pages on GitHub in the browser: Home Page, Guide, Reference, The Games, Plan, and Report a Problem (its issues). **About XMLGameEngine** shows the repository, the licence, how the program was built (Debug or Release, compiler, C++ version) and every library and font it is made with, each with its version and a link to its home; **Copy Versions** puts the list on the clipboard for a problem report. The engine's part of the list is `libraries()` (`engine/libraries.h`), read from each library's own headers, so it names only the backends built.
- While it plays, a line under the frame rate says where a frame's time goes, averaged over each half second: **step** (the game's `input()` and `update()`), **draw** (`render()`), and **paint** (Qt putting the picture on the screen, the Qt renderer's only).
- A game that will not load is shown as a message, and the program carries on.
- A [packed game](#packed-games) opens as any other does. File shows its XML but does not edit it; **Unpack and Edit** under it writes the package's files into a folder of its name beside it (`volley/`, or `volley2/` when there is one: nothing is written over) and opens the game there. Record Demo is off, as nothing is written into a package.
- The game is drawn as large as fits, keeping its proportions. A bar under it shows the defined size, its scale and the percent shown, with smaller, 100% and bigger buttons.
- One window or two: the game can have its own window, opened by the chosen library.

Design: [gui](../designs/53-gui.md).

In C++ the libraries are chosen with `Game(file, XmlBackend)` and `Engine(game, WindowBackend, AudioBackend)`.

## Generating a program

```
xgecli volley_min --generate windows-cpp            # writes volley_min-windows-cpp/
xgecli volley_min --generate windows-cpp -o out/volley  # or into the folder named
```

| Target | Writes |
|---|---|
| `windows-cpp` | a C++ program on SFML 3 with its own `CMakeLists.txt`: `<game>.h` (the numbers and the objects), `<game>.cpp` (where things start, the keys, the rules, a frame), `verbs.h` (what things do, only the verbs the game uses), `main.cpp` (the window) and, when the game has them, `sounds.cpp` and `demo.h` |
| `web-js` | one web page, `<game>.html`, in plain JavaScript on a canvas: a double click plays it. The numbers, a record per object, the verbs the game uses, its rules, its states and one `frame()`. A page with words holds the font too, at its end, and that font's licence, if it has one, is beside it |

**A game with a word the target cannot write yet is refused**, each such word listed. So far both write the words of `volley_min`, `volley`, `snake`, `brickbat`, `cometrun` and `cueball` below, and each those marked its own too ([plan](../plan.md#w1-writing-out-by-the-words)).

| Of | Written |
|---|---|
| things | `<rectangle>`, `<circle>`, `<text>`, `<hidden />`, several looks and `<become>`, groups with members or in columns and rows, groups in groups, rows with looks of their own, `<right>` and `<bottom>` places |
| rules | edges and touches, `<bounce>`, `<deflect>`, `<stick>`, `<reset>`, `<die />` and `<remaining>`, conditions, `<inc>`, `<dec>`, `<set>`, `<self>`, an action a touch triggers |
| play | `<move>` by keys and pads, the mouse by `<track />`, seats, `<people>`, a `<computer>` written in `<rules>`, timers |
| the game | states, `<push>`, `<pop>`, `<show>`, `<keep>`, sounds in notes, the `<demo>`, F11 |
| maps of `<cells />` | their pieces, `<go>`, `<chain>` and `<grow />`, `<despawn />`, `<spawn>` into a `<free />` cell |
| numbers | `<random>` and the sums |
| `cometrun` | `<bitmap>`s and what a look changes of one, touches by `pixel`, `<wrap />`, rows of a block with a `<velocity>` of their own, `who="self"`, `<centered>` on a value, `noise` |
| `cueball` | circles that touch, `<knock>` with `<mass>`, `<drag>` |
| `windows-cpp` only | `<hop>` through the air and what only a rule moves, a group's groups gone over as one list, a text showing any number, sounds with `<part>`s and `<envelope>`s (`hedgehop`); a thing's own [timers](timers.md), `<chase>` and `distance=`, `<untouchable />`, a condition's `self` and `others`, `<clamp>` (`homefold`); `<scenes>` gone through in one direction, a piece made while the game runs with `<fire>` and `<most>`, `<despawn>`, `<animation>`, `<reverse />`, `<become from>`, `axis="pad1.x"` (`embers`); a look and timers of each scene, `<waiting />` and `<reveal>`, `<heading>`, `<once />` and `<then>` (`coralkeep`); `<aim>`, `<tether>`, things turned as they go and touched where they are drawn, `<waiting />` in some scenes (`skyshield`); `<music>` and sounds that `<loop />`, `<silence>`, `<reveal>` of things in rows, `<set variable="heading">` (`subhunt`, `flaklanes`); `<hitbox>`, `update="live"`, `<smallest>` and `<largest>`, a `<collision sprite>` in a collision, groups that are not alike in each scene (`nightwings`); what is left of a named timer, an object with timers and no sprite (`junkstorm`); `<columns>` and `<rows>` of things that each move, change and start again on their own (`rockfall`); `<thrust>`, `<turn>`, `<acceleration>`, a sound that goes round while a key is held, `<knock>` off what is drawn (`tankduel`); `<ride>`, `unless=`, `<reset>` by an action (`lilyrun`); `<drawing>` and `<line>`, `<pull>`, `<collisions>` that start `<off />`, circles touched where they are drawn (`sunwell`); `<carry />` and `<drop />`, `<stop />`, `<choose>`, `<people />` as a number, a condition on the `distance=` of two things (`dockside`); `<scenes>` gone back to, each as it was left, `<stop />` of what keys move, `<become>` of one in a group, a condition on `touching=` a class (`threekeys`); `<altitude>` and `<shadow>`, `<set group>` (`baseline`); a `<map>` of tiles that say where things start, `<seek>`, a `<facing>` that changes as its keys do, a `<row>` with a look of its own (`hivebreaker`); `<hitbox>`es with a name and on a `<frame>`, `hitbox=` and `by=`, `<inc who="other">` when only one thing can be the other, `<trigger from>` (`sparring`); `<paths>` and `<follow>`, `<surface>` and `<grip>`, a `<bounce>` that keeps a share of the speed, off what is drawn at any slope, `<condition on="start">` of nothing (`speedway`); a key's `on="hold"` and `on="release"`, a `<trigger from=>` of an action held, a scene's `<condition on="start">`, `variable="speed"`, a round `<hitbox>`, round things beside ones touched where they are drawn (`puttpark`); `<pivot>` and one `<swing>` of a thing touched where it is drawn, what it meets on the way, `<friction>` and coming to rest, a `<bounce>` or `<knock>` of what is pulled, a window's `<framerate>` (`pinball`), `<maze>` with `<go>`, `<hunt>` and `<wander>`, `<font>`, a condition holding others in an action, `<ladder>`, `who="other"` on a `<trigger>`, `<seconds>` in a `<hop>`, `<land />` and `who="group"` in a condition, `who="group"` on a `<trigger>`, `who="other"` in a condition, `total="count"` and `"sum"`, a `<become>` of a whole group, a `<collision>` that only says when for those in it, `<wall sprite=>`, a `<maze>` of what is turned as it goes, `distance=` to a group, `<light>` with `<past>` and `<dark>`, rooms with a `<map>` of their own, `<reset way=>` before the `<enter>` of that way, `<jump>`, `<climb>` and `<copy>`, `<sees>`, `<lined>`, a `<map>` in each scene, `burn=`, a `<spawn>` of a group's members in turn, `<silence>` of a held sound, `<poses>` with `<standing>` and `<thrusting>`, `<lead>` in an `<aim>`, the nearest of a class (`distance=` with `total="lowest"`), `<sway>`, a `<pivot>` in a group, `<solid char>`, `side=` on a `<collision>`, `<stick />` at what is touched, `<carry />` by what swings, `<slope>`, a `<climb>` begun by a rule, `<compare>`, a number of each copy that is `update="live"`, `<self>` in a condition, `distance=` of a class, [typing](commands.md#typing) the words of pieces made while the game runs, `<otherwise>` of a key's `<trigger>`, pieces of a map told to step, `<shove />`, `<slide>`, `<merge>`, `<count>` of what is in a cell or beside it, `<undo />`, the lowest or highest of a number, a thing led cell by cell by the mouse and the mouse's buttons in its cell, every one of a class in or about a cell set off by an action, `<match>`, `<remainder>`, `<floor>`, one of a kind told by its number put in a cell, `<image>`, `<cell sheet>`, `<other>` of whatever was met, a row's own `<variables>`, `<absolute>`, `<holds>`, `<send>` from pile to pile, `<order>` at random and `<starts>`, a condition in a state's timer, chains that split in two, `<arc>` with a `<height>`, `<mirror>`, `<hunt>` by hops, a window's `<scale>`, `<field>`, `<rides>`, `<draws />`, `<fuse>`, `<hunt>` and `<wander>` along a field's lines, `<polygon>`; a block in `<lockstep />`, an `<animation>` that is `<stepped />`, to a live beat or with a sound a picture, `<hole>` (`prismfall`); `<svg>`, drawn by LunaSVG, and sounds in files (`prismfall2`); pieces with a `<shape>`, their `<move>`, `<turn>`, `<slide>`, `<settle>` and `<send>`, `<checks>` with `<full>`, and `<landing>` marks (`quadfall`); `<checks>` with `<line>` and `<cycle>` (`beaddrop`); `<joins>`, a line `<alike>` in a number of several groups, and `<free>` with `<below>` (`capsules`); `<trail>`, `<fill>` and a held `<move>` on a map (`mowline`); `<alternate>`, `<pass />`, `<out />` and `<rank>`, a `<path>` with `<start>`, `<bend>` and a way home, and `<shift>`; `<turns>` in a group of players, `<owns>`, `<put />` and `<think>` over a board (`tictactoe`); `<marks>` with `<last>` and `<put>`, and `<moves>` with `<fall />` (`fourinarow`); `<flank>`, a class's number `moves`, and `<pieces>`, `<mobility>` and `<corners>` in a `<strategy>` (`reversi`); `<on>` and `<close>`, `<claims>`, a player's `person`, and `<hop>` and `<track>` with `<onto>` (`dotsandboxes`); `<step>`, `<jump>`, `<forced />` and `<promote>` in `<moves>`, `<pick />`, `<place />` and `<drop />` on a board, `<marks>` with `<held />`, `<moves />` and `<movable />`, `<worth>`, and a player's `repeats` and `quiet` (`checkers`); `<leap>` and `<toward>` in `<moves>`, `arrived` and `covered`, `<toward>` and `<hindmost>` in a `<strategy>` (`cornerhop`); `<hex />` and `<gap>` in `<cells>` (`starleap`); `<slide>` in `<moves>`, `class=` on a `<step>` and pieces of one class in several groups (`crownfall`); `<edge>` in `<cells>`, a `<member>`'s own `<variables>`, `<count>` into one, and a `<think>` with no `computer=` (`foxfold`); `<supply>` and `<fly>` in `<moves>`, `<line>` with `<moved />` and `<take>`, `<take />`, and a player's `supply` and `taking` (`millward`); `<connects>` in `<checks>`, and `<chain>`, `<ways>` and `<middle>` in a `<strategy>` (`crosswise`); a `<route>` in `<moves>` with `<steps>` and `<hit>`, `<height>` in `<cells>`, `<holds>` and `<send>` between places where things lie, one of a held group by its number (`dice.3`), `<hold button="c" />` under a condition in a `<computer>`, and `<race>`, `<points>` and `<risk>` in a `<strategy>` (`backgammon`); a `<polygon>` touched by its pixels, `<land>` on what is drawn, a `<heading update="live">` and live numbers of players, `on="hold"` and `on="release"` keys beside a `<computer>` that holds them, `<acceleration>` in a `<spawn>`, `<round>`, `<power>` and `<tangent>` (`cannonhill`); `<patterns>` that another's things are scored by, `<counts>`, a computer's `<rules>` at the pace of its `<manner>`, `<become style>`, rows with a live number or a `<padding>` of their own, and words that differ in each row (`fivedice`); `cellarpests`: `<knock>` felt through what was hit, `<grip>` on foot, `<poses>` in the air, `blink`, `<mirror>` of what walks, a group piece taken under several names; `crumbs`: `<ahead>`, `<with>`, `<retreat>` and `<slow>` in a maze, `between=` two tiles, a holder of things never seen, whose top says how long a timer is, and an outer group whose groups each do an action their own way; `<holds>` with `<accepts>`, `<carry />`, `<top>` and `<picked>`, `<pick>` and `<place>` by a hand, `<distribute>`, `<send>` of what `<fits />` (`klondike`); `<pick>` with `<most>`, a `total="sum"` in `<accepts>` (`pyramid`); a pile's `worth` with a `limit`, a column's own numbers, a hand split and narrowed to its `<width>` (`blackjack`); players who each `<owns>` a holder, `<wild>`, `<call>`, `<any>` in `<accepts>`, `<lift>`, and a `<think>` in a member (`crazyeights`); `<trick>`, a holder's `tricks`, `<team>`, `<think by=>`, `<pass>` to a `member` (`spades`); `<selecting>`, `<select />`, `<selected />`, `<opens>` and `<first>` of a `<trick>`, a `<cell>`'s own numbers in a pack, `<lowest />` of the players (`hearts`); `<score>` of `<melds />`, and a computer that plays by them; `<score>` by `<patterns>`, one above another, with `pattern`, `strength` and `odds` |
| `web-js` only | [pieces](objects.md#pieces-and-from) and [scenes](states.md#scenes) with the same things in each, or things that differ only in their look, where they start and how fast, or in whether they wait, and [groups](objects.md#groups) that differ in anything, one after the other, their own timers, `on="start"`, `<hop>` and `<shove />` from cell to cell, `<count>` of what is `<here />`, `<undo />`, `total="lowest"` and `"highest"`, `<smallest>`, `<largest>`, `<compare>`, pieces [spawned](objects.md#spawn-and-despawn) and fired (`<facing>`, `<most>`), `<despawn>`, `<reverse />`, a thing's own [timers](timers.md) and the time left on one, [animations](pictures.md#animation) that go round or, of a thing with no other look, are shown `<once />` and `<then>` do something, `<waiting />`, `<reveal>`, `<reset />` of one of a group, `<trigger object>` by a touch or a timer, `<heading>` of a `<bitmap>` and firing along it, `<aim>` at a thing or the nearest of some, `<chase>`, `<tether>`, `<negate>`, one square `<hitbox>` a thing, `update="live"` on a place, a heading or a number, `sprite=` on a rule for touching, [sounds](sounds.md) that `<loop />`, are a state's `<music>`, have parts or an envelope, and `<silence>`, a `<map>` of tiles and [walking it](maps.md#walking-a-map) flat or upright (not both in one game) by `<go>`, `<hunt>` and `<wander>`, a `<hop>` of some `<seconds>` along one axis, `<land />`, `<touchable />`, `who="group"`, `on="hold"` and `on="release"`, `<otherwise>`, `<font>`, `<thrust>`, `<turn>` and a sound that `<loop />`s as long as a key is held, `<acceleration>`, `<bounce>` and `<knock>` off what is drawn, a `<bounce>` that keeps a share, `<line>`s turned by a `<heading>`, a round `<hitbox>`, `from=` on a key's `<trigger>`, the live number `speed`, a `<hop>` over no map, a `<move>` by a touch, a state's condition that says `self` or `others`, `<clamp>`, `<pull>`, `<seek>`, `<ride />`, `unless=`, `<carry />`, `<drop />`, `<stop />` of what no key moves, `<choose>`, `<people />` as a number, `<facing>` of what keys move, a `<row>` with its own `<sprite>` or `<animation>`, a name used in two states, `<altitude>` and `<shadow>`, `<set group>`, named `<hitbox>`es, `by=` and `hitbox=`, an animation shown `<once />` among other looks, `<swing>` about a `<pivot>`, `<friction>`, a window's `<framerate>`, a `<map>` of tiles in each scene, [going back to a scene](states.md#scenes) started again first, `<sees>` past rectangles, `<aim>` with `<lined>`, a `<move>` and something else in one action, `<stick />` at a side for what `<ride />`s, `<follow>` along a [path](timers.md#paths) of steps, `<grip>` with a `<heading>`, `<surface>`, `<scenes>` gone back to as they were left, `<light>` and `<dark>`, `<stop>` of what keys move (`darkmanor`), `touching=` and `<carry />` where things are round or drawn (`threekeys`), `<jump>`, `<climb>`, `<land />` of what jumps and `<copy>` (`vinerun`), what [`<holds>`](cards.md) things no one sees, dealt by `<starts>`, `<order>`ed at `<random />` and `<send>` from one to another, `burn=` on `<thrust>`, a group of unnamed members [spawned](objects.md#spawn-and-despawn) each in its turn, [typing](commands.md#typing) the words of pieces made while the game runs, a text that can be touched if it is one of those, `<otherwise>` of a key's `<trigger>`, a slanting `<hop>` with its `<arc>`, `<mirror>` of what goes by such hops, [`<hunt>`](commands.md#steering) by a `<hop>`, `<solid char>`, a window's `<scale>`, a `<row>` of text with a `<padding>` of its own, a map of empty cells by its `<columns>` and `<rows>`, `<slide class>` and `<merge>`, `<count>` of what is `<around>` a cell and `<alike>`, a text in a cell, `total="sum"`, an action done by a `<class>` that is `<here />` or `<around>`, the buttons of the mouse, `<count>` and a cell in a `<spawn>`, `<track />` into a cell, `<match>` of two groups of columns and rows, `<spawn>` of a `<member>` into a cell, `<actions>` and `name=` of columns and rows, `<floor>`, `<ceiling>`, `<absolute>`, `<squareroot>` and `<remainder>`, a state `from=` another, `<image>` and `<sheet>` files kept in the page, `<cell sheet>`, a number each row has its own of, `<self>` and `<other>` of a number, a live number of what is not drawn, `<stick />` at a thing it touches, columns on a `<slope>`, a `<climb>` that a touch starts, `side=` in a touch, `<sway>`, `<carry />` round a `<pivot>`, `<field>` and `<rides>`, by keys, `<hunt>` or `<wander>`, a picture of `<polygon>`s and frames of lines (`fenceline`), [`<poses>`](pictures.md#poses-mirror-grip-and-blinking), a piece whose members are spawned in turn, `<lead>` in an `<aim>`, an object with a place and nothing to see, [chains](maps.md#chains) of a group and `<split />`, `<through />`, pieces on cells touched by what moves freely, `<stepped />`, a live `<seconds>` and commands in an animation's `<frame>`, `<lockstep />`, `<hole>`, `<svg>`, a `<path>` in a `<sound>`, [`<trail>` and `<fill>`](maps.md#trails-and-claiming-area), `<count>` of a class, a held `<move>` with `<wait>` from cell to cell, `<go>` in a condition, [`<shape>` and `<settle>`](maps.md#settling-and-joining), `<joins>`, `<landing>`, [`<holds>`](cards.md#holders) of a pack that is seen, a hand that [`<pick>`s and `<place>`s](cards.md#holders), cards [carried](cards.md#holders), taken back by `<undo />`, [players in turn](states.md#players-as-a-group) who each own a pile, `<wild>` cards and the computer [playing its cards](states.md#computer-players), [tricks](cards.md#tricks) of four players, cards [selected](cards.md#choosing-cards-to-give) and sent on, [tricks reckoned](cards.md#tricks) and partners, hands laid out in [melds](cards.md#melds), [scored hands](cards.md#patterns) (`strength`, `odds`), a seat with the keys of another ([seats](input.md#seats)), a [named computer](states.md#named-computers) of `<rules>` with a `<manner>`, [boards](boards.md) of squares that pieces are `<put />` on (`<fall />`, `<flank>`, `<line>`, `<marks>` of `<last>` and `<put>`) and the computer looking [ahead](states.md#named-computers) on them by `<lines>`, `<pieces>`, `<mobility>` and `<corners>`, [hexagons](maps.md#hexagons), a board where a chain `<connects>` two edges, and `<chain>`, `<ways>` and `<middle>` in what the computer looks for, pieces put `<on>` places that `<close>` others, a cursor that hops and tracks `<onto>` some pieces only, and `<claims>`, pieces that are [moved](boards.md#moves) by a picker, a cell, a jump, a leap or a slide at a time, `<forced />`, `<promote>` and `<toward>`, all the marks, `repeats` and `quiet`, a `<supply>` of pieces to put, `<fly>`, and a `<line>` whose maker takes a piece, pieces that go along a `<route>` by dice, `<hit>`, cells several tiles high, `along`, and the strategy of `<race>`, `<points>` and `<risk>`, `<home />` and `<bend>` in a `<path>`, `<slow>` in a `<maze>`, `<with>` and `<retreat>` in a `<hunt>`, `<alternate>`, `<pass />` and `<out />` of whole games, `<rank>`, `<letter>`, `<shift>`, a `<polygon>` touched as it is drawn and cut by a `<hole>`, `update="live"` on what a member of a group has, `<acceleration>` in a `<spawn>`, `<tangent>`, `<power>`, `<round>`, `<become style>`, `<score>` of what another holds by a set of one `<pattern>`, live numbers in columns and rows and a `<row>`'s own, a `<row>`'s own `<padding>`, `<copy who="self">`, a `<pace>` unlike the `<beat>` (`fivedice`), `<grip>` of what keys walk about, `<mirror>` of what goes any way, the number `blink`, `through=` on a rule for touching and a `<knock>` into what has no `<mass>`, `<first>` in a rule for touching, `<die />` in an animation's `<then>`, `<despawn />` of what is there from the start, `<reveal>` of one of a group (`cellarpests`) |

A written game does what the engine does, not to the last decimal. It uses none of its code.

A target is a folder in `games/generators/` holding a `generate.xsl`, run by libxslt. The engine first loads the game as for play (a game that will not load is not generated). `words/`, beside the targets, is what they share: `values.xsl` (sums), `names.xsl`, `colors.xsl`, `pitches.xsl` (a note in hertz) `gaps.xsl` (the list of what a target cannot write) and `prepare.xsl` (what a thing takes from around it, written out where it is), which includes `pieces.xsl` (what takes a piece has all of it), `scenes.xsl` (what every scene has, once), `tiles.xsl` (what a map's letters stand for, a thing a tile), `animations.xsl` (an animation is a look) and `copies.xsl` (a piece only ever spawned is a group of copies) and `lines.xsl` (what is drawn with lines is a picture, so wide and high). A `prepare.xsl` of the target's own, if there is one, reshapes the game first. The stylesheet is given the game's `name`, `source` file, `function` (`volleyMinGame`) and `date`; it writes the program's files with `exsl:document`, relative to the output folder, and its own result lists what it wrote and what `xgecli` copies in. `files:base64('assets/fonts/tuffy.ttf')` (`xmlns:files="urn:xge:files"`) gives it one of the game's files as text, for a target that writes a single file:

```xml
<generated>
  <file path="source/volley.cpp" />          <!-- written by the stylesheet -->
  <engine path="engine/x.h" from="lib/x.h" /> <!-- copied from the engine's xge/ folder -->
  <license path="LICENSE" from="LICENSE" />   <!-- the repository's licence -->
  <asset path="assets/images/paddle.png" />          <!-- copied from games/, a font's licence with it; the engine's fonts are written out of the engine -->
  <embedded path="assets/fonts/pressstart2p.ttf" />  <!-- a font a written file holds: only its licence is copied, beside that file -->
</generated>
```

`windows-cpp` works out the standard headers of each file it writes from the names in it (`headers.xsl`), and stops at a `std::` name it has no header for: add the name there.

A stylesheet that stops (`<xsl:message terminate="yes">`) leaves no folder behind. Without libxslt, `xgecli` is built without `--generate` and says so. Design: [generator](../designs/40-generator.md).
