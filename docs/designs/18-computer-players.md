# Computer players

Computer players said in the file, with the engine holding only the parts (what is still open is in [the plan's backlog](../plan.md#backlog)). The reference is [named computers](../reference/states.md#named-computers).

## Four kinds

| Kind | How it plays | Games |
|---|---|---|
| Arcade enemies | steering verbs, joined by timers, conditions and looks | Crumbs, Burrow, Sapper, Dark Manor, Cube Hop, Fenceline, Wicket and the rest |
| Rules | a named computer's `<rules>`: conditions on live numbers holding or tapping keys | Volley, Baseline, Dockside, Five Dice, Hold'em |
| Searching and playing cards | `<think computer>`: `game/think.cpp` (boards), `Holders::thinkHeld` (cards), `CellMaps::routePlan` (routes) | Checkers, Reversi, Four in a Row, Tic-Tac-Toe, Dots and Boxes, Crownfall, Crosswise, Starleap, Foxfold, Millward, Backgammon; Crazy Eights, Gin, Hearts, Spades |
| Looking ahead | a bare `<think computer>` with no rules: `engine/ahead.cpp` tries plans on the game itself | Brickbat; any game with `xgecli --computer`, and the demos |

## What the inventory found

Before named computers, `<think object button>` with `<depth>`, `<worth sprite>` and `<avoid />` was all a file said; the rest was C++.

1. **Measures and decisions were mixed.** Two-distance, steps to a goal, open runs, the 36-roll table and `odds` are measures: hard to say in a file, worth keeping in the engine. Which of them a computer weighs, how much, and how far it looks are decisions. Hold'em already split them right: the engine works out `odds`, the file decides.
2. **A board was worth one measure, picked by priority** (connects, toward, lines, claims, pieces). A game could not weigh pieces and mobility, or a chain and the centre, together.
3. **The constants were tuning, not rules:** a king's 3 was in the file, the hindmost's 6, the chain's 100 and the cards' half second were not.
4. **Goals are inferred from the rules**, which is why new board games got a computer for free, and why Millward had none: nothing said that a mill takes a stone.
5. **Levels** were a depth (Tic-Tac-Toe) or a second set of conditions (Volley).
6. **Pacing** was said three ways: the board's 0.7/0.15/0.35, the cards' 0.5, Five Dice's file countdowns.

## What was chosen

- **Six parts**, the author's order: rules, goals, strategy, knowledge, lookahead, manner. Rules and goals come from the game; a named computer holds the rest.
- **Where:** a top-level `<computers>` of named `<computer>`s, taken by `<think computer>`; `from=` makes a level by changing a part, as pieces do.
- **Choosing a level:** `<think by="options">` plays the computer the object's look names. Titles already showed the level as a look (Volley) or a variable with a word chosen by it (Tic-Tac-Toe), and the state then tested it once per level. A look is what the title shows and what a keep carries, so naming the computer by it leaves one place to say the level. Looked at: a `<become>` aimed at a computer (a computer is not an object), and a variable holding a computer's number (a number standing for a name). The test per look is written out at load, so a writer sees ordinary conditions.
- **Goals** stay inferred from the board. A win marker in a condition and simulating the whole game were set aside: one is a built-in win word, the other too heavy to write out. Millward got its computer by making the take a rule (`<take />`, `<supply>`), which the search then reads.
- **Strategy** is measures by name, each with a weight, added. Backgammon's plan was its own sum (race, points made, blots at risk) and became three measures, `race`, `points` and `risk`, read only along a route; its old numbers are the weights its computer writes. The old priority became the weights suggested when none are written, so every game played as before. Cards have one measure, `<tricks>`, replacing `<avoid />`.
- **Rules** are the strategy of a computer that does not search: the key-holding conditions, spliced in where a `<think>` takes them, so a state's `<computer>` only picks which computer plays (Volley's levels).
- **Manner** means the same for every kind: `<pause>` into its turn, `<beat>` before a key, `<pace>` for a walk (a picker's step, the same key again), `<slip>` for searching levels that lose now and then. A rules computer with a beat taps its keys; with none it holds them, as a paddle needs. Five Dice's several timings were folded into one beat: the difference did not seem worth a word.
- **Watching** (0 on a title) is a seat no person has, nothing more: a computer's rules may hold another seat's keys and a member may `<think>` for the first seat, each only while no person has that seat. So one game file serves playing and watching, with no watch mode of its own.
- **Knowledge** (`<knows>`) is what a player keeps in mind beyond what it sees. A board search sees the board, which is the game; a card player sees its own hand and the table. Memory is what separates card players: `<played />` remembers every card laid on a trick since the deal, so the highest left of a suit is known (Spades' computer leads a king once the ace is gone). Without it a player reckons by the whole pack, as a beginner does. More (which suits a player has shown out of, cards passed) waits for a game where it matters.

## Arcade enemies

Their shape is already the one wanted everywhere: parts in the engine, goals in the file. A walker is given a way to move (`<go>`, `<wander>`, `<chase>`, `<hunt>`), a target (`object=`, `<ahead>`, `<with>`, `<retreat>`), and timers and looks say when. They do not take a named computer, and the words line up without one:

| Computer part | Arcade word |
|---|---|
| goal | the target: `object=`, `<ahead>`, `<with>`, `<retreat>` |
| lookahead | `<search />`: the shortest way round the walls instead of the nearest next tile |
| manner | the verb's speed; a look switched by a timer (scatter, chase) |
| level | another object or look with other numbers, or `from=` |

Wrapping them in `<computers>` would add a layer and change no game, so it waits for an enemy that needs to choose among moves.

## Looking ahead

Wanted: a computer that can play **any** game, as the main player or an opponent, to test games and to make demos worth watching, with nothing written for it.

- **It tries moves on the game itself.** A model of each game would be a second engine; the game is already its own model. `Game::Snapshot` holds all a frame changes (objects and their parts, copies waiting, the state stack, timers, scenes, turns, numbers, sounds asked for, the random numbers), and `Resources` notes pictures cut or made while trying, so `backTo` leaves the game exactly as it was. A test plays one game with tries and one without and compares them.
- **Plans, not single presses.** Trying each key for one pace saw only the next fifth of a second, and Brickbat's bat could not reach a ball it saw coming: positions came in steps of the pace. A plan holds keys for times of its own; each pace it is tried going on, against keys held a while then let go and the plan changed at a time drawn in it. Each try plays the old plan to the end of the pace first, which is what really happens meanwhile, so what a try sees is what then follows, frame for frame.
- **Goals are inferred, as on boards.** Lives are what a leaving condition tests running low and something takes away (not a repeating timer: that is a clock); score is what is only added to and shown; an object only another seat moves scores against it; a state that takes lives itself is a life being lost (a try sees it before the number drops). Names like `lives` are never read.
- **Roam** pulls it to ground it has not been on. Without it a computer that sees no points in two seconds stands still; with it, new ground is worth a little, never a life.
- **Hints, where points lie further off than it looks.** Lily Run's duckling roamed and never reached a nest; Hedgehop's hedgehog never crossed. The author asked for hints in the strategy: `<toward>` what to near, `<lower>` a number to bring down. Each is read as the try leaves it, or as it was when a point came, since a point often sends the player back to the start. Lily Run then wins in a minute; Hedgehop and Comet Run cross three and six times in thirty seconds. `away` (keep clear of a class) and `raise` were tried and left out: no game played better with them.
- **Taps.** A key that does one thing a press (a hop) needs a plan that presses it again, so a round also tries each key tapped two and four times.
- **Its own random numbers** in each try: knowing the game's next draw would be cheating, and the game's own draws are put back after.
- **Cost, and threads.** About sixty tries a pace, two seconds each: some 90,000 frames for a second of play, nothing drawn. On one thread that was a third of real time. Each try is independent and has its own random numbers, so a round goes to workers kept for the whole game (cores less one, at least one), each with a copy of the game made once and set to the round's snapshot per try; a run is the same on any number of threads. Three things a copy must not share: the random numbers (each thread its own; a copy reseeds them as it loads, so the game's are put back), turned pictures (one lock), and the game's pictures (a copy's change to one makes its own). The collision partners are kept when a try spawned nothing. About three times faster on four cores.

## Writing out

A writer splices a rules computer in as the engine does, and a manner becomes a small check of when to tap. A computer looking ahead is the engine's, as the attract mode is; a searched game could still be written out as a small negamax plus its named measures.
