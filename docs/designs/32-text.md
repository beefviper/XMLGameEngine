# Text and fonts

**Status:** Built.

## Text and fonts

- Text is drawn by the engine (`drawText`, `picture/font.cpp`) with one of its own two fonts, or a font file a game brings.
- **Drawn by the engine, not the window library:** each library's own font code (SFML, SDL2_ttf, raylib, Qt) drew text before, and widths differed between windows. Now every window shows the same bitmap, and a text's size needs no window.
  - plutovg draws it: already linked for SVG, it reads fonts with stb_truetype and fills glyphs with a rasterizer taken from FreeType's, smoothed.
  - Rejected: stb_truetype alone (the same reader, but glyph filling to write), FreeType or HarfBuzz (hinting and shaping, not needed for score text, at the cost of large dependencies). The cost: no hinting, kerning or shaping ([limits](../reference/limits.md)).
  - The bitmap is the box the ink covers, spaces at the ends counted across, as the libraries measured it, so layouts made against them hold. Edges within a 64th of a pixel of a whole one count as on it, so Press Start 2P at multiples of 8 has no part-covered pixel.
  - In a window bigger than the game, text is drawn again at the window's size once a resize settles, so it stays sharp ([backends](50-backends.md#scale)).
- **Two fonts inside the engine** (the author: a small game should not carry 100 KB of font): the smooth Tuffy, used when nothing is said, and Press Start 2P for a blocky look. Between them they cover every shipped game.
  - `<font><pixel /></font>`, a tag, as all the engine provides is; text in a `<font>` is always a file's name. `<smooth />` is there for a text whose style is pixel.
  - Both are kept as the original files (`picture/fonts/`) and put into the programs as bytes by the build, the pixel one's licence (SIL OFL) with them, which goes along wherever a written-out game takes the font.
  - A game's own file of the same name no longer stands in for the smooth font: it names the file.
  - A font file that does not open is said once and drawn with the smooth font. Before the fonts were inside, an 8x8 bitmap alphabet stood by for that; it had no more to do.
  - Looked at: a word in the text (`<font>pixel</font>`, a reserved name a file could have), an attribute, the fonts as files beside the programs (one more thing to lose), a bitmap font as rows in the game file (each game standalone would carry the alphabet).
- The fix for the cause rather than the symptom: the data-folder search that puts `assets/` in the working directory ([cli](52-cli.md)).

## Styles and centering

- Need: a text took about ten lines (sprite, text, content, size, color, position), its size and color repeated across a game's title, pause and end screens, and 209 of the games' positions said `window.width.center - name.width / 2`, naming the object inside its own position.
- **Styles, chosen:** a game-level `<styles>` of `<style name>`s, each an optional `<size>` and `<color>`; `<text style="...">` takes what it leaves out, and its own wins.
  - A style's size is worked out with the game's names, after `layOutScenes`, so a scene's variable of the same name does not change it.
  - Resolved in shared C++ (`applyStyles`), so nothing after it knows of styles.
  - Now a style also holds a bitmap's scale and colors ([pictures](30-pictures.md)).
  - Looked at: a style on the state or scene (each game file is one standalone screen set, and one list is enough), and a style holding a position too (a place is not a look).
- **`<centered>`, chosen:** a value tag of a position only, holding where the middle goes (empty: the window's middle on that axis).
  - `centerOnOwnSize` turns it into `(where) - name.width / 2` once the object's name is final, so groups, members and scene changes need nothing of their own.
  - Looked at: a `centered` keyword in the expression (a string to parse), an anchor or origin per object (the parked "anchors" idea in [values-and-names](04-values-and-names.md); centering is the common case), and `self.width` (a name whose meaning changes with the object).
- The shipped games were rewritten on both (styles named by role: `banner`, `prompt`, `help`, `keys`, `hud`). Volley's and Brickbat's titles keep their operations as the examples of those tags.
- A centered text that changes width (a score gaining a digit) is centered again, as any position naming a size is (`resolveSizeDependentPositions`).

- **Lines of text** (the author: help lines were each an object repeating their style and centring): a group in `<rows>` alone, the group's `<text style>` with no words, each row its words; cells named by row (`help.2`).
  - Text rows are their padding apart top to top (chosen when only a window could measure text, and kept: lines of words read best spaced evenly); a row's padding is a paragraph step.
  - Looked at: a `<line>` piece inside one `<text>` (every window backend and the GUI would have to centre each line themselves), and members stacking by the group's padding (a second meaning for padding).
  - The games' title help lines moved onto it; lines of different styles (a banner, the start prompt) stay objects.

## Words

- Need: the author asked for "some stuff for strings and words": Baseline's LOVE 15 30 40, a dragon asleep or awake, a rank's name.
- **Chosen: a `<choose>` piece of a `<text>`**, `<by>` a value then its `<word>`s, showing the word the number picks (the first for 0; a fraction goes down; past either end the end word), live like `<number>`. The words stay in the file as elements; nothing is packed in a string.
- Looked at: string variables (a second kind of value through the arithmetic and every command), a game-level list of words named and indexed (one more thing to name for one text), formatting in the content (`{score}`; a string to parse).
- Open: changing the words of a `<content>` at run time other than by a `<choose>` or a look.

## Typing

- Need: falling words a player types away, letter by letter (Hailword), the typing games of the early home computers.
- **A word is a part of its object**: `<words>`, one drawn at random as it comes into play, so every spawned copy has its own. Its text's `<word />` shows the letters still to type; the live number `untyped` counts them, and a condition on it melts the stone. Rejected: a `<choose>` by a random number, with the typing verb reading the object's look (a verb tied to a picture).
- **`<letters />` binds A to Z at once**, each its own key, and the engine keeps the letter of the last key pressed. **`<type class>`** takes that letter: the word begun, else the lowest starting with it, as typing tutors did. A letter no word takes is refused, so a trigger's `<otherwise>` is the miss. Rejected: a letter number put in a variable (a key as data, and a word matched by numbers), 26 inputs (the same commands written 26 times).
- The letters left stay where they were, so a letter is knocked off the front rather than the word sliding.
- A longer text, wrapped and read a page at a time: [pages](80-pages.md). One that is said as the game goes: [word games](82-word-games.md).
- Open: punctuation and lower case, a game-level word list shared by several pieces.
