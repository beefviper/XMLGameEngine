# A game's tests

**Status:** Built, and written for every shipped game. Reference: [a game's tests](../reference/tests.md).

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
- **A game's own verbs as steps,** seven of them, each naming its object. They reach into a game as `<set>` does, and a target that writes a game out has the verb already.
- **Cards are laid by name,** one `<send object=>` each onto a table swept clean. A stacked shuffle was looked at: it needs a word that reaches into how a game deals, and no target would share it. `holder=` asks where a card lies, since no number of a card says so.
- **`<repeat>` and `<condition>`: a player that answers.** That a computer is never beaten, or that a fox never goes through a bar, cannot be said by steps written before the play. Both are the games' shapes: `<condition>` with `<otherwise>`, and `<until>` asks what an `<expect>` would.
- **A player that does anything at all** is a `<random>` point and a click, over many `<tries>`. It found more than a list of moves written out would, and needs no board looked at.
- **`<often>` in a hundred,** not a number of times, so the tries can be more or fewer without the rest being rewritten.
- **`same=` compares two ends,** not every picture on the way: a hand on the other seat's keys that changed anything would leave the ball or a paddle elsewhere.
- **Sounds by name, begun since the last step that did something.** A test cannot hear; when the sound was asked for is what the game decides. `<silent />` is its `<hidden />`: a hum that should stop under the pause had to be sayable.
- **`<point stick=>`** pushes a stick with the word that moves the mouse, since a game follows either the same way (`<track />`). `<stick>` was looked at, and is a verb of the games for something else.
- **`<shown />` and `<hidden />`** are about what a player sees: the game held still under its pause is shown. The engine's own difference, in play or drawn still, is told by whether it moves.

## How it is read and played

`load/tests` reads the file into steps, checked by the schema and for names no schema can check. `engine/testplay` plays them on the null window, and `engine/tests` runs a file of them. The words are worked out there and not by the game's `Evaluator`: a test's numbers are few and are read as it runs. `xgecli --test` prints them (`testGames`), and `xgetest "[tests]"` plays every file in `games/tests/`, so a new one needs no C++.

## Whether the tests check enough

A test's name says little of what it would notice, so two sets are compared by breaking the game: each of its rules taken out and each of its numbers made another, one at a time, and both sets played on every broken game. What one notices and the other does not is a missing test. That is how the C++ tests and the written checks were held against the XML ones. It found tests that passed for the wrong reason, which no reading had: Crumbs' second treat was "tested" by a maze that brought the first.

## What it does not say

- **The engine's own ways:** a computer thinking on another thread, one XML library or another, how a map is refused. Those tests stay in C++, whatever game they borrow.
- **Sums are long,** as they are in a game.
- An object's number hides the engine's of the same name: Volley's ball had a `speed` of its own, the one it is served at, so a test could not read how fast it went. It is `serve` now.

## The same tests for a written-out game

- **One player, not one for each target.** The tests' language (waits, repeats, tries, what a group is) is played by `xgecli` alone. Another program only does and says plain things, one line each ([the lines](../reference/tests.md#played-by-another-program)). Looked at and left: a stylesheet for each target that turns a tests file into C++ or JavaScript. It would say the whole tests' language again for every platform, and each could be wrong its own way.
- **Lines on a pipe** need no library and no shared language: a page in Node answers as well as a C++ program, and so would one on a platform nobody has written for yet.
- **Beside the game, never in it.** A written game stands alone. What the tests need to know of it is a file of names, written by the same stylesheets that named its parts.
- **`?` is an answer.** What a program cannot say fails the test with the question it was asked, so a gap is never taken for a pass. The one it passes over is in `<expect same>`, for a thing nobody sees that the program keeps as a table of numbers: naming it in a test still fails.

## Open

What comes next is in [the plan](../plan.md#p1-a-games-tests-written-in-xml).
