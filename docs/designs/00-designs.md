# Design index

These files record **why**: what we looked for, what we looked at, what we chose, and what is still only an idea. Work still to do is in [the plan](../plan.md) only; a design file's Open section points there. How the engine works **today** is the [reference](../reference/); when the two disagree, the code and the reference win and the design file should be fixed.

Status words: **Built** is in the code. **Decided** is chosen, not built. **Open** is undecided. **Idea** is floated, not adopted. Each file is one topic: scan the table and open only the one you need.

## Language

| File | Topic | Status |
|---|---|---|
| [vision](01-vision.md) | What we want; declarative with triggers; the VGDL landscape; what version 1 is | Built; version 1 Decided |
| [file-format](02-file-format.md) | Why XML; attributes name, content computes; commands in groups | Built |
| [arithmetic](03-arithmetic.md) | Text arithmetic and operation tags | Built |
| [values-and-names](04-values-and-names.md) | `<random>`, values read when used, evaluation order, variables, names | Built |
| [objects](05-objects.md) | What an object is, storage, layered values, lockstep | Built |
| [groups](06-groups.md) | Groups, columns and rows, groups inside a group, maps, cells for grid puzzles | Built |
| [states-and-conditions](07-states-and-conditions.md) | The stack, `from=`, conditions, keeps, best tables, turns, demos | Built |
| [input](08-input.md) | Actions, refused presses, held keys, key moments, mouse and pads | Built |
| [timers](09-timers.md) | Timers, look timers, time left | Built |
| [pools-and-enemies](10-pools-and-enemies.md) | Spawn and despawn, enemies firing back | Built |
| [vocabulary-map](11-vocabulary-map.md) | How the words fit together, and what kinds are missing | Map |
| [scenes](12-scenes.md) | Scenes inside a state, ways, what conditions count | Built |
| [pieces](13-pieces.md) | Pieces (the top-level `<objects>`), `from=` and the one change rule | Built |
| [verbs](14-verbs.md) | A file per verb, the list, and why it is written out | Built |
| [lists](15-lists.md) | Sequences as holders: the bag of seven, a schedule, `top.` variables, `<match>` | Built |
| [engine-structure](16-engine-structure.md) | What an object is made of and why: parts, resources held once, names as ids | Built |
| [object-parts](17-object-parts.md) | A store for each part, and what stays in the object | Built |

## Behaviour

| File | Topic | Status |
|---|---|---|
| [computer-players](18-computer-players.md) | What every computer player decides and where: arcade steering, `<computer>` conditions, `<think>` | Built |
| [claiming-area](19-claiming-area.md) | Claiming a field by drawing lines: on cells (Mowline), on true lines and polygons (Fenceline) | Built |
| [collisions](20-collisions.md) | Detection, sweeps, pixels, hitboxes, riding and carrying, contacts, knocks | Built |
| [collisions-open](21-collisions-open.md) | Weaknesses, other ways to answer a touch | Open |
| [motion](22-motion.md) | The verb principle, gravity, thrust, headings, hops, pulls, altitude | Built |
| [platforming](23-platforming.md) | Standing, jumping, ladders, arc and grip | Built; air control Idea |
| [chase-and-paths](24-chase-and-paths.md) | Chasing, aiming, mazes, paths, computer players | Built |
| [tables-and-tracks](25-tables-and-tracks.md) | Mini golf, artillery, pinball, racing | Built |
| [board-games](26-board-games.md) | Moves, the picker, puts, `<think>` | Built |
| [cards](27-cards.md) | Decks, piles, hands, patterns, tricks, melds | Built; single cards Open |
| [cell-puzzles](28-cell-puzzles.md) | Pushing, merging, counting around, undo, conditions in actions | Built |
| [time](29-time.md) | Movement by time passed: a real step each frame, per-second units | Built |

## Pictures and sound

| File | Topic | Status |
|---|---|---|
| [pictures](30-pictures.md) | One bitmap path; lines, polygons, bitmaps, SVG, turning, holes, light | Built |
| [animation-and-looks](31-animation-and-looks.md) | Animation, looks, poses, mirror, blinking | Built |
| [text](32-text.md) | Text, fonts, styles, `<choose>` | Built |
| [sound](33-sound.md) | Notes made into samples, loops, music | Built |

## Generating, engine, tools, games

