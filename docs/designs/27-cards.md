# Cards

**Status:** Built: Klondike, Crazy Eights, Blackjack, Texas Hold'em, Hearts, Spades, Gin Rummy, Pyramid, all on general words (no card nouns). Open: decks of single cards. Reference: [cards](../reference/cards.md).

## What we looked for

- Cards as a first-class part of the language, saying **how the pack is built** (an Italian pack has 40 cards; some games use two packs; trading card games have every card its own).
- What board games lack: **many pieces in one place**, stacks fanned or squared, **face up or down**, **shuffling and dealing**, and moving **a run** by rules about the one below.
- A rule over all of it: **tags name mechanics, never a specific game.** No `<poker>`.

## Chosen

- **No card nouns** (the author): other games need collections of pieces too.
  - A pack is a `<group>` in rows and columns; `<rows name="suit">` and `<columns name="rank">` let a game call them suit and rank (the author's idea: it stays row and column for everything, and the author picks the words that read better); a pile anything that `<holds>` a class; the hand a picker (`<pick>`, `<place>`, `<drop>`).
  - The first form had `<deck>`, `<pile>`, `<hand>` and card verbs (`<take>`, `<lay>`, `<deal>`, `<collect>`, `<shuffle>`, `<redeal />`, `<reveal pile>`); all eight games moved, then the old words left the schema, reader and generator.
- **Verbs say what they do:** `<send>`, `<distribute>` (the author's word over deal), `<order>` with `<random />` (over shuffle: it says what becomes random), `<become>` on a holder turning what it holds. They work in any action, timer or condition; `<starts>` in a state is the deal.
- **`<carry />`**, once `<run />`: a picked card takes those on it, the word Three Keys carries with, so "run" means only cards in a row.
- **Placing rules are conditions** on the arriving one, which compare its variables, so no word knows suits or colours.
  - The card under it is `top` (`<equal><subtract><value>top.rank</value><value>1</value></subtract></equal>`, `<unequal>top.color</unequal>`); `total="sum"` is over what is laid at once (Pyramid's pairs), `total="count"` how many.
  - They were once words of their own (`<same>`, `<differs>`, `<step>`, `<total>`, `<one />`) that read as "a random list of tags" (the author); now anyone who reads conditions reads them.
  - Made at load into the same few comparisons (`HolderRule::VarRule`), so the computer's search stays fast.
  - Any comparison takes the top's own variable or another (`<below>top.worth</below>`), plus or minus a number.
- **A card is worth its column** (the author): an ace at the front or back of the row; a column, row or cell lower down gives another value, and `high` is a second worth counted where it fits within a holder's `<counts><atmost>` (Blackjack).
- **Dice are held items too** (Five Dice): a group of six looks whose `worth` a `<set>` with `<random>` rolls. Two assumptions had to go: that an item has exactly a face and a back (any other number of looks are all faces), and that its worth never changes while held (a change rescores its holders). Patterns give only the best one made, so each scoring box is a holder of one pattern scored `<with>` the cup. No dice word was needed.
- **Five Dice's computer** is `<computer>` conditions, as Hold'em's is, not a search: a turn is keeps, rolls and a box, which no move list says, so live numbers say what it wants and it presses the same keys a person does, from seat 2. It keeps the number most dice show, or one die of each number of a run of four while a run box is open; it stops on a big box made. Each box has a **par**, what it usually earns in a game, and the computer writes where the roll beats par most, an upper box scoring three of its number counting more while the bonus is in reach. So a poor last roll is burnt where it loses least (2 2 5 5 3 in the twos, one under par), never in a run box at 0. Rules over par lifted it from about 150 a game to about 190.
- **Points are card variables** (the hearts row, the queen's cell) a holder `<counts>` into its own variable; no points table.
- **One engine underneath:** a holder's words are kept as the game wrote them (the looks it names, its spreads, its order, what it counts, the variable a trick follows) and the engine reads those. Setting them up is ordinary loading (load/expr.cpp): a held class's cells become cards worth their column, pickers of one become hands, `<starts>` places them; any grid member already has its `row` and `column` (and the names its group gives them) as variables.
- **Faces from one sheet** (the author's call), `assets/images/cards.png`, a row per suit, a column per rank; a sheet cell leaving out its column or row takes the group cell's own. The drawn deck was about 960 lines per game; the sheet takes it to 10 (0.1 s, 45 MB to load).

## Players, patterns, tricks

- **Players in turn** ([players as a group](07-states-and-conditions.md#players-as-a-group)): a member's `<owns>` is its hand; `<pick><own /></pick>` picks only from there, since a pile that sends a card when picked would otherwise give one at any press (Gin, with eleven held); `<distribute into="players">` deals a card a round by seat; `<pass member="trick.winner">`; `<team>` for partners. Gin's turn is two looks, changed by a condition on holding eleven since a pick on a `<picked>` holder is refused.
- **Wild cards and a call:** `<wild variable>` in `<accepts>` makes the holder wait for `<call object>` naming a value of that variable from a card the caller points at; no suit picker screen. A wait in the turn says the rule in one place (rejected: a `laid` variable and two conditions).
- **Patterns, not poker:** a `<patterns>` set from `<alike variable>` (the grid games' word for sharing a value; once `<same>`) and `<run variable>`, the same parts rummy and dice use. Each reads the variable it names off the cards, so a pack's suit and rank are only names; ties go by groups of the set's first `<alike>` variable, poker's kickers without a poker word.
  - The engine finds the best and orders two by one general tie rule; a holder `<score>`s `<with>` a shared pile, the `<best>` so many.
  - `<run variable="rank">` runs by column (Gin's court cards are worth 10).
  - **Melds** split the whole holder for least deadwood and lay it out that way. The groups are grown a card at a time, in order, and given up as soon as no pattern could still be made (unlike in an `<alike>`, a value twice in a run): so Gin tries a small share of the 2,048 groups an eleven-card hand has.
  - **Laying off** is the defender's melds grown by the other's cards: `<onto object>` names whose melds, and `laidoff` is what is left. It is a number the file scores, not a step the player takes, since the best lay-off is always taken.
- **A trick is a holder with a rule:** `<trick variable="suit">`, `<breaks>`, `<trumps>`; it knows who laid each card and gives `lead` and `winner`. It follows the row or the column, by either name.
- **The first trick is a rule too:** `<opens>` says which card leads it and `<first>` what may go on it, each as conditions on the card's variables (the shape `<accepts>` already had), so Hearts' two of clubs and its pointless first trick name no game. Who leads is read, not written: live `opener` is the seat holding the opening card, and the file passes the turn to it.
- **Choosing several cards is a holder's rule too:** `<selecting from><most><lift>` says when and how many, `<select />` on a picker toggles the card pointed at, and `<send><selected />` moves them. A card can't show a third look (its two are face and back), so a selected one is lifted. Hearts' players choose in turn, since a computer thinks and a key reaches a member only on its turn; choosing all at once would need turns that more than one member holds.
- **Card words kept on purpose:** `<trick>`, `<breaks>`, `<trumps>` and `<melds />` name mechanics every rule book calls by those names, so another word would only need explaining. `<call>` (naming what a wild one stands for) stays for the same reason. Holders say `object=` like every other tag (`<call object>`, `<with object>`; once `pile=`).
- **Solitaire's comforts are general words:** `<spread><most>` (a three-card draw shows three), a picked send of a named number (draw one or three), `<send><fits />` (whatever card goes home next: an automatic finish once live `hidden` is 0) and the game-wide `<undo />`.
- **Covering is drawn, not written:** a card is free when no card of a later holder overlaps it. Listing 28 covering pairs was the alternative; overlap serves TriPeaks too.
- **The computer plays by rules of thumb,** not a search, since hidden cards would be guessed: shedding, melds, tricks (`<tricks>`, wanted or shunned by its weight), bids by the book's `tricks` count, nil when it is none, the computer then changed by `<think by>` to one keeping out of tricks; Hold'em by `odds` (five hundred seeded deals, only for piles something reads them of: the odds were 88% of a Hold'em game's time). Rejected: bluffing, reading opponents. Counting played cards is a computer's `<knows><played /></knows>` ([computer players](18-computer-players.md)).

- **A send between holders is checked at load:** its `from=` and `into=` each name a holder, or a group of holders, items or hands, so a misspelt pile stops the load instead of every send being refused.

## Looked at and left

- Cards as pieces on a cell map (a stock holds many cards in one place).
- A key per pile (not the key convention; the mouse points anyway).
- Each pattern spelling its own tie rule; partners inferred from seats; select-two verbs.

## Open

What is open here is in [the plan's backlog](../plan.md#backlog).
