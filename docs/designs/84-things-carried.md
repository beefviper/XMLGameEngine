# Things carried

**Status:** [Built](../reference/commands.md#showing-what-is-carried), in the engine and both generators.

An object can keep things, and the [orders](82-word-games.md) of an adventure already put them there. What was missing is seeing them: a row of places with a picture in each, one of them chosen to use. A game without it writes a look for every thing in every place, and a rule for every pair.

## What was there already

Cards were tried first, since a hand of cards is a row of places too. A `<pack>` and its `<holds>` carry what a bag does not need: an order, a top one, which card may follow which, fans and covers. And a card is always somewhere on the table, while a thing in a bag is in no scene. So what keeps a thing stays any object, with nothing but a `<room>`, and what was added is a way to look into it.

## Places that look, not things that move

`<things holder="bag">` makes each member of a group show one thing. The other way was to move the thing itself into the place, which is how a card lies in a pile.

- **The thing is still where it is,** in the bag's keeping, with no second place to go back to when it is put down.
- **Two groups can show one bag:** pictures in one and how many of each in the next, or the same bag on two screens.
- **The same word lists what lies here.** A room's things in words and a bag's in pictures are one idea, so picking from a list is how a game with a pad alone takes a thing up.

The group says how many places there are and how they lie, as it does for a menu, and the menu on it is the ordinary one. A place with nothing in it stays drawn, as an empty pocket is seen, and is passed over by the mark.

## Choosing is an order

`<chosen><obey deed="use" /></chosen>` tells the chosen thing to be used. What comes of that stands with the thing already, in its `<told deed="use">`, and the same answers serve a line that is typed. A `<use>` of its own would have needed a second list of answers.

## Things alike

Three candles are three things, each with its own number of minutes left, and `<alike />` shows them in one place with a `count`. Alike means called alike: what a player cannot tell apart by name shares a place. A number of candles on the bag would be less to keep, but then a candle put down has to be made anew.

## Full

`<room>` refuses, and a refused answer hands on to the next, which is how every other "you cannot" is said in an adventure. It counts things, not places: a bag for four of anything.

## Left out

- **A weight for each thing.** A condition on a number the game keeps does it, for the few that want it.
- **A list longer than its group,** which slides: with [a box to look through](57-ideas.md#a-box-to-look-through).
- **Dragging a thing** from place to place with the mouse, and things worn.
