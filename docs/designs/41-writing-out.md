# Writing a game out

**Status:** Built for 43 games ([the shipped games](../reference/games.md) say which). What each target writes for each part of a file is in [the generator](40-generator.md#how-the-readable-targets-write); this file is what writing them out taught about the language. Reference: [generating a program](../reference/programs.md#generating-a-program).

## Why this matters most

- The description is the point. A game file should play on any platform. The engine is for testing the games and playing them, and is not the only way to run them (the author, after `volley.xml` was written out).
- So a change to the language is also weighed by how easily `windows-cpp` and `web-js` can write the game out as plain code, and not only by how easily the engine can run it.
- The gap list from `covers.xsl` is the measure: a part that is hard to write out shows up there first. It held for every game: each gap was a few templates.

## What made it possible

Volley had been written by hand on the engine's frame at about 530 lines that read as engine code. These changes are what let XSLT write it in the shape a person would:

| Change | What it gave the written game |
|---|---|
| Every number per second ([time](29-time.md)) | moving is `position += velocity * seconds`, with no frame counts to carry |
| No arithmetic in strings ([arithmetic](03-arithmetic.md)) | a value is a tree, so XSLT writes `a + b * c`, bracketing only where precedence needs it |
| One name per attribute; no reserved names | each covered part is a plain match pattern (`collision[@edge]/bounce`) |
| Conditions holding conditions | already shaped like `if` inside `if` |
| Seats, `<people>`, `<computer seat>` | "the computer holds seat 2's keys while fewer play" is two bools and one function |
| A file per verb | a target's `verbs/` mirrors the engine's, so a new verb is a new file in each |

The largest step was not a language change: it was dropping the frame-for-frame match with the engine. Once the written game only had to do the same things, it could be plain code, and a big verb could be small (`<slide>` for one list alone on its map is a sort and a loop; the flood of `<trigger><around />` is a function calling itself).

## What a target must copy

Nothing in a file shows these; the engine does them, so every target writes them in. Each is pinned by a game's checks in `xge/tests/written/`.

- **Rules and order.** A state's conditions stop at the first that holds, but every matching touch rule runs. A refused verb stops the rest of its action, rule or timer step (a refused hop plays no sound; a refused spawn stops the duckling dying twice). Live numbers are worked out once a frame. A condition said `on=` is watched every frame and waits its turn once it starts (or ends) holding, so a target keeps two flags for it, held and due; one testing nothing with `on="start"` in a scene is what the scene does as it starts. A scene changes after the frame's meetings, so a way out is taken last.
- **In and out of play.** A thing out of play is not moved (by keys either), drawn or touched, and its actions are refused. A reset also clears what is in flight; a bare `<reset />` puts a thing back and keeps its numbers, `<reset object>` starts it again whole. A spawned piece with no place is centred on its spawner. A thing in the air (a hop) meets nothing until it lands. A room left keeps its things as they were.
- **Touching.** Each pair meets once a frame and both sides' rules run. A carrier does not take up again what it just dropped until it steps off it. Landing is from above: a thing lands where its feet were over the top before the step. Overlapping cells land the lowest. A jump meets the brick over it, and bumps what rests on that brick.
- **Moving.** `<wrap />` waits until a thing is right off the edge and moves it a window and its own size, so a lane keeps its spacing. What `<thrust>` gives keeps its speed and `<drag>` takes it away; what `<move>` gives stops when no key holds it. A timer's wait is drawn again each time, and time over carries. A walker in a maze chooses only at a tile's middle and goes round the corner by what is left of its step. A hunt counts steps out from the hunted; ties go up, left, down, right.
- **Pictures.** The pieces a scene takes draw first, the screen's own objects next, what is fired last. A look of another size keeps the thing's top left. A kind's picture takes its scale and colours from its grid's picture. A hole belongs to the one object it was cut in. A shot leaves from the middle of the side its thing faces. Light ends a pixel inside what it looks at, so a wall's face is lit and what is behind it is not.
- **Text and sound.** A `<content>` keeps its spaces, and a text's pieces join with one space. A `<choose>` is clamped to its list. A sound's parts end together, when the longest does, so looping music waits for it.

## What makes a file easy to write out

These were changes to the games, found by writing them out; a game writer can follow them from the start.

- **A name is one thing.** A number, a thing, a style and an action never share a name: `ground` became `groundheight`, `holes` became `holecount`, the style `outcome` became `result`. C++ hides one name with another, JavaScript does not, and MSVC warns (C4459).
- **Say regular things regularly.** Members at hand-set places evenly apart are `<columns>` and `<padding>` (Flak Lanes' lanes, Coral Keep's buildings, Sky Shield's hamlets), and then a grid's code carries them. A kind is a look or a number on a member, not a class each.
- **What only waits is a piece, not a state.** Sinking and freezing played a picture and took a life; as spawned pieces with a `<once />` animation they are a list, where a state would be a screen.
- **One rule pays.** When two rules met the same touch, the engine ran both and a writer runs one; the fish now pays its own bonus.
- **A whole number stays whole.** `<smallest>` of whole numbers is whole, a number met only by whole numbers is an `int`, and `800 / 3` is written `800.0f / 3`.
- **Writing out finds faults.** It found an engine fault each few games (a move in an action's condition never let go, a cell piece keeping its first look's corner, a thing out of play moved by keys) and some in games (a mine that never left).

## Suggestions

Each is an idea, to be weighed when a game needs it.

- **A page of what a target must do,** beside "What a window must do" in the [engine reference](../reference/engine.md), made from the list above.
- **Anchors** ([values-and-names](04-values-and-names.md), idea): a word for "centred on that" that each platform writes its own way.
- **A new verb should be easy to write out.** When adding one, ask whether it is about ten lines of plain code. If it needs a subsystem (sweeps, the board search), say so in its design.
- **Count the gaps.** A long test could run every game through `covers.xsl` and count how many games each gap blocks, giving a ranked to-do for the readable targets.
- **Whether `kinds.xsl`'s guesses should become words in the file.** So far inferring them has been enough, which keeps the file free of code-shaped hints.
