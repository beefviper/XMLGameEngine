# AGENTS.md

XMLGameEngine is a video game description language in XML plus a C++ engine that runs it. A game is one `.xml` file in `games/descriptions/`, checked against `games/xgedef.xsd`. Behavior comes from a closed vocabulary of verb tags, never from code in the file.

## Where to read

| For | Read |
|---|---|
| tips that are hard to work out from the code | [docs/agents/](docs/agents/readme.md): its first page always, then the page for the part you touch |
| how a whole game file fits together | [docs/guide.md](docs/guide.md), a first game in six steps |
| what a tag or program does today | [docs/reference/](docs/reference/), a page per topic, listed in [docs/readme.md](docs/readme.md) |
| where each part of the code lives, and how a game is loaded and played | [docs/reference/engine.md](docs/reference/engine.md) |
| why it is this way | [docs/designs/00-designs.md](docs/designs/00-designs.md); open only the file for your area |
| what is next | [docs/plan.md](docs/plan.md) |

The code is the truth, then the reference. The root [readme.md](readme.md) is the short public overview.

## Build and test

```
cmake -B build -DBUILD_TESTING=ON
cmake --build build --parallel
output/Debug/xgetest            # Catch2 filters work, e.g. "[embers]"
cd build && ctest -j16          # each case its own run, side by side
ctest --test-dir build/long -j16    # xgetest's hidden [.long] tests: minutes
ctest --test-dir build/generated -j16   # every game written out as C++ and as a page, playing its own tests
xvfb-run -a output/Debug/xgetest "[window]"   # opens every window backend
output/Debug/xgecli volley --test   # the game's own tests, games/tests/volley.xml
output/Debug/xgecli lilyrun     # -w window, -x xml, -a audio libraries
```

`BUILD_TESTING` turns every backend on. Backend code is compiled behind `XGE_WITH_<NAME>`, so build with no options as well when you touch the factories, `cli.cpp` or `session_options.cpp`. The rest is in [Building](docs/reference/engine.md#building).

The programs make `games/` their working directory, so paths in a game file (`assets/images/paddle.jpg`) and in a test (`descriptions/volley.xml`) are relative to it.

## Rules

- **Docs move with code.** A change to a tag or to behaviour updates its `docs/reference/` page and the matching `docs/designs/` file in the same change, and the word index in `docs/readme.md` when a word is added or removed.
- **Warnings stay at zero** on GCC, Clang and MSVC. Fix, do not silence.
- **Names over comments.** A comment that says what a better name would say goes, and the name is fixed. One-line landmarks over a section or a function stay, and so does a short "why" the code cannot say. No history in comments: that is git's.
- **The format's one rule:** an attribute names or picks something; everything else is element content. No data is hidden in a string.
- **A new verb** is added only when a game cannot be said without it, and names a behavior, never a game.
- **The description is the point:** a language change is also weighed by how easily a game can be written out as plain code on another platform ([writing out](docs/designs/41-writing-out.md)).
- **Games share one key convention** ([the shipped games](docs/reference/games.md#the-key-convention)), and colors are the engine's color names only.
- **This repository is public:** nothing personal goes in it ([privacy](docs/agents/readme.md#privacy)).
- Be direct; the author prefers clear pushback to hedging.

## Adding a file

| New | Also goes in |
|---|---|
| a game | `games/descriptions/`, its tests of the same name, and a row in `docs/reference/games.md`. CMake finds the games, their tests, their assets and the stylesheets in their folders: the engine and both generators build and test a new game with nothing more |
| a game's [tests](docs/reference/tests.md) | `games/tests/` |
| a C++ test file | `scripts/cmake/tests.cmake` |
| an engine source | `ENGINE_SOURCES` in the top `CMakeLists.txt` |
| a verb | a file in `xge/lib/verbs/`, and a line in its `all.cpp` |

Every C++ source or header starts with this block (real filename and date), ends with exactly one newline, and is stored LF:

```
// main.cpp
// XML Game Engine
// author: beefviper
// date: Sept 18, 2020
```

## Writing docs

- Each fact has one home; other pages link to it.
- Reference pages say what is: short sections, a small example each, no history. Design files say why: what was wanted, looked at and chosen, near 6 KB each, with no dates, diaries or test logs.
- **One plan.** Work still to do is written only in `docs/plan.md`; a design file's Open section points there.
- No walls of text. A paragraph makes one point; a list or a table is written as one.
