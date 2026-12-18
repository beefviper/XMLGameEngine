# Computer players

What every computer player in the shipped games decides today, where that decision lives (the game file or the engine), and what it hides. This is the inventory for [plan](../plan.md) task C1: computer players said in the file, with the engine holding only the parts.

## Three kinds today

| Kind | Where its strategy lives | Games |
|---|---|---|
| Arcade enemies | the file: steering verbs, joined by timers, conditions and looks | Crumbs, Burrow, Sapper, Dark Manor, Cube Hop, Fenceline, Wicket and the rest |
| `<computer>` conditions | the file: conditions on live numbers holding or pressing keys | Volley, Baseline, Dockside, Five Dice, Hold'em |
| `<think>` | the engine: `game/think.cpp` (boards), `Holders::thinkHeld` (cards), `CellMaps::routePlan` (routes) | Checkers, Reversi, Four in a Row, Tic-Tac-Toe, Dots and Boxes, Crownfall, Crosswise, Starleap, Foxfold, Backgammon; Crazy Eights, Gin, Hearts, Spades |

## Arcade enemies: the model

A walker is given a way to move and a target, and the file says which and when:

- **Moving:** `<go>`, `<wander>`, `<chase>`, `<follow path>`, `<hunt>` (by tiles or by `<hop>`s), on a `<maze>` with `<wall>`s and `<slow>`; `<search />` picks the shortest way instead of the nearest next tile.
- **Target:** `object=` the quarry, `<ahead>` tiles in front of it, `<with>` a partner to double away from, `<retreat>` to a corner. Crumbs' four cats are one verb with four targets.
- **When:** timers switch looks (scatter, chase, frightened); conditions pick the verb by look.
- **Pace:** the verb's speed, a number in the file.

That is the shape the author wants everywhere: parts in the engine, goals in the file. `<aim>` and `<chase>` are the same idea without a maze.

## `<computer>` conditions

The file holds every decision; the engine gives measures and keys.

- **Measures:** live numbers the engine works out, which the file compares: Hold'em's `odds` (how often the cards beat unseen ones, five hundred deals), its `potodds` (a live game variable written in the file), `strength`, `pattern`; Five Dice's each die `want` and each box `pick` and `par`, written in the file from the dice.
- **Keys:** `<hold button>` while a condition holds, or a press; the seat's own keys only.
- **Levels:** Volley's easy and smart are two condition sets chosen by a variable on the title.
- **Pace:** the file's own countdowns (Five Dice's `card.idle`, `card.sinceroll`).

## The board search, taken apart

`<think object button>` with `<depth>`, `<worth sprite>` and `<avoid />` is all the file says. Everything below is decided in C++.

### Who plays what

- **Its side:** `class=`, else the class owned by the player on its turn.
- **The other side**, inferred: the class its jumps take, else the class its flanks trap, else any other class with moves on the map.
- **The board:** the map of the first piece of its class with moves; pieces on it copied into a table.

### Looking ahead

| Part | What it does | Hidden |
|---|---|---|
| Search | negamax with alpha-beta, both sides by the same rules | `<depth>` default 4 |
| Remembered boards | a board seen at the same depth and turn is not searched again | |
| Order | moves that close something first | only in games of claims, depth 2 and more |
| Quiet puts | one put touching nothing stands for all of them | only in games of claims |
| Ties | equal best moves chosen at random | |
| Thread | in a window, the search runs beside the game on a copy | none in tests |

### How a game ends, inferred

- A side with no move loses; sooner is worse (a win is 1,000,000 plus the depth left).
- In games of puts a side with no put passes; neither able to: more pieces (or claims) wins, and a full board of puts that turn nothing is drawn.
- A put that makes a `<line>` or `<connects>` check wins at once.
- A put that `<close>`s something moves again.

### What a board is worth

With no `<strategy>`, one measure (with its helpers) is suggested by what the board has, in this order. A `<strategy>` names any of them with a weight, added together.

