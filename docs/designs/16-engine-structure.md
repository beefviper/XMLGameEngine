# The engine's structure

**Status:** Built. Where each part of the code lives today is in [the engine](../reference/engine.md); this file is why it is shaped so.

## What we want

The language had a pass that asked of every word whether it was needed. The C++ got the same: a few ideas, each in one place, and nothing an object, a command or a picture carries that it does not use.

What was measured first, and what it showed (`xgetest "[size]"` prints the sizes and pictures today):

| Found | Answer |
|---|---|
| Every object held every part any object might need: a Volley ball carried a card holder, a hand and a place on a map | [a store for each part](#parts) |
| A window kept a texture for each object, 777 of them for the maze chase's 35 pictures | [one owner of resources](#resources) |
| One written command had a field for every verb's every word | each verb owns its data ([verbs](14-verbs.md)) |
| One tag was written in about twelve places, among them a second reader in the generator | one reader, trusting the schema ([file format](02-file-format.md#why-xml)) |
| A fifth of all play was comparing text | [names as ids](#names-as-ids) |

## Chosen by the author

- **An object needs only its name.** Everything else is a part it has or does not have. A score or a clock has no place, speed or picture, so even those are parts.
- **One owner of resources.** Everything loaded or made is held once and named by a small id.
- **A class for each self-contained feature.** Cells, cards, players, sounds and the search each keep their own state and read the game through its public functions. What reworks the whole object list (turns, spawning) and the interpreter's core (states, scenes, conditions) stays in `Game`: splitting those would open up nearly all of it.
- **The engine's run reads as it is:** input, update, render, spelled out, so another stage can go between.
- **Names over comments.** The rule is in [AGENTS.md](../../AGENTS.md#rules).
- **No special rules.** One mechanic does not bend the flow for itself. Where one did, it became a property anything could have, or it went.

## Parts

Each kind of part lives in a collection of its own, found by the object's handle. The parts and what stays in the object are in [an object's parts](17-object-parts.md). They come in three kinds:

| Kind | What it holds | Examples |
|---|---|---|
| **A verb's own** | what one verb or verb family needs | `<swing>`'s swing; the key drive the held `<move>`, `<climb>` and `<thrust>` share |
| **Shared** | one fact that several verbs and the frame act on | where it is and how fast; a flight, which `<hop>`, `<jump>` and `<land>` all act on |
| **A family's** | what belongs to a kind of game, with no one verb | cell maps, mazes, holders and hands, board moves, light and dark |

- **A shared fact is one part, never a copy in each verb's.** Two copies have to be kept equal by hand, which is how the engine's lists once came to disagree.
- Where two verbs share a field only by accident (`seconds` is a hop's time here and a wait there), each has its own.

### The storage of an ECS, not its systems

An entity-component system is two ideas:

- **Storage:** parts live in a collection each, and an object is an id with an index into the ones it has. Taken whole.
- **Systems:** the logic is independent loops, one for each kind of part, in an order the framework is free to choose. Not taken.

The order of a step is part of what a game means: timers, paths, the pull, the move with its touches, conditions, and within one pass the objects in the file's order. A rule that runs in the middle of a move changes what the next touch finds. So the step keeps its written order of passes, and a pass may walk one collection (the animations, the flights) in object order. That gives the gain of systems, a pass that touches only the objects with the part, without their freedom to reorder.

Looked at and not taken: a full ECS, built for tens of thousands of alike things; `std::optional` parts inside the object, which leave it as large as every part together.

## Resources

Pictures (each drawn once, and recoloured), sheets, fonts, sounds and a window's textures are held once by `Resources` (`engine/resources.h`). A hundred objects with one picture share it.

- A picture's id is one pointer to where the manager keeps it, so it reads like the picture wherever an object is at hand, with no manager passed in.
- The manager belongs to the game being played, not to the program: two games can be open at once in `xgegui`, and the search plays copies of a game beside it.
- Two things outlive a game and are the program's, each read once: a parsed schema (a game is read before an `Engine` exists to hold one) and a font (texts are measured where no game is at hand, on the computer's thread too, so its lock stays).

## Names as ids

A name is looked up once, when it is read or when its object comes into being, and held as an id. Nothing is found by its text while playing.

- **One table for the program,** each text once, so a reader, a command made with no game at hand and a test can all make a name. The author chose it over a table for each game. Making a name takes the table's lock; reading and comparing take none, and nothing makes a name each frame.
- `self`, `other` and a spawned copy's name are known only while playing: each gets its id once, when it is known.
- **Kept in text order:** maps the frame goes over in order, so that play is the same each run. Maps only looked up are hashed by id.

## Versions of one value

There are four, and the names say which:

| Name | What it is |
|---|---|
| `Written...`, `written...` | as the file writes it, not yet worked out |
| `start` | worked out when the game loaded; what a reset returns to |
| (no prefix) | now |
| `before` | at the end of the last step |

Other words the code keeps to: `Evaluator` works written values out; `object(Name)` throws where `find(Name)` gives null; `xxxOf` reads a part and `xxxFor` gives one; a verb's own data, once written, is `own`.

## Where a mechanic still has its own line

Looked at while special rules were taken out, and kept:

| Where | Why it stays |
|---|---|
| A `<pick>` of a held class makes its object a hand | a fact about the object, worked out from its actions |
| `condition` in a command list | the list's own flow, not a verb |
| A state's `<starts>` is read into its own steps | the deal is worked out at load into the holders, not run |
| Facing is one of four ways beside a free `aim` | 38 places read the four ways |
| `placed`, `hopPending`, lockstep | parts any object can have, each read in one place |
| A verb that does something else for a hand or a piece on cells | the verb's own choice, in its file |

## Ideas

Each is worth doing only where it removes code.

- **Effects that wait.** Spawns wait until a safe point; the same list could hold every effect that must not happen in the middle of a pass, in place of a flag for each mechanic.
- **A table for the reader:** what an object may hold, as rows of tag and where it lands.
