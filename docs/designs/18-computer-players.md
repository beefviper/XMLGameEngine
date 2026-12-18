# Computer players

Computer players said in the file, with the engine holding only the parts ([plan](../plan.md) task C1). The reference is [named computers](../reference/states.md#named-computers).

## Three kinds

| Kind | How it plays | Games |
|---|---|---|
| Arcade enemies | steering verbs, joined by timers, conditions and looks | Crumbs, Burrow, Sapper, Dark Manor, Cube Hop, Fenceline, Wicket and the rest |
| Rules | a named computer's `<rules>`: conditions on live numbers holding or tapping keys | Volley, Baseline, Dockside, Five Dice, Hold'em |
| Searching and playing cards | `<think computer>`: `game/think.cpp` (boards), `Holders::thinkHeld` (cards), `CellMaps::routePlan` (routes) | Checkers, Reversi, Four in a Row, Tic-Tac-Toe, Dots and Boxes, Crownfall, Crosswise, Starleap, Foxfold, Millward, Backgammon; Crazy Eights, Gin, Hearts, Spades |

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
- **Goals** stay inferred from the board. A win marker in a condition and simulating the whole game were set aside: one is a built-in win word, the other too heavy to write out. Millward got its computer by making the take a rule (`<take />`, `<supply>`), which the search then reads.
- **Strategy** is measures by name, each with a weight, added. The old priority became the weights suggested when none are written, so every game played as before. Cards have one measure, `<tricks>`, replacing `<avoid />`.
- **Rules** are the strategy of a computer that does not search: the key-holding conditions, spliced in where a `<think>` takes them, so a state's `<computer>` only picks which computer plays (Volley's levels).
- **Manner** means the same for every kind: `<pause>` into its turn, `<beat>` before a key, `<pace>` for a walk (a picker's step, the same key again), `<slip>` for searching levels that lose now and then. A rules computer with a beat taps its keys; with none it holds them, as a paddle needs. Five Dice's several timings were folded into one beat: the difference did not seem worth a word.
- **Knowledge** (`<knows>`) waits. A board search sees the board, which is the game; a card player sees only its own hand and the table already. The word comes with a game where knowing more or less matters.

## Arcade enemies

Their shape is already the one wanted everywhere: parts in the engine, goals in the file. A walker is given a way to move (`<go>`, `<wander>`, `<chase>`, `<hunt>`), a target (`object=`, `<ahead>`, `<with>`, `<retreat>`), and timers and looks say when. They do not take a named computer, and the words line up without one:

| Computer part | Arcade word |
|---|---|
| goal | the target: `object=`, `<ahead>`, `<with>`, `<retreat>` |
| lookahead | `<search />`: the shortest way round the walls instead of the nearest next tile |
| manner | the verb's speed; a look switched by a timer (scatter, chase) |
| level | another object or look with other numbers, or `from=` |

Wrapping them in `<computers>` would add a layer and change no game, so it waits for an enemy that needs to choose among moves.

## Writing out

`windows-cpp` and `web-js` write rules computers: `prepare.xsl` splices the rules in as the engine does, and the dice writer turns a manner into a small `computerTaps` check. The searched games are not written out: the search carries the engine's table, though a small negamax plus the named measures could be plain code.