| Measure | Used when | Worth | Hidden constants | Games |
|---|---|---|---|---|
| Chain | a `<connects>` check | fewest pieces still needed with the other answering (two-distance), then the cells giving it, then nearness to the middle | 100 per piece, 2 per step from the middle | Crosswise |
| Goal distance | `<toward>` on the pieces | steps to the side's furthest goal cell, summed, plus the hindmost again | hindmost x6 | Starleap |
| Open lines | a `<line>` check | every run of the line's length holding one side only, its pieces squared | squared | Four in a Row, Tic-Tac-Toe |
| Claims | a `<close>` in the moves | one per box claimed | | Dots and Boxes |
| Pieces | otherwise | each piece 1, or its look's `<worth>` | 1 | Checkers (king 3), Crownfall (crown 100), Reversi, Foxfold |

Before named computers, no measure counted mobility, safety, the centre (but for chains) or tempo. Tic-Tac-Toe's two levels are two depths.

### Routes and dice

Backgammon does not search. `routePlan` tries every way to play the turn's dice and keeps the best by one sum: the race (pips each side still has to go), points made, and each lone checker's risk (how many of the other's 36 rolls hit it, times how far back it would go, plus 8). It never doubles, always takes, and does not look at the other's next roll.

### Pacing

0.7 s before starting, less the time spent thinking; 0.15 s a cell as the picker walks; 0.35 s on the cell before the press. The card computer waits 0.5 s an item. Five Dice paces itself with file countdowns. Three ways to say one thing.

## The card computer

`<think>` on a hand plays by the holders' rules, a heuristic per kind of holder, fixed in C++:

- **Matching and wild** (Crazy Eights): the suit it holds most, wild cards last, else draw.
- **Melds** (Gin): draw the face-up top when it leaves less deadwood, let go of the card leaving the least.
- **Tricks** (Hearts, Spades): take the trick, or with `<avoid />` keep out and shed points; let a partner's winning card stand.

## What the inventory shows

1. **Measures and decisions are mixed.** Two-distance, steps to a goal, open runs, the 36-roll table and `odds` are measures: hard to say in a file, worth keeping in the engine. Which of them a computer weighs, how much, and how far it looks are decisions, and those are in C++ for every board game. Hold'em already splits them right: the engine works out `odds`, the file decides.
2. **A board is worth one measure, picked by priority.** A game cannot weigh pieces and mobility, or a chain and the centre, together.
3. **The constants are tuning, not rules:** a king's 3 is in the file, but the hindmost's 6, the chain's 100 and the 36-roll risk's 8 are not.
4. **Goals are inferred from the rules**, which is why new board games got a computer for free. It is also why Millward had none: nothing in its rules said that a mill takes a stone (now `<take />` and `<supply>` say it).
5. **Levels** are a depth (Tic-Tac-Toe) or a second set of conditions (Volley); no game can choose different goals per level.
6. **Pacing** is said three ways.
7. **Writing out** (`windows-cpp`, `web-js`): the searched games are skipped, since the search carries the engine's table. A search said in the file is a small negamax plus the named measures, which a written-out game could carry as plain code.

## What was chosen

- **Six parts**, the author's order: rules, goals, strategy, knowledge, lookahead, manner. Rules and goals come from the game; the computer holds the other four.
- **Where:** a top-level `<computers>` of named `<computer>`s, taken by `<think computer>`; `from=` makes a level by changing a part, as pieces do.
- **Goals** stay inferred from the board; reading the game's own end conditions where the search can follow them is the next widening (it would give Millward a computer). A win marker in the condition and simulating the whole game were set aside: one is a built-in win word, the other too heavy to write out.
- **Strategy** is the table's measures by name, each with a weight. The engine keeps measuring; the file decides. Today's priority became the weights suggested when none are written, so every game plays as before.
- **Manner** folds the board pacing into `<pause>`, `<pace>`, `<beat>`, and `<slip>` gives levels that lose now and then.
- **One language:** a computer that does not search is a named computer too, its key-holding conditions as `<rules>`, so Volley's levels, Baseline, Dockside, Five Dice and Hold'em take theirs by `<think computer>`. Its `<manner>` replaces the file countdowns: with a `<beat>` its keys become taps, one at a time, a pause into its turn; with none they are held, as a paddle needs. Pause, pace and beat mean the same for both kinds. Several timings per kind of key (Five Dice's longer look at a fresh roll) were folded into one beat: the difference did not seem worth a word.
- **Cards** name computers too. `<avoid />` became the measure `<tricks>` (below 0 keeps out of them), and the half second an item became the manner's pause and beat. No `<knows>` yet: a card player already sees only its own hand and the table, so the word would change nothing until a game needs one that counts cards or peeks.
