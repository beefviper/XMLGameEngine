# Notes for AI coding agents

Tips that are hard to work out from the code quickly. This page is for every change; the others are for the part being changed.

| Page | Read when changing |
|---|---|
| [play.md](play.md) | values, objects and states, frames and touches, spawning, caches, loading |
| [cells.md](cells.md) | grid puzzles, board games, the computer's search |
| [pictures.md](pictures.md) | looks and pictures |
| [tools.md](tools.md) | backends, the build, the generators, `xgegui` |

Found something that cost time and is not here? Add a line to the page for its part.

Rules, build and test commands: [AGENTS.md](../../AGENTS.md). How the engine works: [the reference](../reference/). Why: [the designs](../designs/00-designs.md). What is next: [the plan](../plan.md).

## How work lands

1. Branch off `working`, which is ahead of `master`: check `git branch -r` and `git log` first.
2. Build and test before and after the change.
3. Once it passes, always fast-forward `working` to it (`git push origin HEAD:working`), without asking. The author then tests it on Windows.

`master` is only ever moved by the author. Never commit a build folder: build in `build/` (ignored) or outside the repository, and read `git status` before `git add`.

## Building in a Linux sandbox

The recipe that works with every backend on:

```
cmake -S . -B build -G Ninja -DBUILD_TESTING=ON -DCMAKE_BUILD_TYPE=Release -DFORCE_LOCAL_GLFW=ON -DBUILD_SHARED_LIBS=ON
cmake --build build --parallel
cd build && ctest -j4
```

