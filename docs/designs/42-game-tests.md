# A game's tests

**Status:** Built for Volley, Homefold, the board games and the puzzles. Reference: [a game's tests](../reference/tests.md).

## What was wanted

A game is one XML file, but what it should do was written in C++, against the engine's own classes. So somebody who writes a game without C++ could not test it, and the tests held for this engine only. The author: the engine's tests stay in C++, since they test that engine; a game's should be able to be run anywhere.

## What was chosen

- **A file of its own, beside the game's folder** (`games/tests/volley.xml`). The game file stays only the game: a player, a package and a target need none of it.
- **A schema of its own** (`xgetests.xsd`), much smaller than the game's. Each word in it is one that every way of running a game must provide: press a key, let time pass, read or set an object's number, its look, whether it is on the screen, and which state it is. Including `xgedef.xsd` would have let a test say anything a game can, and each target would have to run all of it.
- **The game's own words where they mean the same:** `<set>`, the comparisons, the operations, `sprite=`, `state=`, `from=`; `<press>` and `<release>` from a `<demo>`, though here they act at once and hold no time.
- **`from=` in place of shared setup.** A test begins where another ends, as a state is taken from another and then changed. One word does what a setup, a group and a helper would.
- **`<within>`, not "wait until".** One element says both what should happen and how long it may take, and the test goes on from the moment it did.
- **`<for>`,** the other half of `<within>`: a wisp that never leaves its field cannot be told by one look.
- **`<die object=>`,** a game's own verb. A test of one fox needs the other three gone, and moving them far off is not the same everywhere.
- **Seconds, and equal to a hundredth.** Frames are the engine's. Volley's tests hold on steps from a 144th to a 20th of a second, which the long tests ask of every game: a tests file that leans on the engine's step would show there.
- **No seed in the file.** Two machines draw different random numbers from one seed, so a test must set what matters; `--seed` is there to find one that does not.
- **A board is drawn as rows,** both the one a test begins from and the one it expects, with the game's own characters: a test of a board game is read by looking at it. The rows take the place of the game's before it starts, so the pieces are the game's own, as many as drawn, and nothing has to be taken off a board or moved about on it.
- **What is no cell is not compared.** A gap and a drawn line are the game's own, the same in every test, so the rows can show them and the board stays readable.
- **A piece's look is not in its rows:** a king is drawn as the man it was. The game's characters say which piece, and `sprite=` says the look.
- **`total=`, not `<remaining>`,** to count. In a condition `<remaining>8</remaining>` holds for eight or fewer, which would let a test pass with none.
- **`class=` as well as `object=`,** only to expect: Crownfall's side is six groups, a kind of piece in each, and how many moves it has is one number.
- **`<shown />` and `<hidden />`** are about what a player sees: the game held still under its pause is shown. The engine's own difference, in play or drawn still, is told by whether it moves.

## How it is read and played

`load/tests` reads the file into steps, checked by the schema and for names no schema can check. `engine/tests` plays them on the null window. The words are worked out there and not by the game's `Evaluator`: a test's numbers are few and are read as it runs. `xgecli --test` prints them (`testGames`), and `xgetest "[tests]"` plays every file in `games/tests/`, so a new one needs no C++.

## What it does not say

- **Two plays compared** frame by frame (a person tapping the computer's keys changes nothing): that one of Volley's stays in C++.
- **A player that answers.** The steps are written before the play, so a test cannot look at the board and then choose: that Tic-Tac-Toe's computer is never beaten, whatever is tried, is still in C++.
- **The mouse,** sounds and the words on the screen, until a game's tests are moved that need them.
- **Sums are long,** as they are in a game.
- An object's number hides the engine's of the same name: Volley's ball had a `speed` of its own, the one it is served at, so a test could not read how fast it went. It is `serve` now.

## Open

What comes next is in [the plan](../plan.md#p1-a-games-tests-written-in-xml).