| File | Topic | Status |
|---|---|---|
| [generator](40-generator.md) | XSLT writes the game as plain code, a word at a time | Built |
| [writing-out](41-writing-out.md) | Why a description must be easy to write out; what a target must copy; what makes a file easy to write out | Built |
| [backends](50-backends.md) | Interfaces and factories, scale, the library | Built |
| [build-and-layout](51-build-and-layout.md) | CMake, output, folders, pipeline | Built |
| [game-tests](42-game-tests.md) | A game's tests in XML: why a file and a schema of their own, and words any way of running a game can answer | Built |
| [cli](52-cli.md), [gui](53-gui.md) | `xgecli`; `xgegui` | Built |
| [editor](59-editor.md) | An edit mode for `xgegui`: the layout, and where an edit goes | Proposed |
| [games](54-games.md) | What each game forced, and three written from the schema alone | Built |
| [packages](55-packages.md) | A game in one `.xge` file: what is in it, how it is made and read | Built |
| [missing kinds](56-missing-kinds.md) | A survey of single-screen games, and which kinds the language cannot say | Ideas |
| [random-worlds](58-random-worlds.md) | Mazes, caves, islands and noise: the methods, sorted | Research |
| [views](60-views.md) | Ways to show a map: straight down, slanted, going away; which are one feature, and what was chosen for them | Built; those that go away wait for the camera |
| [which things](61-which-things.md) | One way to ask what is near, in sight or in an area | Built |
| [maps that draw themselves](62-maps-that-draw-themselves.md) | A wall drawn from its edge inward; a picture for any one shape | Built |
| [noticing](63-noticing.md) | A cone of sight, noises, and where something was last seen | Built |
| [forces](64-forces.md) | Belts, wind, water and blasts | Built |
| [two physics](65-two-physics.md) | A move swept from touch to touch, or made in many small steps, with fractions or in whole numbers; what each costs | Built |
| [finding a way](66-finding-a-way.md) | Four searches of a maze that take the same way, and what each looks at | Built |
| [random numbers](67-random-numbers.md) | Five ways to draw one, named in the game file, and a game of 255 screens made of one byte each | Built |
| [the methods compared](68-methods-compared.md) | Every game under each physics, each way of finding what is near and each search: the cost, and what plays differently | Built |
| [the old ways](69-old-ways.md) | What machines with no multiply did: coarse places, tables, rough distances, work spread over frames | Built |
| [board players](70-board-players.md) | Three ways a computer looks ahead at a board, picked by name, and how they play each other | Built |
| [chasing and crowds](71-chasing-and-crowds.md) | Heading off, ways round walls for a crowd, flocks and rounds from a table, and what each costs | Built |
| [four ways to see](72-four-ways-to-see.md) | A line, a walk over tiles, shadows cast tile by tile and a ray in jumps, for a sight and a light | Built |
| [more waves](73-more-waves.md) | A wave bent by another, one drawn by hand, a shift register and a plucked string, each made once and named | Built |
| [ways to draw a frame](74-ways-to-draw.md) | Everything, only what changed or a line at a time, and so many things to a line, with flicker | Built |
| [the graphics card](75-the-graphics-card.md) | Each picture kept once, and turned, mirrored and tinted by the card as it is drawn; touches with no turned copies | Built |
| [moving in time](76-moving-in-time.md) | Ticks of one length beside the time that passed, four ways to add up a pull, and speeds of whole pixels | Built |
| [bodies](77-bodies.md) | Things that stack, topple and hang: a body, its ties, how they are worked out, and our own solver beside a library | Built |
| [light](78-light.md) | Darkness by degrees, lights that glow, beams and shadows, four looks for the dark, and see-through things | Built |
| [particles](79-particles.md) | Sparks, smoke and rain by the hundred that touch nothing, each free or sixteen ways from a table, and a thing that flies apart | Built |
| [pages](80-pages.md) | Text set as a page: wrapped two ways, in styles, letter by letter, read on | Built |
| [typing](81-typing.md) | A word entered by who plays: typed, turned a letter at a time, or picked on the engine's own keyboard; kept and ranked | Built |
| [word games](82-word-games.md) | A word as a row of letters, lists of words, and a typed order found among deeds and things | Built; orders picked from a panel wait for menus |
| [bars, menus and talk](83-bars-menus-talk.md) | A picture filled as far as a number goes, choices with one marked, what is said and answered; why the interface is ordinary objects | Built |
| [things carried](84-things-carried.md) | What a bag keeps shown in the members of a group, one chosen to use; why the places look and the things stay | Built |
| [ideas](57-ideas.md) | Scrolling, target profiles, state export, game ideas, large pieces left out | Idea |

## Keeping these files

- Numbered by section (0x and 1x language, 2x behaviour, 3x pictures and sound, 4x generating, 5x engine, tools and games), with gaps between.
- Add to the closest file before making a new one, and keep this table in step.
- How to write one is in [AGENTS.md](../../AGENTS.md#writing-docs).
