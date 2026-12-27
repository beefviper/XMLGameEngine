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
- Memory asked for is counted by `xgecli`'s own `operator new`, not the engine's, so a program using the engine keeps its own.

## Playing without a window

An agent cannot watch a window, and a script should not need one.

- **`--check`** answers "does this game load?". It loads as play does, on the null window, so positions made from text sizes are worked out too.
- **`--test`** plays a game's [tests](42-game-tests.md) and exits 1 when one does not hold. It takes `--seed` and `--step`, because a test should hold on any.
- **`--frames`** plays as fast as the frames go, the same play a window would have shown. A real window or sound named with it is refused rather than ignored. `--seed` fixes the numbers before the game loads, because loading already draws them.
- **`--keys`** plays a `<demo>` back, the format `--record` writes, so a person's recording is an agent's input and the other way round. The demo's own seed is the only one that replays it, so `--seed` with it is refused.
- **`--dump`** writes XML because the project's tools are XML, with a schema of its own (`games/xgedump.xsd`). It holds what a player could see, not every field: a test that compared whole dumps would freeze every game, so none is kept.
- **`--picture`** draws once, at the end. One picture rather than one a frame: an agent looks at a moment, and a dump says what changed between moments.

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
