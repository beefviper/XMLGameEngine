# Generating a program

**Status:** games are written by their words, `windows-cpp` and `web-js` so far those of `volley_min`, `volley`, `snake`, `brickbat`, `cometrun` and `cueball`, each some more of its own ([W1](../plan.md#w1-writing-out-by-the-words)). The four generators before it are retired and kept in git ([the plan](../plan.md#retired)). What `--generate` does for any target: [programs](../reference/programs.md#generating-a-program).

## What we looked for

The format was chosen partly so a game could be transformed with XML's own tools: XSD to check it, XSLT to turn it into a program of its own. **The point of a description is to free a game from its platform,** so a target writes the game itself, standing alone, in that platform's own terms: a program that reads as if someone wrote it by hand over a weekend. And it stays XSLT.

## What was built, and what it taught

| Target | What it was | Why it went |
|---|---|---|
| first readable target (G1) | XSLT writing each verb out as C++ statements | **a copy of the engine's behaviour, however carefully kept, drifts**: thrust applied as the key was read, members never touching each other |
| `engine-cpp` | the engine copied in, the game file as a tree of C++ data its own reader read (`xml/tree`) | played exactly as `xgecli`, but is the engine with one game: nothing a person would write |
| `web-asm` | `engine-cpp` built by Emscripten into one page, with a canvas window and Web Audio sound | the same, and a 5 MB page nearly all WebAssembly |
| `windows-cpp`, `web-js` | stand-alone games on SFML and in plain JavaScript, 43 games | written by the shape of a kind of game, not by its words (below) |

- **Before the tree,** two other ways were tried for the exact target: C++ writing the engine's data (no XSLT), and a second reader in XSLT writing a line of C++ per tag (about 6,000 lines, changed with every field the reader gained). One reader reading a tree of the file was what lasted.
- **A readable game on the engine's frame** was tried once (`volley` by hand on `play/frame.cpp`). The author turned it down: a stand-alone game should not mention the engine, nor carry its `Object` and layers. It needs a few shapes, simple collision and made sounds, and should do the same things, not the same sums. The frame order and verbs moving into shared modules stayed in the engine.
- **The readable targets drifted.** They grew to about 40 stylesheets each, many named after a kind of game (`chases`, `swarms`, `dice`, `flippers`), each recognising a shape an earlier game had (one walker by keys plus one group hunting it) and writing code for that shape. A game made only of words the engine knows still could not be written out, and coverage grew a game at a time.
- **Values were the hard part** while a target matched the engine frame for frame. Standing alone, a value is written as the file nests it and the game draws its own random numbers.
- **Checked by what a game does,** not every frame: a function template per game run on freshly written code, and that nothing written names the engine.
- **Nothing generated is kept in the repository** (the author: only what is part of the project belongs there); tests write and build into `output/`.

## Writing by the words (chosen by the author)

- **No engine abstractions carried into a written game** just because they came from the engine. But the same verbs, done right, are a good way to write games: writing one out is defining its objects and things, then the verbs as plain code.
- **A word written out is a small piece of code of its own** (a `walk()` and `hunt()` for `<maze>`, an `if` that kills a tile for `<die>` on a touch), written into a program only when the game uses that word. The objects stay the game's records with the file's names. A game made of words a target knows writes out with no new template.
- **A target lists what it cannot write and stops.** Nothing is silently approximated. There is no central list: each word's stylesheet says by match pattern where it knows the word, so `<bounce>` can be known at an edge and still be a gap in a touch.
- **Touches are swept,** as the engine's are: the frame's first touch is found, everything moves to that moment, its rules run, and the rest of the frame follows. An overlap check after the move lets a fast ball through a paddle on a slow frame. It is the game's own function, for two boxes, and one more for a circle against either, there only when a game has round things that touch; hitboxes come when a game needs them.
- **What is drawn is swept too.** A thing met by its pixels is the boxes of its picture, a run of drawn squares each, and every box of the one is swept against every box of the other. The engine walks half a pixel at a time and asks the middles of the pixels; this is worked out, with no steps, and finds a graze up to a pixel sooner.
- **Drag is taken half before the move and half after,** so a thing rolls as far whatever a frame's length, as the engine's exact sum does, without a second speed kept beside the first.
- **A picture is written once,** as rows of letters under the file's name, and painted once as the game runs. A look that changes some of it is that picture with those parts changed.
- **The game lists its objects once** (`things`, in the order they are drawn), and drawing and moving are a loop over that list: a line an object would make a function as long as the game. Each says whether it is drawn (`visible`, off for `<hidden />` and for what `<die />` took out, which is then neither moved nor touched).
- **Each screen has its own list,** filled once as the game is made (what a `<show>` draws under it first), and a frame function only if something happens on it. Two screens never share an `if`.
- **A frame goes in the engine's order:** the timers of the screen on top, then what moves on the screen they leave there, its touches and its conditions, and last the keys still held. A screen that comes up another way plays a frame apart from the engine.
- **Work is done when something changes,** not each frame: words are measured only when they are other words, and a key moves a thing only when what is held changes.
- **The demo is a recorded game played again,** so the written game draws its random numbers as the engine does, from the recording's seed and in the file's order. The engine draws only where the file has a `<random>` at work: a spawn or a warp that leaves nothing to chance uses up no number, so a written game has nothing to imitate.
- **The verbs are in a file of their own** (`verbs.h`), so the game's file reads as objects and rules, and a verb's own locals never meet the game's names.
- **Proved by games made for it.** `xge/tests/written/descriptions/` holds small games of the same words put together another way. They must write out with nothing added, and hold their own tests as `xgecli` does.
- **A computer player only holds keys.** In the page it presses the same keys a person's hands would, so its rules are plain `if`s and the paddle knows nothing of it.
- **The demo needs the engine's own random numbers,** since its keys were pressed at a ball served by them: the page draws from the same seeded generator while the demo plays, and from the browser's own otherwise. The picture is the engine's, but the play drifts apart: one paddle answering a frame later is another rally.
- **What goes on while a key is held is told to the thing every frame.** `tankDrive(tank, { forward: true })` gets which of its keys are down and turns it, pushes it and hums; nothing is started or stopped, so nothing can be left running. With `from=`, a key's turn goes on only while that look shows.
- **A group that grows is a list and a function that makes one more** (`food`, `makeFood()`), which the map's rows, `<spawn>` and `<grow>` all call. A state then lists the lists, so what draws and steps never knows how many there are. In C++ the list of what is drawn is made again only when something came or went, and what despawned leaves its list at the end of that frame, so no rule is left holding a thing that is gone. In `web-js` it leaves at once, so a count is right in the same frame, and a rule for touching one asks what kind it is, not whether it is still in the list: the other's rule may have taken it out first.
- **A step from cell to cell is a function of the thing that steps** (`stepHead()`): the next cell, a line for each kind it can touch there, and the step if the cell is free by then. A step has one cell to look at, so it needs nothing swept.
- **Scenes are laid together** (`words/scenes.xsl`): only one is played at a time and most hold the same things, so each thing is one record, and a scene is a record of what is its own (`rooms.room2`: its rows, its numbers, where it leads, its conditions, its timers). A thing that only looks different in each has a look named as each scene, and one that starts elsewhere or goes another way has those numbers in the scene (`wave.junkVelocityX`). A group that is not the same in each is a list a scene (`wave1Moths`), and one of them all for the rules that name it (`moths`), with what they have in common said once. A record a scene would write Crates' six rooms out six times.
- **A walker knows its map, its walls and what it wants** (`walk`: a way, or a thing to hunt), and chooses only at the middle of a tile, so a frame's length changes nothing. A search for the way is counted backwards from the quarry.
- **Two things standing still can meet** when one was just put there, made touchable or changed its look: the page notes these newcomers and looks at them once more, as the engine does.
- **Undo looks at what a press can change, before and after it,** and keeps what did. Nothing that changes a thing has to know that it can be taken back.
- **The game is said more plainly first** (`words/prepare.xsl`): a group in a group is written with all it takes from the outer one, a row with words of its own as a member at its place, so each word's stylesheet meets one way of saying a thing. The rules stay where they are written: the outer group's are one function, and an inner group's own is another beside it. In C++ all the bricks of a wall are one record, an array a color.
- **The engine's fonts are files again** in what is written: `prepare.xsl` names them, and `--generate` writes the font and its licence out of the engine.
- **The page carries the font,** as text at its end, so it stays one file with the words as wide as the engine measures them.
- **Shape of a written game,** kept from the first readable targets because it read well: constants for the game's numbers, a record per object named as in the file, a start function for an object that starts again, a stack of screens drawn a function each, `key()` noting which keys are down, and one `frame(elapsed)`.
- What writing games out taught about the language: [writing-out](41-writing-out.md).

## Open

- Other targets (another language, an 8-bit machine) are written the same way, a word at a time. Open work is in [the plan](../plan.md#w1-writing-out-by-the-words).
