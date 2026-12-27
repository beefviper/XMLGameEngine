# Generating a program

**Status:** Built: `windows-cpp` and `web-js` write every shipped game by its words. Reference, and how a target is made: [programs](../reference/programs.md#generating-a-program). What writing games out taught about the language: [writing-out](41-writing-out.md).

## What we looked for

The format was chosen partly so a game could be transformed with XML's own tools: XSD to check it, XSLT to turn it into a program. **The point of a description is to free a game from its platform,** so a target writes the game itself, standing alone, in that platform's own terms: a program that reads as if someone wrote it by hand over a weekend.

## What was built first, and what it taught

| Target | What it was | Why it went |
|---|---|---|
| verbs as C++ statements | XSLT copying the engine's behaviour verb by verb | **a copy, however carefully kept, drifts** |
| `engine-cpp` | the engine copied in, the game as a tree of C++ data its own reader read | played exactly as `xgecli`, but is the engine with one game: nothing a person would write |
| `web-asm` | the same built by Emscripten into one page | the same, and 5 MB of WebAssembly |
| the first `windows-cpp`, `web-js` | stand-alone games, 43 of them | written by the shape of a kind of game, not by its words |

The last is the lesson that shaped what there is now. Those two grew to about 40 stylesheets each, many named after a kind of game (`chases`, `swarms`, `dice`, `flippers`), each recognising a shape an earlier game had. A game made only of words the engine knows still could not be written out, and coverage grew a game at a time.

They are kept in git: commit `6a10508` holds all four under `games/generators/deprecated/`, with their tests and the page's window and sound.

## Writing by the words (chosen by the author)

- **A word written out is a small piece of code of its own** (a `walk()` and `hunt()` for `<maze>`, an `if` that kills a tile for `<die>` on a touch), written into a program only when the game uses that word. A game made of words a target knows writes out with no new template.
- **No engine abstractions carried in** just because they came from the engine: no `Object`, no layers, no runtime wrapping everything. The same verbs, done right, are still a good way to write games.
- **A target lists what it cannot write and stops.** Nothing is silently approximated. There is no central list: each word's stylesheet says by match pattern where it knows the word, so `<bounce>` can be known at an edge and still be a gap in a touch.
- **The game is said more plainly first** (`words/prepare.xsl`): a group in a group is written with all it takes from the outer one, a row with words of its own as a member at its place. Each word's stylesheet then meets one way of saying a thing.
- **Nothing generated is kept in the repository** (the author: only what is part of the project belongs there). Tests write and build into `output/`.

## What a written game looks like

- **A record for each object, named as in the file,** constants for the game's numbers, a start function for what starts again, a stack of screens, `key()` noting which keys are down, and one `frame(elapsed)`.
- **The verbs are in a file of their own** (`verbs.h`), only those the game uses, so the game's file reads as objects and rules.
- **One list of things, in the order they are drawn.** Drawing and moving are a loop over it: a line for each object would make a function as long as the game. Each says whether it is drawn, which `<hidden />` and `<die />` turn off.
- **Each screen has its own list,** and a frame function only if something happens on it. Two screens never share an `if`.
- **Scenes are laid together.** Only one is played at a time and most hold the same things, so each thing is one record, and a scene is a record of what is its own: its rows, its numbers, where it leads. A record for each scene would write Crates' six rooms out six times.
- **A group that grows is a list and a function that makes one more,** which the map's rows, `<spawn>` and `<grow>` all call.
- **A picture is written once,** under the file's name. A look that changes some of it is that picture with those parts changed.
- **Fonts are files again:** the C++ program has the engine's font beside it, the page carries it at its end, so it stays one file.

## How it plays

It does what the engine does, not the same sums to the last decimal.

- **A frame goes in the engine's order:** the timers of the screen on top, what moves on the screen they leave there, its touches, its conditions, and last the keys still held. Any other order plays a frame apart.
- **Touches are swept:** the frame's first touch is found, everything moves to that moment, its rules run, and the rest of the frame follows. An overlap check after the move lets a fast ball through a paddle on a slow frame.
- **What is drawn is swept too,** as the boxes of its picture, a run of drawn squares each. The engine walks half a pixel at a time; this is worked out, with no steps, and finds a graze up to a pixel sooner.
- **Two things standing still can meet** when one was just put there, made touchable or changed its look: those newcomers are looked at once more.
- **A step from cell to cell looks at one cell,** so it needs nothing swept. A walker in a maze chooses only at the middle of a tile, so a frame's length changes nothing.
- **Work is done when something changes,** not each frame: words are measured only when they are other words, a key moves a thing only when what is held changes.
- **What goes on while a key is held** is told to the thing every frame, so nothing can be left running.
- **What despawned leaves its list at the end of the frame** in C++, so no rule is left holding a thing that is gone. In the page it leaves at once, and a rule asks what kind the other is, not whether it is still in the list.
- **A computer player only holds keys,** the same a person's hands would, so the paddle knows nothing of it.
- **Undo looks at what a press can change, before and after it,** and keeps what did.
- **The demo draws the engine's own random numbers,** from the recording's seed and in the file's order, since its keys were pressed at a ball served by them. The play still drifts apart in time: one paddle answering a frame later is another rally.

## How it is checked

By what a game does, not every frame: each written game plays [its own tests](42-game-tests.md#the-same-tests-for-a-written-out-game), as `xgecli` does. Small games made for it (`xge/tests/written/descriptions/`) use the same words put together another way, and must write out with nothing added.

## Open

- Another target (another language, an 8-bit machine) is written the same way, a word at a time. What is left is in [the plan](../plan.md#g-the-generators-gaps).
