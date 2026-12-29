# The command line

**Status:** Built. Every option is in [programs](../reference/programs.md); this file is why they are as they are.

## How it reads

- **The simplest use stays the simplest:** `xgecli volley`, `xgecli volley.xml`, or nothing. Every option is optional, and its default is the engine's own.
- **A long option takes its value after a space;** `--game=volley` is an error that says so (the author prefers the spaced form).
- **Nothing is guessed.** An option given twice is an error, not "last wins", which is a quiet way to run the wrong backend. A wrong name lists the right ones, and a backend this build leaves out is refused by name.
- `parseCommandLine` throws and `main()` prints: library code never exits, because `xgegui` loads game after game.

## Finding the game

- As given, then its file name in the working directory, then `descriptions/` of the **data folder**: the first folder with both `descriptions/` and `assets/` in it, near the working directory or the program.
- The working directory is then changed to it, since the engine reads `assets/` relative to it, so the program starts from anywhere. `xgegui` shares the code (`engine/folder.h`), so the two cannot drift.

## What it prints

The libraries before the window opens, the loading steps once loaded, the play once closed. It used to print the whole game as read, thousands of lines nobody read; the author asked for what helps to find a fault or a slow place instead.

- The engine times its own steps (`StepClock`), so the times are of the work itself and any program can show them.
- **A slow frame says whose time it was:** the game's, the window's or the drawing's. Moving or resizing a window can stop the program in the middle of asking it for events, and closing it takes a tenth of a second; counted as play, either hid how long the game itself ever took.
- Memory asked for is counted by `xgecli`'s own `operator new`, not the engine's, so a program using the engine keeps its own.

## Playing without a window

An agent cannot watch a window, and a script should not need one.

- **`--check`** answers "does this game load?". It loads as play does, on the null window, so positions made from text sizes are worked out too.
- **`--test`** plays a game's [tests](42-game-tests.md) and exits 1 when one does not hold. It takes `--seed` and `--step`, because a test should hold on any.
- **`--frames`** plays as fast as the frames go, the same play a window would have shown. A real window or sound named with it is refused rather than ignored. `--seed` fixes the numbers before the game loads, because loading already draws them.
- **`--keys`** plays a `<demo>` back, the format `--record` writes, so a person's recording is an agent's input and the other way round. The demo's own seed is the only one that replays it, so `--seed` with it is refused.
- **`--dump`** writes XML because the project's tools are XML, with a schema of its own (`games/xgedump.xsd`). It holds what a player could see, not every field: a test that compared whole dumps would freeze every game, so none is kept.
- **`--picture`** draws once, at the end: an agent looks at a moment.

## Hearing what happens

A dump says how things are; it does not say why. The engine tells what it does as it does it (`Game::tellTo`, `game/event.h`), and everything that watches a game is made on that one stream, so a new kind of event is seen by all of them.

- **An event is small and made only while someone listens.** A game nobody listens to pays one test of an empty list. An event names things by id and holds the line of the game file; words are made where they are shown.
- **The log** is plain lines with tabs, not XML: it is read by eye, by `grep`, and by a throwaway script, and grows as the game plays. What repeats every step is folded, or a held key would bury the rest.
- **A picture and its values stand together** in the log, so a script can compare what was drawn with what should have been.
- **What a computer tries and takes back is not told** (`Game::Untold`): it did not happen.
- **Warnings go one way** (`warn`, `game/warning.h`): to the error output, and to whoever is taking them. A playtest counts them, and a log keeps them in their place.
- **One way to play unseen** (`engine/unseen.h`), for `--frames`, `--playtest`, `--make-demo` and the games' tests, so none of them plays a little differently.

**The playtest** plays each seed as two players, because each misses what the other finds: the computer plays well and never opens the pause, random keys lose in seconds and press everything. Coverage is counted by line of the file, since a line is what an author can change. It is not in `ctest`: it judges nothing, and takes minutes. A game's end is worked out from its states rather than named in the file; a word for it would serve only this.

**A failed test plays again to be seen.** Logging every test would slow all of them for the few that fail, and a test plays the same twice. What it leaves is temporary, replaced by the next run, and its end is printed, since a printout pasted from another machine is often all there is to go on.

**Each suite shares what fits it.**

- **The games' own tests** replay through the same `Played` they were played by.
- **`xgetest`'s other cases** make their games themselves, so the test program listens for every engine made (`Engine::watchedBy`) as the case is run again. Nothing is asked of a case, and one that passes pays nothing.
- **A written game** has none of the engine in it, and no log is put there: that would be code for the tests in a program meant to read as if written by hand. Its side is what it was told and answered; beside it the engine plays the same test, and the first line where they part is the fault.
- **The playtest** stays out of all of them: it reports, and does not pass or fail.

## What a frame takes

The author asked that time, memory and work be tracked in the engine itself, beside the log and the playtest, not by a separate program.

- **In every build,** so a slow game is looked at where it is slow. A thread not measured pays a test of a pointer.
- **Stages, not functions.** A frame has a fixed order, so its stages are few and the same in every game. A stage begun in another takes its time away from it: the rules a touch runs are not the finding of it.
- **Counted by hand where it is done** (`countWork`), once for many: a pixel is not worth a call. What is counted is what a game's writer can change: pairs, pixels, tiles, conditions.
- **The number of the longest frame** ties it to the log, so neither need know the other.
- **The sums themselves stay `xgecount`'s.** Only a compiler can put a count at every multiply, and Visual C++ has no way to be given one.

## Recording and making demos

- **`--record` writes the author's own game file** on purpose: the demo is part of the game. Any file is written whole or not at all (`replaceFile`: beside the old one, then put in its place), so a full disk cannot leave half a game.
- **`--make-demo`** makes the shipped demos by the program, not by hand. The computer [looking ahead](18-computer-players.md#looking-ahead) plays the first seat for thirty seconds and its keys are recorded. Where its game ends early, a random search a second at a time is tried too, and the further game kept.
  - It is in `xgecli` rather than a script, so the project stays C++ and XML.
  - Its numbers start from a hash of the game's name, so a game gets the same demo.
- **`--computer`** gives the first seat to the computer in every state, so any game can be watched, tested or recorded without a word added to the file.

## Generating

- `--generate` takes a target's name ([generator](40-generator.md)); long form only, because `-g` is the game.
- The output folder is where the user started, worked out before the working directory changes.
- What a target copies from the engine (its licence) is read from the repository `xgecli` was built from, so a generating `xgecli` needs it.
- `generate.cpp` and `cli.cpp` are compiled into `xgetest` too: the library does not hold them.
