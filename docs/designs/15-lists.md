# Lists

**Status:** Built: no `<list>`, but a holder with four general additions; and one verb, `<match>`, to compare two rows.

## What we looked for

Four games want one thing: a sequence the game adds to and reads by place.

| Game | What it does with the sequence |
|---|---|
| Quadfall | a bag of seven shapes, shuffled, dealt one at a time, refilled when empty |
| Crumbs | the lengths of its waves, read one after another, then the last for good |
| Belfry | a stroke added at random each round, the player's presses compared with it in order |
| Tumblers | a hidden row compared with a guess, place by place |

A [holder](27-cards.md) is already an ordered collection: `<send>` moves the top, `<order>` shuffles or sorts, live `held` counts. So before adding a `<list>`, the holder was tried: a pack of small pieces no one sees, each carrying one number.

## What trying it showed

The bag and the schedule were both written with no engine change, and both worked. The schedule even read better than before: when it is empty its `<send>` is refused, so "then for good" came free. What read badly was the same few things each time:

- **The top could not be read.** It took a third holder, a trigger from its look and a `<copy>` to learn the top's number.
- **A number could not pick a piece.** Seven `<condition>`s turned the token's number into a shape.
- **The deal always shuffled,** so a schedule had to be sorted again by its own column, and was written last first.
- **The top's look** was not kept up after a `<send>`.

Each was a small gap that cards and boards have as well.

## What was chosen

**A holder plus a few general words:**

1. **Live `top.<variable>` on a holder** (`bag.top.shape`), the name `<accepts>` already uses; 0 while it is empty.
2. **`<spawn>` by member number:** `<member>bag.top.shape</member>` beside `<random />`, refused past the last, so an empty bag makes nothing.
3. **`<top sprite>` kept after the deal and every `<send>` and `<order>`,** as it was after a picker laid.
4. **`<starts>` deals in pack order, the first on top,** and shuffles only where an `<order><random /></order>` says so.

A held member may also have one look or none, for a token no one sees.

Rejected: a `<list>` of bare numbers. It would repeat `<send>`, `<order>` and `held` under new names.

## The played-back sequence: no new words

Belfry seemed to need reading by place and a spawn into a holder. It needed neither:

- **Reading by place became reading the top.** The peal is two holders: `tune`, its top the next stroke, and `heard`, taking each stroke as it is read. Sending all of `heard` back into `tune` turns the order round, so the peal is read from its start again.
- **Growing became drawing.** The strokes are a shuffled pack of 32 tokens for each bell; a round sends the pool's top onto `heard` before all of it goes back.
- **Whose turn** is a variable; the ringer is a timer, the player's keys a `<condition>` with an `<otherwise>` for the wrong bell.

## The hidden row: `<match>`

Tumblers needs two counts over two rows: how many are the same at the same place, and how many colours the rows share at all. Without a word that is some fifty tags for one answer.

- **One verb, `<match group with variable into>`,** counts the same numbers at the same places; `<anywhere />` inside counts the numbers the two share, each member used once. The near answer is the difference, written in the game, since that is the game's rule and not the word's.
- **Groups or holders:** a guess can be dials (a group) or a dealt hand (a holder, one from the bottom).
- **A verb, not a live number.** The answer is wanted once a try, not every frame.

## Open

What is open here is in [the plan's backlog](../plan.md#backlog).
