# The command line

**Status:** Built.

## xgecli

```
xgecli [game] [options]
  -g, --game <game>    the game, same as giving it bare
  -w, --window <name>  sfml3 (default), raylib, sdl2, opengl, vulkan,
                       direct3d9, direct3d10, direct3d11, direct3d12, none
  -x, --xml <name>     xerces (default), tinyxml2, pugixml, rapidxml
  -a, --audio <name>   sfml3 (default), raylib, sdl2, none
  --generate <target>  write the game out as a program instead of playing it
  -o, --output <dir>   where --generate writes (default <game>-<target>)
  --record             play, and write what was played into the game file as its <demo>
  --make-demo          play the games (none: those with one) until each has a <demo>
  --computer           the computer plays the first seat, looking ahead
  --check              load the games (none: all) and say ok or what is wrong
  --test               play the games' tests (none: every game that has some)
  --frames <n>         play n frames with no window and no sound, then stop
  --step <seconds>     with --frames or --test, how long each step is (default 1/60)
  --framerate <n>      in a window, at most n frames a second
  --seed <n>           the random numbers start from n
  --keys <file>        play back the <demo> in the file
  --dump <file>        with --frames, write the state as XML at the end
  --dump-every <n>     and every n frames on the way
  --picture <file>     with --frames, draw the last frame into a PNG
  -h, --help
```

- The simplest use stays the simplest: `xgecli volley`, `xgecli volley.xml`, or nothing (runs `volley`). Every option is optional; defaults match the C++ defaults.
- A short option takes its value attached or spaced (`-gvolley`, `-g volley`); a long one needs the space (`--game volley`; `--game=volley` is an error that says so, the author prefers the spaced form).
  - Names are not case sensitive.
  - A repeated option or game is an error (not "last wins": a quiet way to run the wrong backend); unknown option or backend errors list the valid names.
  - A value starting with `-` is never taken as the previous option's value.
  - Bare and `-g` are the same game, so giving both is an error.
- **What it prints** (`report.cpp`): the libraries before the window opens, the loading steps once loaded, the play once closed. It used to print the whole game as read, which was thousands of lines nobody read; `--dump` answers that now. The author asked for what helps to find a fault or a slow place instead.
  - The engine times its own steps (`StepClock`, `load/steps.h`), so the times are of the work itself and any program can show them.
  - Memory asked for is counted by xgecli's own `operator new` (`allocations.cpp`), not the engine's, so a program using the engine keeps its own.
- **A file is written whole or not at all** (`replaceFile`, `engine/folder.h`): beside the old one, then put in its place. `--record` writes the author's own game file, so a full disk must not leave half of it.
- **Finding the game:** add `.xml` if no extension; then as given; then its file name alone in the working directory; then in `descriptions/` of the data folder.
  - The **data folder** is the games folder: the first folder with both `descriptions/` and `assets/` in it, looking at the working directory, the program's folder and the folder above it, each itself and then its `games/`; then the working directory is changed to it (the engine reads `assets/` relative to it), so the program starts from anywhere.
  - Shared with xgegui through `xge/lib/engine/folder.h` so they cannot drift.
- `parseCommandLine` and `findGameFile` throw `CliError`; `main()` prints the message and usage to stderr. `cli.cpp` is compiled into `xgetest` too (the library does not contain it). Library code throws and never calls `exit()` because xgegui loads game after game.
- **Generating** ([generator](40-generator.md)): `--generate` takes a platform-language target (none yet: `windows-cpp`), long form only because `-g` is the game; `-o` is an error without it.
  - It is resolved before the working directory changes, so the default folder and a relative `-o` are where the user started; the stylesheets are found in `generators/` of the data folder, and the engine's files it copies from `lib/` of the repository's `xge/` it was built from (`GenerateRequest::engineFolder`, set from `XGE_ENGINE_FOLDER`).
  - It prints the files written and the assets copied, and does not start a window.
  - `generate.cpp` is compiled into `xgetest` too.
- **Recording** ([states-and-conditions](07-states-and-conditions.md), attract mode): `--record` plays as usual from a new seed and, when the window closes, writes the `<demo>` into the game file (`withDemo`), replacing the one there and keeping the file's line endings. Long form only, like `--generate`, with which it cannot go. It writes the repository's file on purpose: the demo is part of the game.
- **Making demos** (`--make-demo`, `demos.cpp`): the shipped demos are made by the program, not by hand. The computer [looking ahead](18-computer-players.md#looking-ahead) plays the first seat for thirty seconds with its keys recorded, and the demo is checked by playing it back. Where its game ends early, the older way is tried too, and the further game kept: on the null window a second at a time, keeping a random try that, played on, keeps the game going with no life lost a few seconds later, and backing up a second when none does. Then it writes the keys with `withDemo`, as `--record` does. Kept in xgecli rather than a script so the project stays C++ and XML, and so it drives the engine directly. Its numbers start from a hash of the game's name, so a game gets the same demo.
- **Watching the computer** (`--computer`): `Game::letComputerPlay` gives it the first seat in every state, so any game can be watched, tested or recorded (`--record` then records its keys) without a word added to the file.
- A backend that this build leaves out is refused by name, with the list of those built in.
- **Checking** (`--check`): "does this game load?" with no window, for authors, scripts and the long tests. It loads as play does (the reader, then the engine on the null window, so positions made from text sizes are worked out too), hides the libraries' loading chatter, and prints one line a game. Several games only here; none means all. `-w`/`-a` are refused with it, since it opens and plays nothing.
- **Testing** (`--test`): plays each game's [tests](42-game-tests.md) on the null window and exits 1 when one does not hold, so a script can ask. It takes `--seed` and `--step` because a test should hold on any.
- **Stepping** (`--frames`, `--seed`): so an agent, which cannot watch a window, can play a game and read what happened. `--frames` plays as fast as the frames go on the null window (`playFrames` in `cli.cpp`, a loop of `input`, `update` and `render`), so it is the play the window would have shown, frame for frame. A real window or sound named with it is refused rather than ignored. `--seed` fixes the numbers before the game loads, because loading already draws them (a `<random>` position).
- **Playing keys back** (`--keys`): the file is a `<demo>`, the format `--record` already writes, so a person's recording is an agent's input and the other way round; no second key format. A game file is taken too (its `<demo>` is a child of the root), so `--record` then `--keys` on the same file needs nothing in between. `Engine::replay` starts a new game from the demo's seed, as `record()` started the one recorded, and presses each key at the start of its frame, where a window's key would have been handled. The demo's seed is the only one that replays it, so `--seed` with it is refused.
- **Dumping** (`--dump`, `Game::describe`): XML because the project's tools are XML, so a dump is read with the same libraries and checked with a schema of its own (`games/xgedump.xsd`). Numbers are element content and names are attributes, as in a game file. It holds what is in play only, the things a player could see, not every field of `Object`: a test that compares whole dumps would freeze every game, so none is kept.
- **The picture** (`--picture`): a `PictureWindow` the engine draws into, from the pictures every window shows, at the game's size times its `<scale>`, written as a PNG with plutovg (already there for text). It is not a `-w` choice: it has no keys and no screen, so it only goes with `--frames`, and it draws once, at the end, so a long run costs nothing extra. One picture rather than one per frame: an agent looks at a moment, and a dump says what changed between moments.
- Rejected: `-g` for generate (it is the game); `--game=volley`; last-one-wins; short backend aliases (`sfml`, `xerxes`).