- **Build Release once before handing back.** GCC warns of a null dereference (`-Wnull-dereference`) only there, where it follows every path. A pointer that may be none (a store's `find`, `clocksOf`, `mazeOf`) is checked, and the check throws, before it is read (`played::clocksOf` in tests).
- **Vulkan** runs on Mesa's software driver: `apt-get install mesa-vulkan-drivers`. With `vulkan-validationlayers`, `VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation` checks every call. `glslang-tools` compiles a changed shader (the commands are beside the shaders in `window/vulkan.cpp`).

## What Windows sees that Linux does not

The author builds with Visual Studio and vcpkg. Agents build on Linux, often without Qt, and cannot watch or listen.

- **Macros in the Windows headers:** `near`, `far`, `min`, `max`, `small`, `interface`, `ERROR`. Never name anything one of them (`-Dnear= -Dfar=` on a syntax-only compile catches it).
- **Warnings GCC misses,** in tests too: C4702, unreachable code (also a loop whose body always throws, as `fail` does: test the first child with an `if`), and C4459, a local hiding a file-level name.
- **Headers bring in less of each other:** `std::back_inserter` with no `<iterator>` builds here and stops the build there. Include what each file uses.
- **C4099:** a type declared as `struct X;` in one header and defined as `class X` in another. `-Wmismatched-tags` finds it.
- **Reads outside an array** stop a Debug build there. `-D_GLIBCXX_ASSERTIONS` in `CXXFLAGS` stops on them here.
- **The stack** is 1 MB: no big arrays or deep recursion.

## Looking at a game

You cannot see a window, but you can see a frame. From `games/`:

- `xgecli crumbs --frames 600 --seed 1 --picture p.png --dump p.xml`, then read `p.png` (an image) and `p.xml` (every object in play, with its look and position).
- `xgecli crumbs --frames 1800 --computer --seed 1 --log t/play.txt --picture-every 60` writes [what happens](../reference/programs.md#the-log) and why, a picture a second, and beside each picture's name the numbers of everything in play. `--log-only touch --log-only ball` keeps it short. Put it in a folder of its own outside the repository, and delete that after use.
- `xgecli crumbs --playtest 4` plays it eight times and says [what never came up](../reference/programs.md#the-playtest-report): run it on a new game, and on one whose rules changed.
- A failed test of any suite prints the end of its log and names [a folder](../reference/tests.md#when-a-test-does-not-hold) with the rest and a picture: read that before adding prints. For a written game, compare `program.txt` with the engine's `log.txt`.
- Most games wait on a title. Get past it with `--keys start.xml`, a file holding only a `<demo>`; add presses to steer. Times are in seconds, and `--seed` is left out, since the demo has its own:

  ```xml
  <demo><seed>1</seed><seconds>10</seconds><press button="num1">0.1</press><release button="num1">0.15</release></demo>
  ```
- A real window under `xvfb-run -a` works too, but every window shows the same drawing.

## Changing the language

A language change is made everywhere in one commit:

| What | Where |
|---|---|
| the schema | `games/xgedef.xsd` |
| the reader | `xge/lib/load/xml.cpp`, and the verb's file in `xge/lib/verbs/` |
| pieces and `from=`, if touched | `xge/lib/load/merge.cpp` |
| the games | every game that uses the old form |
| the tests | the area's `test_<topic>.cpp`, and the games' own in `games/tests/` |
| both generators | `games/generators/`: every shipped game must still be written out |
| the docs | the `docs/reference/` page, the word index in `docs/readme.md`, the matching `docs/designs/` file |

- **Every word has a game that uses it** and a mention in `docs/reference/` (`xgetest "[vocabulary]"`). Where an old game would be bent to fit, write a new one, so `kUnused` in `test_vocabulary.cpp` stays empty.
- **A new tag or type says what it does** in an `xs:annotation`/`xs:documentation` as its first child, not in a `<!-- -->` comment. Code that walks the schema steps over it (`test_verbs.cpp`).
- **A schema construct the engine's checker does not know** (`load/xsd.h`) stops it loading the schema, naming it. Teach it there, with a case in `test_schema_checker.cpp`, whose sweep changes every game seven ways and needs our checker and Xerces to agree. One difference is known: Xerces lets a lone `.` through as a decimal, against XSD. `xgetest "[check]"` loads every game with every library.
- **[The first-game guide](../guide.md) is tested:** `test_guide.cpp` loads every whole game written on the page and plays the last from title to game over.

## Tests

Where a test goes:

| It is about | It goes in |
|---|---|
| what a game does | `games/tests/<game>.xml` ([a game's tests](../reference/tests.md)): it then holds for the written games too |
| the engine | `xge/tests/engine/`, a file per area |
| the engine, seen in one shipped game (its computer, looking ahead) | `xge/tests/games/` |
| every game, or a whole game played through | `xge/tests/long/`, tagged `[.long]` |
| what a written program or page looks like inside | `xge/tests/written/` |

After changing a game or its tests, run `ctest --test-dir build/long -R "own tests"` too: it plays them at other step lengths and from other seeds. ctest runs from `output/<config>/games`, so build first after editing a file in `games/`.

Writing one in C++:

- **A `Game` without an `Engine`** calls `setCurrentState(0)`, or nothing is shown.
- **A command run between frames** leaves its copies waiting: call `settleSpawns()` first. Never hold a reference to a copy across frames: keep its `ObjectId` and ask `Game::find`, which answers nullptr once it is gone.
- **A part an object may not have:** ask `isHolder(object)` before `holderOf(object)`, which throws for an object with none, and guard every loop over all objects that reads a part.
- **The working directory is `games/`,** so a test names `descriptions/<game>.xml` and finds the schema with `findSchema("descriptions/volley.xml", "../xgedef.xsd")`. A plain run uses the repository's `games/`: check a new schema test both ways.
- **A scratch file** is named with `scratchName()`, so two cases never write one file at once.
- **A test over every game** is split into cases of a like size with `played::share` (`random_keys.h`), so ctest runs them side by side.
- **`Unseen`** (`engine/unseen.h`) is a game with no window, stepped by hand; give it a `Log` (`engine/log.h`) to see why a test fails.
- **A game loaded reseeds the random numbers:** call `fixRandomSeed` before the load.
- Before touching `circleOverlapsBox`, add a test to `test_collision_geometry.cpp`.
- `fleet_fixture.h` is a frozen fleet shooter for tests about the engine, not a game.

## Docs

- The rules for writing docs are in [AGENTS.md](../../AGENTS.md#writing-docs).
- A change only eyes or ears can check adds a line to [Waiting for a look on Windows](../plan.md#waiting-for-a-look-on-windows) in the plan; the author deletes it once seen.

## Privacy

This repository is public. Nothing personal from a chat export goes in it: no health, identity, contact or business details, no conversation titles, and no names beyond the `beefviper` handle in the code headers. Design files call the owner "the author".
