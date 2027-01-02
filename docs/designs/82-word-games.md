# Word games

**Status:** Built. Orders picked from a panel wait for menus: [the plan](../plan.md#y-words).

## What was wanted

A word could be [typed and kept](81-typing.md), but a game could not look into it. Three kinds of game need that, each a little more: one that hides a word and shows it a letter at a time, one that says how near a guess is, and one that is told TAKE LAMP.

The author's rule stood: no arithmetic on words. Nothing here cuts one, joins two or replaces a letter.

## A word laid out is a group

**`<spell>`** gives a word to a group, a letter to each member. From then on a letter is an object, with looks, a place and a rule of its own, and everything a group can do is there for nothing: tiles that turn over one after another, a keyboard that shows what is used up, letters on a map.

- **`<match with="secret">`** says what became of each letter as a *look*: `<right sprite>`, `<elsewhere sprite>`, `<nowhere sprite>`. It was nearly a number per letter that a condition then tested, which is three rules for each game to write and get wrong. Counting doubled letters once is the part everyone gets wrong, so it is the engine's.
- **`<type group=>`** shows every letter that is the key pressed. It is refused when there is none, so the miss is an `<otherwise>`, as with any press.
- **`<row>`** picks one row of a group in columns and rows. Six tries are one group of thirty, not six groups.
- **The letters and the tiles under them are two groups.** A member has one look at a time, and a letter on a colored tile is two pictures.

## Words in lists

A `<list>` is in the game or in a plain file beside it. Five thousand words in tags would be a slow file nobody reads, and a word list is made by others, with a licence of its own.

Looking one up is a **condition on a word** (`word=`, with `<among>`, `<same>` and `<equal>`), since whether a try is a word at all only ever decides what happens next.

The shipped list comes from SCOWL, whose licence lets it be given away; what no game should show is left out.

## Orders

**The game file says what can be done and to what; finding it in the line is the engine's.** So the parts are two lists and the answers:

- `<deeds>`: what can be asked for, each with its words. The name came from *verb*, which here is already a tag that does something.
- `<called>`: a thing's words, beside its picture and its place, not in a list elsewhere.
- `<told deed=>`: what happens, where it is the business of somebody: the thing's, else the room's, else the game's. It is how people tell it: the boat will not be taken; in the cave up is a climb; anything else, "you are not sure how to do that".

**No grammar.** The line's first deed and its first other known word are all that is looked for, so THE and AT need no list, and LAMP TAKE works. Three-word orders (TIE ROPE TO RING) are left out: the games of two words lived without them, and the thing can look at what is carried.

**`method="start"`** takes the first letters of a word as enough. Early adventures kept four or five to save memory; players kept the habit to save typing.

**An answer that cannot be done hands on to the next.** That is the press rule of every key. TAKE on a thing in the bag is refused by `<place into="bag" />`, and the next `<told deed="take">` says "you have it". Only the first command counts: a later refusal would leave half an answer on the page.

**A condition always answers,** whether or not one of its branches runs. Otherwise each would need an `<otherwise>` that says nothing.

## Where a thing is

**`<place>`** puts a thing in a scene or in the keeping of an object. A kept thing belongs to no scene, so nothing draws it, and what is kept is one test for the lists, the orders and `carried`.

- `<carry />` was looked at first. It hangs a thing on a hero who walks, in sight; an adventure's hero is nowhere on the screen.
- `<holds>` stays for a pack of cards, which has an order and accepts some. A bag is any object.
- `<names>` lists what is kept or what lies here, as a piece of a text. A game would otherwise write a line for each thing it has, with a look for carried and not.

## What is said

**`<say>`** adds a paragraph at the foot of a page, and the oldest lines go. The other way was a text with a look for each thing said, which is what the games before did: The Salt Bell says some ninety things, and would forget each as it said the next.

It is said with the numbers and words of that moment. A page whose past changes is no record.

## The written-out programs

The deeds are a table and each `<told>` is a function or a case, so a written adventure reads as its rules do: what the lantern does when it is lit is one block with its name. The page that rolls is the page's own code with one more function. What both do not write is in [the plan](../plan.md#g-the-generators-gaps).

## Left out

Sliding the page by a pixel, hyphens, letters beyond A to Z, and a thing known by two words at once (RED KEY beside BLUE KEY): each waits for a game that needs it.
