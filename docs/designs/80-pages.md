# Pages of text

**Status:** Built. What is still to come of words: [the plan](../plan.md#y-words).

## What was wanted

A text was one line. Anything longer was broken by hand, a row an object, and broken again when a word changed. The author asked for a page that is laid out by itself, every way a page usually is, and named two ways to end its lines: each line full, and the breaks that are best for the whole paragraph.

## What was chosen

- **A `<page>` in a `<text>`**, not a new kind of picture: it is the same words in the same styles, wrapped. It holds the numbers (`<width>`, `<height>`, `<gap>`, `<apart>`, `<rate>`) and picks by attribute (`align=`, `method=`).
- **`<paragraph>` holds the same pieces a text does**, so a number, a letter or a `<choose>` stays live inside a page. A page of one paragraph needs none.
- **`style=` on a `<content>`** for a word of another color, size or font. It picks a style of the game's list, as a text does, rather than saying a color in the middle of a sentence. It works in a text with no page too.
- **A page too long for its height goes on to a next one.** Which is shown is the object's live number `page`, so a game can set it, ask about it and keep it as it does any number; `pages` and `unread` are read only.
- **`<read>`** does what a player means by one key: shows the rest of the letters, else turns the page, else is refused, which its `<otherwise>` answers. Made of conditions on the three numbers it would be six lines in every game with a story.
- **No space before a comma.** Pieces are joined with a space, but after a number or a word in its own style comes a comma or a full stop as often as not. In a page a piece that begins with one of `. , ; : ! ? )` stands against the word before.

Looked at and left: marks inside the words (`*lamp*`, `\n`), which are data hidden in a string; a `<break />` between two words (a paragraph, with `<apart>` 0, is that); a text that slides through its box, which waits for a camera; hyphens, which need a list a language.

## Two ways to end a line

- **`first`**, the default: each line takes the words it has room for. What most programs do, in one pass.
- **`best`**: Knuth and Plass's way, cut down to what a game needs. The breaks are those for which the room left over, squared and added up over the paragraph, is least, the last line free. Letters are not squeezed and words not hyphenated, so it is a short loop over the words: for each, the cheapest lines that end with it.

With both edges straight the difference shows: `first` leaves a line with two words and a wide gap where `best` would have moved one down.

## How it is drawn

- A page is measured and drawn by the engine, like all its text, and is one picture. What was laid out is kept by its words and look, so a page that stands still costs nothing, and one whose letters come only draws more of the same.
- **Each word stands on a whole pixel.** Square letters need it, and smooth ones are not hurt.
- A word's width is its letters' added up, with no kerning, as the engine draws them.
- A line is as high as the tallest style in it.
- **New words keep what was read.** When a live number in a page changes, the letters up to where the words part from the old ones stay shown, and only the rest come again. So `SCORE 120` in a page does not type itself out at every point.

## The written-out programs

Each has the layout as code of its own, only the ways its pages use. The breaks are the engine's where the letters are as wide: a page's square letters always, its smooth ones nearly always. SFML rounds a letter's width at small sizes, and then a line that was nearly full may end a word sooner. Noted, not chased.

How high a line of a font is, a browser and SFML read from another table of the font than the engine does, and a page a line longer would turn at another word. So the generators ask the engine (`files:line`, `files:ascent`) and write the number.
