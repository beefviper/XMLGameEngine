# Board players

**Status:** Draft: the words are not agreed, and nothing is built.

Ten board games have a computer that looks ahead, and all of them look the same way: every move, each side in turn, leaving out what cannot matter (negamax with alpha-beta). Older programs and smaller machines did less, and some later ones do something else altogether. The well-known ways are to stand side by side, picked by name.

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

## How they are compared

Four players (one move ahead, `minimax`, `alphabeta` and `playouts`) play each other at all ten games, each going first as often as the other. The wins, the boards looked at and the memory are kept here. `--measure` counts the boards looked at.

## The game that shows it

Reversi: its title picks the computer, one of four, and with nobody in either seat two of them play each other. It is long enough for the ways to differ, and random play-outs are known to do well at it.

## Left out

- **A search that grows a tree from its play-outs** (UCT), which plays better for the same number of games. It could be a fourth method later.
- **Backgammon** goes by its dice, one turn ahead, and card players go by rules of thumb. Neither looks ahead like this.
