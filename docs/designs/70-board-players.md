# Board players

**Status:** Built. Reference: [named computers](../reference/states.md#named-computers).

Ten board games have a computer that looks ahead. The usual way is every move, each side in turn, leaving out what cannot matter (negamax with alpha-beta). Older programs and smaller machines did less, and some later ones do something else altogether. The well-known ways stand side by side, picked by name.

## The words

What a [named computer](../reference/states.md#named-computers) looks ahead with is said where it says how far:

```xml
<computer name="owl">
  <strategy><pieces>1</pieces><corners>20</corners></strategy>
  <lookahead method="playouts"><games>200</games></lookahead>
</computer>
<computer name="clerk" from="owl">
  <lookahead method="minimax"><depth>3</depth></lookahead>
</computer>
```

| `method=` | What it does | Its own number |
|---|---|---|
| `alphabeta` | the one used when none is named: every move that could matter | `<depth>` |
| `minimax` | every move there is; picks the same moves, and looks at many more boards | `<depth>` |
| `playouts` | plays each move out to the end many times by chance, and takes the one that wins most (Monte Carlo) | `<games>`, how many for each move |

- **Greedy needs no word:** `<depth>1</depth>` is one move ahead already, as Crosswise plays.
- **`playouts` needs no strategy,** only who won. A game not over after 200 moves is stopped, and its strategy says who was ahead.
- **`minimax` changes only the cost,** so a program written out may take the other. `playouts` changes how the computer plays, so it is the game's own.
- **From the command line,** `xgecli --lookahead minimax` asks for one in every computer of a game, for testing.

## How they play

Each pair met ten times at each game, each going first five times: won, drawn, lost by the first named. Looking ahead is as deep as the game's own computer does, but two moves at Crosswise. A play-out is 200 games a move, but 20 at Crosswise, 100 at Millward and 3 at Corner Hop, which take too long.

| | alphabeta, one move ahead | playouts, one move ahead | playouts, alphabeta |
|---|---|---|---|
| Checkers | 10 0 0 | 10 0 0 | 5 2 3 |
| Reversi | 10 0 0 | 9 0 1 | 2 0 8 |
| Four in a Row | 9 0 1 | 7 0 3 | 1 0 9 |
| Millward | 4 6 0 | 7 2 1 | 0 4 6 |
| Tic-Tac-Toe | 3 7 0 | 0 7 3 | 0 6 4 |
| Crownfall | 10 0 0 | 1 0 9 | 0 0 10 |
| Dots and Boxes | 9 0 1 | 0 0 10 | 0 0 10 |
| Corner Hop | 3 7 0 | 0 0 10 | 0 0 10 |
| Crosswise | 0 0 10 | 0 0 10 | 0 0 10 |
| Foxfold | 5 5 0 | 5 0 5 | 0 5 5 |

- **`minimax` plays as `alphabeta`,** move for move from the same seed, in every game tried.
- **Play-outs do best where a game played badly still says who is ahead:** Checkers, Reversi, Four in a Row, with nobody telling them what a piece is worth.
- **They do not see a trap.** The other side's one good answer is one of many to a player that draws them by chance. So they leave a box to be closed, and lose at Tic-Tac-Toe when they go second.
- **Looking further can be worse.** At Crosswise a player two moves ahead lost every game to one that looks one ahead, which is how the game's own plays.
- **Foxfold is not even:** the hens never win. Against the fox that is `alphabeta` or one move ahead, only hens that look ahead hold out (counted as drawn: not over after 4,000 frames).

## What each costs

Boards looked at in a game against the player one move ahead, going first, and the most for one move:

| | alphabeta | minimax | playouts |
|---|---|---|---|
| Checkers | 5,700 / 1,000 | 19,000 / 3,400 | 1,181,000 / 140,000 |
| Reversi | 24,000 / 3,400 | 196,000 / 25,000 | 1,000,000 / 80,000 |
| Four in a Row | 22,000 / 7,000 | 554,000 / 137,000 | 79,000 / 29,000 |
| Millward | 36,000 / 3,600 | 163,000 / 25,000 | 4,054,000 / 314,000 |
| Tic-Tac-Toe | 7,100 / 6,400 | 346,000 / 341,000 | 23,000 / 12,000 |
| Crownfall | 8,800 / 1,800 | 103,000 / 23,000 | 4,990,000 / 840,000 |
| Dots and Boxes | 386,000 / 45,000 | 3,280,000 / 371,000 | 2,905,000 / 317,000 |
| Corner Hop | 33,000 / 3,000 | 115,000 / 5,900 | 412,000 / 53,000 |
| Crosswise | 74,000 / 9,400 | 183,000 / 15,000 | 2,392,000 / 259,000 |
| Foxfold | 148,000 / 2,400 | 1,428,000 / 23,000 | 7,120,000 / 651,000 |

**Memory hardly differs.** Each way holds one line of play at a time, a board a move, and whole programs differ by less than a third of a megabyte out of 32. So a small machine is short of time here, not of room.

## The game that shows it

Reversi: its title picks the computer for each side, one of four, and with nobody in either seat two of them play each other.

A full board in Reversi is judged by its discs alone, however a computer weighs one on the way: a corner is worth nothing once the game is over.

## Left out

- **A search that grows a tree from its play-outs** (UCT), which plays better for the same number of games. It could be a fourth method later.
- **Backgammon** goes by its dice, one turn ahead, and card players go by rules of thumb. Neither looks ahead like this.
