# Kinds of game still missing

**Status:** A survey. What it found to build is [block K of the plan](../plan.md#k-kinds-of-game-still-missing); nothing here is decided.

## What we looked for

Which standard games of one screen, from the first arcades to the first home computers, the language cannot say, or says only by a trick. Earlier surveys went by what was remembered; this one went through lists others have made, a mechanic at a time, against [the reference](../readme.md#the-reference). A scrolling or first-person game is not counted: that is a camera, and [version 2](57-ideas.md#scrolling-and-screen-regions).

| Looked through | For |
|---|---|
| [Golden age of arcade games](https://en.wikipedia.org/wiki/Golden_age_of_arcade_video_games), [the 1970s in video games](https://en.wikipedia.org/wiki/1970s_in_video_games), [ten obscure arcade games](https://www.avclub.com/10-great-obscure-arcade-games) | arcade games |
| [Atari 2600](https://en.wikipedia.org/wiki/List_of_Atari_2600_games) and [Intellivision](https://en.wikipedia.org/wiki/List_of_Intellivision_games) titles, the [Game & Watch](https://en.wikipedia.org/wiki/List_of_Game_%26_Watch_games) games (the end of the 2600's list was not reached) | consoles and handhelds |
| [Games of a fixed or flipped screen](https://www.pixelatedarcade.com/genres/fixed-flip-screen) (a little over half of its 589, by name) | home computers |
| [BASIC Computer Games](https://en.wikipedia.org/wiki/BASIC_Computer_Games), all 102 in the 1978 book's listing | what people typed in |
| [Maze games](https://en.wikipedia.org/wiki/Maze_game), [platform games](https://en.wikipedia.org/wiki/Platformer), [puzzle games](https://en.wikipedia.org/wiki/Puzzle_video_game) | kinds |
| Crawford's [taxonomy](https://book.huihoo.com/the-art-of-computer-game-design/Chapter3.html) of 1982 and Wolf's [list of genres](https://traversingvirtual.blogspot.com/2023/03/game-genres-part-five-mark-j-p-wolfs.html) | a check that no kind was passed over |

## Looked missing, and is not

Each was written as a small game and played with no window.

| Kind | Said today by |
|---|---|
| Colouring lines round boxes (Amidar, Pepper II) | dots of a class that go when walked over, and one condition for every box: `<condition class="box" touching="plain"><equal>0</equal>` |
| A maze made at random (Maze Craze, Amazing) | a map with every wall in it, and each room's `<random>` choosing which of two walls a small spawned object takes away. A hunter with `<search />` finds its way through. Walls spawned later are no walls to a walker, so take away, do not add |
| Keys that go to the player nearest the ball | `<condition class="blue" distance="ball"><lowest />` gives `self` one look and `others` another, and the keys' trigger says `from=` that look |
| Bursting the colour group pressed | a flood, `<trigger class="tile"><around><straight /><alike variable="hue" /></around></trigger>`, then `<slide class="tile" direction="down" />` |

## Missing

- **Groups of pieces that touch** (Chain Shot, Puyo Puyo; Go's captures). A check finds rows, lines and chains from edge to edge, not a patch. Tried: a timer on every tile that floods its patch, adds it up in a number on another object, and bursts it at four. It plays, but it is three rules and a clock for one idea, and says nothing a reader or another platform would know as "four that touch". An emptied column cannot be closed up at all.
- **One cell beside** (Boulder Dash's rocks rolling off one another, mahjong solitaire's tiles free on the left or right). `<around>` counts all eight or all four; none asks about the cell on the left, or down and to the left.
- **Chasing on cells, eight ways** (Chase, or Robots, 1976). Tried: a robot steps by eight conditions on its column and row, which plays. `<hunt>` by hops has four ways, and of three robots given one on cells only one moved.
- **A loop that catches what is inside it** (Quantum, Libble Rabble). `<fill>` claims cells that hold nothing and a `<field>` claims ground, on lines across and down; neither can say what a line drawn any way has gone round.
- **Moves by distance and ground** (Archon, war games). `<moves>` lists single steps and endless slides, not "up to four squares, round what is in the way", nor ground that costs more to cross. Eastern Front, the best known, scrolls; a smaller one need not.
- **Chess by its full rules.** Crownfall is chess-like by choice, with [no check](26-board-games.md). A `<step class>` may also end on an empty cell, so not even a pawn's capture can be said exactly; nor its first move of two, en passant, castling.
- **A second stick** (Robotron, Space Dungeon, Black Widow). A pad's left stick is read, its right stick is not; shots eight ways by keys need a rule for each pair of keys.
- **A snake through a tunnel.** A chain cannot wrap round its map.
- **Words** (Hangman, Word Zapper). `<type>` takes letters off the front of a word; a hidden word, asked for any letter anywhere in it, is not said.
- **Sums among cards** (Cribbage's fifteens): a pattern compares by `<alike>` and `<run>` only. **Bridge** also needs one player to play a partner's hand.

## Judged from the reference, not tried

- **Probably said today:** sowing games (Awari), by a piece that steps from tall cell to tall cell leaving seeds, though a `<think>` would not know the rules; a beam turned by mirrors on cells, by a fast `<go>` that leaves a `<trail>`; pipe and track puzzles; a shield sliding round a castle's corner, by `<rides>`.
- **Team sports** need no new word for who has the keys. Whether team-mates play sensibly by `<chase>` and conditions is what a game would show.
- **Ruling games** (Hamurabi, Utopia, M.U.L.E.) are numbers, conditions and texts; typing a number in is an action per digit, or up and down keys. The auction is two objects moving toward each other.

## Left out on purpose

Text adventures and quizzes (all words), role-playing with many screens and lists, programming games (Rocky's Boots), laserdisc films, and anything whose point is a camera.
